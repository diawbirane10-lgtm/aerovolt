function run_all_hypotheses(out)
% Runs the three AeroVolt v2 hypotheses and stores every table in results/.
if nargin<1, out = fullfile(fileparts(mfilename('fullpath')),'results_matlab'); end   % results/ keeps the Octave reference
if ~exist(out,'dir'), mkdir(out); end
disp('--- H1, 150 km'); run_H1_pack_loss(out,150);
disp('--- H1, 100 km'); run_H1_pack_loss(out,100);
disp('--- H1, longest admissible mission per N');
R = [];
for N = 2:6
    lo = 40; hi = 200;
    while hi-lo>2.5
        km = (lo+hi)/2; t = run_H1_pack_loss('',km,N);
        if t(end), lo = km; else, hi = km; end
    end
    R = [R;N lo];
end
av_csv(fullfile(out,'H1_max_range.csv'),'N,longest_mission_meeting_all_H1_criteria_km',R);
disp('--- H2'); run_H2_stability(out);
disp('--- H3'); run_H3_tradeoff(out);
end
