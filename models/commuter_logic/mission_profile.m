function phase = missionProfile(t)
% Prescribed airborne mission. Altitude is above the departure field.
if t < 300
    speed = 60;
    climb = 6;
    altitude = climb*t;
    distance = 60*t;
elseif t < 1800
    speed = 75;
    climb = 0;
    altitude = 1800;
    distance = 18000+75*(t-300);
else
    speed = 65;
    climb = -6;
    altitude = max(0,1800+climb*(t-1800));
    distance = 130500+65*(t-1800);
end
phase = [t,speed,climb,altitude,distance/1000];
end
