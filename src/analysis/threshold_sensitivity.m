function summary = threshold_sensitivity(cfg)
%THRESHOLD_SENSITIVITY  Does the conversion of flood stages affect the CSI?
%   The CSI of the 6-hour forecasts is computed again with other thresholds, at
%   the same hours as with the thresholds of the paper: other rating curves, and
%   all thresholds moved by 10%. Result: threshold_sensitivity.csv, the change
%   in CSI (other minus paper) across stations by year and category (Text S2).

fprintf('Sensitivity to the conversion of flood stages\n');
stationIDs = selected_stations(cfg);
base = threshold_array(cfg, stationIDs);
names = ["power law only", "monotone only", "power law of 2025", "10% lower", "10% higher"];
other = cat(4, threshold_array(cfg, stationIDs, "FlowPowerLaw_m3s"), ...
    threshold_array(cfg, stationIDs, "FlowMonotone_m3s"), ...
    threshold_array(cfg, stationIDs, "FlowPowerLaw2025_m3s"), 0.9 * base, 1.1 * base);

use = any(isfinite(base), [2 3]);
stationIDs = stationIDs(use);
base = base(use, :, :);
other = other(use, :, :, :);
inputs = arrayfun(@(k) struct('Base', base(k, :, :), 'Other', other(k, :, :, :)), ...
    (1:numel(stationIDs))', 'UniformOutput', false);
results = run_stations(@(id, input) csi_change(id, input, cfg), stationIDs, inputs, cfg);
change = stack(results, 'Change');   % station x category x year x conversion

summary = cell(0, 1);
for m = 1:numel(names)
    for c = 1:numel(cfg.Categories)
        for y = 1:numel(cfg.Years)
            x = change(isfinite(change(:, c, y, m)), c, y, m);
            summary{end + 1} = table(names(m), cfg.Categories(c), cfg.Years(y), numel(x), ...
                median(x), prctile(abs(x), 95), 'VariableNames', {'Conversion', 'Category', ...
                'Year', 'Stations', 'MedianChange', 'AbsoluteChange95Percent'}); %#ok<AGROW>
        end
    end
end
summary = vertcat(summary{:});
save_results(cfg, "threshold_sensitivity", summary);
end

function s = csi_change(stationID, input, cfg)
observed = read_observations(station_file(cfg, "USGS", stationID), cfg.Years);
forecast = read_forecast(station_file(cfg, "NWM", stationID), "NWM", cfg.Years, 6);
forecast = keep_study_period(forecast, cfg);
flow = flow_at(observed, forecast.Valid);
stage = nan(size(flow));
[found, row] = ismember(forecast.Valid, observed.Time);
stage(found) = observed.Stage(row(found));
flow(isnan(stage)) = NaN;   % hours with both streamflow and stage

s.Change = nan(size(input.Other));
for c = 1:numel(cfg.Categories)
    for y = 1:numel(cfg.Years)
        inYear = flow;
        inYear(year(forecast.Valid) ~= cfg.Years(y)) = NaN;
        paper = exceedance_scores(inYear, forecast.Flow, input.Base(1, c, y));
        for m = 1:size(input.Other, 4)
            again = exceedance_scores(inYear, forecast.Flow, input.Other(1, c, y, m));
            s.Change(1, c, y, m) = again.CSI - paper.CSI;
        end
    end
end
end
