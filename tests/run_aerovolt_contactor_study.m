function report = run_aerovolt_contactor_study()
% Compare switch smoothing and the load foldback knee near the measured cruise trim.
root = fileparts(fileparts(mfilename('fullpath')));
model = 'AeroVolt';
file = fullfile(root,[model '.slx']);
load_system(file);
assert(strcmpi(strrep(get_param(model,'FileName'),'\','/'),strrep(file,'\','/')), ...
    'The loaded AeroVolt belongs to another folder.');
reference = readtable(fullfile(root,'results','aerovolt_contactor_trim.csv'));
assert(height(reference)==1,'Expected one measured mission checkpoint.');
assert(abs(reference.checkpoint_s-1699.99)<1e-6,'Unexpected source checkpoint.');
at = 1700;
begin = 1699.78;
finish = 1700.06;
base = Simulink.SimulationInput(model).setModelParameter('StartTime',numeric(begin), ...
    'StopTime',numeric(finish),'SimscapeLogType','all');
charge = reference.pack_charge_Ah+reference.pack_current_A*(reference.checkpoint_s-begin)/3600;
base = set(base,'Traction battery','charge',charge);
base = set(base,'Pack charge filter','X0',charge);
base = set(base,'Control supply filter','X0',reference.forward_V);
base = set(base,'Filtered common link','X0',reference.common_voltage_V);
base = set(base,'Left drive voltage filter','X0',reference.left_voltage_V);
base = set(base,'Right drive voltage filter','X0',reference.right_voltage_V);
base = base.setVariable('avInitialCommonV',reference.common_voltage_V,'Workspace',model);
base = base.setVariable('avInitialLinkV',mean([reference.left_voltage_V reference.right_voltage_V]),'Workspace',model);
base = base.setVariable('avInitialBranchA',mean([reference.left_feeder_A reference.right_feeder_A]),'Workspace',model);
assert(abs(reference.left_feeder_A-reference.right_feeder_A)<.01, ...
    'The shared initial branch value requires symmetric trim.');
% Prescribe the measured cruise demand continuously so starting at a
% fractional time cannot hold the 1 s mission block at zero before the cut.
request = timeseries(repmat(reference.shaft_demand_kW,2,1),[begin-1;finish+1]);
base = base.setVariable('dcMissionDemand',request,'Workspace',model);
demandBlock = block(model,'150 km shaft demand');
base = base.setBlockParameter(demandBlock,'SampleTime','0');
base = base.setBlockParameter(demandBlock,'Interpolate','on');
names = ["ideal_550";"smooth_550";"ideal_525";"smooth_525"];
smooth = [false;true;false;true];
foldback = [550;550;525;525];
steps = [100 25]*1e-6;
report = table();
waves = cell(numel(names),1);
for k=1:numel(names)
    for step=steps
        in = base.setModelParameter('MaxStep',numeric(step));
        if smooth(k)
            % This is a finite conductance-transition sensitivity. The
            % filter time and width are assumptions, not contactor data.
            in = set(in,'Traction pack isolation','Threshold',.2);
            in = set(in,'Traction pack isolation','Width',.6);
            converter = block(model,'Pack isolation signal');
            in = in.setBlockParameter(converter,'FilteringAndDerivatives','filter');
            in = in.setBlockParameter(converter,'InputFilterTimeConstant',numeric(.0005));
        end
        in = set(in,'Left propulsion group','min_supply_voltage',foldback(k));
        in = set(in,'Right propulsion group','min_supply_voltage',foldback(k));
        fprintf('Contactor %s / %.0f us\n',names(k),step*1e6);
        lastwarn('');
        out = sim(in);
        [lastMessage,~] = lastwarn;
        w = samples(out.missionLog,model,at,finish);
        pre = w.t>-.008 & w.t<-.001;
        post = w.t>=0;
        settled = w.t>.045;
        assert(any(pre) && any(settled),'The physical trace is incomplete.');
        voltageMismatch = max(abs(mean(w.commonV(pre))-reference.common_voltage_V));
        packMismatch = max(abs(mean(w.packA(pre))-reference.pack_current_A));
        assert(voltageMismatch<.65 && packMismatch<8,'The short trial missed trim: %.3f V (%.3f V actual), %.3f A (%.3f A actual).', ...
            voltageMismatch,mean(w.commonV(pre)),packMismatch,mean(w.packA(pre)));
        assert(min(abs(w.iSwitch(pre)))>100 && max(w.reserveW(pre))<200, ...
            'The pack and reserve must be in their expected states before opening.');
        minCockpit = nativeVoltageMinimum(out.missionLog,model,'Cockpit terminal voltage',at);
        minForward = nativeVoltageMinimum(out.missionLog,model,'Forward terminal voltage',at);
        assert(minCockpit>25.7 && minForward>25.7,'28 V service fell below 25.7 V.');
        assert(min(w.reserveW(settled))>200 && max(abs(w.iSwitch(settled)))<.05, ...
            'The physical source did not transfer to the first reserve.');
        e = trapz(w.t(post),max(0,w.lossW(post)));
        diag = out.SimulationMetadata.ExecutionInfo.WarningDiagnostics;
        ids = strings(1,numel(diag));
        for j=1:numel(diag), ids(j)=string(diag(j).Diagnostic.identifier); end
        hasMinStep = contains(lower(lastMessage),{'minimum step size','reduce the step size'}) || ...
            any(contains(lower(ids),'minstep'));
        currentRelease = threshold(w.t,abs(w.iSwitch),.05,-1);
        reservePickup = threshold(w.t,w.reserveW,200,1);
        row = table(names(k),step*1e6,foldback(k),voltageMismatch,packMismatch, ...
            max(abs(w.vSwitch(post))),max(abs(w.iSwitch(post))),max(w.lossW(post)),e, ...
            1000*currentRelease,1000*reservePickup,minCockpit,minForward, ...
            numel(diag),hasMinStep, ...
            'VariableNames',{'case_id','max_step_us','propulsion_foldback_V','common_trim_error_V','pack_trim_error_A', ...
            'post_open_switch_peak_V','post_open_switch_peak_A','post_open_switch_peak_loss_W','post_open_switch_loss_J', ...
            'contactor_current_release_ms','first_reserve_pickup_ms','minimum_cockpit_V','minimum_forward_V', ...
            'warning_count','minimum_step_warning'});
        report = [report;row]; %#ok<AGROW>
        if step==steps(end), waves{k}=w; end
    end
end
assert(height(report)==8,'Both settings and solver limits are required.');
prefix = fullfile(root,'results','aerovolt_contactor_study');
writetable(report,[prefix '.csv']);
render(prefix,waves,names);
disp(report);
end

function x = samples(log,model,at,finish)
switchNode = node(log,model,'Traction pack isolation');
time = switchNode.i.series.time;
time = unique(time(:),'last');
assert(abs(time(end)-finish)<1e-8,'Simulation ended before the measurement window.');
x = table(time-at,read(switchNode.i,'A',time),read(switchNode.v,'V',time), ...
    read(switchNode.power_dissipated,'W',time),'VariableNames',{'t','iSwitch','vSwitch','lossW'});
battery = node(log,model,'Traction battery');
x.packA = -read(battery.i,'A',time);
sense = node(log,model,'Common traction voltage');
x.commonV = read(sense.V,'V',time);
sense = node(log,model,'Cockpit terminal voltage');
x.cockpitV = read(sense.V,'V',time);
sense = node(log,model,'Forward terminal voltage');
x.forwardV = read(sense.V,'V',time);
reserve = node(log,model,'Reserve battery');
x.reserveW = -read(reserve.i,'A',time).*read(reserve.v,'V',time);
end

function v = nativeVoltageMinimum(log,model,name,at)
sense = node(log,model,name);
time = sense.V.series.time;
values = sense.V.series.values('V');
afterOpening = time>=at;
assert(any(afterOpening),'Missing post-opening voltage samples for %s.',name);
v = min(values(afterOpening));
end

function t = threshold(times,values,level,direction)
k = find(times>=0 & direction*(values-level)>=0,1);
assert(~isempty(k),'No threshold crossing found.');
t = times(k);
if k>1 && direction*(values(k-1)-level)<0
    fraction = (level-values(k-1))/(values(k)-values(k-1));
    t = max(0,times(k-1)+fraction*(times(k)-times(k-1)));
end
end

function values = read(signal,unit,time)
native = signal.series.time;
[t,indices] = unique(native(:),'last');
data = signal.series.values(unit);
values = reshape(interp1(t,data(indices),time),[],1);
assert(all(isfinite(values)),'Missing native samples for %s.',signal.id);
end

function b = block(model,name)
match = find_system(model,'LookUnderMasks','all','Type','Block','Name',name);
assert(isscalar(match),'Missing or ambiguous block %s.',name);
b = match{1};
end

function value = node(log,model,name)
value = simscape.logging.findNode(log,block(model,name));
assert(~isempty(value),'Missing Simscape node %s.',name);
end

function in = set(in,name,parameter,value)
in = in.setBlockParameter(block(in.ModelName,name),parameter,numeric(value));
end

function s = numeric(value)
s = num2str(value,17);
end

function render(path,waves,names)
f = figure('Visible','off','Color','white','Position',[90 90 1220 650]);
release = onCleanup(@() close(f));
layout = tiledlayout(f,2,2,'TileSpacing','compact','Padding','compact');
title(layout,'AeroVolt / Contactor sensitivity at the recorded cruise trim');
panels = {'iSwitch','vSwitch','lossW','cockpitV'};
labels = {'Contactor current magnitude (A)','Contactor voltage magnitude (V)', ...
    'Contactor dissipation (W)','Cockpit voltage (V)'};
colors = [.15 .38 .55;.10 .64 .61;.86 .46 .22;.56 .32 .62];
for index=1:numel(panels)
    a = nexttile;
    hold(a,'on');
    for k=1:numel(waves)
        d = waves{k};
        plot(a,1000*d.t,abs(d.(panels{index})),'LineWidth',1.2,'Color',colors(k,:), ...
            'DisplayName',replace(names(k),"_"," "));
    end
    grid(a,'on'); xlabel(a,'Time from pack-open command (ms)'); ylabel(a,labels{index});
    if index<4, xlim(a,[-.15 2.8]); else, xlim(a,[-1 40]); end
    if index==1, legend(a,'Location','northeast'); end
end
exportgraphics(f,[path '.png'],'Resolution',150);
end
