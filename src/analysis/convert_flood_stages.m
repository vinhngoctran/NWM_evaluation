function convert_flood_stages(cfg)
%CONVERT_FLOOD_STAGES  Convert flood stages to streamflow, year by year.
%   One rating curve is fitted to all paired hourly streamflow and stage of
%   each calendar year. A flood stage is converted only if it lies within the
%   range of stages observed in that year. Results:
%
%   flood_thresholds.csv    one row per station, year and flood category
%   rating_curves.csv       parameters, stage range and errors of each curve
%   rating_curve_knots.csv  points of the curves of the monotone form
%
%   flood_thresholds.csv also holds the values of three other conversions, used
%   by THRESHOLD_SENSITIVITY: the power law only, the monotone curve only, and
%   one power law fitted to 2025 and used for all years.

fprintf('Rating curves and flood thresholds\n');
stationIDs = selected_stations(cfg);
stages = read_flood_stages(cfg, stationIDs);
needed = any(isfinite(stages), 2);
stationIDs = stationIDs(needed);
stages = num2cell(stages(needed, :), 2);
results = run_stations(@(id, stage) convert_station(id, stage, cfg), stationIDs, stages, cfg);

results = results(~cellfun(@isempty, results));
save_results(cfg, "flood_thresholds", join_tables(results, 'Thresholds'));
save_results(cfg, "rating_curves", join_tables(results, 'Curves'));
save_results(cfg, "rating_curve_knots", join_tables(results, 'Knots'));
end

function out = convert_station(stationID, stages, cfg)
observed = read_observations(station_file(cfg, "USGS", stationID), cfg.Years);
ratings = cell(1, numel(cfg.Years));
for y = 1:numel(cfg.Years)
    use = year(observed.Time) == cfg.Years(y);
    ratings{y} = fit_annual_rating(observed.Time(use), observed.Stage(use), observed.Flow(use));
end
fixed = ratings{cfg.Years == 2025}.PowerLaw;

out = struct('Thresholds', {{}}, 'Curves', {{}}, 'Knots', {{}});
for y = 1:numel(cfg.Years)
    r = ratings{y};
    for c = find(isfinite(stages))
        out.Thresholds{end + 1} = table(stationID, cfg.Years(y), cfg.Categories(c), stages(c), ...
            apply_rating_curve(r.Selected, stages(c)), range_check(r.Selected, stages(c)), ...
            apply_rating_curve(r.PowerLaw, stages(c)), apply_rating_curve(r.Monotone, stages(c)), ...
            apply_rating_curve(fixed, stages(c)), 'VariableNames', {'StationID', 'Year', ...
            'Category', 'Stage_m', 'Flow_m3s', 'StageRangeCheck', 'FlowPowerLaw_m3s', ...
            'FlowMonotone_m3s', 'FlowPowerLaw2025_m3s'});
    end
    if ~r.Selected.Valid
        continue
    end
    k = 1 + (r.Selected.Form == "monotone");
    out.Curves{end + 1} = table(stationID, cfg.Years(y), r.Selected.Form, r.PairedHours, ...
        r.Selected.StageRange(1), r.Selected.StageRange(2), r.Selected.a, r.Selected.b, ...
        r.Selected.h0, r.R2, r.Validation.RMSE(k), r.Validation.RMSEHighStage(k), ...
        'VariableNames', {'StationID', 'Year', 'Form', 'PairedHours', 'LowestStage_m', ...
        'HighestStage_m', 'a', 'b', 'h0_m', 'R2', 'ValidationRMSE_m3s', 'ValidationRMSEHighStage_m3s'});
    knots = numel(r.Selected.KnotStage);
    if knots > 0
        out.Knots{end + 1} = table(repmat(stationID, knots, 1), repmat(cfg.Years(y), knots, 1), ...
            r.Selected.KnotStage, r.Selected.KnotFlow, ...
            'VariableNames', {'StationID', 'Year', 'Stage_m', 'Flow_m3s'});
    end
end
end

function label = range_check(curve, stage)
label = "within range";
if ~curve.Valid
    label = "no valid curve";
elseif stage < curve.StageRange(1)
    label = "below range";
elseif stage > curve.StageRange(2)
    label = "above range";
end
end

function joined = join_tables(results, field)
parts = cellfun(@(r) r.(field), results, 'UniformOutput', false);
parts = [parts{:}];
joined = vertcat(parts{:});
end
