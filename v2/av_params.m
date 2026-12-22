function p = av_params(N)
% AEROVOLT v2 - single source of assumptions for the N-channel HVDC study.
% Tags: [DS] datasheet, [REPO] AeroVolt reference model, [ASM] study assumption.
if nargin<1, N = 4; end
p.N = N;
% --- cell: Molicel INR21700-P45B
p.cell.Ah = 4.5;  p.cell.Wh = 16.2;  p.cell.kg = 0.070;   % [DS]
p.cell.Rdc = 0.015;                                       % [DS] 50 % SOC
p.cell.Imax = 45;  p.cell.Tmax = 80;                      % [DS] continuous, cut-off
p.cell.cp = 1000;                                         % [ASM] J/kg/K
p.soc = [0 .05 .10 .20 .30 .40 .50 .60 .70 .80 .90 1];
p.ocvCell = [3.00 3.33 3.45 3.55 3.62 3.67 3.74 3.84 3.94 4.03 4.11 4.20]; % [ASM] typical NMC/graphite
p.rFactor = [2.5 1.8 1.4 1.15 1.05 1 1 1 1 1 1 1];        % [ASM] rise at low SOC
% --- packs: same installed energy for every N
p.energyWh = 600e3;                                       % [REPO]
p.ns = 214;                                               % 900 V fully charged
p.np = p.energyWh/(N*p.ns*p.cell.Wh);                       % fractional on purpose: equal energy for every N
p.packAh = p.np*p.cell.Ah;
p.packR = 1.10*p.ns/p.np*p.cell.Rdc;                      % [ASM] +10 % interconnects
p.cellsMass = N*p.ns*p.np*p.cell.kg;
p.ctp = 0.72;                                             % [ASM] cell-to-pack mass fraction
p.socReserve = .20;  p.socEmergency = .10;                % [REPO] / [ASM]
% --- aircraft [REPO]
p.fixedMass = 5200+2*95+19*100;
p.S = 42; p.cd0 = .025; p.k = .050; p.etaProp = .82; p.g = 9.80665;
p.etaDrive = .94; p.auxW = 5000;
% --- one HVDC channel
p.feederR = .006; p.L = 50e-6;                            % [REPO] common + branch values
p.routeM = 15; p.J = 3.0e6; p.wireFactor = 1.45;          % [ASM] A/m2, [REPO]
p.hardwareKg = 20;                                        % [ASM] per channel: contactors, fuse, precharge, BMS, brackets
p.motors = 10;
% dual-winding motors, inner to outer. 1..4 = pack A..D
p.feedL = [1 2;1 2;1 3;2 4;3 4];
p.feedR = [3 4;1 4;2 3;2 3;1 4];
p.arm = [2.5 4 5.5 7 8.5];                                % [ASM] m
end
