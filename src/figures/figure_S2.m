function figure_S2(cfg)
%FIGURE_S2  Forecast locations by basin class, ecoregion and number of dams.

basins = read_basins(cfg, selected_stations(cfg));
groups = basin_groups(basins);
natural = basins.ReferenceClass == "Ref";
colors = figure_colors;
orange = colors(1, :);
blue = colors(2, :);
fig = figure('Color', 'w', 'Position', [50 50 1200 500]);

ax = axes('Parent', fig, 'Position', [.05 .1 .5 .8]);
hold(ax, 'on');
draw_us_outline(ax, cfg);
altered = scatter(ax, basins.Longitude(~natural), basins.Latitude(~natural), 20, orange, 'filled');
near = scatter(ax, basins.Longitude(natural), basins.Latitude(natural), 20, blue, 'filled');
legend(ax, [near altered], {'Near-natural', 'Human-altered'}, 'Box', 'off');
panel_title(ax, 'a');
ax.Title.VerticalAlignment = 'middle';
ax = draw_counts(fig, [.1 .1524 .0965 .1237], [sum(natural) sum(~natural)], ...
    ["Near-natural", "Human-altered"], [blue; orange]);
ax.FontSize = 11;

counts = @(g) accumarray(g.Index, 1, [numel(g.Labels) 1])';
ax = draw_counts(fig, [.61 .64 .3625 .24], counts(groups.Ecoregion), groups.Ecoregion.Labels, orange);
panel_title(ax, 'b');
ax.Title.VerticalAlignment = 'middle';
ax = draw_counts(fig, [.61 .17 .3625 .24], counts(groups.DamCount), groups.DamCount.Labels, orange);
xlabel(ax, 'Number of Dams');
panel_title(ax, 'c');
ax.Title.VerticalAlignment = 'middle';
save_figure(fig, cfg, "Figure_S2");
end

function ax = draw_counts(fig, position, counts, labels, colors)
ax = axes('Parent', fig, 'Position', position);
hold(ax, 'on');
n = numel(counts);
bars = bar(ax, counts, 'FaceColor', 'flat');
bars.CData = repmat(colors, n / size(colors, 1), 1);
text(ax, 1:n, counts, string(counts), 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'FontSize', 10);
ylabel(ax, 'Count [-]');
set(ax, 'XLim', [.5 n + .5], 'XTick', 1:n, 'XTickLabel', labels, 'FontSize', 12, 'LineWidth', 1);
end
