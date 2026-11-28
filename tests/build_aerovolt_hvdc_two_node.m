function file = build_aerovolt_hvdc_two_node()
% Physical two-zone HVDC harness. The aircraft entry point stays AeroVolt.slx.
root = fileparts(fileparts(mfilename('fullpath')));
model = 'aerovolt_hvdc_two_node_harness';
file = fullfile(root,'tests',[model '.slx']);
assert(~bdIsLoaded(model),'Close the two-node harness before rebuilding.');
main = 'AeroVolt';
if ~bdIsLoaded(main)
    load_system(fullfile(root,'AeroVolt.slx'));
    closeMain = onCleanup(@() close_system(main,0));
end
new_system(model);
release = onCleanup(@() close_system(model,0));
set_param(model,'Solver','ode23t','RelTol','1e-7','MaxStep','4e-6', ...
    'StopTime','p.stopTime','ReturnWorkspaceOutputs','on','ScreenColor','white');
[~,p] = aeroVoltTwoNodePlant();
w = get_param(model,'ModelWorkspace');
w.assignin('p',p);
w.assignin('pulseW',[2500;-2500]);
w.assignin('ctl',struct('A',0,'B',zeros(1,2),'C',zeros(2,1),'D',.55*eye(2)));
elements = 'fl_lib/Electrical/Electrical Elements/';
utils = 'nesl_utility/';
battery = prototype('Traction battery','Finite pack',[56 165 119 229], ...
    'R1','p.packOhm','charge','p.soc*600000/900');
reference = prototype('HV return','Electrical return',[145 442 172 469]);
solver = prototype('Physical solver','Network solver',[50 425 106 460]);
wire = resistance('Main feeder resistance',1,[144 169 200 202]);
choke = inductance('Main loop inductance',1,'p.i0',[245 169 306 202]);
centralCap = capacitance('Common link capacitance',1,'p.v0',[349 255 405 313]);
join(battery.LConn(1),wire.LConn(1));
join(wire.RConn(1),choke.LConn(1));
join(battery.RConn(1),reference.LConn(1));
join(battery.RConn(1),solver.RConn(1));
join(choke.RConn(1),centralCap.LConn(1));
join(centralCap.RConn(1),reference.LConn(1));
common = voltageMeter('Common voltage',[418 251 462 303],choke.RConn(1));
tagOut('V0',common,[522 255 573 276]);
zone('Left',1,145);
zone('Right',2,350);
caption('AEROVOLT  /  TWO-ZONE 900 V TRACTION DISTRIBUTION',[35 32],22);
caption('Finite battery pack  /  common feeder  /  independently filtered propulsion zones',[36 76],12);
caption('SAMPLED VOLTAGE CONTROL AND MATCHED POWER DISTURBANCE',[38 519],14);
partLabel('Finite pack','900 V pack',[35 254]);
partLabel('Main feeder resistance','R0',[158 212]);
partLabel('Main loop inductance','L0',[260 212]);
partLabel('Common link capacitance','C0',[381 302]);
partLabel('Common voltage','Bus voltage',[425 317]);

readL = tagIn('V_Left','Read left voltage',[50 587 106 608]);
readR = tagIn('V_Right','Read right voltage',[50 630 106 651]);
sample = add('simulink/Discrete/Zero-Order Hold','Voltage sample',[218 593 272 643], ...
    'SampleTime','p.Ts');
join(mux('Voltage vector',[readL readR],[157 581 172 650]),sample.Inport);
sense = add('simulink/Discrete/Delay','Measurement latency',[322 593 385 643], ...
    'DelayLength','p.delay','InitialCondition','repmat(p.vLocal(:),1,p.delay)');
join(sample.Outport,sense.Inport);
setpoint = constant('Equilibrium target','p.vLocal(:)',[324 553 397 574]);
errorSignal = add('simulink/Math Operations/Sum','Local voltage errors',[430 582 453 638], ...
    'Inputs','+-');
join(setpoint,errorSignal.Inport(1));
join(sense.Outport,errorSignal.Inport(2));
control = discrete('Selected controller',[501 580 608 640],'ctl.A','ctl.B','ctl.C','ctl.D');
join(errorSignal.Outport,control.Inport);
washout = discrete('Zero steady power offset',[655 580 763 640], ...
    'p.washout*eye(2)','(1-p.washout)*eye(2)','-eye(2)','eye(2)');
join(control.Outport,washout.Inport);

on = add('simulink/Sources/Step','Apply pulse',[335 728 389 755], ...
    'Time','p.pulseStart','Before','zeros(2,1)','After','pulseW');
off = add('simulink/Sources/Step','Release pulse',[335 780 389 807], ...
    'Time','p.pulseEnd','Before','zeros(2,1)','After','-pulseW');
rated = constant('Nominal group power','p.powerW(:)',[327 666 399 693]);
request = add('simulink/Math Operations/Sum','Matched load request',[456 706 487 790],'Inputs','+++');
join(rated,request.Inport(1));
join(on.Outport,request.Inport(2));
join(off.Outport,request.Inport(3));
gain = add('simulink/Math Operations/Gain','Power authority',[533 800 599 829], ...
    'Gain','p.limitFraction');
join(rated,gain.Inport);
command = add('simulink/User-Defined Functions/MATLAB Function','Bounded power modulation',[847 629 994 750]);
chart = find(sfroot,'-isa','Stateflow.EMChart','Path',[model '/Bounded power modulation']);
chart.Script = strjoin({
    'function [leftW,rightW] = command(currentRelief,voltage,request,limit)'
    '% A positive damping current temporarily reduces the load demand.'
    'deltaPower = max(-limit,min(limit,voltage.*currentRelief));'
    'leftW = request(1)-deltaPower(1);'
    'rightW = request(2)-deltaPower(2);'
    'end'},newline);
command = get_param([model '/Bounded power modulation'],'PortHandles');
join(washout.Outport,command.Inport(1));
join(sense.Outport,command.Inport(2));
join(request.Outport,command.Inport(3));
join(gain.Outport,command.Inport(4));
tagOut('P_Left',command.Outport(1),[1043 645 1113 667]);
tagOut('P_Right',command.Outport(2),[1043 709 1113 731]);
read0 = tagIn('V0','Read common voltage',[65 731 131 751]);
scope = add('simulink/Sinks/Scope','Common left and right voltage',[231 720 284 765]);
join(mux('Scope channels',[read0 readL readR],[188 707 201 765]),scope.Inport);
set_param(model,'SimscapeLogType','all','SimscapeLogName','hvdcLog','SimscapeLogLimitData','off');
save_system(model,file);

    function zone(side,index,y)
        wireZone = resistance([side ' feeder resistance'],index+1,[490 y 543 y+32]);
        chokeZone = inductance([side ' loop inductance'],index+1,['p.iLocal(' num2str(index) ')'],[574 y 630 y+32]);
        node = chokeZone.RConn(1);
        capZone = capacitance([side ' link capacitance'],index+1,['p.vLocal(' num2str(index) ')'],[665 y+49 722 y+104]);
        loadZone = prototype('Ten propulsion drives equivalent',[side ' propulsion group'],[873 y 954 y+51]);
        join(choke.RConn(1),wireZone.LConn(1));
        join(wireZone.RConn(1),chokeZone.LConn(1));
        join(node,capZone.LConn(1));
        join(node,loadZone.LConn(1));
        join(capZone.RConn(1),reference.LConn(1));
        join(loadZone.RConn(1),reference.LConn(1));
        read = voltageMeter([side ' voltage'],[986 y+46 1035 y+84],node);
        tagOut(['V_' side],read,[1096 y+44 1157 y+65]);
        demand = tagIn(['P_' side],[side ' requested power'],[741 y-40 798 y-18]);
        converter = add([utils 'Simulink-PS' newline 'Converter'],[side ' demand W'],[818 y-42 858 y-17], ...
            'Unit','W','ShowName','off');
        join(demand,converter.Inport);
        join(converter.RConn,loadZone.LConn(2));
        partLabel([side ' feeder resistance'],sprintf('R%d',index),[504 y+42]);
        partLabel([side ' loop inductance'],sprintf('L%d',index),[588 y+42]);
        partLabel([side ' link capacitance'],sprintf('C%d',index),[710 y+92]);
        partLabel([side ' propulsion group'],[side ' propulsion'],[872 y+60]);
        set_param([model '/' side ' voltage'],'ShowName','off');
    end

    function sig = voltageMeter(name,position,node)
        h = add('fl_lib/Electrical/Electrical Sensors/Voltage Sensor',name,position);
        p0 = position(1:2) + [53 0];
        read = add([utils 'PS-Simulink' newline 'Converter'],[name ' V'], ...
            [p0 p0+[38 22]],'Unit','V','ShowName','off');
        join(node,h.LConn(1));
        join(h.RConn(2),reference.LConn(1));
        join(h.RConn(1),read.LConn);
        sig = read.Outport;
    end

    function h = resistance(name,index,position)
        h = prototype('HV feeder resistance',name,position,'R',sprintf('p.wireOhm(%d)',index));
    end

    function h = inductance(name,index,initial,position)
        h = add([elements 'Inductor'],name,position,'l',sprintf('p.indH(%d)',index), ...
            'l_unit','H','r','0','g','0','i_L_specify','on','i_L_priority','High','i_L',initial,'i_L_unit','A');
    end

    function h = capacitance(name,index,initial,position)
        h = add([elements 'Capacitor'],name,position,'Orientation','down','c',sprintf('p.capF(%d)',index), ...
            'c_unit','F','r','0','g','0','vc_specify','on','vc_priority','High','vc',initial,'vc_unit','V');
    end

    function h = prototype(block,name,position,varargin)
        match = find_system(main,'LookUnderMasks','all','Type','Block','Name',block);
        assert(numel(match)==1,'Expected one original block named %s.',block);
        h = add(match{1},name,position,varargin{:});
    end

    function h = add(source,name,position,varargin)
        path = [model '/' name];
        add_block(source,path,'Position',position,'ShowName','on',varargin{:});
        h = get_param(path,'PortHandles');
    end

    function out = constant(name,value,position)
        h = add('simulink/Sources/Constant',name,position,'Value',value);
        out = h.Outport;
    end

    function out = mux(name,inputs,position)
        h = add('simulink/Signal Routing/Mux',name,position,'Inputs',num2str(numel(inputs)),'ShowName','off');
        for k = 1:numel(inputs)
            join(inputs(k),h.Inport(k));
        end
        out = h.Outport;
    end

    function h = discrete(name,position,A,B,C,D)
        h = add('simulink/Discrete/Discrete State-Space',name,position, ...
            'A',A,'B',B,'C',C,'D',D,'SampleTime','p.Ts');
    end

    function tagOut(tag,source,position)
        h = add('simulink/Signal Routing/Goto',['Send ' tag],position,'GotoTag',tag,'ShowName','off');
        join(source,h.Inport);
    end

    function out = tagIn(tag,name,position)
        h = add('simulink/Signal Routing/From',name,position,'GotoTag',tag,'ShowName','off');
        out = h.Outport;
    end

    function join(from,to)
        add_line(model,from,to,'autorouting','on');
    end

    function partLabel(block,label,position)
        set_param([model '/' block],'ShowName','off');
        caption(label,position,10);
    end

    function caption(label,position,sizePt)
        a = Simulink.Annotation(model,label);
        a.Position = position;
        a.FontSize = sizePt;
        a.FontWeight = 'bold';
        a.ForegroundColor = '[0.04,0.27,0.32]';
    end
end
