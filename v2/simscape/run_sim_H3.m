function [L,R] = run_sim_H3()
% Smallest bench that tests H3: ONE channel, same pack, same copper mass, same delivered power, three networks.
% Averaged converters (no switching). The flight model aerovolt_4ch is DC only and proves nothing about H3.
here = fileparts(mfilename('fullpath')); warning('off','all'); p = av_params(4); m = av_mass(p); q = av_sim_params();
A = m.amps/p.J; rho = 1.7241e-8; names = {'dc','ac','mixed'}; Pk = [50 150 250 350]*1e3; Sk = [.9 .5 .2];
b = struct('Rdc15',rho*15/A,'Rdc13',rho*13/A,'Rac15',rho*15/(2*A/3),'Rac2',rho*2/(2*A/3),'Pinv',300*m.ratingW/150e3,'Prec',25*m.ratingW/150e3);
b.soc = q.soc; b.ocv = q.ocv; b.r0 = q.r0; b.Ah = q.packAh; L = table();
for k = 1:3
    M = bench(names{k});
    for P = Pk, for s = Sk
        b.P = P; b.s0 = s; assignin('base','b',b); o = sim(M,'StopTime','.06'); t = o.meas.time; y = o.meas.signals.values; a = t>.04; tt = t(a);
        x = @(z) trapz(tt,z(a))/(tt(end)-tt(1)); vp = x(y(:,1)); ip = x(y(:,2)); vl = x(y(:,3)); pl = x(y(:,3).*y(:,4));
        E = interp1(b.soc,b.ocv,s); src = E*ip;
        L = [L;table(string(names{k}),P/1e3,s,vp,vl,min(y(a,3)),ip,pl/1e3,src/1e3,(src-pl)/1e3,(vp*ip-pl)/1e3,'VariableNames',{'network','P_kW','soc','Vpack','Vlink','VlinkMin','Ipack','delivered_kW','source_kW','loss_total_kW','loss_network_kW'})]; %#ok<AGROW>
    end, end
    close_system(M,0);
end
writetable(L,fullfile(here,'results','sim_H3_bench.csv')); disp(L)
% mission energy at equal service, 150 km reference used by v2, network loss map from the bench
base = zeros(1,3); slope = 0;
for k = 1:3
    base(k) = mission(m.total); if k==1, slope = (mission(m.total+200)-base(1))/200; end
end
rng('default'); rng(7); n = 4000; u = @(lo,hi) lo+(hi-lo)*rand(n,1); PkW = 4*m.ratingW/1e3;
prot = [u(8,30) u(3,10) u(5,18)]*4; inv = PkW./u(10,25); rec = PkW./u(12,30); conv = [zeros(n,1) inv+rec .5*(inv+rec)];
sh = base(1); z = cell(1,2);
for c = 1:2                                                 % 1: averaged-block losses only, 2: plus load-proportional converter loss
    k1 = (c==2)*u(.008,.025); k2 = (c==2)*u(.005,.012); extra = [zeros(n,1) sh*(k1+k2) sh*(k1+k2)];
    E = base+extra+slope*(prot+conv); [~,w] = min(E,[],2);
    z{c} = [base mean(E) 100*mean(w==[1 2 3]) median((E(:,2)-E(:,1))/slope)]; %#ok<AGROW>
end
V = {'dc_kWh_equal_mass','ac_kWh_equal_mass','mixed_kWh_equal_mass','dc_mean_kWh','ac_mean_kWh','mixed_mean_kWh','dc_best_pct','ac_best_pct','mixed_best_pct','extra_dc_protection_kg_to_reverse'};
R = array2table([z{1};z{2}],'VariableNames',V); R.losses = ["averaged block losses only";"plus proportional converter loss"]; R.pass = R.dc_best_pct>=90;
writetable(R,fullfile(here,'results','sim_H3_choice.csv')); disp(R)

    function E = mission(mass)
        d = L(L.network==names{k},:); F = scatteredInterpolant(d.P_kW,d.soc,d.loss_total_kW,'linear','linear');
        Ps = av_profile(p,mass,150); s = 1; E = 0;
        for i = 1:10:numel(Ps)
            P = (Ps(i)/p.etaDrive+p.auxW)/4/1e3; src = P+max(0,F(P,min(.9,max(.2,s)))); E = E+4*src*10/3600;
            s = s-src*1e3/interp1(b.soc,b.ocv,max(0,s))*10/3600/b.Ah;
        end
    end
end

function M = bench(net)
M = ['av_h3_' net]; if bdIsLoaded(M), close_system(M,0); end, new_system(M); load_system('ee_lib'); load_system('nesl_utility'); load_system('batt_lib');
el = 'fl_lib/Electrical/Electrical Elements/'; cv = ['ee_lib/Semiconductors &' newline 'Converters/Converters/'];
set_param(M,'Solver','ode23t','RelTol','1e-5','MaxStep','2e-5','ReturnWorkspaceOutputs','on','ScreenColor','white');
pk = A('batt_lib/Cells/Battery (Table-Based)','Pack A',[40 150 100 220],'T_dependence','simscape.enum.tablebattery.temperature_dependence.no','SOC_vec','b.soc','V0_vec','b.ocv','R0_vec','b.r0','AH','b.Ah','stateOfCharge_specify','on','stateOfCharge_priority','High','stateOfCharge','b.s0');
gr = A([el 'Electrical Reference'],'Pack return',[60 300 80 320]); so = A(['nesl_utility/Solver' newline 'Configuration'],'Solver',[110 300 150 330]);
is = A('fl_lib/Electrical/Electrical Sensors/Current Sensor','Pack current',[150 150 190 180]); vs = A('fl_lib/Electrical/Electrical Sensors/Voltage Sensor','Pack voltage',[150 210 190 250]);
J(pk.LConn(1),is.LConn(1)); J(pk.RConn(1),gr.LConn(1)); J(so.RConn,gr.LConn(1)); J(pk.LConn(1),vs.LConn(1)); J(vs.RConn(2),gr.LConn(1)); rails = [is.RConn(2) pk.RConn(1)];
switch net
    case 'dc', rails = cable(rails,'DC feeder','b.Rdc15',260);
    case 'ac', x = inverter(rails,260); x = cable(x,'AC feeder','b.Rac15',420); rails = rectifier(x,600);
    case 'mixed', rails = cable(rails,'DC feeder','b.Rdc13',240); x = inverter(rails,360); x = cable(x,'AC local feeder','b.Rac2',520); rails = rectifier(x,680);
end
c = A([el 'Capacitor'],'Link C',[850 190 880 230],'c','.66e-3','c_unit','F','r','0','g','0','vc_specify','on','vc_priority','High','vc','600','vc_unit','V');
i2 = A('fl_lib/Electrical/Electrical Sensors/Current Sensor','Load current',[920 150 960 180]); v2 = A('fl_lib/Electrical/Electrical Sensors/Voltage Sensor','Link voltage',[920 210 960 250]);
ld = A('ee_lib/Passive/Dynamic Load','Channel drives',[1020 150 1070 200],'load_type','ee.enum.dc_ac.dc'); sp = A(['nesl_utility/Simulink-PS' newline 'Converter'],'W',[960 90 990 110],'Unit','W'); st = A('simulink/Sources/Ramp','Power demand',[840 90 870 110],'slope','b.P/.01','InitialOutput','0'); sa = A('simulink/Discontinuities/Saturation','Hold',[900 90 930 110],'UpperLimit','b.P','LowerLimit','0');
J(rails(1),c.LConn(1)); J(rails(2),c.RConn(1)); J(rails(1),i2.LConn(1)); J(i2.RConn(2),ld.LConn(1)); J(ld.RConn(1),rails(2)); J(rails(1),v2.LConn(1)); J(v2.RConn(2),rails(2)); J(st.Outport,sa.Inport); J(sa.Outport,sp.Inport); J(sp.RConn,ld.LConn(2));
mx = A('simulink/Signal Routing/Mux','Measurements',[1150 300 1155 420],'Inputs','4'); src = [vs.RConn(1) is.RConn(1) v2.RConn(1) i2.RConn(1)]; un = {'V','A','V','A'};
for j = 1:4, s = A(['nesl_utility/PS-Simulink' newline 'Converter'],sprintf('out%d',j),[1080 290+30*j 1110 305+30*j],'Unit',un{j}); J(src(j),s.LConn); J(s.Outport,mx.Inport(j)); end
w = A('simulink/Sinks/To Workspace','Log',[1190 350 1250 370],'VariableName','meas','SaveFormat','Structure With Time'); J(mx.Outport,w.Inport);
set_param(M,'SimscapeLogType','none'); save_system(M,fullfile(fileparts(mfilename('fullpath')),[M '.slx']));
    function h = A(lib,n,pos,varargin), add_block(lib,[M '/' n],'Position',pos,varargin{:}); h = get_param([M '/' n],'PortHandles'); end
    function J(x1,x2), add_line(M,x1,x2,'autorouting','on'); end
    function o = cable(x,n,R,x0), o = zeros(size(x)); for i = 1:numel(x), h = A([el 'Resistor'],sprintf('%s %d',n,i),[x0 140+50*i x0+60 165+50*i],'R',R); J(x(i),h.LConn(1)); o(i) = h.RConn(1); end, end
    function o = inverter(x,x0), h = A([cv 'Average-Value Inverter (Three-Phase)'],'Source inverter 600 V',[x0 150 x0+100 250],'port_option','ee.enum.threePhasePort.expanded','FRated','400','voltage_ratio','600/900','Pfixed','b.Pinv','Pfixed_unit','W'); J(x(1),h.LConn(1)); J(x(2),h.LConn(2)); o = h.RConn; end
    function o = rectifier(x,x0), h = A([cv 'Average-Value Rectifier (Three-Phase)'],'Traction rectifier',[x0 150 x0+100 250],'port_option','ee.enum.threePhasePort.expanded','frequency_option','ee.enum.converters.frequency.constant','FRated','400','VRated','600','Pfixed','b.Prec','Pfixed_unit','W'); for i = 1:3, J(x(i),h.LConn(i)); end, o = h.RConn; end
end
