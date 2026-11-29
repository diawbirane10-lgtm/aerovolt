function integrate_aerovolt_circuit(model,missionDirectory)
% Wire the three Project 200 options into one conserving electrical network.
arguments
    model (1,:) char
    missionDirectory (1,:) char = fileparts(mfilename('fullpath'))
end
storage = [model '/Batterie et bus 900 V DC'];
traction = [model '/Propulsion et auxiliaires HT'];
lowVoltage = [model '/Distribution et premiere reserve 28 V'];
assert(getSimulinkBlockHandle([storage '/Traction pack isolation'])==-1,'Already integrated.');
root = fileparts(missionDirectory);
raw = readtable(fullfile(root,'results','aerovolt_drive_points.csv'),'TextType','string');
dc = raw(raw.topology=="dc" & ismember(raw.scenario,["zero_torque","nominal"]),:);
dc = sortrows(dc,'shaft_request_W');
assert(isequal(dc.shaft_request_W,[0;50000;100000;150000]),'Missing calibrated DC drive map.');
w = get_param(model,'ModelWorkspace');
w.assignin('avPackCut_s',1700);
w.assignin('avDriveMap',[dc.shaft_request_W,dc.shaft_request_W+max(0,dc.drive_loss_W)]);
w.assignin('avFeederR',.004);
w.assignin('avFeederL',6e-6);
w.assignin('avZoneC',4.7e-3);
w.assignin('avCommonC',2e-3);
% Start the mission with precharged links rather than model contactor inrush.
demand = w.getVariable('dcMissionDemand');
initialPower = 5*interp1(dc.shaft_request_W,dc.shaft_request_W+max(0,dc.drive_loss_W), ...
    100*demand.Data(1));
localV = @(v) (v+sqrt(v^2-4*.004*initialPower))/2;
trim = fzero(@(v) v+.0211*(2*initialPower/localV(v)+4900/v)-900,[800 900]);
w.assignin('avInitialLinkV',localV(trim));
w.assignin('avInitialCommonV',trim);
w.assignin('avInitialBranchA',initialPower/localV(trim));
dispatchName = [model '/Mission et gestion de puissance/Pack budget and propulsion permission'];
dispatch = find(sfroot,'-isa','Stateflow.EMChart','Path',dispatchName);
mapLiteral = mat2str([dc.shaft_request_W,dc.shaft_request_W+max(0,dc.drive_loss_W)],16);
oldRequest = 'tractionRequest = min(shaftDemandKw*1000,p.shaftLimitW)/p.motorEfficiency;';
assert(contains(dispatch.Script,oldRequest),'Unexpected original dispatch equations.');
dispatch.Script = strrep(dispatch.Script,oldRequest,sprintf([ ...
    'driveMap = %s;\n' ...
    'shaftEach = min(max(0,shaftDemandKw*100),driveMap(end,1));\n' ...
    'tractionRequest = 10*interp1(driveMap(:,1),driveMap(:,2),shaftEach);'],mapLiteral));
% The pack current limit includes the closed contactor and two equal branches.
dispatch.Script = regexprep(dispatch.Script,'p\.feederResistanceOhm = [^;]+;', ...
    'p.feederResistanceOhm = 0.0081;','once');
set_param(model,'Solver','ode15s','RelTol','1e-4','MaxStep','1');
set_param([lowVoltage '/Primary opening command'],'Time','3000');
availability = find_system(model,'LookUnderMasks','all','Type','Block','Name','Regulator availability');
assert(isscalar(availability),'Missing availability input.');
set_param(availability{1},'Time','1705');

% Storage feeds the aircraft through a physically opened series contactor.
battery = ports(storage,'Traction battery');
feeder = ports(storage,'HV feeder resistance');
negative = ports(storage,'HV return');
cut = add(storage,[lowVoltage '/Primary opening command'],'Loss of propulsion pack',[55 63 119 97], ...
    'Time','avPackCut_s');
cutPS = add(storage,[lowVoltage '/Primary command signal'],'Pack isolation signal',[151 61 204 96]);
isolator = add(storage,[lowVoltage '/Primary feeder contactor'],'Traction pack isolation',[242 137 317 183], ...
    'R_closed','0.0001','G_open','1e-8');
delete_line(get_param(battery.LConn(1),'Line'));
join(storage,battery.LConn(1),isolator.LConn(2));
join(storage,isolator.RConn(1),feeder.LConn(1));
join(storage,cut.Outport,cutPS.Inport);
join(storage,cutPS.RConn(1),isolator.LConn(1));
common = cap(storage,'Common link capacitor','avCommonC','avInitialCommonV',[389 233 447 281]);
join(storage,feeder.RConn(1),common.LConn(1));
join(storage,negative.LConn(1),common.RConn(1));
voltage = measure(storage,'Common traction voltage',feeder.RConn(1),negative.LConn(1),[477 178 529 237]);
filtered = filter(storage,'Filtered common link',voltage,.02,900,[644 179 711 213]);
outNumber = numel(get_param(storage,'PortHandles').Outport)+1;
hvOutput = add(storage,'simulink/Sinks/Out1','Measured common HV link',[749 175 801 207], ...
    'Port',num2str(outNumber));
join(storage,filtered,hvOutput.Inport);

% Use measured HV availability to operate the same 28 V source and transfer
% logic that were formerly driven by the scheduled local feeder command.
primary = ports(lowVoltage,'Primary opening command');
line = get_param(primary.Outport,'Line');
destinations = get_param(line,'DstPortHandle');
delete_line(line);
inNumber = numel(get_param(lowVoltage,'PortHandles').Inport)+1;
hvInput = add(lowVoltage,'simulink/Sources/In1','Measured traction bus input',[48 37 101 63], ...
    'Port',num2str(inNumber));
valid = add(lowVoltage,'simulink/Logic and Bit Operations/Compare To Constant','HV bus can feed auxiliaries', ...
    [145 40 232 79],'relop','>','const','500');
cast = add(lowVoltage,'simulink/Signal Attributes/Data Type Conversion','HV availability as command',[262 40 329 75], ...
    'OutDataTypeStr','double','ShowName','off');
product = add(lowVoltage,'simulink/Math Operations/Product','Measured primary availability',[395 50 428 104]);
join(lowVoltage,hvInput.Outport,valid.Inport);
join(lowVoltage,valid.Outport,cast.Inport);
join(lowVoltage,cast.Outport,product.Inport(1));
join(lowVoltage,primary.Outport,product.Inport(2));
for port = reshape(destinations,1,[])
    if port>0, join(lowVoltage,product.Outport,port); end
end
sp = get_param(storage,'PortHandles');
lp = get_param(lowVoltage,'PortHandles');
join(model,sp.Outport(outNumber),lp.Inport(inNumber));

% Replace the aggregate load with two independently filtered physical zones.
base = [traction '/Ten propulsion drives equivalent'];
loadNames = ["Left propulsion group","Right propulsion group"];
for k=1:2
    add_block(base,[traction '/' char(loadNames(k))]);
end
bus = ports(traction,'Conn1');
ret = ports(traction,'Conn2');
request = ports(traction,'input0');
auxiliary = ports(traction,'Other onboard auxiliaries');
oldLoad = get_param(base,'PortHandles');
oldCommand = ports(traction,'Propulsion watts');
% Remove the four obsolete lines before replacing the load. Recreate the
% positive bus junction explicitly so there are no dangling old branches.
for signal = [bus.RConn(1) oldLoad.RConn(1) request.Outport oldCommand.RConn(1)]
    line = get_param(signal,'Line');
    while get_param(line,'LineParent')>0
        line = get_param(line,'LineParent');
    end
    delete_line(line);
end
delete_block(base);
delete_block([traction '/Propulsion watts']);
join(traction,bus.RConn(1),auxiliary.LConn(1));
for k=1:2
    side = char(erase(loadNames(k)," propulsion group"));
    y = 140+270*(k-1);
    pathToLoad = [traction '/' char(loadNames(k))];
    set_param(pathToLoad,'Position',[750 y 840 y+49]);
    loadBlock = get_param(pathToLoad,'PortHandles');
    resistor = add(traction,'fl_lib/Electrical/Electrical Elements/Resistor',[side ' feeder R'], ...
        [217 y 268 y+34],'R','avFeederR');
    inductance = add(traction,'fl_lib/Electrical/Electrical Elements/Inductor',[side ' feeder L'], ...
        [319 y 374 y+34],'l','avFeederL','l_unit','H','r','0','g','0', ...
        'i_L_specify','on','i_L_priority','High','i_L','avInitialBranchA','i_L_unit','A');
    capacitor = cap(traction,[side ' link capacitor'],'avZoneC','avInitialLinkV',[428 y+64 478 y+120]);
    join(traction,bus.RConn(1),resistor.LConn(1));
    join(traction,resistor.RConn(1),inductance.LConn(1));
    join(traction,inductance.RConn(1),loadBlock.LConn(1));
    join(traction,inductance.RConn(1),capacitor.LConn(1));
    join(traction,loadBlock.RConn(1),ret.RConn(1));
    join(traction,capacitor.RConn(1),ret.RConn(1));
    v = measure(traction,[side ' DC link voltage'],inductance.RConn(1),ret.RConn(1),[898 y+45 958 y+106]);
    sensed = filter(traction,[side ' drive voltage filter'],v,.01,875,[887 y-42 952 y-12]);
    map = add(traction,'simulink/Sources/Constant',[side ' drive power map'],[242 y+113 324 y+142], ...
        'Value','avDriveMap','ShowName','off');
    control = [side ' measured voltage limiter'];
    add(traction,'simulink/User-Defined Functions/MATLAB Function',control,[510 y+140 684 y+215]);
    chart = find(sfroot,'-isa','Stateflow.EMChart','Path',[traction '/' control]);
    chart.Script = strjoin({
        'function watts = zone(budget,v,map)'
        '% Five equivalent drives per zone with the measured DC input map.'
        'shaftCap = interp1([400 500 620 950],[0 220 525 525],min(950,max(400,v)))*100*pi;'
        'availableShaft = 5*shaftCap;'
        'budgetShaft = 5*interp1(map(:,2),map(:,1),min(map(end,2),max(0,budget/10)));'
        'request = min(budgetShaft,availableShaft);'
        'request = request*max(0,min(1,(v-540)/10));'
        'watts = min(max(0,budget/2),5*interp1(map(:,1),map(:,2),request/5));'
        'end'},newline);
    algorithm = ports(traction,control);
    command = add(traction,['nesl_utility/Simulink-PS' newline 'Converter'],[side ' drive demand W'], ...
        [711 y+119 756 y+145],'Unit','W','ShowName','off');
    join(traction,request.Outport,algorithm.Inport(1));
    join(traction,sensed,algorithm.Inport(2));
    join(traction,map.Outport,algorithm.Inport(3));
    join(traction,algorithm.Outport,command.Inport);
    join(traction,command.RConn(1),loadBlock.LConn(2));
end
set_param([traction '/Other onboard auxiliaries'],'Position',[760 695 840 749]);
set_param([traction '/Auxiliary watts'],'Position',[645 707 701 734]);
for parent = {model,storage,lowVoltage,traction}
    Simulink.BlockDiagram.routeLine(find_system(parent{1},'FindAll','on','SearchDepth',1,'Type','line'));
end
layoutOptions(model,storage,traction,lowVoltage);
end

function layoutOptions(model,storage,traction,lowVoltage)
% Preserve native conserving connections while creating the three option tabs.
for side = ["Left","Right"]
    matches = find_system(traction,'SearchDepth',1,'RegExp','on','Type','Block', ...
        'Name',['^' char(side) ' ']);
    handles = cellfun(@(p) get_param(p,'Handle'),matches);
    if side=="Left"
        titleText = 'Zone de traction gauche';
        bounds = [268 140 518 254];
    else
        titleText = 'Zone de traction droite';
        bounds = [268 305 518 419];
    end
    Simulink.BlockDiagram.createSubsystem(handles,'Name',titleText);
    path = [traction '/' titleText];
    set_param(path,'Position',bounds,'BackgroundColor','[0.88,0.95,0.96]');
end
set_param([traction '/Other onboard auxiliaries'],'Position',[553 495 675 553]);
set_param([traction '/Auxiliary watts'],'Position',[247 499 327 531]);
Simulink.BlockDiagram.routeLine(find_system(traction,'FindAll','on','SearchDepth',1,'Type','line'));

zonal = [model '/Secours zonal et protection'];
handles = [get_param(lowVoltage,'Handle') get_param(zonal,'Handle')];
dist = 'Option 2 - Distribution et secours';
Simulink.BlockDiagram.createSubsystem(handles,'Name',dist);
path = [model '/' dist];
set_param(path,'Position',[417 454 659 605],'BackgroundColor','[0.87,0.95,0.91]');
Simulink.BlockDiagram.routeLine(find_system(path,'FindAll','on','SearchDepth',1,'Type','line'));

set_param(storage,'Name','Option 1 - Stockage et pack 900 V','Position',[57 281 291 417]);
set_param(traction,'Name','Option 3 - Propulsion et charges','Position',[788 270 1014 416]);
set_param([model '/Mission et gestion de puissance'],'Position',[397 130 647 224]);
Simulink.BlockDiagram.routeLine(find_system(model,'FindAll','on','SearchDepth',1,'Type','line'));
end

function h = cap(parent,name,value,initial,pos)
h = add(parent,'fl_lib/Electrical/Electrical Elements/Capacitor',name,pos, ...
    'Orientation','down','c',value,'c_unit','F','r','0','g','0', ...
    'vc_specify','on','vc_priority','High','vc',initial,'vc_unit','V');
end

function output = measure(parent,name,p,n,pos)
meter = add(parent,'fl_lib/Electrical/Electrical Sensors/Voltage Sensor',name,pos);
read = add(parent,['nesl_utility/PS-Simulink' newline 'Converter'],[name ' V'], ...
    pos+[79 0 59 -27],'Unit','V','ShowName','off');
join(parent,p,meter.LConn(1));
join(parent,n,meter.RConn(2));
join(parent,meter.RConn(1),read.LConn(1));
output = read.Outport;
end

function output = filter(parent,name,input,tau,initial,pos)
filterBlock = add(parent,'simulink/Continuous/State-Space',name,pos, ...
    'A',num2str(-1/tau),'B',num2str(1/tau),'C','1','D','0','X0',num2str(initial));
join(parent,input,filterBlock.Inport);
output = filterBlock.Outport;
end

function h = add(parent,source,name,pos,varargin)
add_block(source,[parent '/' name],'Position',pos,varargin{:});
h = ports(parent,name);
end

function h = ports(parent,name)
h = get_param([parent '/' name],'PortHandles');
end

function join(parent,from,to)
add_line(parent,from,to,'autorouting','on');
end
