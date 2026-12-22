function T = run_fault_window()
% Short windows around the pack loss with the supervisor at 10 ms (15 s, loss at 5 s).
out = fullfile(fileparts(mfilename('fullpath')),'results','sim_fault_window.csv'); c = [repelem([1;2],4) repmat((1:4).',2,1)]; R = cell(8,1); W = struct();
pool = []; try, pool = gcp('nocreate'); catch, end
if ~isempty(pool), F(8) = parallel.FevalFuture; for k = 1:8, F(k) = parfeval(pool,@one,2,c(k,1),c(k,2)); end, end
for i = 1:8
    k = i; if isempty(pool), [r,s] = one(c(k,1),c(k,2)); else, [k,r,s] = fetchNext(F); end
    R{k} = r; T = vertcat(R{:}); writetable(T,out); if c(k,2)==1, W.(sprintf('p%d',c(k,1))) = s; end
end
save(fullfile(fileparts(out),'sim_fault_window.mat'),'-struct','W'); disp(T)
end
function [r,s] = one(j,lost)
warning('off','all'); p = av_params(4); m = av_mass(p);
pt = {'cruise, 50 %',av_shaft(p,m.total,75,0,1800),.50;'climb top, 85 %',av_shaft(p,m.total,60,6,1790),.85};
q = av_sim_params(100,lost,5); q.tSup = .01; q.tStop = 15; q.h0 = 1800-(j==2)*100; q.x0 = 4e4-(j==2)*3e4; q.u0 = pt{j,2}/10; q.soc0 = pt{j,3};
Pc = (pt{j,2}/q.etaDrive+p.auxW)/4; E = interp1(q.soc,q.ocv,q.soc0); R0 = q.packR+q.feederR; q.v0 = (E+sqrt(E^2-4*R0*Pc))/2; q.i0 = Pc/q.v0;
assignin('base','q',q); o = sim('aerovolt_4ch'); t = o.vi.time; y = o.vi.signals.values; ok = setdiff(1:4,lost); a = t>4.9; b = t>14;
P = sum(y(:,ok).*y(:,4+ok),2); P0 = mean(P(t>4 & t<4.9)); Pf = mean(P(b)); dead = max(.05*abs(Pf-P0),.01*Pf);   % 1 % of power when live channels were already at their limit
k = find(t>5 & abs(P-Pf)>dead,1,'last'); ts = 0; if ~isempty(k), ts = 1e3*(t(k)-5); end
r = table(string(pt{j,1}),lost,min(min(y(a,ok))),max(max(y(a,ok))),max(max(y(a,4+ok))),max(y(a,lost)),y(find(t>5.1,1),lost),min(min(o.v28.signals.values(o.v28.time>4.9,:))),ts,P0/1e3,Pf/1e3, ...
    'VariableNames',{'point','lost','minV_live','maxV_live','maxI_live','maxV_lost','V_lost_100ms','min28V','settle_ms','live_kW_before','live_kW_after'});
r.pass = r.minV_live>=560 && r.maxV_live<=1000 && r.min28V>=22 && ts<=1000; s = struct('t',t,'y',y);
end
