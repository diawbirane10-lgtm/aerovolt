function [report,traces] = run_aerovolt_comparable_mission(campaign)
arguments
    campaign (1,1) string {mustBeMember(campaign,["baseline","voltage"])} = "baseline"
end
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
voltageStudy = campaign=="voltage";
[maps,topologies,voltageLL] = aeroVoltMissionMaps(root,voltageStudy);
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
assert(numel(cfg)==7,'Rebuild the mission harness with build_aerovolt_mission_harness.');
checkHoldout(raw,maps(:,:,1:3),topologies(1:3),cfg);
kinds = topologies;
if voltageStudy
    [holdout,reserve] = voltageHoldout(root,maps,topologies,voltageLL,cfg);
    writetable(holdout,fullfile(root,'results','aerovolt_voltage_holdout.csv'));
    % Repeat the two 600 V cases with a voltage allowance from independent tests.
    kinds = [topologies;topologies(4:5)];
    voltageLL = [voltageLL;600;600];
    guard = [zeros(5,1);reserve(4:5)];
    minimumTestedSoc = [.22 .30 .30 .22 .22 .22 .22];
    maps = cat(3,maps,maps(:,:,4:5));
end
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
    for topology = 1:numel(kinds)
        inputs = Simulink.SimulationInput(model);
        inputs = inputs.setVariable('mission',ts,'Workspace',model);
        inputs = inputs.setVariable('initialSoc',socStart(flight),'Workspace',model);
        inputs = inputs.setVariable('map',maps(:,:,topology),'Workspace',model);
        if voltageStudy
            c = cfg;
            c(7) = guard(topology);
            inputs = inputs.setVariable('pack',c,'Workspace',model);
        end
        output = sim(inputs);
        signal = output.missionEvidence;
        assert(isequal(signal.Time,time),'Unexpected mission sample times.');
        x = squeeze(signal.Data);
        x = array2table(x.','VariableNames',fields);
        assert(all(isfinite(x{:,:}),'all') && max(abs(x.balance_error_W))<.6, ...
            'Nonfinite result or terminal balance at %s/%s.',scenario(flight),kinds(topology));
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
        row = table(scenario(flight),kinds(topology),socStart(flight),profile.distance_km(end), ...
            massKg,10,38.976,x.pack_soc(end),min(x.pack_terminal_V(step)),min(x.drive_link_V(step)), ...
            energy(1),energy(2),energy(3),energy(4),energy(5),energy(6),energy(7), ...
            sum(shaftShort(step)>100),sum(auxShort(step)>5),sum(max(0,shaftShort(step)))/3.6e6, ...
            sum(max(0,auxShort(step)))/3.6e6,~any(shaftShort(step)>100 | auxShort(step)>5),max(abs(x.balance_error_W)), ...
            'VariableNames',{'scenario','topology','initial_soc','commanded_distance_km','common_aircraft_mass_kg', ...
            'equivalent_channels','physical_bench_copper_kg','final_soc','minimum_pack_V','minimum_link_V', ...
            'source_energy_kWh','terminal_energy_kWh','pack_loss_kWh','drive_loss_kWh','distribution_loss_kWh', ...
            'shaft_delivered_kWh','essential_delivered_kWh','shaft_deficit_s','essential_deficit_s', ...
            'shaft_unserved_kWh','essential_unserved_kWh','service_met','maximum_balance_error_W'});
        if voltageStudy
            hasShaftDeficit = step & shaftShort>100;
            requiredTorque = x.shaft_demand_W/(cfg(5)*3000*2*pi/60);
            requiredLink = interp1([0 220 525],[400 500 620],min(525,requiredTorque),'linear');
            guardLink = x.drive_link_V-guard(topology);
            reserveLimited = x.pack_soc<=cfg(4)+1e-7;
            row = addvars(row,voltageLL(topology),guard(topology), ...
                sum(hasShaftDeficit & ~reserveLimited & guardLink<requiredLink), ...
                sum(step & reserveLimited),sum(step & x.pack_terminal_W>=cfg(3)-1), ...
                sum(step & x.pack_soc<minimumTestedSoc(topology)), ...
                'NewVariableNames',{'ac_setting_LL_V','link_allowance_V','shaft_link_deficit_s', ...
                'at_reserve_floor_s','at_terminal_power_limit_s','below_tested_soc_s'});
        end
        report = [report;row]; %#ok<AGROW>
        evidence = addvars(x,repmat(scenario(flight),height(x),1),repmat(kinds(topology),height(x),1),time, ...
            'Before',1,'NewVariableNames',{'scenario','topology','time_s'});
        if voltageStudy
            evidence = addvars(evidence,repmat(voltageLL(topology),height(x),1), ...
                repmat(guard(topology),height(x),1),'NewVariableNames',{'ac_setting_LL_V','link_allowance_V'});
        end
        traces = [traces;evidence]; %#ok<AGROW>
    end
end

assert(height(report)==3*numel(kinds) && ...
    all(report.commanded_distance_km==repelem([150;75;150],numel(kinds))), ...
    'The prescribed comparison did not complete.');
if voltageStudy
    writetable(report,fullfile(root,'results','aerovolt_voltage_mission.csv'));
    writetable(traces,fullfile(root,'results','aerovolt_voltage_mission_trace.csv'));
    compareVoltageFigure(root,report,traces);
else
    writetable(report,fullfile(root,'results','aerovolt_comparable_mission.csv'));
    writetable(traces,fullfile(root,'results','aerovolt_comparable_mission_trace.csv'));
end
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

function [h,allowance] = voltageHoldout(root,maps,kinds,voltageLL,cfg)
raw = readtable(fullfile(root,'results','aerovolt_drive_voltage.csv'),'TextType','string');
fields = {'topology','initial_pack_soc','shaft_request_W','ac_nominal_LL_V', ...
    'shaft_W','drive_link_mean_V','distribution_loss_W','pack_terminal_W'};
h = raw(raw.scenario~="map_600vac",fields);
h.equivalent_pack_ohm = repmat(cfg(2),height(h),1);
reserve = readtable(fullfile(root,'results','aerovolt_voltage_reserve_bench.csv'),'TextType','string');
h = [h;reserve(:,[fields {'equivalent_pack_ohm'}])];
cfg(5) = 1;
predicted = zeros(height(h),4);
idx = zeros(height(h),1);
for k = 1:height(h)
    match = kinds==h.topology(k) & (voltageLL==h.ac_nominal_LL_V(k) | ...
        (isnan(voltageLL) & isnan(h.ac_nominal_LL_V(k))));
    assert(nnz(match)==1,'Missing prediction map.');
    idx(k) = find(match,1);
    cfg(2) = h.equivalent_pack_ohm(k);
    x = aeroVoltMissionPowerStep([h.shaft_request_W(k) 0 1 1],h.initial_pack_soc(k),cfg,maps(:,:,idx(k)));
    predicted(k,:) = x([4 10 16 13]).';
end
h = [h array2table(predicted,'VariableNames',{'predicted_shaft_W','predicted_link_V', ...
    'predicted_distribution_loss_W','predicted_pack_terminal_W'})];
h.shaft_error_W = h.predicted_shaft_W-h.shaft_W;
h.link_error_V = h.predicted_link_V-h.drive_link_mean_V;
h.loss_error_W = h.predicted_distribution_loss_W-h.distribution_loss_W;
allowance = zeros(numel(kinds),1);
for k=4:5
    % Account for the observed overestimate, with an explicit 2 V test margin.
    allowance(k) = max(0,max(h.link_error_V(idx==k)))+2;
end
end

function compareVoltageFigure(root,report,traces)
fig = figure('Visible','off','Color','white','Position',[80 80 1250 460]);
release = onCleanup(@() close(fig));
tiledlayout(fig,1,2,'TileSpacing','compact','Padding','compact');
a = nexttile; hold(a,'on');
styles = {'-','--'};
colors = [.88 .33 .13; .24 .35 .72];
for index=1:2
    kinds = ["ac" "mixed"];
    values = [480 600];
    for voltage=1:2
        in = traces.scenario=="ref_150km" & traces.topology==kinds(index) & ...
            traces.ac_setting_LL_V==values(voltage) & traces.link_allowance_V==0;
        plot(a,traces.time_s(in)/60,traces.shaft_delivered_W(in)/1e3,styles{voltage}, ...
            'LineWidth',1.6,'Color',colors(index,:),'DisplayName', ...
            sprintf('%s %d V',upper(kinds(index)),values(voltage)));
    end
end
dc = traces.scenario=="ref_150km" & traces.topology=="dc";
plot(a,traces.time_s(dc)/60,traces.shaft_demand_W(dc)/1e3,':','Color',[.15 .16 .19], ...
    'LineWidth',1.9,'DisplayName','Shaft demand');
xlim(a,[20 31]); grid(a,'on');
xlabel(a,'Mission time (min)'); ylabel(a,'Delivered shaft power (kW)');
title(a,'150 km · Full battery'); legend(a,'Location','southwest','NumColumns',2);
b = nexttile; hold(b,'on');
q = report(report.commanded_distance_km==150,:);
names = {'DC','AC 480','Mixed 480','AC 600','Mixed 600','AC 600 + margin','Mixed 600 + margin'};
bars = bar(b,[q.shaft_deficit_s(1:7) q.shaft_deficit_s(8:14)]);
bars(1).FaceColor = [.12 .44 .55];
bars(2).FaceColor = [.92 .53 .20];
b.XTickLabel = names;
b.XTickLabelRotation = 27;
grid(b,'on'); ylabel(b,'Seconds below shaft demand');
title(b,'Reserve and service sensitivity');
legend(b,{'100% initial SOC','95% initial SOC'},'Location','northwest');
exportgraphics(fig,fullfile(root,'results','aerovolt_voltage_mission.png'),'Resolution',150);
end
