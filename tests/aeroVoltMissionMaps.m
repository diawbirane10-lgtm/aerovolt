function [maps,topologies,voltageLL] = aeroVoltMissionMaps(root,studyVoltage)
% Prepare measured 3000-rpm drive points, with an optional 600 V comparison.
arguments
    root
    studyVoltage (1,1) logical = false
end
raw = readtable(fullfile(root,'results','aerovolt_drive_points.csv'),'TextType','string');
topologies = ["dc";"ac";"mixed"];
voltageLL = [NaN;480;480];
if studyVoltage
    campaign = readtable(fullfile(root,'results','aerovolt_drive_voltage.csv'),'TextType','string');
    raw = [raw;campaign(campaign.scenario=="map_600vac",:)];
    topologies = [topologies;"ac";"mixed"];
    voltageLL = [voltageLL;600;600];
end
maps = zeros(4,9,numel(topologies));
for k = 1:numel(topologies)
    if voltageLL(k)==600
        rows = raw(raw.topology==topologies(k) & raw.scenario=="map_600vac",:);
    else
        rows = raw(raw.topology==topologies(k) & ismember(raw.scenario,["zero_torque","nominal"]),:);
    end
    rows = sortrows(rows,'shaft_request_W');
    assert(isequal(rows.shaft_request_W,[0;50000;100000;150000]) && ...
        all(rows.service_met==1) && max(abs(rows.balance_residual_W))<.01, ...
        'The measured drive map is incomplete or failed balance for %s.',topologies(k));
    values = [rows.shaft_request_W max(0,rows.drive_loss_W) max(0,rows.cable_loss_W) ...
        max(0,rows.inverter_loss_W) max(0,rows.rectifier_loss_W) rows.aux_delivered_W ...
        max(0,rows.aux_converter_loss_W) rows.drive_link_mean_V./rows.pack_terminal_V ...
        rows.pack_terminal_V];
    assert(all(isfinite(values),'all') && all(values(:,2:7)>=0,'all'), ...
        'The physical drive map has invalid measurements.');
    measuredTotal = rows.shaft_W+sum(values(:,2:7),2);
    assert(max(abs(measuredTotal-rows.pack_terminal_W))<.01,'The measured map is not power balanced.');
    maps(:,:,k) = values;
end
assert(max(maps(:,6,:),[],'all')-min(maps(:,6,:),[],'all')<.01,'The 28 V service differs across maps.');
end
