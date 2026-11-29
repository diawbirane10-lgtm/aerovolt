function report = run_aerovolt_integrated(file,scope)
% Replay the same physical circuit in nominal flight and under coupled faults.
arguments
    file (1,1) string = ""
    scope (1,1) string {mustBeMember(scope,["mission","quick"])} = "mission"
end
root = fileparts(fileparts(mfilename('fullpath')));
if file=="", file = fullfile(root,'AeroVolt.slx'); end
[~,model] = fileparts(file);
model = char(model);
load_system(file);
actualPath = strrep(get_param(model,'FileName'),'\','/');
assert(strcmpi(actualPath,strrep(file,'\','/')),'The loaded model belongs to another folder.');
ws = get_param(model,'ModelWorkspace');
map = ws.getVariable('avDriveMap');
cut = 1700;
stop = 2100;
if scope=="quick"
    cut = 8;
    stop = 20;
end
regulatorCut = cut+5;
faultNames = ["nominal";"pack_removed";"pack_removed_then_reserve_trip"];
results = struct([]);
for k=1:numel(faultNames)
    fprintf('AeroVolt single-circuit test %s, %.0f s\n',faultNames(k),stop);
    in = Simulink.SimulationInput(model).setModelParameter('StopTime',num2str(stop));
    if k==1
        in = in.setVariable('avPackCut_s',3000,'Workspace',model);
        in = in.setBlockParameter(block(model,'Regulator availability'),'Time','3000');
    else
        in = in.setVariable('avPackCut_s',cut,'Workspace',model);
        off = 3000;
        if k==3, off = regulatorCut; end
        in = in.setBlockParameter(block(model,'Regulator availability'),'Time',num2str(off));
    end
    out = sim(in);
    log = out.missionLog;
    native = node(log,model,'Traction battery');
    nativeTime = native.i.series.time;
    time = unique(nativeTime(:),'last');
    assert(abs(time(end)-stop)<1e-8,'Simulation did not reach the requested stop time.');
    needed = forecast(ws.getVariable('dcMissionDemand'),time);
    packA = -read(native.i,'A',time);
    packV = read(native.v,'V',time);
    packAh = read(native.charge,'hr*A',time);
    commonV = read(getVoltage(log,model,'Common traction voltage'),'V',time);
    leftV = read(getVoltage(log,model,'Left DC link voltage'),'V',time);
    rightV = read(getVoltage(log,model,'Right DC link voltage'),'V',time);
    cockpitV = read(getVoltage(log,model,'Cockpit terminal voltage'),'V',time);
    forwardV = read(getVoltage(log,model,'Forward terminal voltage'),'V',time);
    leftDrive = node(log,model,'Left propulsion group');
    rightDrive = node(log,model,'Right propulsion group');
    leftW = read(leftDrive.v,'V',time).*read(leftDrive.i,'A',time);
    rightW = read(rightDrive.v,'V',time).*read(rightDrive.i,'A',time);
    equivShaft = estimateShaft(leftW,map)+estimateShaft(rightW,map);
    zoneRescueW = batteryOutput(log,model,'Cockpit rescue battery',time)+ ...
        batteryOutput(log,model,'Forward rescue battery',time);
    firstReserveW = batteryOutput(log,model,'Reserve battery',time);
    terminalEnergy = trapz(time,packA.*packV)/3.6e6;
    shaftEnergy = trapz(time,equivShaft)/3.6e6;
    chargeResidual = abs((packAh(1)-packAh(end))*3600-trapz(time,packA));
    assert(chargeResidual<max(1,.002*trapz(time,abs(packA))), ...
        'Traction pack charge and line current disagree.');
    steady = time>1;
    after = time>regulatorCut+.5;
    cruise = time>cut+.5 & time<min(cut+10,stop);
    assert(all(isfinite([commonV,leftV,rightV,cockpitV,forwardV,equivShaft]),'all'));
    assert(min(cockpitV(steady))>22 && min(forwardV(steady))>22, ...
        'At least one essential zone dropped below the 22 V witness threshold.');
    if k>=2
        assert(max(abs(packA(cruise)))<.05 && max(abs(equivShaft(cruise)))<100, ...
            'The pack opening did not remove the measured traction service.');
        if k==3
            assert(mean(zoneRescueW(after))>170 && max(abs(firstReserveW(after)))<20, ...
                'Essential loads did not transfer to zonal batteries.');
        else
            assert(mean(firstReserveW(after))>200 && mean(zoneRescueW(after))<15, ...
                'The first 28 V reserve did not maintain primary service.');
        end
        assert(min(cockpitV(after))>25.7 && min(forwardV(after))>25.7, ...
            'Sustained rescue voltage did not meet the 25.7 V design level.');
    else
        assert(mean(zoneRescueW(after))<15 && max(commonV(steady))>700, ...
            'Nominal system unexpectedly used the zonal reserve.');
    end
    row = table(faultNames(k),stop,terminalEnergy,shaftEnergy,packAh(end), ...
        chargeResidual,min(cockpitV(steady)),min(forwardV(steady)), ...
        mean(cockpitV(after)),mean(forwardV(after)),mean(zoneRescueW(after)),mean(firstReserveW(after)), ...
        max(abs(packA(cruise))),max(equivShaft(cruise)), ...
        'VariableNames',{'scenario','duration_s','traction_pack_kWh','estimated_shaft_kWh','pack_end_Ah', ...
        'pack_charge_residual_As','min_cockpit_V','min_forward_V','post_event_cockpit_mean_V', ...
        'post_event_forward_mean_V','post_event_zonal_battery_W','post_event_first_reserve_W','post_cut_window_pack_peak_A','post_cut_window_shaft_peak_W'});
    if k==1, report = row; else, report = [report;row]; end
    sample = struct('time',time,'requiredW',needed,'shaftW',equivShaft,'packA',packA, ...
        'commonV',commonV,'leftV',leftV,'rightV',rightV,'cockpitV',cockpitV, ...
        'forwardV',forwardV,'firstReserveW',firstReserveW,'zoneRescueW',zoneRescueW);
    if k==1
        results = sample;
    else
        results(k) = sample;
    end
    fprintf('  complete %.1f s / cockpit %.4f V min / forward %.4f V min / zonal %.3f W\n', ...
        stop,row.min_cockpit_V,row.min_forward_V,row.post_event_zonal_battery_W);
end
if scope=="mission"
    writetable(report,fullfile(root,'results','aerovolt_integrated_mission.csv'));
    save(fullfile(root,'results','aerovolt_integrated_trace.mat'),'results','report','cut','regulatorCut');
    drawResults(root,results,cut,regulatorCut);
end
disp(report);
end

function shaft = estimateShaft(watts,map)
shaft = 5*interp1(map(:,2),map(:,1),min(map(end,2),max(0,watts/5)),'linear');
end

function signal = forecast(demand,time)
signal = 1000*interp1(demand.Time,demand.Data,time,'previous');
end

function signal = getVoltage(log,model,name)
n = node(log,model,name);
signal = n.V;
end

function watts = batteryOutput(log,model,name,time)
n = node(log,model,name);
watts = -read(n.v,'V',time).*read(n.i,'A',time);
end

function out = read(n,unit,time)
loggedTime = n.series.time;
[t,indices] = unique(loggedTime(:),'last');
values = n.series.values(unit);
out = reshape(interp1(t,values(indices),time,'linear'),[],1);
assert(all(isfinite(out)),'Incomplete trace for %s.',n.id);
end

function item = node(log,model,name)
item = simscape.logging.findNode(log,block(model,name));
assert(~isempty(item),'No native Simscape trace for %s.',name);
end

function name = block(model,label)
paths = find_system(model,'LookUnderMasks','all','Type','Block','Name',label);
assert(isscalar(paths),'Expected one block named %s.',label);
name = paths{1};
end

function drawResults(root,r,cut,regulatorCut)
fig = figure('Visible','off','Color','white','Position',[80 80 1300 720]);
release = onCleanup(@() close(fig));
layout = tiledlayout(fig,2,2,'TileSpacing','compact','Padding','compact');
title(layout,'AeroVolt / Physical mission and essential-power transfer');
d = r(3); n = r(1);
ax = nexttile;
plot(ax,n.time,n.shaftW/1000,d.time,d.shaftW/1000, ...
    d.time,d.requiredW/1000,'--','LineWidth',1.2);
grid(ax,'on'); xlabel(ax,'Mission time (s)'); ylabel(ax,'Shaft estimate (kW)');
legend(ax,{'Nominal','Pack disconnected','Mission demand'},'Location','southwest');
ax = nexttile;
plot(ax,d.time,[d.commonV d.leftV d.rightV],'LineWidth',1.2);
xlim(ax,[cut-.3 cut+1.2]); xline(ax,cut,':');
grid(ax,'on'); xlabel(ax,'Mission time (s)'); ylabel(ax,'Traction voltage (V)');
legend(ax,{'Common','Left','Right'},'Location','southwest');
ax = nexttile;
plot(ax,d.time,[d.cockpitV d.forwardV],'LineWidth',1.2);
xlim(ax,[cut-2 regulatorCut+8]); yline(ax,25.7,':','Design level');
grid(ax,'on'); xlabel(ax,'Mission time (s)'); ylabel(ax,'Essential zone voltage (V)');
legend(ax,{'Cockpit','Forward'},'Location','southwest');
ax = nexttile;
plot(ax,d.time,[d.firstReserveW d.zoneRescueW],'LineWidth',1.2);
xlim(ax,[cut-2 regulatorCut+8]); xline(ax,cut,':'); xline(ax,regulatorCut,':');
grid(ax,'on'); xlabel(ax,'Mission time (s)'); ylabel(ax,'Battery terminal power (W)');
legend(ax,{'First reserve','Zonal batteries total'},'Location','southwest');
exportgraphics(fig,fullfile(root,'results','aerovolt_integrated_mission.png'),'Resolution',140);
end
