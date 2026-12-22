function [T,mc] = run_H3_tradeoff(out)
% H3: DC stays the best network once protection and converter mass are counted.
% Criterion (fixed before running): lowest source energy at equal service in >= 90 % of
% 4000 draws of uncertain mass and loss data. Mass data are ranges, not supplier values.
names = {'dc','ac','mixed'}; T = [];
for N = 1:6
    p = av_params(N); m = av_mass(p);
    base = energyFor(p,m.total); up = energyFor(p,m.total+200); slope = (up-base)/200;
    T = [T;N m.total base slope m.copper m.hardware];
end
av_csv(fullfile(out,'H3_segmentation_cost.csv'),'N,mass_kg,source_energy_kWh,kWh_per_kg,copper_kg,hardware_kg',T);
p = av_params(4); m = av_mass(p); slope = T(4,4); base = T(4,3); Pk = 4*m.ratingW/1e3;
rand('seed',7); n = 4000; u = @(a,b) a+(b-a)*rand(n,1);
% extra energy at equal mass from the repository comparison with a Li-ion curve (600 V AC)
dE = [zeros(n,1) u(3.0,5.5) u(2.4,4.4)];
prot = [u(8,30) u(3,10) u(5,18)]*4;                 % kg per channel, protection only
inv = Pk./u(10,25); rec = Pk./u(12,30);             % kW/kg ranges
conv = [zeros(n,1) inv+rec .5*(inv+rec)];           % source inverter + rectifier; mixed feeds half by AC
E = base+dE+slope*(prot+conv);
[~,w] = min(E,[],2); mc = [mean(w==1) mean(w==2) mean(w==3)]*100;
even = median((dE(:,2)+slope*conv(:,2))/slope);
av_csv(fullfile(out,'H3_network_choice.csv'),'dc_best_pct,ac_best_pct,mixed_best_pct,median_extra_protection_kg_that_reverses_dc_vs_ac',[mc even]);
end
function E = energyFor(p,mass)
P = av_profile(p,mass); s = 1; E = 0;
for i = 1:numel(P)
    [~,I,Eo] = av_bus(p,s,(P(i)/p.etaDrive+p.auxW)/p.N); s = s-I/3600/p.packAh; E = E+Eo*I*p.N/3.6e6;
end
end
