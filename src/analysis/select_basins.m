function selection = select_basins(cfg)
%SELECT_BASINS  Select the forecast locations of the main analysis.
%   A station needs streamflow in MORE than 90% of the hours of the study
%   period and at least one valid NWM v3.0 forecast in it. Forecast skill plays
%   no role. Result: basin_selection.csv, one row per candidate station.

fprintf('Selection of forecast locations\n');
stationIDs = read_basins(cfg).StationID;
if ~isempty(cfg.StationIDs)
    stationIDs = stationIDs(ismember(stationIDs, cfg.StationIDs));
end
results = run_stations(@(id, ~) screen_station(id, cfg), stationIDs, [], cfg);

selection = table(stationIDs, stack(results, 'Coverage'), stack(results, 'Forecasts'), ...
    'VariableNames', {'StationID', 'StreamflowCoverage', 'NWMValues'});
selection.Selected = double(selection.StreamflowCoverage > cfg.MinCoverage & selection.NWMValues > 0);
fprintf('  %d of %d candidate stations selected\n', sum(selection.Selected), height(selection));
save_results(cfg, "basin_selection", selection);
end

function s = screen_station(stationID, cfg)
s = struct('Coverage', 0, 'Forecasts', NaN);   % NaN: forecasts were not checked
files = [string(station_file(cfg, "USGS", stationID)) string(station_file(cfg, "NWM", stationID))];
if ~all(isfile(files))
    return
end
observed = read_observations(files(1), cfg.Years);
inside = observed.Time >= cfg.StudyStart & observed.Time <= cfg.StudyEnd;
s.Coverage = sum(observed.HasRecord(inside)) / (hours(cfg.StudyEnd - cfg.StudyStart) + 1);
if s.Coverage > cfg.MinCoverage
    forecast = read_forecast(files(2), "NWM", cfg.Years, cfg.LeadHours);
    s.Forecasts = sum(isfinite(keep_study_period(forecast, cfg).Flow), 'all');
end
end
