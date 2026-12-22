function S = robustness_8618()
% R1: 4 000 draws of the uncertain assumptions on the retained design. Second, separately written energy balance.
here = fileparts(mfilename('fullpath')); addpath(here,fileparts(here)); rng('default'); rng(11); n = 4000; u = @(a,b) a+(b-a)*rand(n,1); p = av_params(4); C = cells_8618(); c = C(4);
ctp = u(.60,.72); rr = u(1.5,2.5); sp = u(1.0,1.7); cd = p.cd0*u(.9,1.1); k = 1./(pi*11.8*u(.75,.85)); sfc = u(.37,.45); S = 41; W = 8618*p.g; dt = 5; np = 10;
rho = @(h) 1.225*(1-2.25577e-5*h)^4.25588;
P = @(v,g,h) max(0,.5*rho(h)*v^2*S*cd+k*(W^2*(1-(g/v)^2))/(.5*rho(h)*v^2*S)+W*g/v)*v/p.etaProp/p.etaDrive;
seg = [225 60 4;(1e5-225*60-150*65)/70 70 0;150 65 -6]; plan = []; h = 0;                      % time, speed, climb rate
for i = 1:3, m = ceil(seg(i,1)/dt); for j = 1:m, d = seg(i,1)/m; plan = [plan;d seg(i,2) seg(i,3) h+seg(i,3)*d/2]; h = h+seg(i,3)*d; end, end %#ok<AGROW>
R = 1.10*214/np*(c.Rdc/1.9)*rr; Q = np*c.Ah; H = 214*np*c.kg*1000; s = ones(n,1); T = 30*s; sl = s; Tl = T; x = 0;
for i = 1:size(plan,1)
    d = plan(i,1); L = P(plan(i,2),plan(i,3),max(0,plan(i,4)));
    [s,T] = step(s,T,(L+p.auxW)/4,d); if x<5e4, [sl,Tl] = step(sl,Tl,(L+p.auxW)/4,d); else, [sl,Tl] = step(sl,Tl,(L+1240)/3,d); end, x = x+d*plan(i,2);
end
sh = s; Th = T; hold_ = P(60,0,450)+p.auxW; for i = 1:1800/dt, [sh,Th] = step(sh,Th,max(0,hold_-300e3)/4,dt); end
pack = 4*214*np*c.kg./ctp; net = 311; empty = 8618-190-1900-pack-300./sp-sfc*300*.75-net;     % 311 kg: network of the retained design, rounded up
ok = [empty>=4400 s>=.20 sh>=.10 sl>=.10 max(Th,Tl)<=60]; S = table(100*mean(ok(:,1)),100*mean(ok(:,2)),100*mean(ok(:,3)),100*mean(ok(:,4)),100*mean(ok(:,5)),100*mean(all(ok,2)),prctile(empty,5),median(empty),prctile(empty,95), ...
    100*prctile(s,5),100*prctile(sh,5),100*prctile(sl,5),prctile(max(Th,Tl),95),'VariableNames',{'M1_pct','M2_pct','M3_pct','M4_pct','M7_pct','all_pct','empty_p5','empty_median','empty_p95','soc_trip_p5','soc_hold_p5','soc_loss_p5','T_p95'});
S.pass = S.all_pct>=90; writetable(S,fullfile(here,'results','robustness.csv')); disp(rows2vars(S));
    function [s,T] = step(s,T,Pe,d)
        z = min(1,max(0,s)); E = 214*interp1(p.soc,c.ocv,z); Ri = R.*interp1(p.soc,p.rFactor,z); D = E.^2-4*(Ri+p.feederR).*Pe; D(D<0) = NaN; I = 2*Pe./(E+sqrt(D));
        s = s-I*d/3600/Q; T = T+I.^2.*Ri/H*d; s(isnan(s)) = -1;
    end
end
