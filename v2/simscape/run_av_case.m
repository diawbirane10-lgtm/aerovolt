function [r,o] = run_av_case(km,lost,tLoss,edit)
% One simulated flight. lost = 0 (healthy) or 1..4 (pack A..D). edit: optional function changing q.
q = av_sim_params(km,lost,tLoss); if nargin>3, q = edit(q); end
assignin('base','q',q); w = tic; o = sim('aerovolt_4ch'); r = struct('law',q.law,'km',km,'lost',lost,'tLoss',tLoss,'cpu',toc(w));
f = squeeze(o.flight.signals.values).'; t = o.flight.time; e = f(end,:);
if lost>0 && e(7)>=0                                      % judge everything at arrival, not beyond
    k = find(f(:,1)>=e(8)+e(9)-200,1); r.arrived = ~isempty(k); if isempty(k), k = numel(t); end   % 200 m: last 1 s sample
    if q.law>0, k = numel(t); r.arrived = r.arrived && f(k,2)<=100; end                            % laws 1 to 3 must also be down
else, k = numel(t); r.arrived = e(1)>=km*1000-200; end
r.hEnd = f(k,2);
tEnd = t(k); a = o.vi.time<=tEnd & o.vi.time>1; vi = o.vi.signals.values(a,:); ok = setdiff(1:4,lost);
r.tEnd = tEnd; r.socLow = 100*f(k,11); r.soc = 100*f(k,14:17); r.T = f(k,12); r.served = 100*sum(f(3:k,6))/sum(f(3:k,5));
r.minV = min(min(vi(:,ok))); r.cellA = max(max(abs(vi(:,4+ok))))/q.np; r.v28 = min(min(o.v28.signals.values(o.v28.time<=tEnd,:)));
r.grad = NaN; r.goal = NaN; r.margin = NaN; r.servedAfter = NaN; r.minMotorKW = NaN; r.yaw = NaN; r.fallback = f(k,13);
if lost>0 && e(7)>=0
    r.goal = e(9)/1e3; if q.law==0, r.margin = (e(1)-e(8))/1e3-r.goal; end
    if e(10)<100, r.grad = e(10); end
    z = t>e(7)+10+60*(e(10)<100) & t<=tEnd;               % level flight only: the 60 s climb test asks for more than available
    r.servedAfter = 100*sum(f(z,6))/sum(f(z,5));
    P = o.wind.signals.values; if ndims(P)>2, P = squeeze(P).'; end
    m = P(:,1:2:end)+P(:,2:2:end); y = interp1(t,f(:,5),o.wind.time,'previous','extrap');
    kk = o.wind.time>tLoss+10 & o.wind.time<=tEnd & y>1e5; r.minMotorKW = min(min(m(kk,:)))/1e3;
    r.yaw = max(abs(m(kk,:)*[-q.arm q.arm].'))*q.etaProp/75/1e3;                 % kN.m at 75 m/s
end
base = r.arrived && r.cellA<=45 && r.T<=60 && r.v28>=22 && r.minV>=560;
if lost==0, r.pass = base && r.served>=99.9 && r.socLow>=20;
else, r.pass = base && r.servedAfter>=99.5 && r.minMotorKW>0 && r.socLow>=10 && ~(r.grad<2) && ~(r.margin<0); end
end
