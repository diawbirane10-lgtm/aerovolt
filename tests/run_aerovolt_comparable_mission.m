function [report,traces] = run_aerovolt_comparable_mission()
% Replay the same prescribed profiles in one Simulink harness for all topologies.
root = fileparts(fileparts(mfilename('fullpath')));
model = 'aerovolt_comparable_mission';
file = fullfile(root,'tests',[model '.slx']);
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'models'));
if ~isfile(file)
    build_aerovolt_mission_harness();
end
load_system(file);
[maps,topologies] = aeroVoltMissionMaps(root);
[long,massKg] = aerovolt_dc_mission_profile();
short = [long(1:800,:);long(long.time_s>=1800,:)];
short.time_s(801:end) = short.time_s(801:end)-1000;
short.distance_km(801:end) = short.distance_km(801:end)-75;
profiles = {long;short;long};
scenario = ["ref_150km";"short_75km";"ref_150km_soc95"];
socStart = [1;1;.95];
raw = readtable(fullfile(root,'results','aerovolt_drive_points.csv'),'TextType','string');
missionWorkspace = get_param(model,'ModelWorkspace');
cfg = missionWorkspace.getVariable('pack');
checkHoldout(raw,maps,topologies,cfg);
report = table();
traces = table();
fields = {'distance_km','pack_soc','shaft_demand_W','shaft_delivered_W','thrust_demand_N', ...
    'thrust_delivered_N','essential_demand_W','essential_delivered_W','pack_terminal_V','drive_link_V', ...
    'pack_current_A','pack_source_W','pack_terminal_W','pack_internal_loss_W','drive_loss_W', ...
    'distribution_loss_W','cable_loss_W','hv_converter_loss_W','aux_converter_loss_W','balance_error_W','speed_mps'};

for flight = 1:numel(profiles)
    profile = profiles{flight};
    time = profile.time_s;
    ts = timeseries([1e3*profile.shaft_demand_kW,profile.distance_km, ...
        profile.thrust_required_N,profile.airspeed_mps],time);
    step = time < time(end);
    for topology = 1:numel(topologies)
        inputs = Simulink.SimulationInput(model);
        inputs = inputs.setVariable('mission',ts,'Workspace',model);
        inputs = inputs.setVariable('initialSoc',socStart(flight),'Workspace',model);
        inputs = inputs.setVariable('map',maps(:,:,topology),'Workspace',model);
        output = sim(inputs);
        signal = output.missionEvidence;
        assert(isequal(signal.Time,time),'Unexpected mission sample times.');
        x = squeeze(signal.Data);
        x = array2table(x.','VariableNames',fields);
        assert(all(isfinite(x{:,:}),'all') && max(abs(x.balance_error_W))<.6, ...
            'Nonfinite result or terminal balance at %s/%s.',scenario(flight),topologies(topology));
        assert(max(abs(x.shaft_demand_W-1e3*profile.shaft_demand_kW))<1e-7 && ...
            max(abs(x.thrust_demand_N-profile.thrust_required_N))<1e-7, ...
            'Simulink changed the shared flight demand.');
        assert(min(x.pack_soc)>=cfg(4)-1e-9 && max(x.pack_terminal_W)<=cfg(3)+1, ...
            'Pack reserve or power limit violated.');
        coulombResidual = abs((socStart(flight)-x.pack_soc(end))*cfg(1)*3600-sum(x.pack_current_A(step)));
        assert(coulombResidual<.05,'Battery charge balance failed.');
        energy = sum(x{step,{'pack_source_W','pack_terminal_W','pack_internal_loss_W', ...
            'drive_loss_W','distribution_loss_W','shaft_delivered_W','essential_delivered_W'}},1)/3.6e6;
        assert(abs(energy(1)-sum(energy(3:end)))<.001 && abs(energy(1)-energy(2)-energy(3))<1e-8, ...
            'Source, load and loss energies did not balance.');
        shaftShort = x.shaft_demand_W-x.shaft_delivered_W;
        auxShort = x.essential_demand_W-x.essential_delivered_W;
        assert(min(shaftShort)>-.1 && min(auxShort)>-.1,'Supplied load exceeded mission request.');
        row = table(scenario(flight),topologies(topology),socStart(flight),profile.distance_km(end), ...
            massKg,10,38.976,x.pack_soc(end),min(x.pack_terminal_V(step)),min(x.drive_link_V(step)), ...
            energy(1),energy(2),energy(3),energy(4),energy(5),energy(6),energy(7), ...
            sum(shaftShort(step)>100),sum(auxShort(step)>5),sum(max(0,shaftShort(step)))/3.6e6, ...
            sum(max(0,auxShort(step)))/3.6e6,~any(shaftShort(step)>100 | auxShort(step)>5),max(abs(x.balance_error_W)), ...
            'VariableNames',{'scenario','topology','initial_soc','commanded_distance_km','common_aircraft_mass_kg', ...
            'equivalent_channels','physical_bench_copper_kg','final_soc','minimum_pack_V','minimum_link_V', ...
            'source_energy_kWh','terminal_energy_kWh','pack_loss_kWh','drive_loss_kWh','distribution_loss_kWh', ...
            'shaft_delivered_kWh','essential_delivered_kWh','shaft_deficit_s','essential_deficit_s', ...
            'shaft_unserved_kWh','essential_unserved_kWh','service_met','maximum_balance_error_W'});
        report = [report;row]; %#ok<AGROW>
        evidence = addvars(x,repmat(scenario(flight),height(x),1),repmat(topologies(topology),height(x),1),time, ...
            'Before',1,'NewVariableNames',{'scenario','topology','time_s'});
        traces = [traces;evidence]; %#ok<AGROW>
    end
end

assert(height(report)==9 && all(report.commanded_distance_km==repelem([150;75;150],3)), ...
    'The prescribed comparison did not complete.');
writetable(report,fullfile(root,'results','aerovolt_comparable_mission.csv'));
writetable(traces,fullfile(root,'results','aerovolt_comparable_mission_trace.csv'));
disp(report(:,{'scenario','topology','source_energy_kWh','distribution_loss_kWh', ...
    'final_soc','shaft_deficit_s','essential_deficit_s','service_met'}));
end

function checkHoldout(raw,maps,topologies,cfg)
% Recover the separate 100 kW, 55% SOC dynamometer witness without refitting.
cfg(5) = 1;
for k=1:numel(topologies)
    h = raw(raw.topology==topologies(k) & raw.scenario=="lower_soc",:);
    assert(isscalar(h.shaft_W),'Expected one holdout point per topology.');
    prediction = aeroVoltMissionPowerStep([100000 0 1 1],h.initial_pack_soc,cfg,maps(:,:,k));
    assert(abs(prediction(4)-h.shaft_W)<.2 && abs(prediction(10)-h.drive_link_mean_V)<3 && ...
        abs(prediction(13)-h.pack_terminal_W)<100, ...
        'Reduced model missed the held-out dynamometer check for %s.',topologies(k));
end
end
