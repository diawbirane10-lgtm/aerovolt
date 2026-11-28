function [metrics,nextSoc] = aeroVoltMissionPowerStep(demand,soc,cfg,map)
% Average-power mission step linked to the common dynamometer measurements.
% cfg = [Ah, battery ohm, terminal limit W, reserve SOC, rated channels, dt s, link margin V].
% map = [shaft W, motor-drive loss W, cable W, inverter W, rectifier W,
%        auxiliary W, auxiliary converter W, link-to-pack voltage ratio, pack V].
shaftDemand = demand(1);
units = cfg(5);
r = cfg(2);
dt = cfg(6);
marginV = cfg(7);
beta = (1-.75*900/855)/(1-.75);
openVoltage = 900*soc/(1-beta*(1-soc));
energyCurrent = max(0,(soc-cfg(4))*cfg(1)*3600/dt);
packPowerLimit = min(cfg(3),.99*openVoltage^2/(4*r));
current = min(energyCurrent,2*packPowerLimit/(openVoltage+sqrt(openVoltage^2-4*r*packPowerLimit)));

% Stay on the high-voltage branch of the source/load equilibrium. If the
% pack limit binds, allocate the available terminal power to auxiliaries first.
voltage = openVoltage-r*current;
ratedShaft = feasibleShaft(shaftDemand/units,voltage,map,marginV);
need = units*sum(channelPower(ratedShaft,voltage,map));
if need<=current*voltage
    low = 0;
    high = current;
    for k = 1:25
        trial = (low+high)/2;
        v = openVoltage-r*trial;
        allowed = feasibleShaft(shaftDemand/units,v,map,marginV);
        trialNeed = units*sum(channelPower(allowed,v,map));
        if trialNeed>trial*v
            low = trial;
        else
            high = trial;
        end
    end
    current = (low+high)/2;
    voltage = openVoltage-r*current;
    ratedShaft = feasibleShaft(shaftDemand/units,voltage,map,marginV);
end

supply = current*voltage/units;
zeroLoad = channelPower(0,voltage,map);
if supply<=sum(zeroLoad)
    actual = zeroLoad*(supply/sum(zeroLoad));
else
    actual = channelPower(ratedShaft,voltage,map);
    if sum(actual)>supply+.05
        low = 0;
        high = ratedShaft;
        for k = 1:25
            trial = (low+high)/2;
            if sum(channelPower(trial,voltage,map))>supply
                high = trial;
            else
                low = trial;
            end
        end
        actual = channelPower((high+low)/2,voltage,map);
    end
end
nextSoc = max(cfg(4),soc-current*dt/(cfg(1)*3600));
distributed = sum(actual(4:7))*units;
shaft = actual(1)*units;
thrust = demand(3)*min(1,shaft/max(shaftDemand,1));
auxDemand = units*map(1,6);
link = terminalLink(actual(1),voltage,map);
metrics = [demand(2);soc;shaftDemand;shaft;demand(3);thrust;auxDemand;actual(3)*units; ...
    voltage;link;current;openVoltage*current;current*voltage;current^2*r; ...
    actual(2)*units;distributed;units*actual(4);units*(actual(5)+actual(6)); ...
    units*actual(7);current*voltage-units*sum(actual);demand(4)];
end

function shaft = feasibleShaft(request,v,map,marginV)
% The link estimate at the requested operating point makes the torque
% limiter conservative when load relief raises receiving voltage.
shaft = min(request,map(end,1));
link = terminalLink(shaft,v,map)-marginV;
ratedTorqueNm = interp1([400 500 620 950],[0 220 525 525],min(950,max(400,link)),'linear');
shaft = min(shaft,ratedTorqueNm*3000*2*pi/60);
end

function v = terminalLink(shaft,pack,map)
v = pack*interp1(map(:,1),map(:,8),shaft,'linear');
end

function power = channelPower(shaft,v,map)
parameters = interp1(map(:,1),map(:,2:9),shaft,'linear');
voltageScale = v/parameters(8);
% Measured points define losses at their own voltage. Scale only the
% voltage-driven cable and rectifier terms. Losses remain explicit.
power = [shaft parameters(1) parameters(5) parameters(2)/voltageScale^2 ...
    parameters(3) parameters(4)*voltageScale^2 parameters(6)];
end
