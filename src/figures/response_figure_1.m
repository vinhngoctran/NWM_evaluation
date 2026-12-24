function response_figure_1(cfg)
%RESPONSE_FIGURE_1  Assimilation, normalized dam measures and developed land.
%   Shown only in the letter to the reviewers.
%   a-d  NSE by assimilation status, dam density, dam storage, developed land
%   e, f percent of basins where the NSE of the NWM exceeds that of persistence

scores = load_results(cfg, "general_scores");
basins = read_basins(cfg, scores.StationID);
groups = basin_groups(basins);
status = read_assimilation_status(cfg, scores.StationID);
leads = [1 6 12];
leadLabels = compose("LT = %d-h", leads);
fig = figure('Color', 'w', 'Position', [50 60 1250 680]);

%% a-d
panels = [status groups.DamDensity groups.DamStorage groups.Developed];
axisLabels = ["Observation used in sampled analyses", "Dams per 1,000 km^2", ...
    "Storage / mean annual runoff [years]", "Developed area [%]"];
positions = [.06 .585 .25 .32; .375 .585 .28 .32; .71 .585 .28 .32; .06 .11 .25 .32];
for k = 1:4
    g = panels(k);
    data = arrayfun(@(i) scores.NSE(g.Index == i, leads), 1:numel(g.Labels), 'UniformOutput', false);
    [ax, boxes] = draw_grouped_boxes(fig, positions(k, :), data, g.Labels, leadLabels, [-1 1], 11);
    if k == 1 || k == 4
        ylabel(ax, 'NSE [-]');
    end
    xlabel(ax, axisLabels(k));
    panel_title(ax, char('a' + k - 1) + " " + g.Title);
end
key = legend(boxes, leadLabels, 'Orientation', 'horizontal', 'Box', 'off', 'FontSize', 11);
key.Position = [.35 .955 .3 .035];

%% e, f
area = groups.Area;
area.Labels = ["0-100", "101-500", "501-1,000", "1,001-5,000", "5,001-10,000", ">10,000"];
draw_comparison(fig, [.375 .11 .20 .32], scores.Paired, area, "e Drainage area", "km^2");
dams = struct('Labels', ["0", "1-10", "11-50", "51-100", "101-500", ">500"], ...
    'Index', discretize(basins.DamCount, [-Inf 0 10 50 100 500 Inf], 'IncludedEdge', 'right'));
draw_comparison(fig, [.71 .11 .20 .32], scores.Paired, dams, "f Dam count", "dams");
save_figure(fig, cfg, "Response_Figure_1");
end

function draw_comparison(fig, position, paired, group, name, unit)
ax = axes('Parent', fig, 'Position', position);
hold(ax, 'on');
colors = interp1([0 .5 1], [.70 .85 .95; .25 .55 .80; .03 .16 .38], linspace(0, 1, 6));
markers = 'osd^vp';
complete = all(isfinite(paired.NWM) & isfinite(paired.Persistence), 2);
for k = 1:6
    use = group.Index == k & complete;
    share = 100 * mean(paired.NWM(use, :) > paired.Persistence(use, :), 1);
    plot(ax, 1:18, share, '-', 'Color', colors(k, :), 'LineWidth', 1.4, 'Marker', markers(k), ...
        'MarkerSize', 4.5, 'MarkerFaceColor', colors(k, :), 'DisplayName', group.Labels(k));
end
plot(ax, [1 18], [50 50], '--', 'Color', [.5 .5 .5], 'LineWidth', 1, 'HandleVisibility', 'off');
set(ax, 'XLim', [1 18], 'YLim', [0 60], 'XTick', [1 6 12 18], 'Box', 'on', 'FontSize', 11, 'LineWidth', 1);
xlabel(ax, 'Lead time [h]');
ylabel(ax, {'Basins where NWM is', 'better than persistence [%]'});
panel_title(ax, name);
key = legend(ax, 'Box', 'off', 'FontSize', 9);
title(key, unit);
key.Position = [position(1) + position(3) + .004, .15, .075, .25];
end
