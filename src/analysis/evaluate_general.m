function scores = evaluate_general(cfg)
%EVALUATE_GENERAL  NSE by lead time and percent bias of every forecast cycle.
%   Result: general_scores.mat (Figures 1, 2, S4, S5 and Response Figure 1).
%   Arrays have one row per station and one column per lead time:
%
%   NSE                   all pairs of forecast and observation
%   NSELow, NSEMedium, NSEHigh   pairs by observed flow: up to the 25th
%                         percentile, between, and above the 75th percentile
%   Paired.NWM, Paired.Persistence          NSE at identical times
%   PairedHigh.NWM, PairedHigh.Persistence  the same for high flows
%
%   |PBIAS| is computed for each cycle over its 18 lead times. The station x
%   cycle array is large, so only its summary in the paper is saved.

fprintf('General performance\n');
stationIDs = selected_stations(cfg);
cycles = (cfg.StudyStart:hours(1):cfg.StudyEnd)';
[results, errors] = run_stations(@(id, ~) score_station(id, cycles, cfg), stationIDs, [], cfg);

scores.StationID = stationIDs;
scores.LeadHours = cfg.LeadHours;
for name = ["Pairs", "NSE", "NSELow", "NSEMedium", "NSEHigh"]
    scores.(name) = stack(results, name);
end
scores.Paired.NWM = stack(results, 'PairedNWM');
scores.Paired.Persistence = stack(results, 'PairedPersistence');
scores.PairedHigh.NWM = stack(results, 'PairedHighNWM');
scores.PairedHigh.Persistence = stack(results, 'PairedHighPersistence');
scores.AbsoluteBias = summarize_bias(stack(results, 'AbsoluteBias'), cycles);
scores.Errors = errors;
save_results(cfg, "general_scores", scores);
end

function s = score_station(stationID, cycles, cfg)
observed = read_observations(station_file(cfg, "USGS", stationID), cfg.Years);
forecast = read_forecast(station_file(cfg, "NWM", stationID), "NWM", cfg.Years, cfg.LeadHours);
forecast = keep_study_period(forecast, cfg);

% One row per hourly cycle, NaN where a forecast is missing.
simulated = nan(numel(cycles), numel(cfg.LeadHours));
[found, row] = ismember(forecast.Issue, cycles);
simulated(row(found), :) = forecast.Flow(found, :);
flow = flow_at(observed, cycles + hours(cfg.LeadHours));
flow(cycles + hours(cfg.LeadHours) > cfg.StudyEnd) = NaN;
persistence = repmat(persistence_forecast(observed, cycles), 1, numel(cfg.LeadHours));

[s.NSE, s.Pairs] = nse(flow, simulated);
[s.PairedNWM, s.PairedPersistence] = paired_nse(flow, simulated, persistence, 2);

% Flow groups are relative to the hourly flows of the station in the period.
limits = prctile(flow_at(observed, cycles), [25 75]);
low = flow <= limits(1);
high = flow > limits(2);
s.NSELow = nse(only(flow, low), simulated, 11);
s.NSEMedium = nse(only(flow, ~low & ~high), simulated, 11);
s.NSEHigh = nse(only(flow, high), simulated, 11);
[s.PairedHighNWM, s.PairedHighPersistence] = paired_nse(only(flow, high), simulated, persistence, 11);

% Cycles whose 18-hour horizon passes the end of the period have no value.
bias = abs(percent_bias(flow, simulated));
bias(cycles + hours(max(cfg.LeadHours)) > cfg.StudyEnd) = NaN;
s.AbsoluteBias = bias';
end

function [nwm, benchmark] = paired_nse(flow, simulated, persistence, minPairs)
simulated(isnan(persistence)) = NaN;
persistence(isnan(simulated)) = NaN;
nwm = nse(flow, simulated, minPairs);
benchmark = nse(flow, persistence, minPairs);
end

function values = only(values, use)
values(~use) = NaN;
end

function b = summarize_bias(bias, cycles)
% Percentiles across stations for every cycle, medians by calendar month, and
% the share of cycles in which each station stays below or above a limit.
b.Cycle = cycles;
b.PercentileLevels = [2.5 12.5 25 37.5 50 62.5 75 87.5 97.5];
b.Percentiles = prctile(bias, b.PercentileLevels, 1);
b.MonthlyMedian = arrayfun(@(m) median(bias(:, month(cycles) == m), 'all', 'omitnan'), (1:12)');

share = @(condition, value) sum(condition, 2) ./ sum(isfinite(value), 2);
season = bias(:, ismember(month(cycles), 7:11));   % July to November
b.ShareBelow20 = share(bias < 20, bias);
b.ShareAbove200 = share(bias > 200, bias);
b.SeasonShareAbove500 = share(season > 500, season);
b.SeasonShareWithin15 = share(season <= 15, season);
end
