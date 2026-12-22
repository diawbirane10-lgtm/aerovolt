function T = run_sim_H2()
% H2 on the full 4-channel Simscape model: poles of the open network (throttle to bus voltages), worst R/L/C corner.
% The steady state does not depend on C or on the high-pass damping, so it is found once per flight point on the
% damped network, then every variant is linearised there. An unstable variant never settles in simulation.
out = fullfile(fileparts(mfilename('fullpath')),'results','sim_H2_stability.csv'); T = table();
pool = []; try, pool = gcp('nocreate'); catch, end
if ~isempty(pool), F(4) = parallel.FevalFuture; for i = 1:4, F(i) = parfeval(pool,@point,1,i); end, end
for i = 1:4, if isempty(pool), r = point(i); else, [~,r] = fetchNext(F); end, T = [T;r]; writetable(T,out); end %#ok<AGROW>
T = sortrows(T,{'C_mF','damping'},'descend'); writetable(T,out); disp(T)
end
function T = point(i)
warning('off','all'); M = 'aerovolt_4ch'; load_system(M); T = table(); w = av_sim_params(); w = w.winding; cr = 7.361e4;
io = [linio([M '/Flight and supervision'],1,'openinput') linio([M '/Option 2 - Distribution'],1,'openoutput')];
pts = {'climb top, 4 packs, 90 %',2*w*.9999,.90,0;'cruise, 4 packs, 10 %',cr,.10,0;'cruise, pack A lost, 10 %',cr,.10,1;'full power, pack A lost, 30 %',2*w*.9999,.30,1};
net = [.66 1.5;.66 0;.25 1.5;.17 1.5]; op = [];
for j = 1:4
    q = av_sim_params(100,pts{i,4},.5,[.8 1.2 .8]); q.C = .8*net(j,1)*1e-3; q.damp = net(j,2); q.bench = 1; q.uBench = pts{i,2}; q.u0 = q.uBench; q.soc0 = pts{i,3}; q.tStop = 6;
    q.v0 = interp1(q.soc,q.ocv,q.soc0)*.97; q.i0 = 10*q.uBench/q.etaDrive/4/q.v0; assignin('base','q',q);
    r = table(string(pts{i,1}),net(j,1),net(j,2),NaN,NaN,NaN,false,"",'VariableNames',{'point','C_mF','damping','max_real_electrical','frequency_Hz','n_states','pass','note'});
    try
        if isempty(op), op = findop(M,5.5); end
        s = linearize(M,op,io); e = eig(s.A); f = e(abs(e)>50); [m,k] = max(real(f));
        r.max_real_electrical = m; r.frequency_Hz = abs(imag(f(k)))/2/pi; r.n_states = numel(e); r.pass = m<-20;
    catch x, r.note = string(x.message); if ~isempty(x.cause), r.note = r.note+" | "+string(x.cause{1}.message); end, r.note = extractBefore(r.note+blanks(300),300); end
    T = [T;r]; %#ok<AGROW>
end
end
