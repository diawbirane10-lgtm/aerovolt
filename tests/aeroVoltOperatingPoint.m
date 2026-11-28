function [V,E] = aeroVoltOperatingPoint(soc,powerW,resistanceOhm)
% Local DC equilibrium on the upper-voltage branch of the AeroVolt battery.
beta = (1-.75*900/855)/(1-.75);
E = 900.*soc./(1-beta.*(1-soc));
discriminant = E.^2-4.*resistanceOhm.*powerW;
assert(all(discriminant>0,'all'),'No regular upper-voltage equilibrium.');
V = (E+sqrt(discriminant))/2;
end
