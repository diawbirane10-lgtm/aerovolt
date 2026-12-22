function [P,phase] = av_profile(p,mass,km)
% Shaft power demand (W) at 1 s on the prescribed AeroVolt mission.
if nargin<3, km = 150; end
tCruise = (km*1000-300*60-300*65)/75;
t = (0:round(600+tCruise)).';
P = zeros(size(t)); phase = zeros(size(t));
for i = 1:numel(t)
    if t(i)<300, v=60; c=6; h=6*t(i); phase(i)=1;
    elseif t(i)<300+tCruise, v=75; c=0; h=1800; phase(i)=2;
    else, v=65; c=-6; h=max(0,1800-6*(t(i)-300-tCruise)); phase(i)=3; end
    P(i) = av_shaft(p,mass,v,c,h);
end
end
