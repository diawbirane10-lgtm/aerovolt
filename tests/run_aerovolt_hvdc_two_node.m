function [report,decision] = run_aerovolt_hvdc_two_node()
% Validate the architecture and the controller choice in the same physical harness.
root = fileparts(fileparts(mfilename('fullpath')));
model = 'aerovolt_hvdc_two_node_harness';
file = fullfile(root,'tests',[model '.slx']);
if ~isfile(file)
    build_aerovolt_hvdc_two_node();
end
load_system(file);
[plant,base] = aeroVoltTwoNodePlant();
design = compare_aeroVoltTwoNodeControl(plant);
fprintf('H-inf synthesis gamma %.4f; grid scores fixed/local/H-inf: %.4f %.4f %.4f\n', ...
    design.gamma,design.nominalGridScore);
names = ["differential";"common";"left";"right";"pack_and_asymmetry"; ...
    "slow_measurement";"capacitance_tolerance";"no_pulse"];
pulses = [2500 -2500;2500 2500;3500 0;0 3500;3000 -3000; ...
    2500 -2500;3000 0;0 0];
testPlant = repmat({plant},numel(names),1);
settings = repmat({base},numel(names),1);
[testPlant{5},settings{5}] = aeroVoltTwoNodePlant('soc',.65,'powerW',[580e3 420e3], ...
    'capF',[2 .85 1.18]*1e-3,'indH',[40 11.5 8.5]*1e-6);
[testPlant{6},settings{6}] = aeroVoltTwoNodePlant('delay',3,'soc',.8);
[testPlant{7},settings{7}] = aeroVoltTwoNodePlant('soc',.85,'capF',[2 .9 .9]*1e-3, ...
    'wireOhm',[6 3.6 3.6]*1e-3);
t = (0:2e-6:base.stopTime).';
report = table();
runs = struct([]);
off = ss(0,zeros(1,2),zeros(2,1),zeros(2),base.Ts);
run("differential","passive",plant,base,pulses(1,:),off);
run("common","passive",plant,base,pulses(2,:),off);
[central,centralSettings] = aeroVoltTwoNodePlant('capF',[3.6 1.2 1.2]*1e-3);
[zonal,zonalSettings] = aeroVoltTwoNodePlant('capF',[1.4 2.3 2.3]*1e-3);
run("central_6mF","passive",central,centralSettings,pulses(1,:),off);
run("zonal_6mF","passive",zonal,zonalSettings,pulses(1,:),off);
run("differential","fixed",plant,base,pulses(1,:),design.fixed);
run("differential","diagonal",plant,base,pulses(1,:),design.diagonal);
for k = 1:numel(names)
    for strategy = ["local","hinf"]
        run(names(k),strategy,testPlant{k},settings{k},pulses(k,:),design.(strategy));
    end
end
assert(height(report)==22,'The matched comparison did not complete.');
assert(all(report.eventPeak_V(report.scenario=="no_pulse")<.035), ...
    'A controller produced a significant voltage response without a disturbance.');
openDiff = report.scenario=="differential" & report.controller=="passive";
openCommon = report.scenario=="common" & report.controller=="passive";
assert(report.differentialFit_per_s(openDiff)>0 && report.differentialPeak_V(openCommon)<.01, ...
    'Modal excitation did not isolate the differential response.');
assert(report.commonPeak_V(openDiff)<.03*report.differentialPeak_V(openDiff), ...
    'The differential response was visible at the common node.');
[~,poleIndex] = max(real(base.openPoles));
unstablePole = base.openPoles(poleIndex);
assert(abs(report.differentialFit_per_s(openDiff)-real(unstablePole))<20 && ...
    abs(report.differentialFit_Hz(openDiff)-abs(imag(unstablePole))/(2*pi))<50, ...
    'Physical response did not reproduce the unstable pole.');
assert(report.differentialFit_per_s(report.scenario=="central_6mF")>0 && ...
    report.differentialFit_per_s(report.scenario=="zonal_6mF")<0, ...
    'Physical traces failed the equal-capacitance allocation witness.');
local = report(report.controller=="local" & ismember(report.scenario,names(2:7)),:);
hinf = report(report.controller=="hinf" & ismember(report.scenario,names(2:7)),:);
[localWorst,localWorstIndex] = max(local.recoveryPeak_V);
[hinfWorst,hinfWorstIndex] = max(hinf.recoveryPeak_V);
localEffort = max(local.modulation_J);
hinfEffort = max(hinf.modulation_J);
localStable = all(local.alpha_per_s<0 & local.minLocal_V>551);
hinfStable = all(hinf.alpha_per_s<0 & hinf.minLocal_V>551);
chooseHinf = hinfStable && (~localStable || (hinfWorst<=.95*localWorst && hinfEffort<=1.10*localEffort));
selected = "local";
if chooseHinf
    selected = "hinf";
elseif ~localStable
    selected = "undecided";
end
decision = table(selected,localStable,hinfStable,localWorst,hinfWorst, ...
    local.scenario(localWorstIndex),hinf.scenario(hinfWorstIndex),localEffort,hinfEffort, ...
    design.gamma,design.nominalGridScore(2),design.nominalGridScore(3), ...
    'VariableNames',{'harness_choice','local_stable','hinf_stable','local_worst_V','hinf_worst_V', ...
    'local_worst_case','hinf_worst_case','local_max_modulation_J','hinf_max_modulation_J', ...
    'hinf_synthesis_gamma','local_grid_score','hinf_grid_score'});
prefix = fullfile(root,'results','aerovolt_hvdc_two_node');
writetable(report,[prefix '.csv']);
writetable(decision,[prefix '_decision.csv']);
save([prefix '_traces.mat'],'runs','t','design','report','decision');
if selected~="undecided"
    w = get_param(model,'ModelWorkspace');
    w.assignin('ctl',controllerData(design.(selected)));
    save_system(model);
end
makeFigure(t,runs,report,[prefix '.png']);
disp(decision);

    function run(scenario,strategy,P,p,pulse,K)
        % Record physical measurements before applying any decision criterion.
        in = Simulink.SimulationInput(model);
        in = in.setVariable('p',p,'Workspace',model);
        in = in.setVariable('pulseW',pulse(:),'Workspace',model);
        in = in.setVariable('ctl',controllerData(K),'Workspace',model);
        result = sim(in);
        n = result.hvdcLog;
        v = [trace(n.Common_voltage.V,'V',t),trace(n.Left_voltage.V,'V',t), ...
            trace(n.Right_voltage.V,'V',t)];
        i = [trace(n.Main_loop_inductance.i_L,'A',t),trace(n.Left_loop_inductance.i_L,'A',t), ...
            trace(n.Right_loop_inductance.i_L,'A',t)];
        packW = -trace(n.Finite_pack.v,'V',t).*trace(n.Finite_pack.i,'A',t);
        delivered = [trace(n.Left_propulsion_group.v,'V',t).*trace(n.Left_propulsion_group.i,'A',t), ...
            trace(n.Right_propulsion_group.v,'V',t).*trace(n.Right_propulsion_group.i,'A',t)];
        pre = t>=.0005 & t<=.0028;
        trim = mean(v(pre,:),1);
        delta = v-trim;
        demand = p.powerW+(t>=p.pulseStart & t<p.pulseEnd).*pulse;
        modulation = delivered-demand;
        post = t>=p.pulseEnd+40e-6 & t<=p.stopTime;
        event = t>=p.pulseStart & t<=p.stopTime;
        assert(max(abs(trim-[p.v0 p.vLocal]))<.035 && ...
            max(abs(mean(delivered(pre,:),1)-p.powerW))<20, ...
            'Matched service or equilibrium failed in %s/%s.',scenario,strategy);
        assert(all(isfinite(v),'all'),'Non-finite trace in %s/%s.',scenario,strategy);
        energyStored = .5*(i.^2*p.indH(:)+v.^2*p.capF(:));
        energyResidual = trapz(t,packW-i.^2*p.wireOhm(:)-sum(delivered,2))- ...
            (energyStored(end)-energyStored(1));
        assert(abs(energyResidual)<.25,'Terminal energy balance failed in %s/%s: %.4g J.', ...
            scenario,strategy,energyResidual);
        assert(all(max(abs(modulation(post,:)),[],1)<p.limitFraction*p.powerW+30), ...
            'Measured load modulation exceeded the matched limit in %s/%s.',scenario,strategy);
        alpha = max(log(abs(pole(feedback(P*K,eye(2)))))/p.Ts);
        if strategy=="passive"
            alpha = max(real(p.openPoles));
        end
        diffV = (delta(:,2)-delta(:,3))/2;
        fitRate = NaN;
        fitHz = NaN;
        if strategy=="passive" && pulse(1)==-pulse(2) && pulse(1)~=0
            [fitRate,fitHz] = fitRingdown(t,diffV,p.pulseEnd);
        end
        newRow = table(scenario,strategy,p.soc,p.delay,sum(p.capF)*1e3,trim(1),trim(2),trim(3), ...
            alpha,fitRate,fitHz,max(abs(delta(event,1))),max(abs(diffV(event))), ...
            max(abs(delta(event,2:3)),[],'all'),max(abs(delta(post,2:3)),[],'all'), ...
            min(v(event,2:3),[],'all'),trapz(t(event),sum(abs(modulation(event,:)),2)), ...
            max(abs(modulation(post,:)),[],'all'),sum(mean(delivered(pre,:),1)),energyResidual, ...
            'VariableNames',{'scenario','controller','soc','delay_samples','total_capacitance_mF', ...
            'trimCommon_V','trimLeft_V','trimRight_V','alpha_per_s','differentialFit_per_s','differentialFit_Hz', ...
            'commonPeak_V','differentialPeak_V','eventPeak_V','recoveryPeak_V','minLocal_V', ...
            'modulation_J','modulationPeak_W','steadyPropulsion_W','energyResidual_J'});
        record = struct('voltageV',v,'deltaV',delta,'currentA',i,'deliveredW',delivered, ...
            'nominalRequestW',demand,'packTerminalW',packW);
        if ~isempty(report)
            report = [report;newRow];
            runs(end+1) = record;
        else
            report = newRow;
            runs = record;
        end
        fprintf('%-24s %-8s alpha %+8.2f/s, recovery %8.3f V, fit %+8.2f/s, %.1f Hz\n', ...
            scenario,strategy,alpha,newRow.recoveryPeak_V,fitRate,fitHz);
    end
end

function d = controllerData(K)
[A,B,C,D] = ssdata(K);
if isempty(A)
    A = 0;
    B = zeros(1,2);
    C = zeros(2,1);
end
d = struct('A',A,'B',B,'C',C,'D',D);
end

function x = trace(node,units,t)
[time,k] = unique(node.series.time,'last');
values = node.series.values(units);
x = interp1(time(:),values(k),t,'linear');
end

function [rate,frequency] = fitRingdown(t,v,after)
peaks = find(v(2:end-1)>v(1:end-2) & v(2:end-1)>=v(3:end))+1;
peaks = peaks(t(peaks)>after+.0006 & t(peaks)<.019 & v(peaks)>.004);
assert(numel(peaks)>=5,'Too few positive peaks to validate the physical mode.');
coefficient = polyfit(t(peaks),log(v(peaks)),1);
rate = coefficient(1);
frequency = 1/median(diff(t(peaks)));
end

function makeFigure(t,runs,report,file)
h = figure('Visible','off','Color','white','Position',[140 100 1230 700]);
clean = onCleanup(@() close(h));
layout = tiledlayout(h,2,2,'TileSpacing','compact','Padding','compact');
title(layout,'AeroVolt | 900 V, two propulsion zones');
a = nexttile;
k = find(report.scenario=="differential" & report.controller=="passive");
plot(a,t*1000,runs(k).deltaV,'LineWidth',1.15);
legend(a,{'Common node','Left zone','Right zone'},'Location','northwest');
title(a,'Opposite load pulses | open loop');
label(a);
a = nexttile;
hold(a,'on');
for name = ["central_6mF","zonal_6mF"]
    k = find(report.scenario==name);
    plot(a,t*1000,(runs(k).deltaV(:,2)-runs(k).deltaV(:,3))/2,'LineWidth',1.05);
end
legend(a,{'3.6 / 1.2 / 1.2 mF','1.4 / 2.3 / 2.3 mF'},'Location','northwest');
title(a,'Same 6 mF | location changes damping');
label(a);
a = nexttile;
hold(a,'on');
for mode = ["fixed","local","hinf"]
    k = find(report.scenario=="differential" & report.controller==mode,1);
    plot(a,t*1000,abs(runs(k).deltaV(:,2)-runs(k).deltaV(:,3))/2,'LineWidth',1.1);
end
legend(a,{'Fixed local','Tuned local','Full H-infinity'});
title(a,'Matched nominal pulse | differential magnitude');
label(a);
a = nexttile;
localRows = report(report.controller=="local",:);
localRows = localRows(localRows.scenario~="no_pulse",:);
hinfRows = report(report.controller=="hinf",:);
hinfRows = hinfRows(hinfRows.scenario~="no_pulse",:);
bars = bar(a,[localRows.recoveryPeak_V,hinfRows.recoveryPeak_V]);
bars(1).FaceColor = [0.05 .36 .53];
bars(2).FaceColor = [.78 .34 .13];
a.XTickLabel = strrep(localRows.scenario,'_',' ');
a.XTickLabelRotation = 21;
ylabel(a,'Peak after pulse (V)');
title(a,'Tuned local vs full H-infinity');
legend(a,{'Tuned local','Full H-infinity'},'Location','northwest');
grid(a,'on');
exportgraphics(h,file,'Resolution',150);
end

function label(ax)
xlabel(ax,'Time (ms)');
ylabel(ax,'Voltage deviation (V)');
grid(ax,'on');
end
