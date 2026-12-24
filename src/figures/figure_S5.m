function figure_S5(cfg)
%FIGURE_S5  NSE against basin aridity, colored by the density of points.

scores = load_results(cfg, "general_scores");
aridity = read_basins(cfg, scores.StationID).AridityIndex;
leads = [6 12 18];
xLimits = [0 5];
yLimits = [-2 1];
highest = 5;   % upper end of the color scale, in points per cell
anchors = [.96 .98 .99; .80 .90 .96; .58 .78 .90; .36 .60 .82; .18 .42 .68; .06 .24 .47];
gray = [.35 .35 .35];

fig = figure('Color', 'w', 'Position', [50 50 900 300]);
for k = 1:3
    y = scores.NSE(:, leads(k));
    inside = aridity >= xLimits(1) & aridity <= xLimits(2) & y >= yLimits(1) & y <= yLimits(2);
    x = aridity(inside);
    y = y(inside);
    [count, ~, ~, i, j] = histcounts2(x, y, linspace(xLimits(1), xLimits(2), 151), ...
        linspace(yLimits(1), yLimits(2), 151));
    [density, order] = sort(min(count(sub2ind(size(count), i, j)), highest));

    ax = axes('Parent', fig, 'Position', [.075 + (k - 1) * .30, .18, .255, .70]);
    hold(ax, 'on');
    scatter(ax, x(order), y(order), 12, density, 'filled', 'MarkerFaceAlpha', .8);
    xline(ax, 1, '--', 'Color', gray, 'LineWidth', 1);
    yline(ax, .5, '--', 'Color', gray, 'LineWidth', 1);
    set(ax, 'XLim', xLimits, 'YLim', yLimits, 'XTick', 0:5, 'YTick', -2:.5:1, 'FontName', 'Arial', ...
        'FontSize', 12, 'LineWidth', 1, 'TickDir', 'out', 'TickLength', [.015 .015], ...
        'Layer', 'top', 'XColor', [.2 .2 .2], 'YColor', [.2 .2 .2]);
    colormap(ax, interp1(linspace(0, 1, 6), anchors, linspace(0, 1, 256)));
    clim(ax, [1 highest]);
    xlabel(ax, 'Aridity index [PET/P]', 'FontSize', 13);
    if k == 1
        ylabel(ax, 'NSE [-]', 'FontSize', 13);
    else
        ax.YTickLabel = [];
    end
    panel_title(ax, sprintf('%c  LT = %d h', 'a' + k - 1, leads(k)));
end
bar = colorbar(ax, 'Position', [.9058 .2248 .0125 .4252], 'Ticks', 1:highest, 'FontName', 'Arial', ...
    'FontSize', 12, 'LineWidth', .7, 'TickDirection', 'out');
bar.Label.String = 'Point density';
save_figure(fig, cfg, "Figure_S5");
end
