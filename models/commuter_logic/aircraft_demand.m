function demand = aircraftDemand(phase,configuration)
% Original point-performance model using a parabolic drag polar.
g = 9.80665;
speed = phase(2);
climb = phase(3);
rho = 1.225*(1-2.25577e-5*phase(4))^4.25588;
mass = configuration(5) + 2*95 + 100*configuration(3) ...
    + configuration(1)/configuration(4);
wingArea = 42;
lift = mass*g*sqrt(1-(climb/speed)^2);
dynamicPressure = 0.5*rho*speed^2;
drag = dynamicPressure*wingArea*configuration(6) ...
    + 0.050*lift^2/(dynamicPressure*wingArea);
requiredThrust = max(0,drag+mass*g*climb/speed);
shaftDemandKw = requiredThrust*speed/0.82/1000;
demand = [phase(1),phase(5),mass,speed,requiredThrust,shaftDemandKw];
end
