function T = run_H1_pack_loss(out,km,Ns)
% H1: after losing one pack the aircraft keeps cruise power and can reach an airfield.
% Acceptance criteria (fixed before running):
%  a) shaft available >= cruise demand      b) >= 2 % climb gradient, sea level
%  c) no motor stopped                      d) destination or departure reachable with SOC >= 10 %
%  e) cell current <= 45 A                  f) adiabatic cell temperature <= 60 C from 30 C
if nargin<2, km = 150; end
if nargin<3, Ns = 1:6; end
T = [];
for N = Ns
    p = av_params(N); m = av_mass(p); P = av_profile(p,m.total,km);
    n = numel(P); soc = ones(n+1,1); heat = 0;
    for i = 1:n
        [~,I,~,R] = av_bus(p,soc(i),(P(i)/p.etaDrive+p.auxW)/N);
        soc(i+1) = soc(i)-I/3600/p.packAh; heat = heat+I^2*(R-p.feederR);
    end
    dT = heat/(p.cellsMass/N*p.cell.cp);
    if N==1
        row = [N m.total p.np m.ratingW/1e3 0 0 NaN NaN dT soc(end) 0]; T = [T;row]; continue
    end
    avail = ((N-1)*m.ratingW-p.auxW)*p.etaDrive;
    roc = 0; for c = 0:.01:8, if av_shaft(p,m.total,60,c,0)<=avail, roc = c; end, end
    % worst cruise instant: nearest of destination / departure
    margin = inf; hot = 0; imax = 0;
    for t0 = 300:20:(n-301)
        flown = 18+.075*(t0-300); goal = min(flown,km-flown);
        s = soc(t0+1); d = 0; q = 0; load = m.cruiseW/(N-1);
        while s>p.socEmergency
            [~,I,~,R] = av_bus(p,s,load);
            if isnan(I), break, end
            s = s-10*I/3600/p.packAh; d = d+.75; q = q+10*I^2*(R-p.feederR); imax = max(imax,I/p.np);
            if d>=goal, break, end
        end
        reach = d; % continue to measure the margin beyond the goal
        while s>p.socEmergency
            [~,I] = av_bus(p,s,load); if isnan(I), break, end
            s = s-10*I/3600/p.packAh; reach = reach+.75;
        end
        margin = min(margin,reach-goal); hot = max(hot,q/(p.cellsMass/N*p.cell.cp));
    end
    pass = avail>=m.cruiseW*p.etaDrive-p.auxW && roc/60>=.02 && margin>=0 && imax<=p.cell.Imax && 30+dT+hot<=60;
    T = [T;N m.total p.np m.ratingW/1e3 avail/1e3 100*roc/60 margin imax dT+hot soc(end) pass];
end
head = 'N,mass_kg,cells_parallel,channel_rating_kW,shaft_after_loss_kW,climb_gradient_pct,range_margin_km,cell_current_A,cell_heating_K,end_soc_healthy,pass';
if ~isempty(out), av_csv(fullfile(out,sprintf('H1_pack_loss_%dkm.csv',km)),head,T); end
end
