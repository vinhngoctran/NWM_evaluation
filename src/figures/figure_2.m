function figure_2(cfg)
%FIGURE_2  NSE by basin attributes and by flow condition.

scores = load_results(cfg, "general_scores");
basins = read_basins(cfg, scores.StationID);
leads = [1 6 12];
leadLabels = compose("LT = %d-h", leads);
groups = basin_groups(basins);
panels = [groups.DamCount groups.Ecoregion groups.Geology groups.Area groups.Population];
positions = [.05 .65 .30 .30; .38 .65 .35 .30; .76 .65 .20 .30; ...
    .05 .15 .32 .30; .40 .15 .22 .30; .65 .15 .25 .30];

fig = figure('Color', 'w', 'Position', [50 100 1200 500]);
for k = 1:6
    if k < 6
        labels = panels(k).Labels;
        name = panels(k).Title;
        limits = [-1 1];
        data = arrayfun(@(i) scores.NSE(panels(k).Index == i, leads), 1:numel(labels), ...
            'UniformOutput', false);
    else
        labels = ["Low flows", "Medium flows", "High flows"];
        name = "Flow condition";
        limits = [-2 1];
        data = {scores.NSELow(:, leads), scores.NSEMedium(:, leads), scores.NSEHigh(:, leads)};
    end
    [ax, boxes] = draw_grouped_boxes(fig, positions(k, :), data, labels, leadLabels, limits, 11);
    if k == 1 || k == 4
        ylabel(ax, 'NSE [-]');
    end
    panel_title(ax, char('a' + k - 1) + " " + name);
    ax.Title.VerticalAlignment = 'middle';
end
legend(boxes, leadLabels, 'Location', 'northeastoutside', 'Box', 'off');
save_figure(fig, cfg, "Figure_2");
end
