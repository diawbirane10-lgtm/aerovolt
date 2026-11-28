function [maps,topologies] = aeroVoltMissionMaps(root)
% Prepare the measured nominal 3000-rpm points for the mission harness.
raw = readtable(fullfile(root,'results','aerovolt_drive_points.csv'),'TextType','string');
topologies = ["dc";"ac";"mixed"];
maps = zeros(4,9,3);
for k = 1:numel(topologies)
    rows = raw(raw.topology==topologies(k) & ismember(raw.scenario,["zero_torque","nominal"]),:);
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
