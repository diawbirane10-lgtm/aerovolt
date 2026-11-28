function [profile,massKg] = aerovolt_dc_mission_profile(reserveMassKg)
% Build the original ten-propulsor AeroVolt mission on the prescribed path.
% The final sample closes the time series. Demand precedes power limits.
arguments
    reserveMassKg (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative} = 0
end

% The commuter demand law already includes crew, payload and main pack.
capacityKwh = 600;
packPowerKw = 1500;
passengers = 19;
packEnergyDensityKwhPerKg = 0.22;
emptyAndSystemsMassKg = 5200;
zeroLiftDrag = 0.025;
configuration = [capacityKwh,packPowerKw,passengers,packEnergyDensityKwhPerKg, ...
    emptyAndSystemsMassKg+reserveMassKg,zeroLiftDrag];

logicFolder = fullfile(fileparts(mfilename('fullpath')),'commuter_logic');
previousPath = path;
restorePath = onCleanup(@() path(previousPath));
addpath(logicFolder,'-begin');

time = (0:2100).';
trajectory = zeros(numel(time),5);
demand = zeros(numel(time),6);
for k = 1:numel(time)
    trajectory(k,:) = mission_profile(time(k));
    demand(k,:) = aircraft_demand(trajectory(k,:),configuration);
end

profile = table(time,demand(:,6),demand(:,5),trajectory(:,2),trajectory(:,4), ...
    trajectory(:,5),trajectory(:,3),'VariableNames', ...
    {'time_s','shaft_demand_kW','thrust_required_N','airspeed_mps','altitude_m', ...
    'distance_km','climb_rate_mps'});
massKg = demand(1,3);
end
