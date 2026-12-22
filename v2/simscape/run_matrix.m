function T = run_matrix(name,cases)
% Runs cases [law km lost tLoss mpcFail] and stores the CSV as soon as each flight is known.
% Uses the workers of the current parallel pool when there is one, otherwise runs one after the other.
out = fullfile(fileparts(mfilename('fullpath')),'results',[name '.csv']); n = size(cases,1); R = cell(n,1); T = table();
pool = []; try, pool = gcp('nocreate'); catch, end
if ~isempty(pool), F(n) = parallel.FevalFuture; for k = 1:n, F(k) = parfeval(pool,@one,1,cases(k,:)); end, end
for i = 1:n
    k = i;
    try
        if isempty(pool), r = one(cases(k,:)); else, [k,r] = fetchNext(F); end
    catch e
        fprintf('ERROR %s\n',e.message); if ~isempty(e.cause), fprintf('  %s\n',e.cause{1}.message); end, continue
    end
    R{k} = struct2table(r); T = vertcat(R{:}); writetable(T,out);
    fprintf('%s law%d %3.0f km loss %d at %4.0f s | arrived %d h %3.0f SOClow %5.1f %% T %4.1f C served %6.2f/%6.2f %% V>=%3.0f I<=%4.1f A 28V>=%4.1f grad %4.1f margin %5.1f km motor %4.1f kW fb %d => %d (%.0f s)\n',name, ...
        r.law,r.km,r.lost,r.tLoss,r.arrived,r.hEnd,r.socLow,r.T,r.served,r.servedAfter,r.minV,r.cellA,r.v28,r.grad,r.margin,r.minMotorKW,r.fallback,r.pass,r.cpu);
end
end
function r = one(c)
warning('off','all'); c(end+1:6) = 0; r = run_av_case(c(2),c(3),c(4),@(q) edit(q,c));
end
function q = edit(q,c)                                       % column 6: aged pack (capacity -15 %, resistance +30 %)
q.law = c(1); q.mpcFail = c(5); if c(6)>0, q.ageQ(c(6)) = .85; q.ageR(c(6)) = 1.30; end
end
