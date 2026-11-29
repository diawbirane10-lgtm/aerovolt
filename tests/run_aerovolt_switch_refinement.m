function [report,comparison] = run_aerovolt_switch_refinement(file,checkpoint)
% Check the two power transitions in the original coupled model.
arguments
    file (1,1) string = ""
    checkpoint = []
end
root = fileparts(fileparts(mfilename('fullpath')));
if file=="", file = fullfile(root,'AeroVolt.slx'); end
[~,model] = fileparts(file);
model = char(model);
load_system(file);
assert(strcmpi(strrep(get_param(model,'FileName'),'\','/'),strrep(file,'\','/')), ...
    'The loaded model belongs to another folder.');
assert(strcmp(get_param(model,'Solver'),'ode15s'), ...
    'The saved operating point and refined windows use the same solver.');
trip = [1700 1705];
start = trip-.01;
finish = trip+[.14 .34];
steps = [100 50 25]*1e-6;
labels = ["pack_open";"first_reserve_unavailable"];
report = table();
wave = cell(2,numel(steps));
base = Simulink.SimulationInput(model);
if isempty(checkpoint)
    setup = base.setModelParameter('StopTime',numeric(start(1)),'SimscapeLogType','all');
    checkpoint = checkpointAt(setup);
end
assert(abs(checkpoint.snapshotTime-start(1))<1e-8,'Expected the operating point immediately before 1700 s.');
for event = 1:2
    if event==2
        % Keep the electrical states and the latched reserve state after the
        % first transfer. Advance the finest first run to the next event.
        setup = initial(base,nextCheckpoint).setModelParameter('StopTime',numeric(start(2)), ...
            'MaxStep','0.02','SimscapeLogType','all');
        checkpoint = checkpointAt(setup);
    end
    for k=1:numel(steps)
        in = initial(base,checkpoint).setModelParameter('StopTime',numeric(finish(event)), ...
            'MaxStep',numeric(steps(k)),'SimscapeLogType','all');
        if event==1 && k==numel(steps)
            in = enableCheckpoint(in);
        end
        fprintf('AeroVolt %s / MaxStep %.0f us\n',labels(event),steps(k)*1e6);
        lastwarn('');
        out = sim(in);
        [lastMessage,~] = lastwarn;
        if event==1 && k==numel(steps)
            nextCheckpoint = out.get('avRefinedOp');
        end
        diagnostic = out.SimulationMetadata.ExecutionInfo.WarningDiagnostics;
        diagnostics = diagnosticIds(diagnostic);
        [data,measurements] = collect(out,model,trip(event),start(event),finish(event));
        wave{event,k} = data;
        pre = data.t<-.001;
        on = .1+(event==2)*.22;
        final = data.t>=on;
        if event==1
            assert(all(data.pack_A(pre)>300) && all(data.first_W(pre)<200), ...
                'Checkpoint does not restore the active source before the pack opening.');
            transfer = cross(data.t,data.first_W,200,1);
            sourceDrop = cross(data.t,abs(data.pack_A),.05,-1);
        else
            assert(all(data.first_W(pre)>200) && all(data.zone_W(pre)<170), ...
                'Checkpoint does not restore the first reserve before its interruption.');
            transfer = cross(data.t,data.zone_W,170,1);
            sourceDrop = cross(data.t,abs(data.first_W),20,-1);
        end
        assert(isfinite(transfer) && isfinite(sourceDrop),'The expected source transition did not occur.');
        assert(all(data.cockpit_V(final)>25.7 & data.forward_V(final)>25.7),'A zone lost sustained service.');
        if event==1
            assert(max(abs(data.pack_A(final)))<.05 && min(data.first_W(final))>200, ...
                'The first reserve did not replace the opened pack.');
        else
            assert(max(abs(data.first_W(final)))<20 && min(data.cockpit_battery_W(final))>70 && min(data.forward_battery_W(final))>60, ...
                'The local batteries did not replace the first reserve.');
        end
        nativeStep = diff(data.t);
        voltageStep = max(nativeStep(nativeStep>1e-10));
        assert(voltageStep<=1.01*steps(k),'Requested step refinement was not applied.');
        text = lower(string(lastMessage)+" "+diagnostics);
        minStep = contains(text,["minimum step size","reduce the step size","minstep"]);
        minStep = any(minStep);
        row = table(labels(event),steps(k)*1e6,height(data),voltageStep*1e6, ...
            measurements(1,1),measurements(1,2), ...
            1e3*measurements(2,1),1e3*measurements(2,2), ...
            transfer*1e3,sourceDrop*1e3,max(abs(data.pack_A(final))), ...
            median(data.first_W(final)),median(data.zone_W(final)), ...
            median(data.cockpit_battery_W(final)),median(data.forward_battery_W(final)), ...
            numel(diagnostic),diagnostics,minStep, ...
            'VariableNames',{'event','max_step_us','native_points','largest_native_step_us', ...
            'min_cockpit_V','min_forward_V','cockpit_below_25p7_ms','forward_below_25p7_ms', ...
            'reserve_pickup_ms','old_source_drop_ms','final_pack_current_A','first_reserve_W','zonal_batteries_W', ...
            'cockpit_battery_W','forward_battery_W','warning_count','warnings','minimum_step_warning'});
        report = [report;row]; %#ok<AGROW>
        fprintf('  %.4f V cockpit / %.4f V forward / reserve pickup %.4f ms / final %.3f A\n', ...
            row.min_cockpit_V,row.min_forward_V,row.reserve_pickup_ms,row.final_pack_current_A);
    end
end
comparison = table();
for k=1:2
    x = report(report.event==labels(k),:);
    a = x(end-1,:);
    b = x(end,:);
    deltaV = max(abs([a.min_cockpit_V-b.min_cockpit_V a.min_forward_V-b.min_forward_V]));
    deltaMs = max(abs([a.reserve_pickup_ms-b.reserve_pickup_ms a.old_source_drop_ms-b.old_source_drop_ms]));
    verdict = deltaV<.05 && deltaMs<.5 && ...
        all(b{1,{'cockpit_below_25p7_ms','forward_below_25p7_ms'}}==0);
    warned = a.minimum_step_warning || b.minimum_step_warning;
    comparison = [comparison;table(labels(k),deltaV,deltaMs,verdict,~warned && verdict, ...
        'VariableNames',{'event','minimum_voltage_change_V','transition_timing_change_ms','meets_screening_threshold','screen_without_min_step_warning'})]; %#ok<AGROW>
end
prefix = fullfile(root,'results','aerovolt_switch_refinement');
writetable(report,[prefix '.csv']);
writetable(comparison,[prefix '_comparison.csv']);
figureForResults(prefix,wave,labels);
disp(comparison);
end

function op = checkpointAt(in)
out = sim(enableCheckpoint(in));
op = out.get('avRefinedOp');
assert(isa(op,'Simulink.op.ModelOperatingPoint'),'The complete Simulink operating point was not saved.');
end

function in = enableCheckpoint(in)
in = in.setModelParameter('SaveFinalState','on','SaveOperatingPoint','on','FinalStateName','avRefinedOp');
end

function in = initial(in,op)
% R2024a supports InitialState via an input-scoped variable.
in = in.setVariable('avRefinedInitialState',op).setModelParameter( ...
    'LoadInitialState','on','InitialState','avRefinedInitialState');
end

function s = numeric(value)
s = num2str(value,17);
end

function [x,m] = collect(out,model,at,start,finish)
log = out.missionLog;
pack = native(log,model,'Traction battery');
logged = pack.i.series.time;
time = unique(logged(:),'last');
assert(abs(time(1)-start)<1e-7 && abs(time(end)-finish)<1e-7, ...
    'Restart did not cover the requested window.');
t = time-at;
if any(abs(t)<1e-10), t(abs(t)<1e-10)=0; end
packCurrent = -read(pack.i,'A',time);
h = voltage(log,model,'Common traction voltage',time);
left = voltage(log,model,'Left DC link voltage',time);
right = voltage(log,model,'Right DC link voltage',time);
cockpitNode = native(log,model,'Cockpit terminal voltage');
forwardNode = native(log,model,'Forward terminal voltage');
cockpit = read(cockpitNode.V,'V',time);
forward = read(forwardNode.V,'V',time);
[cMin,cBelow] = nativeMinimum(cockpitNode.V,at);
[fMin,fBelow] = nativeMinimum(forwardNode.V,at);
m = [cMin fMin;cBelow fBelow];
first = terminal(log,model,'Reserve battery',time);
cockpitBattery = terminal(log,model,'Cockpit rescue battery',time);
forwardBattery = terminal(log,model,'Forward rescue battery',time);
x = table(t,packCurrent,h,left,right,cockpit,forward,first,cockpitBattery+forwardBattery, ...
    cockpitBattery,forwardBattery, ...
    'VariableNames',{'t','pack_A','common_V','left_V','right_V','cockpit_V','forward_V', ...
    'first_W','zone_W','cockpit_battery_W','forward_battery_W'});
end

function item = native(log,model,name)
match = find_system(model,'LookUnderMasks','all','Type','Block','Name',name);
assert(isscalar(match),'Expected one block named %s.',name);
item = simscape.logging.findNode(log,match{1});
assert(~isempty(item),'Missing native Simscape trace for %s.',name);
end

function v = voltage(log,model,name,t)
item = native(log,model,name);
v = read(item.V,'V',t);
end

function w = terminal(log,model,name,t)
item = native(log,model,name);
w = -read(item.v,'V',t).*read(item.i,'A',t);
end

function x = read(node,unit,t)
logged = node.series.time;
[time,idx] = unique(logged(:),'last');
values = node.series.values(unit);
x = reshape(interp1(time,values(idx),t),[],1);
assert(all(isfinite(x)),'Incomplete trace from %s.',node.id);
end

function tHit = cross(t,y,level,direction)
% Interpolate across the first logged crossing at or after the event.
row = find(t>=0 & direction*(y-level)>=0,1);
tHit = NaN;
if isempty(row), return; end
tHit = t(row);
if row>1 && direction*(y(row-1)-level)<0
    tHit = max(0,t(row-1)+(t(row)-t(row-1))*(level-y(row-1))/(y(row)-y(row-1)));
end
end

function [minimum,dwell] = nativeMinimum(node,eventTime)
logged = node.series.time;
t = logged(:)-eventTime;
v = reshape(node.series.values('V'),[],1);
post = t>=0;
minimum = min(v(post));
% Duplicated timestamps carry both event limits. They contribute zero
% duration and are retained for the minimum and the neighboring intervals.
if t(find(post,1))>0
    k = find(post,1);
    atZero = v(k-1)+(v(k)-v(k-1))*(-t(k-1))/(t(k)-t(k-1));
    minimum = min(minimum,atZero);
    dwell = below([0;t(post)],[atZero;v(post)],25.7);
else
    dwell = below(t(post),v(post),25.7);
end
end

function output = diagnosticIds(data)
ids = strings(1,numel(data));
for k=1:numel(data)
    try
        ids(k) = string(data(k).Diagnostic.identifier);
    catch
        ids(k) = strtrim(string(evalc('disp(data(k).Diagnostic)')));
    end
end
output = strjoin(ids,' | ');
end

function duration = below(t,v,level)
a = v(1:end-1)-level;
b = v(2:end)-level;
intervals = diff(t);
fraction = double(a<0 & b<0);
crossing = (a<0 & b>=0) | (b<0 & a>=0);
fraction(crossing) = abs(min(a(crossing),b(crossing)))./abs(a(crossing)-b(crossing));
duration = sum(intervals.*fraction);
end

function figureForResults(prefix,wave,labels)
f = figure('Visible','off','Color','white','Position',[80 80 1170 650]);
release = onCleanup(@() close(f));
layout = tiledlayout(f,2,2,'TileSpacing','compact','Padding','compact');
title(layout,'AeroVolt / Refined power transfer windows');
for event=1:2
    a = nexttile(event);
    hold(a,'on');
    for k=1:size(wave,2)
        d = wave{event,k};
        plot(a,1e3*d.t,d.cockpit_V,'LineWidth',1.1);
    end
    d = wave{event,end};
    plot(a,1e3*d.t,d.forward_V,'k:','LineWidth',1.15);
    yline(a,25.7,':','Design threshold','HandleVisibility','off');
    xline(a,0,':','HandleVisibility','off');
    title(a,replace(labels(event),"_"," "));
    ylabel(a,'Essential zone voltage (V)'); xlabel(a,'Time from command (ms)');
    grid(a,'on'); ylim(a,[25.4 28.25]);
    legend(a,{'Cockpit 100 us','Cockpit 50 us','Cockpit 25 us','Forward 25 us'}, ...
        'Location','southeast','FontSize',8);
    if event==1, xlim(a,[-1 35]); else, xlim(a,[-1 320]); end
    a = nexttile(event+2);
    plot(a,1e3*d.t,[d.first_W d.zone_W],'LineWidth',1.25);
    xline(a,0,':','HandleVisibility','off');
    ylabel(a,'Battery terminal power (W)'); xlabel(a,'Time from command (ms)');
    grid(a,'on');
    legend(a,{'First reserve','Zonal batteries'},'Location','best');
    if event==1, xlim(a,[-1 35]); else, xlim(a,[-1 320]); end
end
exportgraphics(f,[prefix '.png'],'Resolution',150);
end
