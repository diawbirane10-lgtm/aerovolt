function report = run_aerovolt_drive_points(campaign)
arguments
    campaign (1,1) string {mustBeMember(campaign,["baseline","voltage","attribution","reserve","reserve_low_soc"])} = "baseline"
end
% Compare DC, fixed-frequency AC and mixed feeders at an identical shaft.
root = fileparts(mfilename('fullpath'));
models = fullfile(root,'models');
oldPath = path;
restore = onCleanup(@() path(oldPath));
addpath(models);
feeder = aerovolt_distribution_settings();
drive = aerovolt_drive_settings();
pack = aerovolt_dc_mission_settings();
scenario = ["nominal";"nominal";"nominal";"lower_soc";"weak_bus";"zero_torque"];
target = [feeder.loadsW;100000;100000;0];
soc = [.90;.90;.90;.55;.30;.90];
kinds = ["dc";"ac";"mixed"];
topology = [repelem(kinds,numel(target));"ac";"mixed"];
scenario = [repmat(scenario,numel(kinds),1);"weak_bus_600vac";"weak_bus_600vac"];
target = [repmat(target,numel(kinds),1);100000;100000];
soc = [repmat(soc,numel(kinds),1);.30;.30];
acNominalV = repmat(feeder.acVoltageLLV,numel(topology),1);
acNominalV(topology=="dc") = NaN;
acNominalV(scenario=="weak_bus_600vac") = 600;
if campaign=="voltage"
    % 600 V nominal grid calibrates the mission map. Low-SOC points are reserved.
    [kind,point] = ndgrid(1:2,1:4);
    alternatives = ["ac";"mixed"];
    topology = alternatives(kind(:));
    shaftGrid = [0;feeder.loadsW];
    target = shaftGrid(point(:));
    soc = .90*ones(height(target),1);
    scenario = repmat("map_600vac",height(target),1);
    acNominalV = 600*ones(height(target),1);
    % Compare weak-pack high power at each voltage against the DC witness.
    [kind,charge] = ndgrid(1:5,[.40 .30]);
    variants = ["dc";"ac";"mixed";"ac";"mixed"];
    voltages = [NaN;480;480;600;600];
    topology = [topology;variants(kind(:))];
    acNominalV = [acNominalV;voltages(kind(:))];
    target = [target;130000*ones(numel(kind),1)];
    scenario = [scenario;repmat("weak_high_power",numel(kind),1)];
    soc = [soc;charge(:)];
    topology = [topology;"ac";"mixed"];
    acNominalV = [acNominalV;600;600];
    target = [target;100000;100000];
    scenario = [scenario;"holdout_600vac";"holdout_600vac"];
    soc = [soc;.55;.55];
end
rectifierV = acNominalV;
if campaign=="attribution"
    % The original 480/480 and 600/600 pairs are already in the voltage campaign.
    % Cross the inverter ratio and rectifier loss rating, then cap SPWM ideally.
    spwm = pack.mainNominalV*sqrt(3)/(2*sqrt(2));
    topology = ["ac";"mixed";"ac";"mixed";"ac";"mixed"];
    acNominalV = [480;480;600;600;spwm;spwm];
    rectifierV = [600;600;480;480;spwm;spwm];
    target = 130000*ones(6,1);
    soc = .30*ones(6,1);
    scenario = ["crossed";"crossed";"crossed";"crossed";"spwm_ceiling";"spwm_ceiling"];
end
resistanceScale = ones(numel(topology),1);
if campaign=="reserve" || campaign=="reserve_low_soc"
    socGrid = [.25 .22];
    resistanceFactors = 1;
    if campaign=="reserve_low_soc"
        % 20% exactly is a mission supervisor edge, outside this bench.
        socGrid = [.22 .215 .21 .201];
        resistanceFactors = [1 1.1];
    end
    [kind,charge,factor] = ndgrid(1:3,socGrid,resistanceFactors);
    topology = kinds(kind(:));
    ratings = [NaN;600;600];
    acNominalV = ratings(kind(:));
    rectifierV = acNominalV;
    target = 65000*ones(numel(kind),1);
    soc = charge(:);
    scenario = repmat("shared_pack_cruise",numel(kind),1);
    % At equal channel current, 10R gives the drop of a common R at 10I.
    resistanceScale = 10*factor(:);
end
t = (drive.averageStartSec:1e-5:drive.averageEndSec).';
phaseRms = NaN(numel(topology),2);
data = NaN(numel(topology),20);

for k = 1:numel(topology)
    kind = topology(k);
    model = char("aerovolt_drive_"+kind);
    file = fullfile(models,[model '.slx']);
    if ~isfile(file), build_aerovolt_distribution_point(kind,true); end
    load_system(file);
    fprintf('Drive %02d/%02d: %s, %s, %.0f kW requested\n', ...
        k,numel(topology),kind,scenario(k),target(k)/1000);
    in = Simulink.SimulationInput(model);
    in = in.setBlockParameter([model '/Finite traction pack'],'charge', ...
        num2str(soc(k)*pack.mainCapacityAh,16));
    packOhm = pack.mainResistanceOhm*resistanceScale(k);
    if resistanceScale(k)~=1
        in = in.setBlockParameter([model '/Finite traction pack'],'R1',num2str(packOhm,16));
    end
    torqueTarget = target(k)/drive.speedRadSec;
    in = in.setBlockParameter([model '/Torque request'],'Value',num2str(torqueTarget,16));
    if kind~="dc" && acNominalV(k)~=feeder.acVoltageLLV
        in = in.setBlockParameter([model '/Traction inverter'],'voltage_ratio', ...
            num2str(acNominalV(k)/pack.mainNominalV,16));
    end
    if kind~="dc" && rectifierV(k)~=feeder.acVoltageLLV
        in = in.setBlockParameter([model '/Traction rectifier'],'VRated',num2str(rectifierV(k),16));
    end
    out = sim(in);
    log = out.feederLog;
    motor = log.Common_motor_and_drive;
    speed = read(motor.w,'rad/s',t);
    shaftTorque = read(log.Shaft_torque_sensor.t,'N*m',t);
    shaftW = shaftTorque.*speed;
    delivered = meanOnWindow(shaftW,t);
    dyno = log.Speed_controlled_dynamometer;
    dynoW = read(dyno.t,'N*m',t).*read(dyno.w,'rad/s',t);
    motorPortW = -read(motor.t,'N*m',t).*speed;
    driveV = read(motor.v,'V',t);
    driveInput = meanOnWindow(driveV.*read(motor.i,'A',t),t);
    driveLoss = meanOnWindow(read(motor.power_dissipated,'W',t),t);
    assert(all(driveV>=drive.envelopeVoltageV(1) & driveV<=drive.envelopeVoltageV(end)), ...
        'Drive voltage left the synthetic map.');
    assert(max(abs(speed-drive.speedRadSec))<.005,'Dynamometer speed mismatch.');
    assert(max(abs(shaftW-dynoW))<.1 && max(abs(shaftW-motorPortW))<.1, ...
        'Signed measurement at the mechanical ports disagrees.');
    assert(all(shaftW>=-.01) && abs(driveInput-delivered-driveLoss)<.25, ...
        'Unexpected dynamometer injection or drive-balance residual.');
    expectedTorque = interp1(drive.envelopeVoltageV,drive.envelopeTorqueNm(2,:),driveV);
    predicted = meanOnWindow(min(torqueTarget,expectedTorque).*speed,t);
    assert(abs(predicted-delivered)<12,'Delivered shaft power disagrees with the voltage envelope.');
    if scenario(k)=="zero_torque"
        assert(abs(delivered)<.1 && abs(driveInput)<.1,'Zero-torque witness still draws shaft power.');
    end
    mid = (numel(t)+1)/2;
    assert(abs(meanOnWindow(shaftW(1:mid),t(1:mid))- ...
        meanOnWindow(shaftW(mid:end),t(mid:end)))<12,'Shaft power has not settled.');

    battery = log.Finite_traction_pack;
    packA = -read(battery.i,'A',t);
    packV = read(battery.v,'V',t);
    packW = meanOnWindow(packV.*packA,t);
    packInternalW = packOhm*meanOnWindow(packA.^2,t);
    deltaSoc = read(battery.charge,'hr*A',t)/pack.mainCapacityAh;
    assert(abs((deltaSoc(1)-deltaSoc(end))*pack.mainCapacityAh*3600- ...
        trapz(t,packA))<.001,'Pack current does not reconcile with charge depletion.');

    feederW = wires(log,'Feeder_conductor',2+(kind=="ac"),t);
    inverterW = 0;
    rectifierW = 0;
    if kind=="mixed", feederW = feederW+wires(log,'Local_AC_conductor',3,t); end
    if kind~="dc"
        inverter = log.Traction_inverter;
        rectifier = log.Traction_rectifier;
        inverterW = stageLoss(inverter,inverter.i,t);
        rectifierW = stageLoss(rectifier,rectifier.i_p,t);
        ratedRectifiedV = 3*sqrt(2)/pi*rectifierV(k);
        expectedRectifierW = drive.rectifierFixedLossW*meanOnWindow(driveV.^2,t)/ratedRectifiedV^2;
        if campaign=="attribution"
            sendLL = read(inverter.a.v,'V',t)-read(inverter.b.v,'V',t);
            receiveLL = read(rectifier.a.v,'V',t)-read(rectifier.b.v,'V',t);
            phaseRms(k,:) = [sqrt(meanOnWindow(sendLL.^2,t)),sqrt(meanOnWindow(receiveLL.^2,t))];
        end
        assert(abs(inverterW-feeder.inverterFixedLossW)<.5 && ...
            abs(rectifierW-expectedRectifierW)<.5, ...
            'Unexpected stage losses in %s/%s: inverter %.2f W, rectifier %.2f W (expected %.2f W).', ...
            kind,scenario(k),inverterW,rectifierW,expectedRectifierW);
    end
    aux = log.Avionics_DC_converter;
    auxV = read(aux.v2,'V',t);
    auxW = meanOnWindow(auxV.^2*(1/pack.avionicsOhm+1/pack.controlOhm),t);
    auxConverterW = meanOnWindow(read(aux.power_dissipated,'W',t),t);
    assert(abs(auxW-meanOnWindow(-auxV.*read(aux.i2,'A',t),t))<.05 && ...
        min(auxV)>25.7 && abs(auxW-550)<10,'28 V endpoint missed the common service.');

    distributionW = feederW+inverterW+rectifierW+auxConverterW;
    residualW = packW-auxW-delivered-distributionW-driveLoss;
    assert(abs(residualW)<1,'Independently measured loss balance did not close.');
    data(k,:) = [delivered,predicted,meanOnWindow(speed,t)*60/(2*pi),driveInput,driveLoss, ...
        min(driveV),meanOnWindow(driveV,t),meanOnWindow(packV,t),packW,packInternalW, ...
        auxW,min(auxV),feederW,inverterW,rectifierW,auxConverterW,distributionW, ...
        residualW,100*(deltaSoc(1)-deltaSoc(end)),meanOnWindow(shaftTorque,t)];
end

fields = {'shaft_W','map_prediction_W','speed_rpm','drive_input_W','drive_loss_W', ...
    'drive_link_min_V','drive_link_mean_V','pack_terminal_V','pack_terminal_W','pack_esr_loss_W', ...
    'aux_delivered_W','aux_min_V','cable_loss_W','inverter_loss_W','rectifier_loss_W', ...
    'aux_converter_loss_W','distribution_loss_W','balance_residual_W','soc_used_pct_points','shaft_torque_Nm'};
report = [table(topology,scenario,soc,target,acNominalV,'VariableNames', ...
    {'topology','scenario','initial_pack_soc','shaft_request_W','ac_nominal_LL_V'}), ...
    array2table(data,'VariableNames',fields)];
report.service_met = abs(report.shaft_W-report.shaft_request_W)<12;
if campaign=="baseline"
    assert(all(report.service_met(report.scenario=="nominal" | report.scenario=="lower_soc")), ...
        'Main comparison is missing matched shaft service.');
    weak = report.scenario=="weak_bus";
    assert(all(report.service_met(weak & report.topology=="dc")) && ...
        all(~report.service_met(weak & report.topology~="dc")), ...
        'Weak-bus witness did not distinguish the synthetic limit.');
    writetable(report,fullfile(root,'results','aerovolt_drive_points.csv'));
    render(root,report);
elseif campaign=="voltage"
    assert(height(report)==20 && all(report.service_met(report.scenario=="map_600vac")), ...
        'The 600 V mission map is incomplete.');
    writetable(report,fullfile(root,'results','aerovolt_drive_voltage.csv'));
elseif campaign=="attribution"
    assert(height(report)==6 && all(isfinite(phaseRms),'all'),'Incomplete voltage attribution control.');
    report = addvars(report,rectifierV,phaseRms(:,1),phaseRms(:,2),'NewVariableNames', ...
        {'rectifier_rating_LL_V','sending_LL_rms_V','receiving_LL_rms_V'});
    writetable(report,fullfile(root,'results','aerovolt_voltage_attribution.csv'));
else
    report = addvars(report,pack.mainResistanceOhm*resistanceScale, ...
        'NewVariableNames',{'equivalent_pack_ohm'});
    if campaign=="reserve"
        assert(height(report)==6,'Incomplete shared-pack voltage witness.');
        output = 'aerovolt_voltage_reserve_bench.csv';
    else
        assert(height(report)==24,'Incomplete low-SOC shared-pack sweep.');
        output = 'aerovolt_voltage_low_soc_bench.csv';
    end
    writetable(report,fullfile(root,'results',output));
end
disp(report(:,{'topology','scenario','shaft_request_W','shaft_W','drive_link_mean_V', ...
    'distribution_loss_W','balance_residual_W','service_met'}));
end

function watts = wires(log,prefix,count,t)
watts = 0;
net = zeros(size(t));
for j = 1:count
    wire = log.(sprintf('%s_%d',prefix,j));
    series = wire.i.series;
    time = series.time;
    amps = series.values('A');
    volts = samples(wire.v,'V',time);
    watts = watts+meanOnWindow(resample(time,volts.*amps,t),t);
    net = net+resample(time,amps,t);
end
assert(max(abs(net))<.02,'Unexpected feeder return current.');
end

function watts = stageLoss(stage,dcCurrent,t)
% Calculate signed power before interpolating across solver steps.
time = stage.I.series.time;
amps = reshape(samples(stage.I,'A',time),numel(time),3);
volts = [samples(stage.a.v,'V',time),samples(stage.b.v,'V',time),samples(stage.c.v,'V',time)];
assert(max(abs(sum(amps,2)))<.02,'AC port currents do not sum to zero.');
dcV = samples(stage.p.v,'V',time)-samples(stage.n.v,'V',time);
powerW = sum(volts.*amps,2)+dcV.*samples(dcCurrent,'A',time);
watts = meanOnWindow(resample(time,powerW,t),t);
end

function values = samples(node,unit,time)
series = node.series;
assert(isequal(series.time,time),'Conserving-port log timestamps differ.');
values = series.values(unit);
end

function y = read(node,unit,t)
series = node.series;
y = resample(series.time,series.values(unit),t);
end

function y = resample(time,values,t)
[x,indices] = unique(time,'last');
y = reshape(interp1(x,values(indices),t,'linear'),[],1);
assert(all(isfinite(y)),'Incomplete dynamometer trace.');
end

function value = meanOnWindow(samples,t)
value = trapz(t,samples)/(t(end)-t(1));
end

function render(root,report)
f = figure('Color','white','Visible','off','Position',[100 100 1200 530]);
release = onCleanup(@() close(f));
tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
kinds = ["dc","ac","mixed"];
labels = ["DC","AC","Mixed"];
colors = [0 .45 .74;.85 .33 .10;.25 .60 .35];
nexttile; hold on;
for k = 1:numel(kinds)
    rows = report.topology==kinds(k) & report.scenario=="nominal";
    plot(report.shaft_W(rows)/1000,report.distribution_loss_W(rows),'o-','LineWidth',1.6, ...
        'Color',colors(k,:),'DisplayName',labels(k));
end
grid on; xlabel('Measured shaft power (kW)'); ylabel('Distribution losses (W)');
title('90% pack SOC, same shaft and 28 V service'); legend('Location','northwest');
nexttile; hold on;
for k = 1:numel(kinds)
    rows = report.topology==kinds(k) & report.shaft_request_W==100000 & ...
        report.scenario~="weak_bus_600vac";
    plot(report.initial_pack_soc(rows)*100,report.shaft_W(rows)/1000,'o-', ...
        'LineWidth',1.6,'Color',colors(k,:),'DisplayName',labels(k));
    raised = report.topology==kinds(k) & report.scenario=="weak_bus_600vac";
    scatter(100*report.initial_pack_soc(raised),report.shaft_W(raised)/1000, ...
        80,colors(k,:),'d','HandleVisibility','off','LineWidth',1.6);
end
yline(100,'--','100 kW requested','HandleVisibility','off');
grid on; xlabel('Initial pack state of charge (%)'); ylabel('Measured shaft power (kW)');
title('100 kW request, diamonds show 600 V AC sensitivity'); ylim([0 115]); xlim([23 97]);
legend('Location','southeast');
exportgraphics(f,fullfile(root,'results','aerovolt_drive_points.png'),'Resolution',160);
end
