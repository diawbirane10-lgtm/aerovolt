function T = run_H2_stability(out)
% H2: every bus stays damped over the whole flight, healthy and after a pack loss, using
% local measurements only. Criterion (fixed before running): max real eigenvalue < -20 1/s
% at the worst corner C-20 %, L+20 %, R-20 %, constant-power loads, 75 us measurement lag.
T = [];
for N = [1 2 3 4 5 6]
    p = av_params(N); m = av_mass(p); P = av_profile(p,m.total);
    s = 1; S = zeros(size(P)); 
    for i = 1:numel(P)
        S(i) = s; [~,I] = av_bus(p,s,(P(i)/p.etaDrive+p.auxW)/N); s = s-I/3600/p.packAh;
    end
    % operating points: healthy mission, and the same demand capped at channel rating after a loss
    k = 1:10:numel(P); el = P(k)/p.etaDrive+p.auxW;
    cases = {el/N, S(k)};
    if N>1, cases(2,:) = {min(m.ratingW,el/(N-1)), max(.10,S(k)-.10)}; end
    need = zeros(1,2); need(:) = NaN; needD = need;
    for c = 1:size(cases,1)
        need(c)  = fzeroC(p,cases{c,1},cases{c,2},0);
        needD(c) = fzeroC(p,cases{c,1},cases{c,2},1);
    end
    T = [T;N need(1) need(2) N*max(need) needD(1) needD(2) N*max(needD) 100*(1-max(needD)/max(need))];
end
head = 'N,passive_C_healthy_mF,passive_C_postfault_mF,passive_C_installed_mF,damped_C_healthy_mF,damped_C_postfault_mF,damped_C_installed_mF,capacitance_saved_pct';
av_csv(fullfile(out,'H2_stability.csv'),head,T);
end

function C = fzeroC(p,Pel,soc,damped)
lo = .005e-3; hi = 60e-3;
for it = 1:40
    C = sqrt(lo*hi); if worst(p,Pel,soc,C,damped)<-20, hi = C; else, lo = C; end
end
C = hi*1e3;
end

function a = worst(p,Pel,soc,C,damped)
% states: iL, v, measured v, high-pass memory. Relief conductance G acts on the drive demand.
[V,~,~,R] = av_bus(p,soc,Pel); R = .8*R; L = 1.2*p.L; C = .8*C; tau = 75e-6; wh = 2*pi*60;
a = -inf;
for i = 1:5:numel(V)
    g = Pel(i)/V(i)^2; G = damped*1.5*g;           % relief limited to small-signal 1.5x load slope
    A = [-R(i)/L -1/L 0 0; 1/C g/C -G/C G/C; 0 1/tau -1/tau 0; 0 0 wh -wh];
    a = max(a,max(real(eig(A))));
end
end
