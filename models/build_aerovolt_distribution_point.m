function model = build_aerovolt_distribution_point(topology,withDrive)
% Build a physical feeder, with averaged converters, for a common load point.
arguments
    topology (1,1) string {mustBeMember(topology,["dc","ac","mixed"])}
    withDrive (1,1) logical = false
end
folder = fileparts(mfilename('fullpath'));
p = aerovolt_distribution_settings();
d = aerovolt_dc_mission_settings();
model = char("aerovolt_distribution_"+topology);
stopTime = p.stopSec;
relativeTolerance = '1e-6';
if withDrive
    shaft = aerovolt_drive_settings();
    model = char("aerovolt_drive_"+topology);
    stopTime = shaft.stopSec;
    relativeTolerance = '1e-5';
end
bench = 'aerovolt_physical_dc';
if ~bdIsLoaded(bench)
    load_system(fullfile(folder,[bench '.slx']));
    release = onCleanup(@() close_system(bench,0));
end
assert(~bdIsLoaded(model),'Close this feeder model before rebuilding.');
new_system(model);
closePoint = onCleanup(@() close_system(model,0));
set_param(model,'Solver','ode23t','RelTol',relativeTolerance,'MaxStep','0.00002', ...
    'StopTime',num2str(stopTime),'ReturnWorkspaceOutputs','on','ScreenColor','white');
elements = 'fl_lib/Electrical/Electrical Elements/';
converters = ['ee_lib/Semiconductors &' newline 'Converters/Converters/'];
workspace = get_param(model,'ModelWorkspace');
if ~withDrive
    if topology=="dc", nominalV = d.mainNominalV; else, nominalV = p.acVoltageLLV; end
    workspace.assignin('propulsionOhm',nominalV^2/p.loadsW(2));
end
packPos = [32 292 105 360];
if withDrive, packPos = [32 260 105 325]; end
pack = add([bench '/Traction battery'],'Finite traction pack',packPos, ...
    'AH',num2str(d.mainCapacityAh,16),'AH1',num2str(.75*d.mainCapacityAh,16), ...
    'charge',num2str(.90*d.mainCapacityAh,16),'ShowName','on');
origin = add([elements 'Electrical Reference'],'Source reference',[140 435 162 458]);
solver = add([bench '/Physical solver'],'Physical solver',[19 421 75 455]);
join(pack.RConn(1),origin.LConn(1));
join(pack.RConn(1),solver.RConn(1));
send = [pack.LConn(1),pack.RConn(1)];

auxShift = [200 0 200 0]*(withDrive && topology=="ac");
lv = add([bench '/HV to 28 V converter'],'Avionics DC converter',[720 495 850 576]+auxShift, ...
    'model_dynamics','ee.enum.converters.dynamics.no');
avionics = add([bench '/Avionics load'],'Avionics load', ...
    [940 484 1030 523]+auxShift,'R',num2str(d.avionicsOhm));
control = add([bench '/Propulsion control load'],'Control load', ...
    [940 590 1030 629]+auxShift,'R',num2str(d.controlOhm));
lvRef = add([elements 'Electrical Reference'],'Avionics return',[909 675 935 702]+auxShift);
join(lv.RConn(1),avionics.LConn(1));
join(lv.RConn(1),control.LConn(1));
join(lv.RConn(2),lvRef.LConn(1));
join(avionics.RConn(1),lvRef.LConn(1));
join(control.RConn(1),lvRef.LConn(1));

if topology=="ac"
    if withDrive
        ac = invert(send,[176 219 299 332]);
        ac = route(ac,3,[458 215],p.routeM,'Feeder conductor',40);
        dc = rectify(ac,'Traction rectifier',[720 215 840 335],shaft.rectifierFixedLossW);
        loadDrive(dc);
    else
        ac = invert(send,[176 220 299 339]);
        ac = route(ac,3,[386 191],p.routeM,'Feeder conductor');
        loadAC(ac);
        dc = rectify(ac,'Avionics rectifier',[541 482 670 581],p.rectifierFixedLossW);
    end
else
    dcLength = p.routeM-p.localACRouteM*(topology=="mixed");
    feederY = 220;
    if withDrive, feederY = 230; end
    dc = route(send,2,[336 feederY],dcLength,'Feeder conductor');
    if topology=="mixed"
        ac = invert(dc,[540 219 668 332]);
        if withDrive
            ac = route(ac,3,[720 215],p.localACRouteM,'Local AC conductor',40);
            driveDC = rectify(ac,'Traction rectifier',[863 215 977 335],shaft.rectifierFixedLossW);
            loadDrive(driveDC);
        else
            ac = route(ac,3,[720 171],p.localACRouteM,'Local AC conductor');
            loadAC(ac);
        end
    elseif withDrive
        loadDrive(dc);
    else
        propulsion = resistor('Propulsion load A',[877 245 979 283],'propulsionOhm');
        join(dc(1),propulsion.LConn(1));
        join(dc(2),propulsion.RConn(1));
    end
end
if withDrive
    tapX = [550 600];
    if topology=="ac", tapX = [866 896]; end
    if topology=="mixed", tapX = [475 500]; end
    for rail = 1:2
        source = get_param(dc(rail),'Position');
        sink = get_param(lv.LConn(rail),'Position');
        add_line(model,[tapX(rail) source(2); tapX(rail) sink(2); sink]);
    end
else
    join(dc(1),lv.LConn(1));
    join(dc(2),lv.LConn(2));
end
set_param(model,'SimscapeLogType','all','SimscapeLogName','feederLog','SimscapeLogLimitData','off');
title = Simulink.Annotation(model,"AEROVOLT | "+upper(topology)+" FEEDER");
title.FontSize = 22;
title.FontWeight = 'bold';
title.ForegroundColor = 'blue';
title.Position = [35 42];
subtitle = Simulink.Annotation(model,"30 m route | finite battery | matched delivered power");
if withDrive
    subtitle.Text = "30 m route | finite pack | shaft dynamometer | 28 V avionics";
    sectionLabel("TRACTION",[35 182]);
    sectionLabel("28 V AVIONICS AND CONTROL",[720 452]+auxShift(1:2));
end
subtitle.FontSize = 13;
subtitle.Position = [35 82];
portrait = fullfile(folder,'..','assets','aerovolt_commuter.png');
if isfile(portrait)
    aircraft = Simulink.Annotation(model,'AeroVolt aircraft concept');
    rgb = imread(portrait);
    columns = round(linspace(1,size(rgb,2),260));
    rows = round(linspace(1,size(rgb,1),round(size(rgb,1)*260/size(rgb,2))));
    thumbnail = [tempname '.png'];
    imwrite(rgb(rows,columns,:),thumbnail);
    removeThumbnail = onCleanup(@() delete(thumbnail));
    setImage(aircraft,thumbnail);
    if withDrive
        aircraft.Position = [850 25];
    else
        aircraft.Position = [785 26];
    end
end
save_system(model,fullfile(folder,[model '.slx']));

    function receiving = route(sending,count,position,metres,name,pitch)
        if nargin<6, pitch = 55; end
        receiving = zeros(1,count);
        wireR = p.copperOhmM*metres/(p.copperAreaM2/count);
        for k = 1:count
            dx = position(1);
            y = position(2)+pitch*(k-1);
            wire = resistor(sprintf('%s %d',name,k),[dx y dx+98 y+39],num2str(wireR,16));
            joinAligned(sending(k),wire.LConn(1));
            receiving(k) = wire.RConn(1);
        end
    end

    function abc = invert(rails,position)
        block = add([converters 'Average-Value Inverter (Three-Phase)'],'Traction inverter',position, ...
            'port_option','ee.enum.threePhasePort.expanded','FRated',num2str(p.acFrequencyHz), ...
            'voltage_ratio',num2str(p.acVoltageLLV/d.mainNominalV,16), ...
            'Pfixed',num2str(p.inverterFixedLossW),'Pfixed_unit','W');
        joinAligned(rails(1),block.LConn(1));
        joinAligned(rails(2),block.LConn(2));
        abc = block.RConn;
    end

    function loadAC(fases)
        neutral = [];
        for j = 1:3
            y = 175+70*(j-1);
            load = resistor(['Propulsion load ' char(64+j)],[877 y 979 y+38],'propulsionOhm');
            join(fases(j),load.LConn(1));
            if isempty(neutral)
                neutral = load.RConn(1);
            else
                join(load.RConn(1),neutral);
            end
        end
    end

    function rails = rectify(abc,name,position,lossW)
        block = add([converters 'Average-Value Rectifier (Three-Phase)'],name,position, ...
            'port_option','ee.enum.threePhasePort.expanded', ...
            'frequency_option','ee.enum.converters.frequency.constant','FRated',num2str(p.acFrequencyHz), ...
            'VRated',num2str(p.acVoltageLLV),'Pfixed',num2str(lossW),'Pfixed_unit','W');
        for phase = 1:3
            joinAligned(abc(phase),block.LConn(phase));
        end
        rails = block.RConn;
    end

    function loadDrive(rails)
        motor = add(['ee_lib/Electromechanical/Motor & Drive' newline '(System Level)'], ...
            'Common motor and drive',[1120 250 1240 355], ...
            'torque_speed_param','ee.enum.electromech.envelope.tabulated2D', ...
            'overtorque_param','ee.enum.electromech.overtorque.no', ...
            'w_t',mat2str(shaft.envelopeSpeedRpm),'w_t_unit','rpm', ...
            'vdc_t',mat2str(shaft.envelopeVoltageV),'vdc_t_unit','V', ...
            'T_t_2D',mat2str(shaft.envelopeTorqueNm),'T_t_2D_unit','N*m', ...
            'Tc',num2str(shaft.torqueTimeSec),'Tc_unit','s', ...
            'losses_param','1','eff',num2str(shaft.efficiencyPct), ...
            'w_eff',num2str(shaft.speedRpm),'w_eff_unit','rpm', ...
            'T_eff',num2str(shaft.referencePowerW/shaft.speedRadSec,16),'T_eff_unit','N*m', ...
            'Piron','0','Pbase','0','Res','0','J','0.8','lam','0', ...
            'speed0',num2str(shaft.speedRpm),'speed0_unit','rpm');
        sensor = add('fl_lib/Mechanical/Mechanical Sensors/Ideal Torque Sensor', ...
            'Shaft torque sensor',[1335 185 1404 238]);
        dynamometer = add(['fl_lib/Mechanical/Mechanical Sources/Ideal Angular' newline 'Velocity Source'], ...
            'Speed controlled dynamometer',[1500 168 1580 228],'Orientation','right');
        mechanicalRef = ['fl_lib/Mechanical/Rotational Elements/Mechanical' newline 'Rotational Reference'];
        driveRef = add(mechanicalRef,'Drive case reference',[1207 396 1233 426],'ShowName','off');
        dynoRef = add(mechanicalRef,'Dynamometer case reference',[1620 261 1646 291],'ShowName','off');
        torqueCommand = physicalConstant('Torque request',[1000 169 1062 197], ...
            shaft.referencePowerW/shaft.speedRadSec,'N*m','right');
        speedCommand = physicalConstant('Dynamometer speed',[1742 170 1804 198], ...
            shaft.speedRadSec,'rad/s','left');
        positive = get_param(motor.LConn(1),'Position');
        negative = get_param(motor.RConn(1),'Position');
        sendPositive = get_param(rails(1),'Position');
        sendNegative = get_param(rails(2),'Position');
        join(rails(1),motor.LConn(1),[positive(1)-70 sendPositive(2); ...
            positive(1)-70 positive(2)-25; positive(1) positive(2)-25]);
        join(rails(2),motor.RConn(1),[negative(1)-44 sendNegative(2); ...
            negative(1)-44 negative(2)+25; negative(1) negative(2)+25]);
        join(torqueCommand,motor.LConn(2));
        rotor = get_param(motor.LConn(3),'Position');
        shaftIn = get_param(sensor.LConn(1),'Position');
        join(motor.LConn(3),sensor.LConn(1),[rotor(1) shaftIn(2)]);
        join(sensor.RConn(1),dynamometer.LConn(1));
        join(speedCommand,dynamometer.RConn(1));
        join(motor.RConn(3),driveRef.LConn(1));
        join(dynamometer.RConn(2),dynoRef.LConn(1));
        readShaft(sensor.RConn(2),'Shaft torque','N*m',[1492 338 1542 364]);
        readShaft(motor.RConn(2),'Shaft speed','rad/s',[1262 449 1312 475]);
    end

    function ps = physicalConstant(name,position,value,unit,direction)
        command = add('simulink/Sources/Constant',name,position, ...
            'Value',num2str(value,16),'Orientation',direction);
        if direction=="right"
            pos = position+[98 0 75 0];
        else
            pos = position+[-87 0 -104 0];
        end
        converter = add(['nesl_utility/Simulink-PS' newline 'Converter'], ...
            [name ' in physical units'],pos,'Unit',unit,'ShowName','off','Orientation',direction);
        join(command.Outport,converter.Inport);
        ps = converter.RConn(1);
    end

    function readShaft(port,name,unit,position)
        converter = add(['nesl_utility/PS-Simulink' newline 'Converter'], ...
            [name ' readout'],position,'Unit',unit,'ShowName','off');
        scope = add('simulink/Sinks/Scope',name,position+[100 0 100 0]);
        join(port,converter.LConn(1));
        join(converter.Outport,scope.Inport);
    end

    function port = resistor(name,position,R)
        port = add([elements 'Resistor'],name,position,'R',R);
    end

    function port = add(source,name,position,varargin)
        block = [model '/' name];
        add_block(source,block,'Position',position,varargin{:});
        port = get_param(block,'PortHandles');
    end

    function sectionLabel(label,position)
        annotation = Simulink.Annotation(model,label);
        annotation.ForegroundColor = '[0.15,0.29,0.38]';
        annotation.FontSize = 11;
        annotation.FontWeight = 'bold';
        annotation.Position = position;
    end

    function join(from,to,elbows)
        line = add_line(model,from,to,'autorouting','on');
        if nargin==3
            set_param(line,'Points',[get_param(from,'Position'); elbows; get_param(to,'Position')]);
        end
    end

    function joinAligned(from,to)
        a = get_param(from,'Position');
        b = get_param(to,'Position');
        if withDrive && a(2)==b(2)
            join(from,to,zeros(0,2));
        else
            join(from,to);
        end
    end
end
