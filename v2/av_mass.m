function m = av_mass(p)
% Aircraft mass closure: battery with pack overhead, post-fault feeders, channel hardware.
% Channel rating covers healthy climb and one-pack-out 2 % climb gradient.
m.battery = p.cellsMass/p.ctp;
m.total = p.fixedMass+m.battery;
for it = 1:20
    climb = max(av_shaft(p,m.total,60,6,0),av_shaft(p,m.total,60,6,1800))/p.etaDrive+p.auxW;   % top of climb governs (found in Simscape)
    oei = av_shaft(p,m.total,60,.02*60,0)/p.etaDrive+p.auxW;
    cruise = av_shaft(p,m.total,75,0,1800)/p.etaDrive+p.auxW;
    if p.N>1, m.ratingW = max(climb/p.N,max(oei,cruise)/(p.N-1)); else, m.ratingW = climb; end
    m.amps = m.ratingW/av_bus(p,.30,m.ratingW);
    m.copper = 8960*2*p.routeM*p.wireFactor*p.N*m.amps/p.J;
    m.hardware = p.N*p.hardwareKg;
    m.total = p.fixedMass+m.battery+m.copper+m.hardware;
end
m.climbW = climb; m.oeiW = oei; m.cruiseW = cruise;
end
