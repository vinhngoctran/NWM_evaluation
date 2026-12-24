function stage = read_flood_stages(cfg, stationIDs)
%READ_FLOOD_STAGES  Read NOAA NWPS flood stages in meters.
%   STAGE is station x 4: Action, Minor, Moderate and Major Flood. A station
%   with several NWPS rows is used only if all its rows give the same stages.

source = read_station_table(fullfile(cfg.Data, 'flood_stages.csv'));
values = [source.ActionStage source.MinorStage source.ModerateStage source.MajorStage];

feet = source.Unit == "ft";
values(feet, :) = values(feet, :) * 0.3048;
values(~feet & source.Unit ~= "m", :) = NaN;

stage = nan(numel(stationIDs), 4);
for k = 1:numel(stationIDs)
    rows = values(source.StationID == stationIDs(k), :);
    if ~isempty(rows) && isequaln(rows, repmat(rows(1, :), size(rows, 1), 1))
        stage(k, :) = rows(1, :);
    end
end
end
