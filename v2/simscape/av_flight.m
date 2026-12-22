function [throttle,log,stop,gen] = av_flight(wind,soct,lost,q)
% Point-mass aircraft, common throttle and post-fault law, 1 s step. Nominal speeds of av_profile.
% throttle = [shaft W per motor; 10 sharing biases]. The biases only help: local limits stay in av_winding.
persistent h x u tl xl grad n b Vp fb nh
if isempty(h), h = q.h0; x = q.x0; u = q.u0; tl = -1; xl = 0; grad = 100; n = 0; b = zeros(10,1); Vp = q.vc; fb = 0; nh = 0; end
P = sum(wind); W = q.mass*9.80665; v = q.vc; c = 0; hold = 0; s = soct(1:4); T = soct(5:8)-273.15;
if lost>0 && tl<0, tl = n; xl = x; end
goal = min(xl,q.km*1000-xl); sw = 1;
if q.turn>0 && tl>=0                                                      % nearest field in flight time, wind included
    if xl/(q.vc+q.wind)<=(q.km*1000-xl)/(q.vc-q.wind), goal = xl; sw = -1; else, goal = q.km*1000-xl; end
end
togo = xl+goal-x;
if tl<0
    if h<q.hc-.1 && x<q.km*500, v = 60; c = min(q.gc,q.hc-h);
    elseif x>=q.km*1000-q.hc/6*(65-q.turn*q.wind)
        v = 65; c = -6; if h<=450 && nh<q.hold, v = 60; c = 0; hold = 1; nh = nh+1; end    % reserve: orbit at 450 m
    end
elseif n-tl<60 && h<q.hc-.1 && xl<q.km*250, v = 60; c = q.gc; xl = x;       % gradient check just after a loss in climb
elseif q.law==1
    if togo<=h/6*65, v = 65; c = -6; end
elseif q.law>=2
    ok = false; use = 1;
    if q.law==3 && mod(n-tl,10)==0                                        % receding horizon, every 10 s
        [Vm,bm] = mpc(x,h,togo,s,T,W,wind,b,q);
        if n-tl>=q.mpcFail, Vm = NaN; bm = NaN(10,1); end                 % injected controller fault
        ok = all(isfinite([Vm;bm])) && Vm>=60 && Vm<=100 && all(abs(bm)<=.5);     % independent monitor
        if ok, Vp = Vm; b = bm; else, fb = fb+1; end
    end
    if fb>0, use = 0; b = zeros(10,1); end                                % latched fallback: law 1
    if use==0
        if togo<=h/6*65, v = 65; c = -6; end
    else
        if q.law==2, Vp = bestV(h,W,q); end
        v = Vp; [~,LD] = drag(v,h,W,q);
        if togo<=.97*h*LD*(v-q.turn*sw*q.wind)/v, c = max(-h,-v/LD); end                         % power-off glide, 3 % margin
    end
end
if h<=.01 && c<0, c = 0; end
Pd = shaft(v,c,h,W,q);
if q.bench>0, Pd = 10*q.uBench; end
if n==0, P = Pd; end
ca = c-max(0,Pd-P)*q.etaProp/W;                                           % missing power is lost climb rate
if tl>=0 && c>0 && n-tl>10, grad = min(grad,100*ca/v); end
low = 1; hot = 0; for k = 1:4, if q.tLoss(k)>1e5, low = min(low,s(k)); hot = max(hot,T(k)); end, end
log = [x h v ca Pd P tl xl goal grad low hot fb s.'];
x = x+(1-hold)*(v-sw*q.wind); h = max(0,h+ca);
u = max(0,min(2*q.winding,u+(Pd-P)/10)); if q.bench>0, u = q.uBench; end
throttle = [u;b]; gen = double(tl>=0 || nh>0);                             % standby generator request
done = (tl<0 && x>=q.km*1000) || (tl>=0 && q.law>0 && x>=xl+goal);
stop = double(q.bench==0 && (done || low<=.02 || (tl>=0 && q.law==0 && low<=.10)));
n = n+1;
end

function P = shaft(v,c,h,W,q)
D = drag(v,h,W*sqrt(1-(c/v)^2),q); P = max(0,D+W*c/v)*v/q.etaProp;
end
function [D,LD] = drag(v,h,lift,q)
rho = 1.225*(1-2.25577e-5*h)^4.25588; Q = .5*rho*v^2*q.S; D = Q*q.cd0+q.k*lift^2/Q; LD = lift/D;
end
function V = bestV(h,W,q)                                                 % speed of maximum lift-to-drag ratio
rho = 1.225*(1-2.25577e-5*h)^4.25588; V = min(100,sqrt(2*W/(rho*q.S)*sqrt(q.k/q.cd0)));
end

function [V,b] = mpc(x,h,togo,s,T,W,wind,b0,q) %#ok<INUSL>
% Decision 1: cruise speed to the field (move blocking), full prediction of charge, current and temperature.
% Decision 2: winding sharing that equalises the predicted end charge of the live packs (bounded least squares).
V = 75; best = -inf; live = zeros(4,1); for k = 1:4, live(k) = q.tLoss(k)>1e5; end
nl = sum(live); sm = sum(s.*live)/nl; Tm = max(T.*live); E = W; %#ok<NASGU>
Pcap = 0; for i = 1:10, Pcap = Pcap+q.winding*(live(q.feed(i,1))+live(q.feed(i,2))); end
for Vt = 65:2.5:100
    [~,LD] = drag(Vt,h,W,q); d = max(0,togo-.97*h*LD); Ps = shaft(Vt,0,h,W,q); if Ps>Pcap, continue, end
    dt = 20; m = ceil(d/Vt/dt); se = sm; Te = Tm; feasible = true; el = (Ps/q.etaDrive+1240)/nl;
    for j = 1:m
        z = min(1,max(0,se)); E0 = interp1(q.soc,q.ocv,z); R = interp1(q.soc,q.r0,z); g = E0^2-4*(R+q.feederR)*el;
        if g<=0, feasible = false; break, end
        I = 2*el/(E0+sqrt(g)); se = se-I*dt/3600/q.packAh; Te = Te+I^2*R*dt/q.heatCap;
        if I>45*q.np, feasible = false; end
    end
    J = se-1e-2*max(0,Te-(q.Tlim-2)); if feasible && J>best, best = J; V = Vt; end
end
Pt = max(sum(wind),1); u = Pt/10; send = max(0,min(s+(1-live)))-.05;       % common end charge reference
want = zeros(4,1); for k = 1:4, want(k) = live(k)*max(0,s(k)-min(best,send)); end
want = want/max(sum(want),1e-6)*Pt; b = b0; for i = 1:10, if ~(live(q.feed(i,1)) && live(q.feed(i,2))), b(i) = 0; end, end
for it = 1:80
    have = zeros(4,1);
    for i = 1:10
        f1 = q.feed(i,1); f2 = q.feed(i,2);
        if live(f1) && live(f2), have(f1) = have(f1)+u*(.5+b(i)); have(f2) = have(f2)+u*(.5-b(i));
        else, have(f1) = have(f1)+live(f1)*min(u,q.winding); have(f2) = have(f2)+live(f2)*min(u,q.winding); end
    end
    e = (want-have)/u; lim = max(0,min(.5,q.winding/u-.5));
    for i = 1:10
        f1 = q.feed(i,1); f2 = q.feed(i,2);
        if live(f1) && live(f2), b(i) = max(-lim,min(lim,.995*b(i)+.1*(e(f1)-e(f2)))); end
    end
end
end
