function make_figures()
% Report figures and schematic prints, from the model and the stored tables. All data are simulated.
here = fileparts(mfilename('fullpath')); fg = fullfile(here,'figures'); if ~exist(fg,'dir'), mkdir(fg); end, rs = fullfile(here,'results');
ink = [.098 .098 .098]; grey = [.4 .4 .4]; C = [37 125 224;244 114 48;0 184 148;242 166 0]/255;   % packs A B C D
st = {'-','-','-','--'}; lw = [2 3.5 2 1.5];             % B and D coincide: D is dashed on top of B
if ~isempty(gcp('nocreate')), F = [parfeval(@fly,1,0,1060) parfeval(@fly,1,2,1060)]; a = fetchOutputs(F(1)); b = fetchOutputs(F(2)); else, a = fly(0,1060); b = fly(2,1060); end
f = figure('Visible','off','Color','w','Position',[0 0 1100 460]); tl = tiledlayout(1,2,'TileSpacing','compact');
n = {'Law 0: level flight, no descent credit','Law 2: best-glide speed, then glide'}; D = {a,b};
for j = 1:2
    ax = nexttile; hold on; d = D{j}; for k = 1:4, plot(d(:,1)/1e3,100*d(:,13+k),st{k},'Color',C(k,:),'LineWidth',lw(k)); end
    yline(10,'-','10 % limit','Color',grey,'FontSize',9,'LabelHorizontalAlignment','left'); style(ax,ink,grey); title(n{j}); xlabel('Distance flown (km)'); ylabel('State of charge (%)'); ylim([0 100]); xlim([0 150]);
end
legend({'Pack A (lost at 75 km)','Pack B','Pack C','Pack D'},'Location','northeast','Box','off'); title(tl,'150 km, pack A lost mid-way (Simscape simulation)','FontSize',13,'Color',ink); exportgraphics(f,fullfile(fg,'fig_soc_150km.png'),'Resolution',160); close(f);
w = load(fullfile(rs,'sim_fault_window.mat')); f = figure('Visible','off','Color','w','Position',[0 0 1100 460]); tiledlayout(1,2,'TileSpacing','compact');
for j = 1:2
    ax = nexttile; hold on; t = 1e3*(w.p1.t-5); y = w.p1.y(:,(1:4)+4*(j-1)); for k = 1:4, plot(t,y(:,k),st{k},'Color',C(k,:),'LineWidth',lw(k)); end, xlim([-20 200]); style(ax,ink,grey); xlabel('Time after loss of pack A (ms)');
    if j==1, ylabel('Bus voltage (V)'); title('Voltages'); legend({'A','B','C','D'},'Location','east','Box','off'); else, ylabel('Channel current (A)'); title('Currents'); end
end
exportgraphics(f,fullfile(fg,'fig_fault_window.png'),'Resolution',160); close(f);
M = 'aerovolt_4ch'; load_system(M); L = {'',M;'_storage',[M '/Option 1 - Storage'];'_distribution',[M '/Option 2 - Distribution'];'_loads',[M '/Option 3 - Loads'];'_supervision',[M '/Flight and supervision'];'_motor',[M '/Option 3 - Loads/Motor L1 (AB)']};
for k = 1:size(L,1), print(['-s' L{k,2}],'-dpng','-r130',fullfile(fg,['schema' L{k,1} '.png'])); end
end
function d = fly(law,tLoss)
warning('off','all'); [~,o] = run_av_case(150,1,tLoss,@(q) setfield(q,'law',law)); d = squeeze(o.flight.signals.values).'; %#ok<SFLD>
end
function style(ax,ink,grey)
set(ax,'Box','off','YGrid','on','GridColor',[.6 .6 .6],'GridAlpha',.25,'XColor',grey,'YColor',grey,'FontSize',10); ax.Title.Color = ink;
end
