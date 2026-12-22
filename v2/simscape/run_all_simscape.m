function run_all_simscape(rebuildPack)
% One command: rebuilds the 4-channel model and repeats every Simscape test (CRITERES.md). About 1 h without a pool.
% rebuildPack = true also regenerates the 214s43p pack with Simscape Battery (about 7 min more).
here = fileparts(mfilename('fullpath')); addpath(here,fileparts(here)); if ~exist(fullfile(here,'results'),'dir'), mkdir(fullfile(here,'results')); end
if nargin>0 && rebuildPack, build_av_battery; end
build_av_4ch; close_system('aerovolt_4ch',0); F = 1e9; test_av_battery;
run_matrix('sim_N0_nominal',[0 100 0 1e6 F;0 150 0 1e6 F]); run_matrix('sim_N0_limit',[0 160 0 1e6 F;0 170 0 1e6 F]);
k = (1:4).'; o = ones(4,1);
run_matrix('sim_H1_pack_loss',[0*o 100*o k 727*o F*o;0*o 150*o k 1060*o F*o]);
run_matrix('sim_H1_climb_loss',[0*o 100*o k 150*o F*o;0*o 150*o k 150*o F*o]);
run_matrix('sim_laws_150km',[1 150 1 1060 F;2 150 1 1060 F;3 150 1 1060 F;3 150 1 1060 60;2*[1;1;1] 150*[1;1;1] [2;3;4] 1060*[1;1;1] F*[1;1;1]]);
run_matrix('sim_laws_range',[1 165 1 1160 F;1 180 1 1260 F;2 165 1 1160 F;2 180 1 1260 F;2 195 1 1360 F;3 165 1 1160 F;3 180 1 1260 F;3 195 1 1360 F]);
run_matrix('sim_laws_aged_pack',[1 150 1 1060 F 3;2 150 1 1060 F 3;3 150 1 1060 F 3]);
run_fault_window; run_sim_H2; run_sim_H3; run_damping_design; export_equipements; make_figures;
end
