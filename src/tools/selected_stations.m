function stationIDs = selected_stations(cfg)
%SELECTED_STATIONS  Stations that passed the selection, in table order.
%   Only the stations in cfg.StationIDs are returned if that list is not empty.

selection = load_results(cfg, "basin_selection");
stationIDs = selection.StationID(selection.Selected == 1);
if ~isempty(cfg.StationIDs)
    stationIDs = stationIDs(ismember(stationIDs, cfg.StationIDs));
end
end
