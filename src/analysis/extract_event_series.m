function series = extract_event_series(cfg)
%EXTRACT_EVENT_SERIES  Save the hourly series shown in two figures.
%   series.Events   three floods of 2025 (Figure S8). For each flood, the three
%                   stations in its area where observed streamflow exceeded the
%                   Action threshold by the largest amount.
%   series.Example  annual peak of the Guadalupe River at Comfort, Texas, with
%                   the values used to explain PE and TPE (Figure S7).
%   Result: event_series.mat

fprintf('Series of single events\n');
event = @(name, latitude, longitude, first, last) struct('Name', name, 'Latitude', latitude, ...
    'Longitude', longitude, 'Time', (datetime(first, 'TimeZone', 'UTC'):hours(1): ...
    datetime(last, 'TimeZone', 'UTC'))', 'Stations', []);
events = [ ...
    event("Texas Hill Country", [29 31.5], [-100 -97], '2025-07-04', '2025-07-06'); ...
    event("Kentucky & Mid-Atlantic", [36 40], [-85 -78], '2025-02-12', '2025-02-17'); ...
    event("Tropical Storm Chantal", [33 36.5], [-80 -75], '2025-07-06', '2025-07-08')];

stationIDs = selected_stations(cfg);
basins = read_basins(cfg, stationIDs);
thresholds = threshold_array(cfg, stationIDs);
thresholds = thresholds(:, :, cfg.Years == 2025);
for e = 1:numel(events)
    inside = basins.Latitude >= events(e).Latitude(1) & basins.Latitude <= events(e).Latitude(2) ...
        & basins.Longitude >= events(e).Longitude(1) & basins.Longitude <= events(e).Longitude(2);
    inside = find(inside & isfinite(thresholds(:, 1)));
    results = run_stations(@(id, t) read_event(id, t, events(e).Time, cfg), ...
        stationIDs(inside), num2cell(thresholds(inside, :), 2), cfg);
    results = [results{~cellfun(@isempty, results)}];
    if isempty(results)
        continue
    end
    results = results([results.Exceedance] >= 0);
    [~, order] = sort([results.Exceedance], 'descend');
    events(e).Stations = results(order(1:min(3, end)));
end
series.Events = events;
series.Example = peak_example("08167000", "Guadalupe River at Comfort, TX", 2025, 3, cfg);
save_results(cfg, "event_series", series);
end

function s = read_event(stationID, thresholds, time, cfg)
s = [];
observed = read_observations(station_file(cfg, "USGS", stationID), 2025);
forecast = read_forecast(station_file(cfg, "NWM", stationID), "NWM", 2025, [1 6 12]);
forecast = keep_study_period(forecast, cfg);
flow = flow_at(observed, time);
simulated = nan(numel(time), 3);
for k = 1:3
    [found, row] = ismember(time, forecast.Valid(:, k));
    simulated(found, k) = forecast.Flow(row(found), k);
end
simulated(isnan(flow), :) = NaN;
if sum(isfinite(flow)) < 10 || all(isnan(simulated), 'all')
    return
end
s = struct('StationID', stationID, 'Exceedance', max(flow) - thresholds(1), 'Thresholds', thresholds, ...
    'LeadHours', [1 6 12], 'Observed', flow, 'Forecast', simulated);
end

function x = peak_example(stationID, name, inYear, h, cfg)
observed = read_observations(station_file(cfg, "USGS", stationID), inYear);
forecast = read_forecast(station_file(cfg, "NWM", stationID), "NWM", inYear, cfg.LeadHours);
flow = observed.Flow;
flow(year(observed.Time) ~= inYear) = NaN;
[crest, k] = max(flow);
crestTime = observed.Time(k);
near = abs(observed.Time - crestTime) <= hours(24);
x = struct('StationID', stationID, 'StationName', name, 'HoursBeforeCrest', h, ...
    'ObservedPeak', crest, 'ObservedPeakTime', crestTime, ...
    'ObservedTime', observed.Time(near), 'ObservedFlow', observed.Flow(near));

% (a) Method of the paper: one forecast issued h hours before the crest.
row = find(forecast.Issue == crestTime - hours(h), 1);
x.OneForecast = describe_peak(forecast.Flow(row, :)', forecast.Valid(row, :)', ...
    repmat(forecast.Issue(row), 18, 1), crest, crestTime);

% (b) Alternative, not used: the h-hour values of many successive forecasts,
%     searched within 24 hours of the crest.
use = abs(forecast.Valid(:, h) - crestTime) <= hours(24) & isfinite(forecast.Flow(:, h));
x.ManyForecasts = describe_peak(forecast.Flow(use, h), forecast.Valid(use, h), ...
    forecast.Issue(use), crest, crestTime);
end

function p = describe_peak(flow, valid, issue, crest, crestTime)
[p.PE, p.TPE] = peak_error(flow, valid, crest, crestTime);
[p.Peak, k] = max(flow);
p.PeakTime = valid(k);
p.PeakIssue = issue(k);
p.Flow = flow;
p.Valid = valid;
end
