function fig = view_aerovolt_mission3d(snapshot_s,varargin)
% Show the conceptual aero-electric layout and replay measured Simulink logs.
arguments
    snapshot_s (1,1) double {mustBeFinite,mustBeNonnegative} = 1700
end
arguments (Repeating)
    varargin
end
root = fileparts(mfilename('fullpath'));
file = fullfile(root,'results','aerovolt_comparable_mission_trace.csv');
assert(isfile(file),'Run tests/run_aerovolt_comparable_mission.m to generate the flight traces.');
data = readtable(file,'TextType','string');
data = data(data.scenario=="ref_150km",:);
kinds = ["dc","ac","mixed"];
colors = [.03 .43 .50; .72 .30 .18; .31 .34 .67];
ink = [.09 .17 .23];
shell = [.72 .82 .87];
wire = [.03 .51 .61];
amber = [.92 .52 .18];
paper = [1 1 1];
traces = cell(1,3);
shaft = nan(1,3);
for k=1:numel(kinds)
    x = data(data.topology==kinds(k),:);
    assert(~isempty(x) && any(x.time_s==snapshot_s),'Choose an integer mission time from 0 to 2100 s.');
    traces{k} = x;
    shaft(k) = x.shaft_delivered_W(x.time_s==snapshot_s)/1000;
end
dc = traces{1};
at = dc.time_s==snapshot_s;
fig = figure('Name','AeroVolt | electrical architecture in 3D','NumberTitle','off', ...
    'Color',paper,'Position',[70 100 1360 685],varargin{:});
layout = tiledlayout(fig,2,3,'Padding','compact','TileSpacing','compact');
title(layout,'AeroVolt electrical architecture','FontName','Arial','FontWeight','bold','FontSize',19,'Color',ink);
subtitle(layout,sprintf('150 km reference mission · snapshot at %.0f s · concept geometry',snapshot_s), ...
    'FontName','Arial','FontSize',11,'Color',ink);
scene = nexttile(layout,1,[2 2]);
hold(scene,'on');
x = linspace(-10,10.1,71);
theta = linspace(0,2*pi,54);
r = interp1([-10 -9 -7.2 -4.9 3.9 6.1 8.2 9.5 10.1], ...
    [.025 .42 .82 1.14 1.22 1.10 .81 .45 .025],x,'pchip').';
surf(scene, repmat(x.',1,numel(theta)),r*cos(theta),1.15*r*sin(theta), ...
    'FaceColor',shell,'EdgeColor','none','FaceAlpha',.29,'FaceLighting','gouraud');
for side = [-1 1]
    skin(scene,[3.0 1.07 .03; -.45 11.1 .63; -2.25 11.1 .62; -2.50 1.07 .03] .* [1 side 1], ...
        [.74 .81 .86],.24);
    skin(scene,[-6.95 0 1.5; -8.6 4 2.0; -9.7 4 2.0; -9.6 0 1.50] .* [1 side 1], ...
        [.71 .79 .85],.16);
    wingY = [2.05 3.9 5.65 7.4 9.15];
    wingX = 2.95-.29*wingY;
    for index=1:numel(wingY)
        engine(scene,wingX(index),side*wingY(index),.43+.033*wingY(index),shell);
    end
    plot3(scene,[.5 .5 wingX(end)],[0 side*1.55 side*wingY(end)],[.2 .36 .73], ...
        'Color',wire,'LineWidth',2.8);
    scatter3(scene,wingX,side*wingY,.47+.033*wingY,41,'MarkerFaceColor',wire, ...
        'MarkerEdgeColor',paper,'LineWidth',1.1);
end
skin(scene,[-6.5 0 .84; -8.3 0 4.1; -9.30 0 4.1; -9.6 0 .8], ...
    [.69 .78 .85],.20,[0 .12 0]);
box3(scene,[-2.9 -.60 -.50],[-.45 .60 .36],amber);
box3(scene,[4.6 -.50 -.38],[5.45 .50 .33],[.83 .36 .18]);
plot3(scene,[-.45 .5],[0 0],[.16 .20],'Color',wire,'LineWidth',3);
plot3(scene,[.5 4.8],[0 0],[.20 .23],'Color',[.80 .32 .13],'LineWidth',2);
scatter3(scene,.5,0,.20,78,'MarkerFaceColor',wire,'MarkerEdgeColor',paper);
annotation(fig,'textbox',[.035 .777 .28 .075],'String', ...
    sprintf('900 V pack   |   SOC %.1f%%',100*dc.pack_soc(at)), ...
    'EdgeColor','none','FontName','Arial','FontWeight','bold','FontSize',12,'Color',ink);
annotation(fig,'textbox',[.035 .076 .57 .07],'String', ...
    sprintf('DC traction %.0f kW at shaft   |   Essential 28 V load %.2f kW', ...
    shaft(1),dc.essential_delivered_W(at)/1000), ...
    'EdgeColor','none','FontName','Arial','FontWeight','bold','FontSize',11,'Color',ink);
axis(scene,'equal');
axis(scene,[-11.8 11.8 -12.6 12.6 -2 4.8]);
axis(scene,'off');
view(scene,[-41 33]);
camlight(scene,'headlight');
material(scene,'dull');

a = nexttile(layout,3);
hold(a,'on');
a.ColorOrder = colors;
for k=1:3
    plot(a,traces{k}.time_s/60,traces{k}.shaft_delivered_W/1000,'Color',colors(k,:),'LineWidth',1.45);
end
plot(a,dc.time_s/60,dc.shaft_demand_W/1000,'--','Color',ink,'LineWidth',.9);
xline(a,snapshot_s/60,':','Color',ink,'HandleVisibility','off');
legend(a,{'DC','AC 480 V','Mixed 480 V','Demand'},'Location','northoutside','NumColumns',4,'Box','off');
title(a,'Delivered propulsion','Color',ink);
ylabel(a,'Shaft power (kW)');
style(a);

b = nexttile(layout,6);
hold(b,'on');
for k=1:3
    plot(b,traces{k}.time_s/60,100*traces{k}.pack_soc,'Color',colors(k,:),'LineWidth',1.45);
end
yline(b,20,'--','Reserve floor','Color',ink,'LabelHorizontalAlignment','left');
xline(b,snapshot_s/60,':','Color',ink);
title(b,'Battery state of charge','Color',ink);
xlabel(b,'Mission time (min)');
ylabel(b,'State of charge (%)');
ylim(b,[15 104]);
style(b);
rotate3d(scene,'on');
end

function style(a)
a.FontName = 'Arial';
a.FontSize = 10;
a.GridAlpha = .13;
a.Box = 'off';
grid(a,'on');
xlim(a,[0 35]);
end

function skin(ax,v,c,thickness,offset)
if nargin<5, offset = [0 0 thickness]; end
verts = [v;v+offset];
faces = [1 2 3 4;5 8 7 6;1 5 6 2;2 6 7 3;3 7 8 4;4 8 5 1];
patch(ax,'Vertices',verts,'Faces',faces,'FaceColor',c,'EdgeColor','none','FaceLighting','gouraud');
end

function box3(ax,corner,opposite,c)
v = [corner;opposite(1) corner(2:3);opposite(1:2) corner(3);corner(1) opposite(2) corner(3)];
skin(ax,v,c,opposite(3)-corner(3));
end

function engine(ax,cx,cy,cz,shell)
angle = linspace(0,2*pi,30);
station = [-.57 -.45 .36 .52];
radius = [.25 .33 .33 .285].';
surf(ax,repmat(cx+station.',1,numel(angle)),cy+radius*cos(angle),cz+radius*sin(angle), ...
    'FaceColor',shell,'EdgeColor','none','FaceLighting','gouraud');
plot3(ax,repmat(cx+.52,size(angle)),cy+.285*cos(angle),cz+.285*sin(angle), ...
    'Color',[.24 .34 .40],'LineWidth',.8);
end
