function [T,S] = run_windows_8618(jobs)
if nargin<1, jobs = 1:7; end
% S11: windows with supervisor and generator control at 10 ms. S12: poles of the open network at the worst R, L, C corner.
% The 7 jobs are independent and use the current parallel pool when there is one.
here = fileparts(mfilename('fullpath')); T = table(); S = table(); W = struct(); pool = []; try, pool = gcp('nocreate'); catch, end
if ~isempty(pool), for j = jobs, F(j) = parfeval(pool,@job,2,j); end, end %#ok<AGROW>
for j = jobs
    if isempty(pool), [r,w] = job(j); else, [r,w] = fetchOutputs(F(j)); end, disp(r)
    if j<=3, T = [T;r]; W.(sprintf('w%d',j)) = w; else, S = [S;r]; end %#ok<AGROW>
end
if numel(jobs)<7, return, end
writetable(T,fullfile(here,'results','sim_8618_windows.csv')); save(fullfile(here,'results','sim_8618_windows.mat'),'-struct','W'); writetable(S,fullfile(here,'results','sim_8618_stability.csv'));
end
function [r,w] = job(j)
warning('off','all'); M = 'aerovolt_8618'; p = av_params(4); q0 = av_sim_params_8618(); load_system(fullfile(fileparts(mfilename('fullpath')),M)); p.S = q0.S; p.k = q0.k; Pc = av_shaft(p,q0.mass,q0.vc,0,q0.hc); w = [];
if j<=3                                                    % constant demand (law 0): the window measures the network, not the flight law
    q = q0; q.tSup = .01; q.law = 0; q.tStop = 8; q.h0 = q.hc; q.x0 = 4e4; q.u0 = Pc/10; q.soc0 = .55; q.tGen = 2;
    n = {'loss A, genset 2 s later','bus A short, genset 2 s later','loss A, no genset'}; q.tLoss(1) = 3+(j==2)*3e-3; if j==2, q.tShort(1) = 3; end, if j==3, q.Pgen = 0; end
    E = interp1(q.soc,q.ocv,q.soc0); R = q.packR+q.feederR; Pe = (Pc/q.etaDrive+p.auxW)/4; q.v0 = (E+sqrt(E^2-4*R*Pe))/2; q.i0 = Pe/q.v0;
    assignin('base','q',q); o = sim(M); t = o.vi.time; y = o.vi.signals.values; a = t>2.9; P = sum(y(:,2:4).*y(:,6:8),2);
    b = t>3 & t<4.9; Pf = mean(P(t>4.5 & t<4.9)); P0 = mean(P(t>2 & t<2.9)); k = find(b & abs(P-Pf)>max(.05*abs(Pf-P0),.01*Pf),1,'last'); ts = 0; if ~isempty(k), ts = 1e3*(t(k)-3); end
    r = table(string(n{j}),min(min(y(a,2:4))),max(max(y(a,2:4))),max(abs(y(a,5))),y(end,1),ts,min(min(o.v28.signals.values(o.v28.time>2.9,:))),max(sum(o.pgen.signals.values,2))/1e3, ...
        'VariableNames',{'window','minV_live','maxV_live','peak_I_faulted_A','V_busA_end','settle_ms','min28V','genset_kW'});
    r.pass = r.minV_live>=560 && r.maxV_live<=1000 && ts<=1000 && r.min28V>=22; w = struct('t',t,'y',y,'g',o.pgen); return
end
io = [linio([M '/Flight and supervision'],1,'openinput') linio([M '/Option 2 - Distribution'],1,'openoutput')];
pts = {'climb, 4 packs, 95 %',q0.climbW/10,.95,0,0;'cruise, 4 packs, 20 %',Pc/10,.20,0,0;'full power, pack A lost, 30 %',2*q0.winding*.9999,.30,1,0;'cruise, pack A lost, genset on, 20 %',Pc/10,.20,1,1}; i = j-3;
q = av_sim_params_8618([.8 1.2 .8]); q.bench = 1; q.uBench = pts{i,2}; q.u0 = q.uBench; q.soc0 = pts{i,3}; q.tStop = 8; q.v0 = interp1(q.soc,q.ocv,q.soc0)*.97; q.i0 = 10*q.uBench/q.etaDrive/4/q.v0;
if pts{i,4}, q.tLoss(1) = .5; end, if pts{i,5}, q.tGen = 1; else, q.Pgen = 0; end
assignin('base','q',q); r = table(string(pts{i,1}),NaN,NaN,false,"",'VariableNames',{'point','max_real_electrical','frequency_Hz','pass','note'});
try, op = findop(M,5.5); s = linearize(M,op,io); e = eig(s.A); f = e(abs(e)>50); [m,k] = max(real(f)); r.max_real_electrical = m; r.frequency_Hz = abs(imag(f(k)))/2/pi; r.pass = m<-20;
catch x, r.note = string(x.message); end
end
