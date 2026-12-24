function scores = compare_versions(cfg)
%COMPARE_VERSIONS  NSE by year and by NWM version for a fixed set of stations.
%   The set holds the stations with streamflow in at least 90% of the hours of
%   EVERY year from 2019 to 2026 and at least one NWM forecast. The archive
%   used here ends on 20 December 2026. Result: version_scores.mat (Figure S1).

fprintf('Comparison of NWM versions and years\n');
setting.Years = 2019:2026;
setting.Leads = [1 6 12 18];
setting.Versions = ["v1.2", "v2.0", "v2.1", "v2.2", "v3.0", "v3.1"];
setting.Start = datetime(2019, 1, 1, 'TimeZone', 'UTC');
setting.Stop = datetime(2026, 12, 21, 'TimeZone', 'UTC');   % not included

stationIDs = read_basins(cfg).StationID;
if ~isempty(cfg.StationIDs)
    stationIDs = stationIDs(ismember(stationIDs, cfg.StationIDs));
end
[results, errors] = run_stations(@(id, ~) score_station(id, setting, cfg), stationIDs, [], cfg);

keep = ~cellfun(@isempty, results);
results = results(keep);
scores.StationID = stationIDs(keep);
scores.LeadHours = setting.Leads;
scores.Years = setting.Years;
scores.Versions = setting.Versions;
scores.NSEByYear = stack(results, 'ByYear');         % station x year x lead
scores.NSEByVersion = stack(results, 'ByVersion');   % station x version x lead
first = stack(results, 'FirstIssue');
last = stack(results, 'LastIssue');
scores.Periods = table(setting.Versions', min(first, [], 1)', max(last, [], 1)', ...
    'VariableNames', {'Version', 'FirstIssue', 'LastIssue'});
scores.Errors = errors;
disp(scores.Periods);
save_results(cfg, "version_scores", scores);
end

function s = score_station(stationID, setting, cfg)
s = [];
files = [string(station_file(cfg, "USGS", stationID)) string(station_file(cfg, "NWM", stationID))];
if ~all(isfile(files))
    return
end
observed = read_observations(files(1), setting.Years);
inside = observed.Time >= setting.Start & observed.Time < setting.Stop;
for y = setting.Years
    first = datetime(y, 1, 1, 'TimeZone', 'UTC');
    stop = min(setting.Stop, datetime(y + 1, 1, 1, 'TimeZone', 'UTC'));
    recorded = sum(observed.HasRecord(inside & year(observed.Time) == y));
    if recorded < 0.90 * hours(stop - first)
        return
    end
end

forecast = read_forecast(files(2), "NWM", setting.Years, setting.Leads);
outside = forecast.Issue < setting.Start | forecast.Issue >= setting.Stop ...
    | forecast.Valid < setting.Start | forecast.Valid >= setting.Stop;
forecast.Flow(outside) = NaN;
if all(isnan(forecast.Flow), 'all')
    return
end
flow = flow_at(observed, forecast.Valid);

nLeads = numel(setting.Leads);
s.ByYear = nan(1, numel(setting.Years), nLeads);
s.ByVersion = nan(1, numel(setting.Versions), nLeads);
s.FirstIssue = NaT(1, numel(setting.Versions), 'TimeZone', 'UTC');
s.LastIssue = s.FirstIssue;
for k = 1:numel(setting.Years)
    % Issue and valid time must fall in the same year.
    use = year(forecast.Issue) == setting.Years(k) & year(forecast.Valid) == setting.Years(k);
    s.ByYear(1, k, :) = nse(flow, only(forecast.Flow, use));
end
for k = 1:numel(setting.Versions)
    use = forecast.Version == setting.Versions(k);
    s.ByVersion(1, k, :) = nse(flow, only(forecast.Flow, use));
    issue = forecast.Issue(any(use & ~outside, 2));
    if ~isempty(issue)
        s.FirstIssue(k) = issue(1);
        s.LastIssue(k) = issue(end);
    end
end
end

function values = only(values, use)
values(~use) = NaN;
end
