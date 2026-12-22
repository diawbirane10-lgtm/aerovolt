function T = export_equipements(new)
% Equipment list for the later AutoCAD Electrical phase. Status tells sizing data from assumptions.
here = fileparts(mfilename('fullpath')); p = av_params(4); m = av_mass(p); q = av_sim_params(); L = 'ABCD'; R = {};
rate = m.ratingW; pk = {'Pack traction 214s43p Molicel P45B',sprintf('%.0f kWh, %.0f kg',q.np*214*16.2/1e3,q.np*214*.07/.72),'fiche cellule + Simscape Battery'}; file = fullfile(here,'results','equipements.csv'); new = nargin>0 && new;
if new                                                     % 8 618 kg architecture
    addpath(fullfile(fileparts(here),'arch8618')); q = av_sim_params_8618(); rate = q.ratingW; c = cells_8618(); c = c(4); E = interp1(q.soc,q.ocv,.3); Rn = interp1(q.soc,q.r0,.3)+q.feederR;
    m.amps = 2*rate/(E+sqrt(E^2-4*Rn*rate)); pk = {'Pack traction 214s10p Amprius SA88',sprintf('%.0f kWh, %.0f kg',q.np*214*c.Wh/1e3,q.np*214*c.kg/.66),'fiche cellule + batterie tabulaire Simscape'}; file = fullfile(fileparts(here),'arch8618','results','equipements_8618.csv');
end
I = m.amps; Vm = q.ocv(end); Pw = q.winding/q.etaDrive; Cw = .66e-3; H = 'hypothese etude'; S = 'calcul v2 + Simscape'; none = NaN;
A = @(varargin) varargin;
for k = 1:4
    n = L(k);
    R(end+1,:) = A(['BAT-' n],pk{1},Vm,I,rate,q.packR,none,none,pk{2},pk{3},'a verifier par mesure'); %#ok<*AGROW>
    R(end+1,:) = A(['FU-' n],'Fusible HT de pack',Vm,I,none,1e-4,none,none,sprintf('>= %.0f A continu, 1000 VDC',ceil(1.25*I/10)*10),S,'calibre a confirmer (selectivite non etudiee)');
    for s = '+-', R(end+1,:) = A(['KM-' n s],'Contacteur principal HT',Vm,I,none,1e-4,none,none,sprintf('>= %.0f A, 1000 VDC, coupure en charge',ceil(1.1*I/10)*10),S,'arc modelise par une rampe de 2 ms'); end
    R(end+1,:) = A(['KP-' n],'Contacteur de precharge',Vm,Vm/150,none,150,none,none,'10 A, 1000 VDC',H,'non simule');
    R(end+1,:) = A(['RP-' n],'Resistance de precharge',Vm,Vm/150,none,150,none,none,sprintf('%.0f J par charge, 0,5 s',.5*Cw*Vm^2),H,'calcul, non simule');
    R(end+1,:) = A(['W-' n],'Depart HVDC aller-retour 15 m',Vm,I,none,q.feederR,50e-6,none,sprintf('%.0f mm2 Cu a 3 A/mm2',I/p.J*1e6),'depot GitHub + av_mass',H);
    R(end+1,:) = A(['C-' n],'Condensateur de liaison',Vm,none,none,none,none,Cw,'0,66 mF, 1000 VDC','H2',S);
end
f = q.feed; sd = 'LR';
for k = 1:10
    a = sd(1+(k>5)); j = k-5*(k>5);
    R(end+1,:) = A(sprintf('M-%s%d',a,j),sprintf('Moteur double bobinage, canaux %s et %s, bras %.1f m',L(f(k,1)),L(f(k,2)),p.arm(j)),Vm,2*Pw/600,2*q.winding,none,none,none,sprintf('2 x %.0f kW arbre',q.winding/1e3),S,'machine non dimensionnee');
    for w = 1:2, R(end+1,:) = A(sprintf('OND-%s%d-%s',a,j,L(f(k,w))),sprintf('Onduleur du bobinage %d, canal %s',w,L(f(k,w))),Vm,Pw/600,Pw,none,none,none,sprintf('%.0f kW, 1200 V SiC a etudier',Pw/1e3),S,'pertes moyennees 94 %'); end
end
z = {'A','cockpit';'C','avant'};
for k = 1:2
    R(end+1,:) = A(['CVS-' z{k,1}],['Convertisseur 900/28 V ' z{k,2}],Vm,q.p28/q.eta28/600,q.p28/q.eta28,none,none,none,'60 A cote 28 V','Simscape',H);
    R(end+1,:) = A(['B28-' z{k,1}],['Batterie locale 28 V ' z{k,2}],28,q.p28/26,none,.025,none,none,'15 Ah','Simscape',H);
    R(end+1,:) = A(['AUX-' char('B'+2*(k-1))],'Auxiliaires HT delestables',Vm,q.auxHV/600,q.auxHV,none,none,none,'delestes sur perte de pack','repartition des 5 kW',H);
end
R(end+1,:) = A('KC-28','Couplage 28 V normalement ouvert',28,60,none,none,none,none,'60 A','architecture','non simule');
if new
    R(end+1,:) = A('TG-1','Turbogenerateur de secours, 4 enroulements isoles',800,none,q.Pgen,none,none,none,'300 kW, 45 s de demarrage, 90 kg de carburant','Simscape + hypothese 1,2 kW/kg','fournisseur a choisir');
    for k = 1:4
        R(end+1,:) = A(['RD-' L(k)],['Redresseur actif canal ' L(k)],800,q.Pgen/4/650,q.Pgen/4,none,none,none,'75 kW, statisme 0,5 ohm','Simscape','moyenne, sans decoupage');
        R(end+1,:) = A(['FR-' L(k)],'Plaque froide de pack',none,none,none,none,none,none,'150 W/K','Simscape','pompe et echangeur non modelises');
    end
end
T = cell2table(R,'VariableNames',{'repere','fonction','U_V','I_A','P_W','R_ohm','L_H','C_F','calibre','source','statut'});
writetable(T,file,'Delimiter',';'); fprintf('%d equipements\n',height(T));
end
