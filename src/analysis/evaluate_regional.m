function scores = evaluate_regional(cfg)
%EVALUATE_REGIONAL  Compare the NWM with the CNRFC and TVA forecasts.
%   Both regional systems provide streamflow, so no conversion is applied. All
%   scores use identical issue times, valid times and observations.
%   Result: regional_scores.mat (Figure 4), one structure per region. The last
%   dimension of an array is the model: 1 = NWM, 2 = regional forecast.
%
%   Peaks: one event per station and issue offset h, the largest observed flow
%   that falls h hours after a common issue time. Both forecast peaks are taken
%   from the forecasts issued at that time, at the same valid times.

thresholds = threshold_array(cfg, selected_stations(cfg));
stationIDs = selected_stations(cfg);
for region = ["CNRFC", "TVA"]
    fprintf('Comparison with %s\n', region);
    available = arrayfun(@(id) isfile(station_file(cfg, region, id)), stationIDs);
    inputs = num2cell(thresholds(available, :, :), [2 3]);
    [results, errors] = run_stations(@(id, t) score_station(id, region, t, cfg), ...
        stationIDs(available), inputs, cfg);

    r = struct('StationID', stationIDs(available), 'LeadHours', cfg.LeadHours, ...
        'Categories', cfg.Categories, 'Models', ["NWM", region]);
    for name = ["IssueTimes", "Pairs", "NSE", "PairedNSE", "PersistenceNSE", ...
            "POD", "FAR", "CSI", "PE", "TPE"]
        r.(name) = stack(results, name);
    end
    r.Errors = errors;
    scores.(region) = r;
end
save_results(cfg, "regional_scores", scores);
end

function s = score_station(stationID, region, thresholds, cfg)
observed = read_observations(station_file(cfg, "USGS", stationID), cfg.Years);
nwm = read_forecast(station_file(cfg, "NWM", stationID), "NWM", cfg.Years, cfg.LeadHours);
other = read_forecast(station_file(cfg, region, stationID), region, cfg.Years, cfg.LeadHours);
nwm = keep_study_period(nwm, cfg);
other = keep_study_period(other, cfg);

% Rows: regional issue times. Columns: lead times 1 to 18; TVA has 6, 12, 18.
issue = other.Issue(other.Issue >= cfg.StudyStart & other.Issue <= cfg.StudyEnd);
valid = issue + hours(cfg.LeadHours);
flow = flow_at(observed, valid);
forecast = nan(numel(issue), numel(cfg.LeadHours), 2);
[found, row] = ismember(issue, nwm.Issue);
forecast(found, :, 1) = nwm.Flow(row(found), :);
[~, row] = ismember(issue, other.Issue);
forecast(:, other.Lead, 2) = other.Flow(row, :);
common = isfinite(flow) & all(isfinite(forecast), 3);
forecast(repmat(~common, 1, 1, 2)) = NaN;
persistence = repmat(persistence_forecast(observed, issue), 1, numel(cfg.LeadHours));
flowPaired = flow;
flowPaired(~common | isnan(persistence)) = NaN;

s.IssueTimes = numel(issue);
s.Pairs = sum(common, 1);
s.PersistenceNSE = nse(flowPaired, persistence);
for m = 1:2
    s.NSE(1, :, m) = nse(flow, forecast(:, :, m));
    s.PairedNSE(1, :, m) = nse(flowPaired, forecast(:, :, m));
    for c = 1:numel(cfg.Categories)
        threshold = threshold_at(thresholds(1, c, :), valid, cfg);
        d = exceedance_scores(flow, forecast(:, :, m), threshold);
        s.POD(1, :, c, m) = d.POD;
        s.FAR(1, :, c, m) = d.FAR;
        s.CSI(1, :, c, m) = d.CSI;
    end
end
[s.PE, s.TPE] = score_largest_event(flow, valid, forecast, common, other.Lead);
end

function [PE, TPE] = score_largest_event(flow, valid, forecast, common, leads)
PE = nan(1, size(flow, 2), 2);
TPE = PE;
flow(~common) = NaN;
for h = leads
    [crest, row] = max(flow(:, h));
    if isempty(crest) || isnan(crest) || crest <= 0 || ~all(common(row, leads))
        continue   % the full common horizon is required
    end
    for m = 1:2
        [PE(1, h, m), TPE(1, h, m)] = ...
            peak_error(forecast(row, leads, m), valid(row, leads), crest, valid(row, h));
    end
end
end
