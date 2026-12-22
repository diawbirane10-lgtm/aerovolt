function run_everything()
% Every simulation of the repository study in one go: v2 aircraft, then the 8 618 kg architecture. Opens 3 workers if possible.
here = fileparts(mfilename('fullpath')); addpath(here,fullfile(here,'simscape'),fullfile(here,'arch8618')); t = tic;
try, if isempty(gcp('nocreate')), parpool('Processes',3); end
    f = parfevalOnAll(@() prepare(here),0); wait(f);
catch e, fprintf('No parallel pool (%s): sequential run\n',e.message); end
run_all_hypotheses; run_all_simscape; fprintf('=== v2 done, %.0f min\n',toc(t)/60); run_all_8618; fprintf('=== everything done, %.0f min\n',toc(t)/60);
end
function prepare(here)                                     % each worker gets its own build folder
addpath(here,fullfile(here,'simscape'),fullfile(here,'arch8618')); d = tempname; mkdir(d); cd(d); Simulink.fileGenControl('set','CacheFolder',d,'CodeGenFolder',d);
end
