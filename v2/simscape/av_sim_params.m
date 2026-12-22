function q = av_sim_params(km,lost,tLoss,corner)
% Numerical data of the 4-channel Simscape model. All physical values come from av_params.
if nargin<1, km = 100; end
if nargin<2, lost = 0; end
if nargin<3, tLoss = 1e6; end
if nargin<4, corner = [1 1 1]; end                        % C, L, R multipliers
addpath(fileparts(fileparts(mfilename('fullpath'))));
p = av_params(4); m = av_mass(p);
q.km = km; q.tLoss = 1e6*ones(1,4); if lost>0, q.tLoss(lost) = tLoss; end
q.mass = m.total; q.S = p.S; q.cd0 = p.cd0; q.k = p.k; q.etaProp = p.etaProp;
q.np = 43; q.packAh = q.np*p.cell.Ah; q.packR = 1.10*p.ns/q.np*p.cell.Rdc;
q.soc = p.soc; q.ocv = p.ns*p.ocvCell; q.r0 = corner(3)*q.packR*p.rFactor;
q.cellMass = q.np*p.ns*p.cell.kg; q.heatCap = q.cellMass*p.cell.cp;
q.feederR = corner(3)*p.feederR; q.L = corner(2)*p.L; q.C = corner(1)*.66e-3;
q.etaDrive = p.etaDrive; q.winding = (m.ratingW-p.auxW/4)*p.etaDrive/5;   % shaft W of one half winding
q.vMin = 500; q.vFull = 560;                              % local limiter, V
q.tauM = 75e-6; q.wh = 2*pi*60; q.damp = 1.5;             % local damping (H2)
q.auxHV = 1900; q.p28 = 600; q.eta28 = .93;               % [ASM] split of the 5 kW allowance
q.soc28 = [0 .1 .5 .9 1]; q.ocv28 = [22 24.5 26 27 27.5]; q.r28 = .025*ones(1,5); q.ah28 = 15; % [ASM]
P0 = av_shaft(p,m.total,60,6,0); q.u0 = P0/10;
q.soc0 = 1; Pc = (P0/p.etaDrive+p.auxW)/4; q.v0 = q.ocv(end)-2; R0 = q.packR+p.feederR;
q.v0 = (q.ocv(end)+sqrt(q.ocv(end)^2-4*R0*Pc))/2; q.i0 = Pc/q.v0; q.tStop = 6000;
q.arm = p.arm; q.feed = [p.feedL;p.feedR];
q.tSup = 1;                                               % supervisor step: 1 s in flight, .01 s in a fault window
q.h0 = 0; q.x0 = 0;                                       % initial flight state (fault window starts in flight)
q.law = 0; q.mpcFail = 1e9; q.etaDrive2 = p.etaDrive; q.Tlim = 60; q.cellCap = q.heatCap;
q.ageQ = ones(1,4); q.ageR = ones(1,4);                  % pack ageing: capacity and resistance factors
q.hc = 1800; q.vc = 75; q.gc = 6; q.wind = 0; q.turn = 0; q.hold = 0;   % cruise altitude, speed, climb rate, headwind, reserve hold (s)
q.tShort = 1e6*ones(1,4); q.Pgen = 0; q.tGen = 45; q.Vgen = 800; q.Vform = 720; q.UA = 1e-3; q.Tcool = 303.15; q.T0 = 303.15; q.Imax = p.cell.Imax;   % options of the 8 618 kg model
q.bench = 0; q.uBench = q.u0; q.stepW = 0;               % bench = 1 freezes the aircraft (H2)
end
