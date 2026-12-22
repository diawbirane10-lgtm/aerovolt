function T = run_damping_design()
% C1: optimised local compensator against the fixed high-pass, same lag, same H2 criterion, same corners.
% Compensator on the measured voltage: gain * s/(s+w1) * (T1 s+1)/(T2 s+1). Fixed law: gain 1.5, w1 = 60 Hz, no lead.
here = fileparts(mfilename('fullpath')); q = av_sim_params(); p = av_params(4);
Pr = 2*q.winding*10/q.etaDrive; ops = [Pr/4+1250 .9;Pr/4+1250 .3;(7.361e5/.94+5e3)/3 .1;Pr/4+1250 .1]; %#ok<NASGU>
corner = 1+.2*(2*dec2bin(0:7)-97);                          % all +-20 % combinations of C, L, R
fix = [1.5 2*pi*60 0 1e-6];
[m0,d0] = margins(fix); c0 = minC(fix); best = fix; cb = c0; rng('default'); rng(3);
for k = 1:12
    x0 = log([1.5 2*pi*60 1e-4 2e-5].*exp(.7*randn(1,4)));
    [x,f] = fminsearch(@(x) cost(x),x0,optimset('MaxFunEvals',140,'Display','off')); if f<cb, cb = f; best = exp(x); end
end
[m1,d1] = margins(best);
T = table(["fixed high-pass";"optimised compensator"],[c0;cb],[fix(1);best(1)],[fix(2);best(2)]/2/pi,[fix(3);best(3)]*1e6,[fix(4);best(4)]*1e6,[m0;m1],[d0;d1], ...
    'VariableNames',{'law','min_C_mF_per_channel','gain','highpass_Hz','lead_us','lag_us','worst_pole_at_0p66mF','disk_margin_at_0p66mF'});
T.capacitance_saved_pct = 100*(1-T.min_C_mF_per_channel/c0); T.retained = [true;T.capacitance_saved_pct(2)>=20 && d1>=.8*d0]; if T.retained(2), T.retained(1) = false; end
writetable(T,fullfile(here,'results','sim_C1_damping.csv')); disp(T)
    function f = cost(x)
        y = exp(x); if y(1)>4 || y(4)<1e-5 || y(3)>2e-3, f = 10+sum(abs(x)); return, end   % bounded gain and realisable lag
        f = minC(y);
    end
    function C = minC(y)
        lo = .01; hi = 3; if worst(y,hi)>=-20, C = 9; return, end
        for it = 1:14, C = sqrt(lo*hi); if worst(y,C)<-20, hi = C; else, lo = C; end, end, C = hi;
    end
    function [a,d] = margins(y)
        a = worst(y,.66); d = inf; for o = 1:4, [~,g,V] = loop(y,.66,ops(o,:),[1 1 1]); dm = diskmargin(g); d = min(d,dm.DiskMargin); end %#ok<NASGU>
    end
    function a = worst(y,C)
        a = -inf; for o = 1:4, for c = 1:8, A = loop(y,C,ops(o,:),corner(c,:)); a = max(a,max(real(eig(A)))); end, end
    end
    function [A,g,V] = loop(y,C,op,cr)
        [V,~,~,R] = av_bus(p,op(2),op(1)); R = R*cr(3); L = p.L*cr(2); C = C*1e-3*cr(1); gl = op(1)/V^2; G = y(1)*gl;
        % states iL, v, measured v, high-pass memory z, lead state e
        w1 = y(2); t1 = max(y(3),0); t2 = y(4); r = t1/t2;                    % (t1 s+1)/(t2 s+1) = r+(1-r)/(t2 s+1)
        A0 = [-R/L -1/L 0 0 0;1/C gl/C 0 0 0;0 1/75e-6 -1/75e-6 0 0;0 0 w1 -w1 0;0 0 1/t2 -1/t2 -1/t2];
        K = G*[0 0 r -r (1-r)]; B = [0;-1/C;0;0;0]; A = A0+B*K;
        if nargout>1, g = ss(A0,B,-K,0); end
    end
end
