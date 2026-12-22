function file = build_av_4ch(M,full)
% full = true adds the standby turbogenerator, bus short circuits and pack cooling (arch8618).
% AeroVolt v2: four independent 900 V HVDC channels, ten dual-winding motors, two 28 V zones.
% Everything on the diagram is generated here. Data: av_sim_params (variable q, base workspace).
here = fileparts(mfilename('fullpath')); if nargin<1, M = 'aerovolt_4ch'; end, if nargin<2, full = false; end
file = fullfile(here,[M '.slx']); if full, file = fullfile(fileparts(here),'arch8618',[M '.slx']); end
if bdIsLoaded(M), close_system(M,0); end
if isfile(file), delete(file); end
load_system('nesl_utility'); load_system('ee_lib'); load_system('batt_lib');
new_system(M); q = av_sim_params();
set_param(M,'Solver','ode23t','RelTol','1e-4','MaxStep','5','StopTime','q.tStop','ScreenColor','white', ...
    'ReturnWorkspaceOutputs','on','SaveState','off','SaveOutput','off','SignalLogging','off');
el = 'fl_lib/Electrical/Electrical Elements/'; se = 'fl_lib/Electrical/Electrical Sensors/';
letters = 'ABCD'; colors = {'[0.80,0.89,0.98]','[0.99,0.87,0.76]','[0.83,0.94,0.82]','[0.92,0.85,0.96]'};

%% ---- top level
tt = ''; if full, tt = '  |  8 618 kg, STANDBY GENERATOR'; end, note(M,['AEROVOLT v2  |  FOUR INDEPENDENT 900 V HVDC CHANNELS' tt],[40 20],20);
note(M,'Storage, distribution and loads act together: one pack loss changes voltages, winding sharing, thrust and range.',[40 55],12);
S1 = sub(M,'Option 1 - Storage',[60 120 270 420],colors{1});
S2 = sub(M,'Option 2 - Distribution',[380 120 590 420],colors{2});
S3 = sub(M,'Option 3 - Loads',[700 120 930 420],colors{3});
S4 = sub(M,'Flight and supervision',[380 520 590 680],colors{4});

%% ---- option 1: packs and contactors
in = blk('simulink/Sources/In1',[S1 '/Trip time'],[20 20 50 34]);
dm = blk('simulink/Signal Routing/Demux',[S1 '/Trip split'],[60 60 65 1180],'Outputs','4'); ln(S1,in.Outport,dm.Inport);
mx = blk('simulink/Signal Routing/Mux',[S1 '/SOC T'],[1000 60 1005 1240],'Inputs','8');
o = blk('simulink/Sinks/Out1',[S1 '/SOC and T'],[1050 643 1080 657]); ln(S1,mx.Outport,o.Inport);
for c = 1:4
    y = 170+(c-1)*300; n = letters(c);
    b = blk('batt_lib/Cells/Battery (Table-Based)',[S1 '/Pack ' n],[120 y 180 y+70],'T_dependence','simscape.enum.tablebattery.temperature_dependence.no', ...
        'SOC_vec','q.soc','V0_vec','q.ocv','R0_vec',sprintf('q.r0*q.ageR(%d)',c),'AH',sprintf('q.packAh*q.ageQ(%d)',c),'SOC_port','simscape.enum.tablebattery.enable.yes', ...
        'thermal_port','simscape.enum.thermaleffects.model','thermal_mass','q.heatCap', ...
        'stateOfCharge_specify','on','stateOfCharge_priority','High','stateOfCharge','q.soc0','cell_temperature_specify','on','cell_temperature_priority','High','cell_temperature','q.T0');
    x = ports([S1 '/Pack ' n]);
    fu = blk([el 'Resistor'],[S1 '/Fuse F' n],[260 y 310 y+30],'R','1e-4');
    k = blk([el 'Variable Resistor'],[S1 '/Contactors K' n],[380 y 430 y+30],'Rmin','1e-6');
    fw = blk([el 'Diode'],[S1 '/Freewheel ' n],[540 y+60 580 y+90],'Orientation','up','Vf','0.8','Ron','1e-3','Goff','1e-7');
    gr = blk([el 'Electrical Reference'],[S1 '/Return ' n],[440 y+100 460 y+120]);
    ln(S1,x.p,fu.LConn(1)); ln(S1,fu.RConn(1),k.LConn(end)); ln(S1,x.n,gr.LConn(1));
    ln(S1,fw.LConn(1),gr.LConn(1)); ln(S1,fw.RConn(1),k.RConn(1));
    ck = blk('simulink/Sources/Clock',[S1 '/Clock ' n],[80 y-120 100 y-100]);
    sm = blk('simulink/Math Operations/Sum',[S1 '/Since trip ' n],[115 y-90 135 y-70],'ShowName','off','Inputs','+-');
    sa = blk('simulink/Discontinuities/Saturation',[S1 '/Arc 2 ms ' n],[160 y-90 190 y-70],'LowerLimit','0','UpperLimit','.002');
    op = blk('simulink/User-Defined Functions/Fcn',[S1 '/Opening ' n],[220 y-90 350 y-70],'Expr','exp(2.302585*(-3.7+4850*u))');   % log ramp
    ln(S1,ck.Outport,sm.Inport(1)); ln(S1,dm.Outport(c),sm.Inport(2)); ln(S1,sm.Outport,sa.Inport); ln(S1,sa.Outport,op.Inport);
    sp = blk(['nesl_utility/Simulink-PS' newline 'Converter'],[S1 '/ohm ' n],[380 y-90 410 y-70],'Unit','Ohm'); ln(S1,op.Outport,sp.Inport); ln(S1,sp.RConn,k.LConn(1));
    pc = blk('nesl_utility/Connection Port',[S1 '/' n],[660 y 690 y+14],'Side','Right','Orientation','left'); ln(S1,k.RConn(1),pc.RConn);
    s = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S1 '/SOC ' n],[760 y 790 y+20]); ln(S1,x.soc,s.LConn); ln(S1,s.Outport,mx.Inport(c));
    ts = blk('fl_lib/Thermal/Thermal Sensors/Temperature Sensor',[S1 '/Temp ' n],[200 y+110 240 y+140]);
    tr = blk('fl_lib/Thermal/Thermal Elements/Thermal Reference',[S1 '/T0 ' n],[300 y+150 320 y+170]);
    t = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S1 '/K ' n],[760 y+135 790 y+155],'Unit','K');
    ln(S1,x.h,ts.LConn(1)); ln(S1,ts.RConn(1),tr.LConn(1)); ln(S1,ts.RConn(2),t.LConn); ln(S1,t.Outport,mx.Inport(4+c));
    if full                                                % cold plate to a coolant at fixed temperature
        cv = blk('fl_lib/Thermal/Thermal Elements/Convective Heat Transfer',[S1 '/Cold plate ' n],[400 y+110 440 y+140],'area','1','heat_tr_coeff','q.UA');
        tc = blk('fl_lib/Thermal/Thermal Sources/Temperature Source',[S1 '/Coolant ' n],[500 y+110 540 y+140],'temperature','q.Tcool');
        ln(S1,x.h,cv.LConn(1)); ln(S1,cv.RConn(1),tc.LConn(1));
    end
end

%% ---- option 2: feeders and link capacitors
mx = blk('simulink/Signal Routing/Mux',[S2 '/V I'],[900 60 905 800],'Inputs','8');
o = blk('simulink/Sinks/Out1',[S2 '/V and I'],[950 420 980 434]); ln(S2,mx.Outport,o.Inport);
for c = 1:4
    y = 80+(c-1)*190; n = letters(c);
    a = blk('nesl_utility/Connection Port',[S2 '/' n ' in'],[30 y 60 y+14],'Side','Left');
    r = blk([el 'Resistor'],[S2 '/Feeder ' n],[120 y-8 170 y+22],'R','q.feederR');
    i = blk([se 'Current Sensor'],[S2 '/I ' n],[220 y-8 260 y+22]);
    l = blk([el 'Inductor'],[S2 '/L ' n],[320 y-8 370 y+22],'l','q.L','l_unit','H','r','0','g','0','i_L_specify','on','i_L_priority','High','i_L','q.i0','i_L_unit','A');
    cp = blk([el 'Capacitor'],[S2 '/Link C ' n],[430 y+40 460 y+80],'Orientation','down','c','q.C','c_unit','F','r','0','g','0','vc_specify','on','vc_priority','High','vc','q.v0','vc_unit','V');
    g = blk([el 'Electrical Reference'],[S2 '/Return ' n],[435 y+110 455 y+130]);
    v = blk([se 'Voltage Sensor'],[S2 '/V ' n],[540 y+30 580 y+70]);
    ln(S2,a.RConn,r.LConn(1)); ln(S2,r.RConn(1),i.LConn(1)); ln(S2,i.RConn(2),l.LConn(1)); ln(S2,l.RConn(1),cp.LConn(1)); ln(S2,cp.RConn(1),g.LConn(1));
    ln(S2,l.RConn(1),v.LConn(1)); ln(S2,v.RConn(2),g.LConn(1));
    b = blk('nesl_utility/Connection Port',[S2 '/' n ' out'],[620 y 650 y+14],'Side','Right','Orientation','left'); ln(S2,l.RConn(1),b.RConn);
    s = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S2 '/volt ' n],[700 y+30 730 y+50],'Unit','V'); ln(S2,v.RConn(1),s.LConn); ln(S2,s.Outport,mx.Inport(c));
    s = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S2 '/amp ' n],[700 y-30 730 y-10],'Unit','A'); ln(S2,i.RConn(1),s.LConn); ln(S2,s.Outport,mx.Inport(4+c));
    sv = blk(['nesl_utility/Solver' newline 'Configuration'],[S2 '/Solver ' n],[330 y+100 370 y+130]); ln(S2,sv.RConn,g.LConn(1));   % one network per channel
end

if full, for c = 1:4                                       % solid bus fault, 1 ms from open to 10 mohm
    y = 80+(c-1)*190; n = letters(c); d = get_param([S2 '/Link C ' n],'PortHandles');
    ck = blk('simulink/Sources/Clock',[S2 '/Fault clock ' n],[20 y+70 40 y+90]);
    k1 = blk('simulink/Sources/Constant',[S2 '/Fault time ' n],[20 y+100 50 y+120],'Value',sprintf('q.tShort(%d)',c));
    sm = blk('simulink/Math Operations/Sum',[S2 '/Since fault ' n],[70 y+75 90 y+95],'ShowName','off','Inputs','+-'); ln(S2,ck.Outport,sm.Inport(1)); ln(S2,k1.Outport,sm.Inport(2));
    sa = blk('simulink/Discontinuities/Saturation',[S2 '/1 ms ' n],[110 y+75 140 y+95],'LowerLimit','0','UpperLimit','1e-3'); ln(S2,sm.Outport,sa.Inport);
    fc = blk('simulink/User-Defined Functions/Fcn',[S2 '/Fault ohm ' n],[160 y+75 240 y+95],'Expr','exp(2.302585*(6-8000*u))'); ln(S2,sa.Outport,fc.Inport);
    sp = blk(['nesl_utility/Simulink-PS' newline 'Converter'],[S2 '/fault PS ' n],[260 y+75 290 y+95],'Unit','Ohm'); ln(S2,fc.Outport,sp.Inport);
    k = blk([el 'Variable Resistor'],[S2 '/Bus fault ' n],[480 y+40 510 y+80],'Orientation','down','Rmin','1e-3'); ln(S2,sp.RConn,k.LConn(1)); ln(S2,d.LConn(1),k.LConn(end)); ln(S2,k.RConn(1),d.RConn(1));
end, end

%% ---- option 3: motors, 28 V zones, auxiliaries
in = blk('simulink/Sources/In1',[S3 '/Throttle'],[20 20 50 34]);
sh = blk('simulink/Sources/In1',[S3 '/Shed'],[20 60 50 74]);
gt = blk('simulink/Signal Routing/Goto',[S3 '/thr'],[110 20 150 34],'GotoTag','thr'); ln(S3,in.Outport,gt.Inport);
gt = blk('simulink/Signal Routing/Goto',[S3 '/shed'],[110 60 150 74],'GotoTag','shed'); ln(S3,sh.Outport,gt.Inport);
for c = 1:4
    b = blk('nesl_utility/Connection Port',[S3 '/' letters(c)],[30 120+c*40 60 134+c*40],'Side','Left'); lab(S3,letters(c),[110 120+c*40 140 134+c*40],b.RConn);
end
mx = blk('simulink/Signal Routing/Mux',[S3 '/Shaft mux'],[1000 80 1005 700],'Inputs','10');
o = blk('simulink/Sinks/Out1',[S3 '/Winding shaft W'],[1050 383 1080 397]); ln(S3,mx.Outport,o.Inport);
feed = q.feed;
for k = 1:10
    side = 'L'; if k>5, side = 'R'; end
    name = sprintf('Motor %s%d (%s%s)',side,k-5*(k>5),letters(feed(k,1)),letters(feed(k,2)));
    x0 = 300+350*(k>5); y0 = 100+130*(mod(k-1,5));
    S = sub(S3,name,[x0 y0 x0+120 y0+90],colors{1+(k>5)});
    motor(S,k);
    h = get_param(S,'PortHandles');
    fr = blk('simulink/Signal Routing/From',[S3 sprintf('/thr%d',k)],[x0-70 h1y(h.Inport)-7 x0-30 h1y(h.Inport)+7],'GotoTag','thr','ShowName','off'); ln(S3,fr.Outport,h.Inport);
    for w = 1:2, yy = h1y(h.LConn(w)); lab(S3,letters(feed(k,w)),[x0-60 yy-7 x0-30 yy+7],h.LConn(w)); end
    yy = h1y(h.Outport); gt = blk('simulink/Signal Routing/Goto',[S3 sprintf('/to P%d',k)],[x0+150 yy-7 x0+190 yy+7],'GotoTag',sprintf('P%d',k),'ShowName','off'); ln(S3,h.Outport,gt.Inport);
    yy = h1y(mx.Inport(k)); fr = blk('simulink/Signal Routing/From',[S3 sprintf('/from P%d',k)],[930 yy-7 970 yy+7],'GotoTag',sprintf('P%d',k),'ShowName','off'); ln(S3,fr.Outport,mx.Inport(k));
end
z = {'28 V cockpit',1;'28 V front',3}; m2 = blk('simulink/Signal Routing/Mux',[S3 '/m28'],[1000 850 1005 1010],'Inputs','2');
for k = 1:2
    S = sub(S3,z{k,1},[300 760+110*k 420 830+110*k],colors{3}); zone28(S);
    h = get_param(S,'PortHandles'); yy = h1y(h.LConn(1)); lab(S3,letters(z{k,2}),[230 yy-7 260 yy+7],h.LConn(1));
    yy = h1y(h.Outport); gt = blk('simulink/Signal Routing/Goto',[S3 sprintf('/to z%d',k)],[450 yy-7 490 yy+7],'GotoTag',sprintf('z%d',k),'ShowName','off'); ln(S3,h.Outport,gt.Inport);
    yy = h1y(m2.Inport(k)); fr = blk('simulink/Signal Routing/From',[S3 sprintf('/from z%d',k)],[930 yy-7 970 yy+7],'GotoTag',sprintf('z%d',k),'ShowName','off'); ln(S3,fr.Outport,m2.Inport(k));
end
o = blk('simulink/Sinks/Out1',[S3 '/V28'],[1050 923 1080 937]); ln(S3,m2.Outport,o.Inport);
for c = [2 4]
    S = sub(S3,['HV auxiliaries ' letters(c)],[650 760+55*c 770 830+55*c],colors{3}); auxhv(S);
    h = get_param(S,'PortHandles'); yy = h1y(h.LConn(1)); lab(S3,letters(c),[590 yy-7 620 yy+7],h.LConn(1));
    yy = h1y(h.Inport); fr = blk('simulink/Signal Routing/From',[S3 '/shed' letters(c)],[580 yy-7 620 yy+7],'GotoTag','shed','ShowName','off'); ln(S3,fr.Outport,h.Inport);
end

%% ---- flight and supervision
i1 = blk('simulink/Sources/In1',[S4 '/Winding shaft W'],[20 40 50 54]);
i2 = blk('simulink/Sources/In1',[S4 '/SOC and T'],[20 100 50 114]);
i3 = blk('simulink/Sources/In1',[S4 '/V and I'],[20 160 50 174]);
z1 = blk('simulink/Discrete/Unit Delay',[S4 '/1 s samples'],[150 40 190 60],'InitialCondition','0','SampleTime','1');
z2 = blk('simulink/Discrete/Unit Delay',[S4 '/1 s samples SOC'],[150 95 190 115],'InitialCondition','[1 1 1 1 303.15*ones(1,4)]','SampleTime','1');
ln(S4,i1.Outport,z1.Inport); ln(S4,i2.Outport,z2.Inport);
sup = supervisor(S4,i3.Outport);
blk('simulink/User-Defined Functions/MATLAB Function',[S4 '/Aircraft and throttle'],[400 30 560 170]);
ch = find(sfroot,'-isa','Stateflow.EMChart','Path',[S4 '/Aircraft and throttle']);
ch.Script = fileread(fullfile(here,'av_flight.m'));
qd = ch.find('-isa','Stateflow.Data','Name','q'); qd.Scope = 'Parameter'; qd.Tunable = false;
ch.ChartUpdate = 'DISCRETE'; ch.SampleTime = '1';
f = get_param([S4 '/Aircraft and throttle'],'PortHandles');
ln(S4,z1.Outport,f.Inport(1)); ln(S4,z2.Outport,f.Inport(2)); 
rt = blk('simulink/Discrete/Zero-Order Hold',[S4 '/1 s samples mode'],[330 130 360 150],'SampleTime','1'); ln(S4,sup.lost,rt.Inport); ln(S4,rt.Outport,f.Inport(3));
o1 = blk('simulink/Sinks/Out1',[S4 '/Throttle'],[700 40 730 54]); ln(S4,f.Outport(1),o1.Inport);
if full, og = blk('simulink/Sinks/Out1',[S4 '/Generator request'],[700 280 730 294],'Port','2'); ln(S4,f.Outport(4),og.Inport);
else, og = blk('simulink/Sinks/Terminator',[S4 '/No generator'],[700 280 720 300]); ln(S4,f.Outport(4),og.Inport); end
o2 = blk('simulink/Sinks/Out1',[S4 '/Shed'],[700 230 730 244]); ln(S4,sup.shed,o2.Inport);
st = blk('simulink/Sinks/Stop Simulation',[S4 '/Stop'],[700 130 730 160]); ln(S4,f.Outport(3),st.Inport);
w = blk('simulink/Sinks/To Workspace',[S4 '/Log flight'],[700 80 760 100],'VariableName','flight','SaveFormat','Structure With Time'); ln(S4,f.Outport(2),w.Inport);

%% ---- top wiring and logs
h1 = get_param(S1,'PortHandles'); h2 = get_param(S2,'PortHandles'); h3 = get_param(S3,'PortHandles'); h4 = get_param(S4,'PortHandles');
for c = 1:4, ln(M,h1.RConn(c),h2.LConn(c)); ln(M,h2.RConn(c),h3.LConn(c)); end
t = blk('simulink/Sources/Constant',[M '/Loss time of each pack'],[20 60+30 60 104],'Value','q.tLoss'); ln(M,t.Outport,h1.Inport);
ln(M,h3.Outport(1),h4.Inport(1)); ln(M,h1.Outport,h4.Inport(2)); ln(M,h2.Outport,h4.Inport(3));
ln(M,h4.Outport(1),h3.Inport(1)); ln(M,h4.Outport(end),h3.Inport(2));
if full
    S5 = sub(M,'Standby turbogenerator',[700 520 930 680],colors{4}); genset(S5,letters); h5 = get_param(S5,'PortHandles');
    for c = 1:4, ln(M,h2.RConn(c),h5.LConn(c)); end
    ln(M,h4.Outport(2),h5.Inport(1)); ln(M,h2.Outport,h5.Inport(2));
    w = blk('simulink/Sinks/To Workspace',[M '/Log pgen'],[1000 590 1060 610],'VariableName','pgen','SaveFormat','Structure With Time'); ln(M,h5.Outport,w.Inport);
end
lp = [295 450 355 470;610 450 670 470;1000 185 1060 205;1000 350 1060 370];
src = {h1.Outport,'soct';h2.Outport,'vi';h3.Outport(1),'wind';h3.Outport(2),'v28'};
for k = 1:4
    w = blk('simulink/Sinks/To Workspace',[M '/Log ' src{k,2}],lp(k,:),'VariableName',src{k,2},'SaveFormat','Structure With Time'); ln(M,src{k,1},w.Inport);
end
note(M,'Protection order: hardware trip > local limiter and damping (no communication) > Stateflow supervisor > flight law (simple rule, or monitored MPC with fallback).',[60 720],11);
set_param(M,'SimscapeLogType','none'); save_system(M,file);

end

%% ======== component builders
function lab(S,name,pos,port)                               % named electrical node, replaces long wires
n = 1; while getSimulinkBlockHandle(sprintf('%s/%s node %d',S,name,n))>0, n = n+1; end
h = blk('nesl_utility/Connection Label',sprintf('%s/%s node %d',S,name,n),pos,'Label',name,'ShowName','off'); p = [h.LConn h.RConn]; ln(S,p(1),port);
end
function y = h1y(port), p = get_param(port,'Position'); y = p(2); end
function genset(S,letters)                                 % one isolated winding and rectifier per channel, voltage droop, power limit
    i1 = blk('simulink/Sources/In1',[S '/Request'],[20 30 50 44]); i2 = blk('simulink/Sources/In1',[S '/V and I'],[20 90 50 104]);
    z1 = blk('simulink/Discrete/Unit Delay',[S '/Request sample'],[80 27 110 47],'InitialCondition','0','SampleTime','q.tSup'); ln(S,i1.Outport,z1.Inport);
    z2 = blk('simulink/Discrete/Unit Delay',[S '/V sample'],[80 87 110 107],'InitialCondition','[q.v0*ones(1,4) zeros(1,4)]','SampleTime','q.tSup'); ln(S,i2.Outport,z2.Inport);
    blk('simulink/User-Defined Functions/MATLAB Function',[S '/Start and fault latch'],[150 25 270 110]);
    c = find(sfroot,'-isa','Stateflow.EMChart','Path',[S '/Start and fault latch']);
    c.Script = strjoin({'function en = fcn(req,vi,q)','% en(1:4) enables, en(5:8) voltage references: a channel whose pack contactor is open (auxiliary contact) gets the lower bus-forming reference.','% 45 s start-up, then one rectifier per channel; a bus still below 200 V half a second later is latched off (short circuit).', ...
        'persistent n m bad, if isempty(n), n = 0; m = 0; bad = false(4,1); end','v = reshape(vi(1:4),4,1); form = m>reshape(q.tLoss,4,1); m = m+q.tSup;','if req>0, n = n+q.tSup; end','on = n>=q.tGen && q.Pgen>0;', ...
        'if n>q.tGen+max(.5,1.5*q.tSup), bad = bad | v<200; end','en = [double(on & ~bad); q.Vgen+(q.Vform-q.Vgen)*double(form)];','end'},newline);
    qq = c.find('-isa','Stateflow.Data','Name','q'); qq.Scope = 'Parameter'; qq.Tunable = false; c.ChartUpdate = 'DISCRETE'; c.SampleTime = 'q.tSup';
    f = get_param([S '/Start and fault latch'],'PortHandles'); ln(S,z1.Outport,f.Inport(1)); ln(S,z2.Outport,f.Inport(2));
    dm = blk('simulink/Signal Routing/Demux',[S '/en'],[300 25 305 110],'Outputs','8'); ln(S,f.Outport,dm.Inport);
    mx = blk('simulink/Signal Routing/Mux',[S '/P'],[900 60 905 700],'Inputs','4'); o = blk('simulink/Sinks/Out1',[S '/Generator W'],[940 373 970 387]); ln(S,mx.Outport,o.Inport);
    for k = 1:4
        y = 150+(k-1)*160; n = letters(k);
        a = blk('nesl_utility/Connection Port',[S '/' n],[30 y 60 y+14],'Side','Left');
        v = blk('fl_lib/Electrical/Electrical Sensors/Voltage Sensor',[S '/V ' n],[100 y+30 140 y+70]); g = blk('fl_lib/Electrical/Electrical Elements/Electrical Reference',[S '/Return ' n],[110 y+100 130 y+120]);
        cs = blk('fl_lib/Electrical/Electrical Sources/Controlled Current Source',[S '/Rectifier ' n],[760 y+20 800 y+70],'Orientation','up');
        s = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S '/volt ' n],[170 y+35 200 y+55],'Unit','V');
        ln(S,a.RConn,v.LConn(1)); ln(S,v.RConn(2),g.LConn(1)); ln(S,v.RConn(1),s.LConn); ln(S,cs.LConn(1),a.RConn);
        g2 = blk('fl_lib/Electrical/Electrical Elements/Electrical Reference',[S '/Rectifier return ' n],[770 y+95 790 y+115],'ShowName','off'); ln(S,cs.RConn(end),g2.LConn(1));
        m = blk('simulink/Signal Routing/Mux',[S '/x' n],[350 y+20 355 y+70],'Inputs','3'); ln(S,dm.Outport(k),m.Inport(1)); ln(S,s.Outport,m.Inport(2)); ln(S,dm.Outport(4+k),m.Inport(3));
        d = blk('simulink/User-Defined Functions/Fcn',[S '/Droop ' n],[390 y+10 510 y+30],'Expr','2*(u(3)-u(2))'); lm = blk('simulink/User-Defined Functions/Fcn',[S '/Power limit ' n],[390 y+60 510 y+80],'ShowName','off','Expr','u(1)*q.Pgen/4/(300+(u(2)>300)*(u(2)-300))');
        ln(S,m.Outport,d.Inport); ln(S,m.Outport,lm.Inport);
        z = blk('simulink/Sources/Constant',[S '/zero ' n],[390 y+100 410 y+115],'ShowName','off','Value','0');
        sat = blk('simulink/Discontinuities/Saturation Dynamic',[S '/Limit ' n],[550 y+20 590 y+80],'ShowName','off'); ln(S,lm.Outport,sat.Inport(1)); ln(S,d.Outport,sat.Inport(2)); ln(S,z.Outport,sat.Inport(3));
        lg = blk('simulink/Continuous/Transfer Fcn',[S '/1 ms response ' n],[620 y+30 670 y+60],'Numerator','1','Denominator','[1e-3 1]'); ln(S,sat.Outport,lg.Inport);
        ci = blk(['nesl_utility/Simulink-PS' newline 'Converter'],[S '/amp ' n],[700 y+35 730 y+55],'Unit','A'); ln(S,lg.Outport,ci.Inport); ln(S,ci.RConn,cs.RConn(1));
        p = blk('simulink/Math Operations/Product',[S '/VI ' n],[850 y+30 870 y+60],'ShowName','off'); ln(S,s.Outport,p.Inport(1)); ln(S,lg.Outport,p.Inport(2)); ln(S,p.Outport,mx.Inport(k));
    end
end
function motor(S,index)
el = 'fl_lib/Electrical/Electrical Elements/'; se = 'fl_lib/Electrical/Electrical Sensors/';
    i = blk('simulink/Sources/In1',[S '/Throttle'],[20 303 50 317]);
    vm = zeros(1,2); pp = zeros(1,2);
    for j = 1:2
        y = 60+(j-1)*380;
        a = blk('nesl_utility/Connection Port',[S sprintf('/W%d',j)],[40 y 70 y+14],'Side','Left');
        v = blk([se 'Voltage Sensor'],[S sprintf('/V%d',j)],[130 y+30 170 y+70]);
        d = blk('ee_lib/Passive/Dynamic Load',[S sprintf('/Winding %d drive',j)],[800 y 850 y+50],'load_type','ee.enum.dc_ac.dc');
        g = blk([el 'Electrical Reference'],[S sprintf('/Return %d',j)],[140 y+120 160 y+140]);
        s = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S sprintf('/volt %d',j)],[210 y+30 240 y+50],'Unit','V');
        p = blk(['nesl_utility/Simulink-PS' newline 'Converter'],[S sprintf('/watt %d',j)],[730 y+60 760 y+80],'Unit','W');
        f = lag1(S,sprintf('Sensor lag %d',j),[320 y+25 360 y+55],'1/q.tauM');
        ln(S,a.RConn,v.LConn(1)); ln(S,v.RConn(2),g.LConn(1)); ln(S,v.RConn(1),s.LConn); ln(S,s.Outport,f.Inport);
        e = dl([S sprintf('/Winding %d drive',j)]); ln(S,a.RConn,e.p); ln(S,e.n,g.LConn(1)); ln(S,p.RConn,e.cmd);
        vm(j) = f.Outport; pp(j) = p.Inport;
    end
    hp = zeros(1,2); sl = zeros(1,2);
    for j = 1:2
        x = lag1(S,sprintf('Slow memory %d',j),[320 150+380*(j-1) 360 180+380*(j-1)],'q.wh'); ln(S,vm(j),x.Inport); hp(j) = x.Outport;
        x = lag1(S,sprintf('Sharing filter %d',j),[320 215+380*(j-1) 360 245+380*(j-1)],'2'); ln(S,vm(j),x.Inport); sl(j) = x.Outport;
    end
    blk('simulink/User-Defined Functions/MATLAB Function',[S '/Local limiter, sharing, damping'],[560 260 680 400]);
    c = find(sfroot,'-isa','Stateflow.EMChart','Path',[S '/Local limiter, sharing, damping']);
    c.Script = fileread(fullfile(fileparts(mfilename('fullpath')),'av_winding.m'));
    qq = c.find('-isa','Stateflow.Data','Name','q'); qq.Scope = 'Parameter'; qq.Tunable = false;
    f = get_param([S '/Local limiter, sharing, damping'],'PortHandles');
    m1 = blk('simulink/Signal Routing/Mux',[S '/x'],[500 260 505 400],'Inputs','8');
    kk = blk('simulink/Sources/Constant',[S '/Motor index'],[20 340 50 360],'Value',num2str(index));
    src7 = [i.Outport kk.Outport vm hp sl]; for j = 1:8, ln(S,src7(j),m1.Inport(j)); end
    ln(S,m1.Outport,f.Inport(1)); ln(S,f.Outport(1),pp(1)); ln(S,f.Outport(2),pp(2));
    o = blk('simulink/Sinks/Out1',[S '/Shaft W'],[800 323 830 337]); ln(S,f.Outport(3),o.Inport);
end

function h = lag1(S,name,pos,w)
    h = blk('simulink/Continuous/Integrator',[S '/' name],pos+[60 0 60 0],'InitialCondition','q.v0');
    a = blk('simulink/Math Operations/Sum',[S '/' name ' e'],[pos(1)-60 pos(2)+5 pos(1)-40 pos(2)+25],'Inputs','|+-','ShowName','off');
    g = blk('simulink/Math Operations/Gain',[S '/' name ' w'],[pos(1) pos(2)+2 pos(1)+30 pos(2)+28],'Gain',w,'ShowName','off');
    ln(S,a.Outport,g.Inport); ln(S,g.Outport,h.Inport); ln(S,h.Outport,a.Inport(2));
    h.Inport = a.Inport(1);
end

function zone28(S)
el = 'fl_lib/Electrical/Electrical Elements/'; se = 'fl_lib/Electrical/Electrical Sensors/';
    a = blk('nesl_utility/Connection Port',[S '/HV'],[20 60 50 74],'Side','Left');
    v = blk([se 'Voltage Sensor'],[S '/V HV'],[100 90 140 130]); g = blk([el 'Electrical Reference'],[S '/HV return'],[200 200 220 220]);
    d = blk('ee_lib/Passive/Dynamic Load',[S '/Converter input'],[260 60 310 110],'load_type','ee.enum.dc_ac.dc'); e = dl([S '/Converter input']);
    ln(S,a.RConn,v.LConn(1)); ln(S,v.RConn(2),g.LConn(1)); ln(S,a.RConn,e.p); ln(S,e.n,g.LConn(1));
    s = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S '/volt HV'],[170 90 200 110],'Unit','V'); ln(S,v.RConn(1),s.LConn);
    cs = blk('fl_lib/Electrical/Electrical Sources/Controlled Current Source',[S '/Converter output'],[560 60 600 110],'Orientation','up');
    b = blk('batt_lib/Cells/Battery (Table-Based)',[S '/Local battery'],[660 60 710 110],'T_dependence','simscape.enum.tablebattery.temperature_dependence.no', ...
        'SOC_vec','q.soc28','V0_vec','q.ocv28','R0_vec','q.r28','AH','q.ah28','stateOfCharge_specify','on','stateOfCharge_priority','High','stateOfCharge','0.95');
    x = ports([S '/Local battery']);
    r = blk([el 'Resistor'],[S '/Essential loads'],[780 60 830 90],'R','28^2/q.p28'); vl = blk([se 'Voltage Sensor'],[S '/V 28'],[880 90 920 130]);
    gl = blk([el 'Electrical Reference'],[S '/28 V return'],[700 200 720 220]);
    sv = blk(['nesl_utility/Solver' newline 'Configuration'],[S '/Solver'],[600 200 640 230]); ln(S,sv.RConn,gl.LConn(1));
    ln(S,cs.LConn(1),x.p); ln(S,cs.RConn(end),gl.LConn(1)); ln(S,x.n,gl.LConn(1)); ln(S,x.p,r.LConn(1)); ln(S,r.RConn(1),gl.LConn(1)); ln(S,x.p,vl.LConn(1)); ln(S,vl.RConn(2),gl.LConn(1));
    s2 = blk(['nesl_utility/PS-Simulink' newline 'Converter'],[S '/volt 28'],[960 90 990 110],'Unit','V'); ln(S,vl.RConn(1),s2.LConn);
    o = blk('simulink/Sinks/Out1',[S '/V28'],[1040 90 1070 104]); ln(S,s2.Outport,o.Inport);
    m1 = blk('simulink/Signal Routing/Mux',[S '/x'],[240 300 245 360],'Inputs','2'); ln(S,s.Outport,m1.Inport(1)); ln(S,s2.Outport,m1.Inport(2));
    % current demand, 10 ms converter response, progressive foldback between 560 and 500 V
    fI = blk('simulink/User-Defined Functions/Fcn',[S '/Regulator'],[290 320 450 340],'Expr','40*(27.3-u(2))'); ln(S,m1.Outport,fI.Inport);
    st = blk('simulink/Discontinuities/Saturation',[S '/0 to 60 A'],[455 320 470 340],'LowerLimit','0','UpperLimit','60','ZeroCross','off'); ln(S,fI.Outport,st.Inport);
    lg = blk('simulink/Continuous/Transfer Fcn',[S '/Response'],[480 295 540 325],'Numerator','1','Denominator','[.01 1]'); ff = blk('simulink/User-Defined Functions/Fcn',[S '/Foldback'],[290 270 380 290],'Expr','(u(1)-500)/60'); ln(S,m1.Outport,ff.Inport);
    fs = blk('simulink/Discontinuities/Saturation',[S '/0 to 1'],[400 270 420 290],'LowerLimit','0','UpperLimit','1','ZeroCross','off'); ln(S,ff.Outport,fs.Inport);
    pr = blk('simulink/Math Operations/Product',[S '/x fold'],[430 290 445 320]); ln(S,st.Outport,pr.Inport(2)); ln(S,fs.Outport,pr.Inport(1)); ln(S,pr.Outport,lg.Inport);
    ci = blk(['nesl_utility/Simulink-PS' newline 'Converter'],[S '/amp'],[580 320 610 340],'Unit','A'); ln(S,lg.Outport,ci.Inport); ln(S,ci.RConn,cs.RConn(1));
    gp = blk('simulink/Math Operations/Gain',[S '/Input power'],[300 400 360 420],'Gain','28/q.eta28'); ln(S,lg.Outport,gp.Inport);
    cp = blk(['nesl_utility/Simulink-PS' newline 'Converter'],[S '/watt'],[400 400 430 420],'Unit','W'); ln(S,gp.Outport,cp.Inport); ln(S,cp.RConn,e.cmd);
end

function auxhv(S)
el = 'fl_lib/Electrical/Electrical Elements/'; se = 'fl_lib/Electrical/Electrical Sensors/';
    a = blk('nesl_utility/Connection Port',[S '/HV'],[20 60 50 74],'Side','Left'); i = blk('simulink/Sources/In1',[S '/Shed'],[20 160 50 174]);
    d = blk('ee_lib/Passive/Dynamic Load',[S '/Sheddable load'],[260 60 310 110],'load_type','ee.enum.dc_ac.dc'); e = dl([S '/Sheddable load']);
    g = blk([el 'Electrical Reference'],[S '/Return'],[340 200 360 220]);
    f = blk('simulink/User-Defined Functions/Fcn',[S '/Demand'],[90 160 160 180],'Expr','1900*(1-u)');
    p = blk(['nesl_utility/Simulink-PS' newline 'Converter'],[S '/watt'],[190 160 220 180],'Unit','W');
    ln(S,i.Outport,f.Inport); ln(S,f.Outport,p.Inport); ln(S,p.RConn,e.cmd); ln(S,a.RConn,e.p); ln(S,e.n,g.LConn(1));
end

function out = supervisor(S,vi)
    load_system('sflib'); add_block('sflib/Chart',[S '/Supervisor'],'Position',[150 200 290 280]);
    c = find(sfroot,'-isa','Stateflow.Chart','Path',[S '/Supervisor']); c.ActionLanguage = 'MATLAB';
    c.ChartUpdate = 'INHERITED';
    d = Stateflow.Data(c); d.Name = 'vi'; d.Scope = 'Input'; d.Props.Array.Size = '8';
    for nm = {'lost','shed'}, d = Stateflow.Data(c); d.Name = nm{1}; d.Scope = 'Output'; end
    s1 = Stateflow.State(c); s1.Position = [40 60 150 80]; s1.LabelString = sprintf('NOMINAL\nentry: lost = 0; shed = 0;');
    s2 = Stateflow.State(c); s2.Position = [300 60 170 80]; s2.LabelString = sprintf('DEGRADED\nentry: lost = 1; shed = 1;');
    t0 = Stateflow.Transition(c); t0.Destination = s1; t0.DestinationOClock = 0; t0.SourceEndpoint = [115 30]; t0.MidPoint = [115 45];
    t1 = Stateflow.Transition(c); t1.Source = s1; t1.Destination = s2; t1.SourceOClock = 3; t1.DestinationOClock = 9; t1.LabelString = '[min(vi(1:4)) < 500]';
    z = blk('simulink/Discrete/Unit Delay',[S '/Supervisor samples'],[90 225 120 245],'InitialCondition','[q.v0*ones(1,4) zeros(1,4)]','SampleTime','q.tSup'); ln(S,vi,z.Inport);
    h = get_param([S '/Supervisor'],'PortHandles'); ln(S,z.Outport,h.Inport); out.lost = h.Outport(1); out.shed = h.Outport(2);
end

function s = ports(b)     % table-based battery: +, -, state of charge, thermal
    h = get_param(b,'PortHandles'); s.p = h.LConn(1); s.n = h.RConn(1);
    if numel(h.LConn)>1, s.soc = h.LConn(2); s.h = h.RConn(2); end
end
function e = dl(b)        % dynamic load: +, -, power command
    h = get_param(b,'PortHandles'); e.p = h.LConn(1); e.cmd = h.LConn(2); e.n = h.RConn(1);
end
function p = sub(parent,name,pos,color)
    p = [parent '/' name]; add_block('built-in/Subsystem',p,'Position',pos,'BackgroundColor',color);
end
function h = blk(lib,path,pos,varargin)
    add_block(lib,path,'Position',pos,varargin{:}); h = get_param(path,'PortHandles');
end
function ln(S,a,b), add_line(S,a,b,'autorouting','on'); end
function note(S,txt,pos,sz), a = Simulink.Annotation(S,txt); a.Position = pos; a.FontSize = sz; a.FontWeight = 'bold'; end
