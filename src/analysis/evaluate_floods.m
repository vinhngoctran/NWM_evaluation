function scores = evaluate_floods(cfg)
%EVALUATE_FLOODS  Errors of annual flood peaks and detection of flood hours.
%   Result: flood_scores.mat (Figures 3, S6 and S7).
%
%   Peaks: PE, TPE and PEPersistence are station x hours before crest x year.
%   Column h holds the single forecast issued h hours before the observed crest
%   of that year, searched over its full 18-hour horizon.
%
%   Detection: POD, FAR and CSI are station x lead time x flood category, from
%   all hours of the study period. PairedCSI compares the NWM with persistence
%   at identical hours.

fprintf('Flood peaks and flood detection\n');
stationIDs = selected_stations(cfg);
thresholds = num2cell(threshold_array(cfg, stationIDs), [2 3]);
[results, errors] = run_stations(@(id, t) score_station(id, t, cfg), stationIDs, thresholds, cfg);

scores.StationID = stationIDs;
scores.LeadHours = cfg.LeadHours;
scores.Years = cfg.Years;
scores.Categories = cfg.Categories;
for name = ["ObservedPeak", "ObservedPeakTime", "PE", "TPE", "PEPersistence", ...
        "Hours", "Hits", "Misses", "FalseAlarms", "POD", "FAR", "CSI"]
    scores.(name) = stack(results, name);
end
scores.PairedCSI.NWM = stack(results, 'PairedCSINWM');
scores.PairedCSI.Persistence = stack(results, 'PairedCSIPersistence');
scores.Errors = errors;
save_results(cfg, "flood_scores", scores);
end

function s = score_station(stationID, thresholds, cfg)
observed = read_observations(station_file(cfg, "USGS", stationID), cfg.Years);
forecast = read_forecast(station_file(cfg, "NWM", stationID), "NWM", cfg.Years, cfg.LeadHours);
forecast = keep_study_period(forecast, cfg);
persistence = persistence_forecast(observed, forecast.Issue);

s = score_peaks(observed, forecast, persistence, cfg);
flow = flow_at(observed, forecast.Valid);
persistence = repmat(persistence, 1, numel(cfg.LeadHours));
for c = 1:numel(cfg.Categories)
    threshold = threshold_at(thresholds(1, c, :), forecast.Valid, cfg);
    d = exceedance_scores(flow, forecast.Flow, threshold);
    for name = ["Hours", "Hits", "Misses", "FalseAlarms", "POD", "FAR", "CSI"]
        s.(name)(1, :, c) = d.(name);
    end
    common = threshold;
    common(isnan(forecast.Flow) | isnan(persistence)) = NaN;
    s.PairedCSINWM(1, :, c) = exceedance_scores(flow, forecast.Flow, common).CSI;
    s.PairedCSIPersistence(1, :, c) = exceedance_scores(flow, persistence, common).CSI;
end
end

function s = score_peaks(observed, forecast, persistence, cfg)
blank = nan(1, numel(cfg.LeadHours), numel(cfg.Years));
s = struct('ObservedPeak', nan(1, numel(cfg.Years)), ...
    'ObservedPeakTime', NaT(1, numel(cfg.Years), 'TimeZone', 'UTC'), ...
    'PE', blank, 'TPE', blank, 'PEPersistence', blank);
for y = 1:numel(cfg.Years)
    flow = observed.Flow;
    flow(year(observed.Time) ~= cfg.Years(y) ...
        | observed.Time < cfg.StudyStart | observed.Time > cfg.StudyEnd) = NaN;
    [crest, k] = max(flow);   % first hour of the maximum
    if isempty(crest) || isnan(crest)
        continue
    end
    crestTime = observed.Time(k);
    s.ObservedPeak(y) = crest;
    s.ObservedPeakTime(y) = crestTime;
    if crest == 0
        continue
    end
    for h = cfg.LeadHours
        row = find(forecast.Issue == crestTime - hours(h), 1);
        if isempty(row) || any(isnan(forecast.Flow(row, :)))
            continue   % all 18 values of the forecast are required
        end
        [s.PE(1, h, y), s.TPE(1, h, y)] = ...
            peak_error(forecast.Flow(row, :), forecast.Valid(row, :), crest, crestTime);
        s.PEPersistence(1, h, y) = 100 * (persistence(row) - crest) / crest;
    end
end
end
