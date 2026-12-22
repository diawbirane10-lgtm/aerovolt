function T = run_cases_8618(which)
% Fault, reserve, wind and heat cases S0 to S10 of CRITERES.md. Uses the current parallel pool when there is one.
here = fileparts(mfilename('fullpath')); out = fullfile(here,'results','sim_8618_cases.csv'); t = 746; C = cell(0,2);   % 746 s = 50 km
no = @(q) set(q,'Pgen',0); L = 'ABCD';
C(end+1,:) = {'S0 nominal',@(q) q}; C(end+1,:) = {'S1 nominal + 30 min hold',@(q) set(q,'hold',1800)};
for k = 1:4, C(end+1,:) = {['S2 loss ' L(k) ', genset'],@(q) lose(q,k,t)}; end %#ok<*AGROW>
for k = 1:4, C(end+1,:) = {['S3 loss ' L(k) ', no genset'],@(q) no(lose(q,k,t))}; end
C(end+1,:) = {'S4 loss A in climb, no genset',@(q) no(lose(q,1,120))};
for k = nchoosek(1:4,2).', C(end+1,:) = {['S5 double loss ' L(k) ', genset'],@(q) lose(q,k.',t)}; end
C(end+1,:) = {'S6 double loss AB, no genset',@(q) no(lose(q,[1 2],t))};
C(end+1,:) = {'S7 bus A short, genset',@(q) short(q,1,t)};
C(end+1,:) = {'S8 headwind 15 m/s',@(q) set(q,'wind',15)}; C(end+1,:) = {'S9 headwind + loss A, no genset',@(q) set(set(no(lose(q,1,960)),'wind',15),'turn',0)};
hot = @(q) set(set(set(no(lose(q,1,t)),'T0',313.15),'r0',1.3*q.r0),'Tcool',313.15);
C(end+1,:) = {'S10 40 C, R +30 %, loss A, no genset, uncooled',hot}; C(end+1,:) = {'S10 same, cold plate 150 W/K',@(q) set(hot(q),'UA',150)};
cold = @(q) set(q,'UA',150); wnd = @(q,t) set(set(no(lose(q,1,t)),'wind',15),'turn',1);   % third set of criteria
C(end+1,:) = {'S9b headwind + loss A, no genset, field by time',@(q) cold(wnd(q,960))}; C(end+1,:) = {'S9c same, loss at 60.7 km',@(q) cold(wnd(q,1145))};
C(end+1,:) = {'S6b double loss AB, no genset, cold plate',@(q) cold(no(lose(q,[1 2],t)))};
C(end+1,:) = {'S13 wind, 40 C, R +30 %, loss A at 60.7 km, no genset',@(q) set(set(set(cold(wnd(q,1145)),'T0',313.15),'r0',1.3*q.r0),'Tcool',313.15)};
if nargin>0, C = C(which,:); out = strrep(out,'.csv','_part.csv'); end
n = size(C,1); R = cell(n,1); T = table(); pool = []; try, pool = gcp('nocreate'); catch, end
if ~isempty(pool), F(n) = parallel.FevalFuture; for k = 1:n, F(k) = parfeval(pool,@run_case8,1,C{k,1},C{k,2}); end, end
for i = 1:n
    k = i; try, if isempty(pool), r = run_case8(C{k,1},C{k,2}); else, [k,r] = fetchNext(F); end
    catch e, fprintf('ERROR %s\n',e.message); if ~isempty(e.cause), fprintf('  %s\n',e.cause{1}.message); end, continue, end
    R{k} = struct2table(r); T = vertcat(R{:}); writetable(T,out);
    fprintf('%-46s arrived %d SOC %5.1f T %4.1f V %3.0f..%3.0f I %5.1f 28V %4.1f served %6.2f grad %4.1f fuel %4.1f => %d (%.0f s)\n',r.case,r.arrived,r.soc_low,r.T_max,r.minV,r.maxV,r.cell_A,r.v28,r.served,r.gradient,r.fuel_kg,r.pass,r.cpu_s);
end
end
function q = set(q,f,v), q.(f) = v; end
function q = lose(q,k,t), q.tLoss(k) = t; end
function q = short(q,k,t), q.tShort(k) = t; q.tLoss(k) = t+3e-3; end
