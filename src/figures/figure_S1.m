function figure_S1(cfg)
%FIGURE_S1  NSE by calendar year (a) and by NWM version (b).

scores = load_results(cfg, "version_scores");
fig = figure('Color', 'w', 'Position', [80 100 1000 300]);
tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'loose');
draw_panel(scores.NSEByYear, string(scores.Years), scores.LeadHours, 'a');
draw_panel(scores.NSEByVersion, scores.Versions, scores.LeadHours, 'b');
legend('Location', 'northeastoutside');
save_figure(fig, cfg, "Figure_S1");
end

function draw_panel(values, labels, leads, letter)
ax = nexttile;
hold(ax, 'on');
colors = lines(4);
centers = 1 + 1.6 * (0:numel(labels) - 1);
for k = 1:numel(leads)
    [~, group] = ndgrid(1:size(values, 1), 1:numel(labels));
    y = values(:, :, k);
    use = isfinite(y);
    boxchart(ax, reshape(centers(group(use)), [], 1) + (k - 2.5) * .20, y(use), 'BoxWidth', .18, ...
        'BoxFaceColor', colors(k, :), 'MarkerColor', colors(k, :), 'MarkerStyle', '.', ...
        'DisplayName', leads(k) + " h");
end
for boundary = centers(1:end-1) + .8
    xline(ax, boundary, '--', 'Color', 'k', 'LineWidth', 1, 'HandleVisibility', 'off');
end
set(ax, 'FontSize', 13, 'LineWidth', 1, 'XLim', centers([1 end]) + [-.8 .8], 'YLim', [-1 1], ...
    'XTick', centers, 'XTickLabel', labels);
ylabel(ax, 'NSE [-]');
grid(ax, 'on');
panel_title(ax, letter);
end
