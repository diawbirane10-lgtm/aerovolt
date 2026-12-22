function q = av_sim_params_8618(corner)
% Data of the retained 8 618 kg architecture: four 214s10p SA88 packs and a 300 kW standby turbogenerator.
if nargin<1, corner = [1 1 1]; end                        % C, L, R multipliers
here = fileparts(mfilename('fullpath')); addpath(here,fileparts(here),fullfile(fileparts(here),'simscape'));
q = av_sim_params(100,0,1e6,corner); p = av_params(4); c = cells_8618(); c = c(4);
q.mass = 8618; q.S = 41; q.k = 1/(pi*11.8*.80); q.hc = 900; q.vc = 70; q.gc = 4; q.law = 2; q.turn = 1;
q.np = 10; q.packAh = q.np*c.Ah; q.packR = 1.10*214/q.np*c.Rdc; q.r0 = corner(3)*q.packR*p.rFactor; q.ocv = 214*c.ocv; q.Imax = c.Imax;
q.cellMass = q.np*214*c.kg; q.heatCap = q.cellMass*p.cell.cp; q.cellCap = q.heatCap;
p.S = q.S; p.k = q.k; q.climbW = max(av_shaft(p,q.mass,60,q.gc,0),av_shaft(p,q.mass,60,q.gc,q.hc));
rate = max((q.climbW/p.etaDrive+p.auxW)/4,(av_shaft(p,q.mass,60,1.2,q.hc)/p.etaDrive+1240)/3);   % healthy climb, or 2 % gradient on three packs
q.winding = (rate-p.auxW/4)*p.etaDrive/5; q.ratingW = rate; q.Pgen = 300e3; q.u0 = av_shaft(p,q.mass,60,q.gc,0)/10;
E = q.ocv(end); Pc = (10*q.u0/q.etaDrive+p.auxW)/4; q.v0 = (E+sqrt(E^2-4*(q.packR+q.feederR)*Pc))/2; q.i0 = Pc/q.v0;
q.tStop = 9000;
end
