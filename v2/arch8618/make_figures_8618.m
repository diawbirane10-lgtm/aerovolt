function make_figures_8618()
% Figures of the 8 618 kg architecture from the stored tables, plus the schematic. All data are simulated.
here = fileparts(mfilename('fullpath')); fg = fullfile(here,'figures'); if ~exist(fg,'dir'), mkdir(fg); end
grey = [.4 .4 .4]; C = [37 125 224;244 114 48;0 184 148;242 166 0]/255; rs = fullfile(here,'results');
A = readtable(fullfile(rs,'sizing_best.csv')); B = readtable(fullfile(rs,'sizing_best_AR12.csv')); D = readtable(fullfile(rs,'sizing_all_AR12.csv'));
d = D(strcmp(D.cell,'SA88')&D.np==10&D.genset_kW==300&D.cruise_m==900&D.climb_ms==4&D.cruise_ms==70,:);
g = @(T,c,h) max(T.empty_available_kg(strcmp(T.cell,c)&(T.genset_kW>0)==h));
v = [g(A,'P45B',0) g(A,'SA88',0) g(A,'SA88',1) g(B,'SA88',0) d.empty_available_kg];
n = {'Same cell, all-electric','Silicon cell, all-electric','Silicon cell + standby genset','Silicon cell, all-electric, AR 11.8 wing','RETAINED: silicon cell, genset, AR 11.8 wing'};
f = figure('Visible','off','Color','w','Position',[0 0 1000 380]); ax = axes; hold on; b = barh(1:5,v,.55,'FaceColor','flat','EdgeColor','none'); b.CData = repmat([.72 .75 .79],5,1); b.CData(5,:) = C(1,:);
for k = 1:5, text(v(k)-60,k,sprintf('%.0f kg',v(k)),'FontSize',10,'FontWeight','bold','Color',[.1 .1 .1]+(k==5)*.9,'HorizontalAlignment','right'); end
xline(4400,'-','Color',grey); xline(5080,'--','Color',grey); text(4380,5.75,'study threshold 4400','HorizontalAlignment','right','FontSize',9,'Color',grey); text(5100,5.75,'SkyCourier freighter 5080','FontSize',9,'Color',grey);
set(ax,'YTick',1:5,'YTickLabel',n,'YDir','reverse','Box','off','XGrid','on','GridAlpha',.2,'XColor',grey,'FontSize',10); xlim([0 6500]); ylim([.4 6.1]); xlabel('Empty mass left for the airframe with 19 passengers (kg)'); title('100 km mission at 8618 kg take-off mass');
exportgraphics(f,fullfile(fg,'fig_empty_mass.png'),'Resolution',160); close(f);
w = load(fullfile(rs,'sim_8618_windows.mat')); f = figure('Visible','off','Color','w','Position',[0 0 1100 420]); tiledlayout(1,2,'TileSpacing','compact'); tt = {'Pack A lost at 0 s, generator on at 3 s','Bus A shorted at 0 s: channel A stays isolated'}; st = {'-','-','-','--'};
for j = 1:2
    ax = nexttile; hold on; q = w.(sprintf('w%d',j)); for k = 1:4, plot(q.t-3,q.y(:,k),st{k},'Color',C(k,:),'LineWidth',2+(k==2)*1.5); end
    xlim([-.5 4]); ylim([0 850]); set(ax,'Box','off','YGrid','on','GridAlpha',.2,'XColor',grey,'YColor',grey,'FontSize',10); title(tt{j}); xlabel('Time (s)'); if j==1, ylabel('Bus voltage (V)'); legend({'A','B','C','D'},'Location','southeast','Box','off'); end
end
exportgraphics(f,fullfile(fg,'fig_windows.png'),'Resolution',160); close(f);
M = 'aerovolt_8618'; load_system(fullfile(here,M)); print(['-s' M],'-dpng','-r130',fullfile(fg,'schema.png')); print(['-s' M '/Standby turbogenerator'],'-dpng','-r130',fullfile(fg,'schema_genset.png'));
end
