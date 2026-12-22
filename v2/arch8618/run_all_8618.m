function run_all_8618()
% One command for the 8 618 kg architecture: sizing, robustness, model, faults, windows, poles, equipment list, figures.
here = fileparts(mfilename('fullpath')); up = fileparts(here); addpath(here,up,fullfile(up,'simscape')); if ~exist(fullfile(here,'results'),'dir'), mkdir(fullfile(here,'results')); end
size_8618(5,1:4,1); size_8618(5,[1 3 4],2); robustness_8618;
build_av_4ch('aerovolt_8618',true); close_system('aerovolt_8618',0);
run_cases_8618; run_windows_8618; export_equipements(true); make_figures_8618;
end
