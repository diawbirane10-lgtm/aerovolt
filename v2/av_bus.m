function [V,I,E,R] = av_bus(p,soc,Pel)
% Upper-voltage equilibrium of one channel: pack + feeder feeding constant power.
E = p.ns*interp1(p.soc,p.ocvCell,soc);
R = p.packR*interp1(p.soc,p.rFactor,soc)+p.feederR;
d = E.^2-4*R.*Pel;
V = NaN(size(d)); ok = d>0;
V(ok) = (E(ok)+sqrt(d(ok)))/2;
I = Pel./V;
end
