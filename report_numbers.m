function report_numbers(cfg)
%REPORT_NUMBERS  Print the numbers quoted in the paper from the saved scores.
%   The order follows the manuscript, the Supplementary Material, and the letter
%   to the reviewers. Medians are taken across stations.

if nargin < 1
    cfg = config;
end
general = load_results(cfg, "general_scores");
floods = load_results(cfg, "flood_scores");
basins = read_basins(cfg, general.StationID);
groups = basin_groups(basins);
status = read_assimilation_status(cfg, general.StationID);

report_general(general, status);
report_persistence(general, groups);
report_bias(general);
report_attributes(general, basins, groups);
report_peaks(floods, status);
report_detection(floods);
run_if_computed(@() report_regional(cfg), "CNRFC and TVA");
run_if_computed(@() report_versions(cfg), "NWM versions");
report_dataset(general, basins, groups);
report_rating_curves(cfg);
report_event_example(cfg);
report_letter_groups(general, groups, status, floods);
end

function report_general(general, status)
section('Section 2: general performance');
n = numel(general.StationID);
fprintf('%d locations, %d hourly cycles\n', n, numel(general.AbsoluteBias.Cycle));
for h = [1 9 10 11 12]
    reached = general.NSE(:, h) >= .5;
    fprintf('%2d h: median NSE %.2f; NSE >= 0.5 at %d locations (%.1f%%)\n', ...
        h, middle(general.NSE(:, h)), sum(reached), 100 * mean(reached));
end
for k = 1:3
    use = status.Index == k;
    fprintf('Assimilation %s: %d locations (%.0f%%), median 1-h NSE %.2f\n', lower(status.Labels(k)), ...
        sum(use), 100 * mean(use), middle(general.NSE(use, 1)));
end
fprintf('Assimilated at least once: %d locations (%.0f%%)\n', sum(status.Index < 3), ...
    100 * mean(status.Index < 3));
low = general.NSE(:, 1) < .5;
fprintf(['NSE < 0.5 at 1 h: %d locations (none found %d, occasional %d, regular %d); ' ...
    'median 1-h NSE of persistence there %.2f\n'], sum(low), sum(low & status.Index == 3), ...
    sum(low & status.Index == 2), sum(low & status.Index == 1), ...
    middle(general.Paired.Persistence(low, 1)));
end

function report_persistence(general, groups)
section('Section 2: comparison with persistence');
nwm = general.Paired.NWM;
persistence = general.Paired.Persistence;
better = nwm > persistence;
for h = [1 6 12 18]
    fprintf('%2d h: median NSE of persistence %.2f, NWM %.2f; NWM better at %.0f%% of locations\n', ...
        h, middle(persistence(:, h)), middle(nwm(:, h)), 100 * mean(better(:, h)));
end
fprintf('Persistence has the higher median at %d of 18 lead times\n', ...
    sum(middle(persistence) > middle(nwm)));
for k = [1 6]
    fprintf('Area %s km2: NWM better at %.0f%% at 12 h\n', groups.Area.Labels(k), ...
        100 * mean(better(groups.Area.Index == k, 12)));
end
fprintf('High flows, 6 h: median NSE of persistence %.2f, NWM %.2f\n', ...
    middle(general.PairedHigh.Persistence(:, 6)), middle(general.PairedHigh.NWM(:, 6)));
end

function report_bias(general)
section('Section 2: percent bias');
bias = general.AbsoluteBias;
fprintf('Monthly median |PBIAS| [%%], January to December:%s\n', sprintf(' %.0f', bias.MonthlyMedian));
fprintf('Below 20%% in more than 90%% of cycles: %d locations\n', sum(bias.ShareBelow20 > .9));
fprintf('Above 200%% in more than 50%% of cycles: %d locations\n', sum(bias.ShareAbove200 > .5));
fprintf('Above 500%% in more than 50%% of July-November cycles: %d locations\n', ...
    sum(bias.SeasonShareAbove500 > .5));
fprintf('Within 15%% in all July-November cycles: %d locations\n', sum(bias.SeasonShareWithin15 == 1));
end

function report_attributes(general, basins, groups)
section('Sections 2 and 3: basin attributes');
leads = [1 6 12];
print_groups(groups.DamCount, general.NSE(:, leads));
many = groups.DamCount.Index == 8;
fprintf('  >1000 dams, 6 h: median NSE of persistence %.2f; NWM better at %d of %d\n', ...
    middle(general.Paired.Persistence(many, 6)), ...
    sum(general.Paired.NWM(many, 6) > general.Paired.Persistence(many, 6)), sum(many));
[x, y, z] = deal(tiedrank(basins.DamCount), tiedrank(general.NSE(:, 6)), tiedrank(basins.DrainageArea_km2));
fprintf('  rank correlation with 6-h NSE %.2f, with drainage area controlled %.2f\n', ...
    corr(x, y, 'rows', 'complete'), partialcorr(x, y, z, 'rows', 'complete'));

print_groups(groups.Ecoregion, general.NSE(:, leads));
disp('  Percent of locations with NSE >= 0.5 at 1, 6 and 12 h');
for k = 1:numel(groups.Ecoregion.Labels)
    fprintf('  %-20s%s\n', groups.Ecoregion.Labels(k), sprintf('%6.1f', ...
        100 * mean(general.NSE(groups.Ecoregion.Index == k, leads) >= .5, 1)));
end
fprintf('  Coastal Plains, 12 h: median NSE of persistence %.2f\n', ...
    middle(general.Paired.Persistence(groups.Ecoregion.Index == 5, 12)));
dry = basins.AridityIndex > 1;
fprintf('Aridity, NSE >= 0.5 at 12 h: %.0f%% where PET/P <= 1, %.0f%% where PET/P > 1\n', ...
    100 * mean(general.NSE(~dry, 12) >= .5), 100 * mean(general.NSE(dry, 12) >= .5));
print_groups(groups.Geology, general.NSE(:, leads));
print_groups(groups.Area, general.NSE(:, leads));
print_groups(groups.Population, general.NSE(:, leads));
print_groups(groups.Developed, general.NSE(:, leads));
fprintf('Median NSE at 1, 6, 12 h: low flows%s, medium%s, high%s\n', ...
    numbers(middle(general.NSELow(:, leads))), numbers(middle(general.NSEMedium(:, leads))), ...
    numbers(middle(general.NSEHigh(:, leads))));
end

function report_peaks(floods, status)
section('Section 4: annual flood peaks');
[PE, TPE, benchmark] = deal(floods.PE, floods.TPE, floods.PEPersistence);
defined = isfinite(PE) & isfinite(TPE);
both = abs(PE) <= 20 & abs(TPE) <= 2;
firstHour = both & TPE == 1 - floods.LeadHours;   % highest flow in the first hour
share = 100 * sum(both, [1 3]) ./ sum(defined, [1 3]);
fprintf('6 h before the crest: both criteria met for %d of %d peaks (%.1f%%)\n', ...
    sum(both(:, 6, :), 'all'), sum(defined(:, 6, :), 'all'), share(6));
fprintf('Share by hours before the crest (1 to 18):%s\n', sprintf(' %.1f', share));
fprintf('At 3 h, highest flow in the first hour: %.1f percentage points\n', ...
    100 * sum(firstHour(:, 3, :), 'all') / sum(defined(:, 3, :), 'all'));
for h = [3 6 12 18]
    x = reshape(PE(:, h, :), [], 1);
    y = reshape(benchmark(:, h, :), [], 1);
    use = isfinite(x) & isfinite(y);
    fprintf('%2d h: median PE %.1f%%; median |PE| of the NWM %.0f%%, persistence %.0f%% (%d peaks)\n', ...
        h, middle(x), median(abs(x(use))), median(abs(y(use))), sum(use));
end
for k = 1:3
    use = status.Index == k;
    x = 100 * sum(both(use, [1 3 6], :), [1 3]) ./ sum(defined(use, [1 3 6], :), [1 3]);
    fprintf('Assimilation %s: both criteria met at 1, 3, 6 h for%s%% of peaks\n', ...
        lower(status.Labels(k)), sprintf(' %.1f', x));
end
end

function report_detection(floods)
section('Section 4: threshold detection (Action, Minor, Moderate, Major)');
for name = ["POD", "FAR", "CSI"]
    for h = [6 12 18]
        fprintf('%s, %2d h:%s\n', name, h, numbers(squeeze(middle(floods.(name)(:, h, :)))));
    end
end
nwm = floods.PairedCSI.NWM;
persistence = floods.PairedCSI.Persistence;
common = isfinite(nwm) & isfinite(persistence);
nwm(~common) = NaN;
persistence(~common) = NaN;
for h = [6 12 18]
    fprintf('CSI at common locations, %2d h: NWM%s; persistence%s; locations%s\n', h, ...
        numbers(squeeze(middle(nwm(:, h, :)))), numbers(squeeze(middle(persistence(:, h, :)))), ...
        sprintf(' %d', sum(common(:, h, :), 1)));
end
fprintf('Locations with a defined POD at 3 h:%s\n', sprintf(' %d', sum(isfinite(floods.POD(:, 3, :)), 1)));
end

function report_regional(cfg)
section('Section 5: regional forecast systems');
scores = load_results(cfg, "regional_scores");
for region = ["CNRFC", "TVA"]
    r = scores.(region);
    first = find(median(r.Pairs) > 0, 1);   % shortest lead time of the regional forecast
    fprintf('%s: %d locations, median of %.0f evaluated forecasts per location\n', region, ...
        numel(r.StationID), median(r.Pairs(:, first)));
    for h = [6 12]
        fprintf('  %2d h: median NSE of the NWM %.2f, %s %.2f; %s better at %d\n', h, ...
            middle(r.NSE(:, h, 1)), region, middle(r.NSE(:, h, 2)), region, ...
            sum(r.NSE(:, h, 2) > r.NSE(:, h, 1)));
    end
    fprintf('  6 h: better than persistence: %s at %d, NWM at %d\n', region, ...
        sum(r.PairedNSE(:, 6, 2) > r.PersistenceNSE(:, 6)), ...
        sum(r.PairedNSE(:, 6, 1) > r.PersistenceNSE(:, 6)));
    complete = complete_scores(r);
    fprintf('  CSI for Action: %s higher at %d (6 h) and %d (12 h) of %d\n', region, ...
        sum(r.CSI(complete, 6, 1, 2) > r.CSI(complete, 6, 1, 1)), ...
        sum(r.CSI(complete, 12, 1, 2) > r.CSI(complete, 12, 1, 1)), sum(complete));
    PE = abs(squeeze(r.PE(:, 6, :)));
    fprintf('  Largest event, 6 h: smaller |PE| for %s at %d of %d\n', region, ...
        sum(PE(:, 2) < PE(:, 1)), sum(all(isfinite(PE), 2)));
end
end

function report_versions(cfg)
section('Section 6 and Figure S1: NWM versions');
scores = load_results(cfg, "version_scores");
fprintf('%d locations\n', numel(scores.StationID));
for k = 1:numel(scores.Versions)
    values = squeeze(scores.NSEByVersion(:, k, :));
    fprintf('%s: median NSE at 1, 6, 12, 18 h%s; NSE >= 0.5 at 12 h %.0f%%\n', scores.Versions(k), ...
        numbers(middle(values)), 100 * mean(values(:, 3) >= .5));
end
for k = 1:numel(scores.Years)
    fprintf('%d: median NSE at 1, 6, 12, 18 h%s\n', scores.Years(k), ...
        numbers(middle(squeeze(scores.NSEByYear(:, k, :)))));
end
end

function report_dataset(general, basins, groups)
section('Text S2: dataset');
natural = basins.ReferenceClass == "Ref";
fprintf('Near-natural %d, human-altered %d\n', sum(natural), sum(~natural));
for g = [groups.Ecoregion groups.DamCount]
    counts = accumarray(g.Index(g.Index > 0), 1, [numel(g.Labels) 1])';
    fprintf('%s: %s\n', g.Title, strjoin(g.Labels + " " + counts, ', '));
end
fprintf('More than 100 dams: %d basins\n', sum(basins.DamCount > 100));
hoursTotal = numel(general.AbsoluteBias.Cycle);
fprintf('Coverage limit: more than %.0f of %d hours\n', floor(.9 * hoursTotal), hoursTotal);
end

function report_rating_curves(cfg)
section('Text S2 and Table S1: conversion of flood stages');
curves = load_results(cfg, "rating_curves");
fprintf('%d curves at %d locations: %d monotone, %d power law\n', height(curves), ...
    numel(unique(curves.StationID)), sum(curves.Form == "monotone"), sum(curves.Form == "power law"));
fprintf('R2: median %.3f, quartiles %.3f and %.3f\n', middle(curves.R2), prctile(curves.R2, [25 75]));
fprintf('Validation RMSE: all stages %.2f m3/s; highest 10%% of stages %.2f (quartiles %.2f and %.2f)\n', ...
    middle(curves.ValidationRMSE_m3s), middle(curves.ValidationRMSEHighStage_m3s), ...
    prctile(curves.ValidationRMSEHighStage_m3s, [25 75]));

t = load_results(cfg, "flood_thresholds");
used = isfinite(t.Flow_m3s);
forms = 100 * abs(t.FlowPowerLaw_m3s - t.FlowMonotone_m3s) ./ t.Flow_m3s;
fprintf('%-9s %8s %14s %7s %7s %9s %10s   %s\n', 'Category', 'Cases', 'Within range', 'Above', ...
    'Below', 'No curve', 'Locations', 'Power law and monotone, median (95th)');
for category = [cfg.Categories "Total"]
    row = t.Category == category | category == "Total";
    is = @(label) sum(row & t.StageRangeCheck == label);
    fprintf('%-9s %8d %8d (%2.0f%%) %7d %7d %9d %10d   %.1f%% (%.0f%%)\n', category, sum(row), ...
        sum(row & used), 100 * sum(row & used) / sum(row), is("above range"), is("below range"), is("no valid curve"), ...
        numel(unique(t.StationID(row & used))), middle(forms(row & used)), prctile(forms(row & used), 95));
end
fixed = 100 * abs(t.FlowPowerLaw2025_m3s - t.Flow_m3s) ./ t.Flow_m3s;
fixed = fixed(used & t.Year ~= 2025);
fprintf('Power law of 2025 in the other years: median %.1f%%, 95th percentile %.0f%%\n', ...
    middle(fixed), prctile(fixed, 95));

disp('Change in 6-h CSI (range over the four years)');
s = load_results(cfg, "threshold_sensitivity");
for conversion = unique(s.Conversion, 'stable')'
    for category = cfg.Categories
        row = s.Conversion == conversion & s.Category == category;
        fprintf('  %-18s %-9s median %.3f to %.3f; 95th percentile of |change| %.2f to %.2f\n', ...
            conversion, category, min(s.MedianChange(row)), max(s.MedianChange(row)), ...
            min(s.AbsoluteChange95Percent(row)), max(s.AbsoluteChange95Percent(row)));
    end
end
end

function report_event_example(cfg)
section('Text S3 and Figure S7: Guadalupe River at Comfort, 2025');
x = load_results(cfg, "event_series").Example;
fprintf('Observed peak %.0f m3/s at %s UTC\n', x.ObservedPeak, x.ObservedPeakTime);
for name = ["OneForecast", "ManyForecasts"]
    p = x.(name);
    fprintf('%s: peak %.0f m3/s at %s, issued %s, PE %.0f%%, TPE %+d h\n', name, p.Peak, ...
        p.PeakTime, p.PeakIssue, p.PE, p.TPE);
end
end

function report_letter_groups(general, groups, status, floods)
section('Letter to the reviewers');
for g = [status groups.DamDensity groups.DamStorage]
    print_groups(g, general.NSE(:, [1 6 12]));
end
better = general.Paired.NWM(:, 1) > general.Paired.Persistence(:, 1);
few = groups.DamCount.Index <= 2;
many = groups.DamCount.Index >= 5;
fprintf('1 h: NWM better than persistence in %.0f%% of basins with 0-10 dams, %.1f%% with more than 100\n', ...
    100 * mean(better(few)), 100 * mean(better(many)));
pairs = squeeze(sum(isfinite(floods.PE) & isfinite(floods.PEPersistence), [1 3]));
fprintf('Annual peaks with PE for both, by hours before the crest: %d to %d\n', min(pairs), max(pairs));
end

function print_groups(group, values)
fprintf('%s: number of locations, median NSE at 1, 6 and 12 h\n', group.Title);
for k = 1:numel(group.Labels)
    use = group.Index == k;
    fprintf('  %-30s %5d %s\n', group.Labels(k), sum(use), numbers(middle(values(use, :))));
end
end

function value = middle(values)
value = median(values, 1, 'omitnan');
end

function text = numbers(values)
text = sprintf(' %.2f', values);
end

function section(name)
fprintf('\n%s\n%s\n', name, repmat('-', 1, strlength(name)));
end
