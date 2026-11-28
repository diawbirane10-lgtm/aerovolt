function p = aerovolt_distribution_settings()
% Common assumptions for a single traction and avionics feeder.
p.routeM = 30;
p.localACRouteM = 2;
p.copperAreaM2 = 100e-6;
p.copperOhmM = 1.7241e-8;
p.copperDensityKgM3 = 8960;
p.installedWireFactor = 1.45;
p.acVoltageLLV = 480;
p.acFrequencyHz = 400;
p.inverterFixedLossW = 300;
p.rectifierFixedLossW = 25;
p.stopSec = .055;
p.averageStartSec = .025;
p.averageEndSec = .050;
p.loadsW = [50000;100000;150000];
end
