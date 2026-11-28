function p = aerovolt_drive_settings()
% Synthetic envelope shared by all three dynamometer benches.
p.speedRpm = 3000;
p.speedRadSec = p.speedRpm*2*pi/60;
p.referencePowerW = 100000;
p.efficiencyPct = 94;
p.rectifierFixedLossW = 300;
p.envelopeVoltageV = [400 500 620 950];
p.envelopeSpeedRpm = [0 3000 6000];
p.envelopeTorqueNm = [0 220 525 525; 0 220 525 525; 0 110 262.5 262.5];
p.torqueTimeSec = .003;
p.stopSec = .065;
p.averageStartSec = .04;
p.averageEndSec = .06;
end
