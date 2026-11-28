function [plant,p] = aeroVoltTwoNodePlant(p)
% Linearize the six electrical states at the high-voltage equilibrium.
arguments
    p.soc (1,1) double = 1
    p.powerW (1,2) double = [500e3 500e3]
    p.capF (1,3) double = [2 1 1]*1e-3
    p.indH (1,3) double = [40 10 10]*1e-6
    p.wireOhm (1,3) double = [6 4 4]*1e-3
    p.delay (1,1) double = 1
end
p.packOhm = .015;
[~,p.ocv] = aeroVoltOperatingPoint(p.soc,0,0);
R = p.wireOhm + [p.packOhm 0 0];
L = p.indH;
C = p.capF;
localV = @(busV) (busV+sqrt(busV.^2-4*R(2:3).*p.powerW))/2;
p.v0 = fzero(@(v) v+R(1)*sum(p.powerW./localV(v))-p.ocv,[.75*p.ocv,p.ocv]);
p.vLocal = localV(p.v0);
p.iLocal = p.powerW./p.vLocal;
p.i0 = sum(p.iLocal);
incidence = [-1 0 0; 1 -1 0; 1 0 -1];
A = [-diag(R./L), diag(1./L)*incidence; ...
    -diag(1./C)*incidence.', diag([0 p.powerW./(C(2:3).*p.vLocal.^2)])];
B = [zeros(4,2); diag(1./C(2:3))];
Cv = [zeros(2,4) eye(2)];
p.Ts = 25e-6;
p.washout = exp(-p.Ts*2*pi*60);
p.limitFraction = .05;
p.pulseStart = .003;
p.pulseEnd = .00324;
p.stopTime = .024;
p.openPoles = eig(A);
electrical = c2d(ss(A,B,Cv,zeros(2)),p.Ts,'zoh');
a = p.washout;
washout = ss(a*eye(2),(1-a)*eye(2),-eye(2),eye(2),p.Ts);
z = tf('z',p.Ts);
sensor = ss(blkdiag(z^(-p.delay),z^(-p.delay)));
plant = sensor*electrical*washout;
end
