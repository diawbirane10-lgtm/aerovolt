function T = size_8618(dt,cells,wing)
% Architecture sweep at a fixed 8 618 kg take-off mass (CRITERES.md). Output: empty mass left available.
% G = 0: all-electric with battery reserve. G > 0: battery trip + standby turbogenerator for the 30 min reserve.
% All pack sizes are flown at once (vectorised). dt in seconds; dt = 1 is used to check the retained designs.
here = fileparts(mfilename('fullpath')); addpath(fileparts(here)); p = av_params(4); M = 8618; A = []; np = (4:60).';
if nargin<1, dt = 5; end, if nargin<2, cells = 1:4; end, if nargin<3, wing = 1; end
G6 = 6; V7 = 75; tag = ''; if wing==2, p.k = 1/(pi*11.8*.80); p.S = 41; G6 = [4 6]; V7 = [70 75]; tag = '_AR12'; end   % wing 2: Cessna 408 aspect ratio
C = cells_8618();
for ci = cells, c = C(ci); for h = [900 1200 1800], for g0 = G6, for v0 = V7
    a = pack(p,c,np); tc = h/g0; td = h/6; cr = (1e5-tc*60-td*65)/v0; t = (dt/2:dt:tc+cr+td).'; P = zeros(size(t)); x = P;
    for i = 1:numel(t)
        if t(i)<tc, v=60;g=g0;z=g0*t(i);x(i)=60*t(i); elseif t(i)<tc+cr, v=v0;g=0;z=h;x(i)=60*tc+v0*(t(i)-tc); else, v=65;g=-6;z=max(0,h-6*(t(i)-tc-cr));x(i)=1e5; end
        P(i) = av_shaft(p,M,v,g,z)/p.etaDrive+p.auxW;
    end
    H = inf; for v = 60:75, H = min(H,av_shaft(p,M,v,0,450)/p.etaDrive+p.auxW); end
    o = ones(size(np)); [s2,T2,I2] = fly(p,a,P/4,o,303.15*o,dt);
    b = x<5e4; [sa,Ta,Ia] = fly(p,a,P(b)/4,o,303.15*o,dt); [s4,T4,I4] = fly(p,a,(P(~b)-p.auxW+1240)/3,sa,Ta,dt);  % pack lost at 50 km, generator absent
    Pc = (av_shaft(p,M,60,1.2,h)/p.etaDrive+1240)/3; [~,Ic] = bus(p,a,.8*o,Pc);                                     % 2 % gradient at 60 m/s
    [~,Ar] = bus(p,a,.30*o,max(max(P)/4,Pc)); base = 8960*2*p.routeM*p.wireFactor*4*Ar/p.J+4*p.hardwareKg;
    for G = [0 100 150 200 250 300 350 450 550]
        [s3,T3,I3] = fly(p,a,max(0,H-G*1e3)/4*ones(round(1800/dt),1),s2,T2,dt);
        net = base; if G>0, net = net+8960*2*p.routeM*p.wireFactor*(G*1e3/650)/p.J; end
        gen = G/1.2; fuel = .40*min(G,H/1e3)*.75;                             % [ASM] 1.2 kW/kg installed, 0.40 kg/kWh, fuel for 45 min
        ener = 4*214*np*c.Wh/1e3; mp = 4*214*np*c.kg/.66;
        A = [A;[ci*o h*o np G*o ener mp gen*o fuel*o net M-2*95-19*100-mp-gen-fuel-net 100*[s2 s3 s4] Ic./np<=c.Imax ...
            max([I2 I3 Ia I4 Ic./np],[],2)/c.Imax max([T2 T3 T4],[],2)-273.15 sum(P)*dt/3.6e6*o H/1e3*o g0*o v0*o]]; %#ok<AGROW>
    end
end, end, end, end
N = {'cell','cruise_m','np','genset_kW','energy_kWh','pack_kg','genset_kg','fuel_kg','network_kg','empty_available_kg','M2_soc_pct','M3_soc_pct','M4_soc_pct','M5_ok','M6_worst_over_limit','M7_worst_C','trip_kWh','hold_kW','climb_ms','cruise_ms'};
T = array2table(A,'VariableNames',N); T.cell = {C(T.cell).name}.';
T.pax_at_5200 = min(19,floor(19+(T.empty_available_kg-5200)/100)); T.pax_at_5080 = min(19,floor(19+(T.empty_available_kg-5080)/100));
T.feasible = T.M2_soc_pct>=20 & T.M3_soc_pct>=10 & T.M4_soc_pct>=10 & T.M5_ok==1 & T.M6_worst_over_limit<=1 & T.M7_worst_C<=60;
if dt<5, return, end
writetable(T,fullfile(here,'results',['sizing_all' tag '.csv'])); B = table();
for ci = cells, for f = 0:1
    s = T(strcmp(T.cell,C(ci).name) & (T.genset_kW>0)==f & T.feasible,:);
    if isempty(s), fprintf('%-6s genset %d : no feasible design\n',C(ci).name,f); continue, end
    [~,i] = max(s.empty_available_kg); B = [B;s(i,:)]; %#ok<AGROW>
end, end
writetable(B,fullfile(here,'results',['sizing_best' tag '.csv'])); format short g; disp(B(:,1:10)); disp(B(:,[1 4 11:22]))
end
function a = pack(p,c,np), a = struct('np',np,'Q',np*c.Ah,'R',1.10*214./np*c.Rdc,'H',214*np*c.kg*1000,'ocv',214*c.ocv.','s',p.soc.','f',p.rFactor.'); end
function [s,T,Im] = fly(p,a,P,s,T,dt)
Im = zeros(size(s));
for i = 1:numel(P)
    [~,I,R] = bus(p,a,s,P(i)); s = s-I*dt/3600./a.Q; s(s<0) = NaN; T = T+I.^2.*R./a.H*dt; Im = max(Im,I./a.np,'includenan');
end
end
function [V,I,R] = bus(p,a,s,P)
E = interp1(a.s,a.ocv,s); R = a.R.*interp1(a.s,a.f,s); d = E.^2-4*(R+p.feederR)*P; d(d<=0) = NaN; V = (E+sqrt(d))/2; I = P./V;
end
