function file = build_aerovolt_mission_harness()
% Generate the shared DC, AC and mixed average-power mission harness.
root = fileparts(fileparts(mfilename('fullpath')));
model = 'aerovolt_comparable_mission';
file = fullfile(root,'tests',[model '.slx']);
assert(~bdIsLoaded(model),'Close the mission harness before rebuilding.');
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'models'));
[profile,~] = aerovolt_dc_mission_profile();
m = aerovolt_dc_mission_settings();
maps = aeroVoltMissionMaps(root);

new_system(model);
release = onCleanup(@() close_system(model,0));
set_param(model,'Solver','FixedStepDiscrete','FixedStep','1','StopTime','mission.Time(end)', ...
    'ReturnWorkspaceOutputs','on','ScreenColor','white');
w = get_param(model,'ModelWorkspace');
w.assignin('mission',timeseries([1e3*profile.shaft_demand_kW,profile.distance_km, ...
    profile.thrust_required_N,profile.airspeed_mps],profile.time_s));
w.assignin('pack',[m.mainCapacityAh m.mainResistanceOhm m.mainLimitW m.mainSocFloor 10 1 0]);
w.assignin('map',maps(:,:,1));
w.assignin('initialSoc',1);
add_block('simulink/Sources/From Workspace',[model '/Shared flight demand'], ...
    'Position',[55 205 160 257],'VariableName','mission','SampleTime','1','Interpolate','off', 'OutputAfterFinalValue','Holding final value');
add_block('simulink/Sources/Constant',[model '/Pack and limits'], ...
    'Position',[55 305 160 340],'Value','pack');
add_block('simulink/Sources/Constant',[model '/Topology and drive map'], ...
    'Position',[55 375 160 410],'Value','map');
add_block('simulink/Discrete/Unit Delay',[model '/Battery state of charge'], ...
    'Position',[395 145 455 183],'Orientation','left','SampleTime','1','InitialCondition','initialSoc');
add_block('simulink/User-Defined Functions/MATLAB Function',[model '/Network and delivered service'], ...
    'Position',[263 220 468 396],'BackgroundColor','lightBlue');
chart = find(sfroot,'-isa','Stateflow.EMChart','Path',[model '/Network and delivered service']);
chart.Script = fileread(fullfile(root,'models','aeroVoltMissionPowerStep.m'));
add_block('simulink/Sinks/To Workspace',[model '/Mission evidence'], ...
    'Position',[560 260 680 307],'VariableName','missionEvidence','SaveFormat','Timeseries');
wire('Shared flight demand/1','Network and delivered service/1','Flight demand');
wire('Battery state of charge/1','Network and delivered service/2','SOC');
wire('Pack and limits/1','Network and delivered service/3','');
wire('Topology and drive map/1','Network and delivered service/4','');
wire('Network and delivered service/1','Mission evidence/1','Service metrics');
wire('Network and delivered service/2','Battery state of charge/1','Next SOC');
label('AEROVOLT  /  COMMON-FLIGHT COMPARISON',[43 33],21);
label('Finite pack  /  DC, AC or mixed  /  shaft and 28 V service',[44 79],12);
label('Averaged mission harness calibrated with physical Simscape operating points',[44 466],11);
save_system(model,file);

    function wire(source,target,name)
        h = add_line(model,source,target,'autorouting','on');
        if ~isempty(name)
            set_param(h,'Name',name);
        end
    end

    function label(name,position,sizePt)
        a = Simulink.Annotation(model,name);
        a.Position = position;
        a.FontSize = sizePt;
        a.FontWeight = 'bold';
        a.ForegroundColor = '[0.04,0.27,0.32]';
    end
end
