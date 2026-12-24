function figure_S4(cfg)
%FIGURE_S4  NSE of the NWM and of persistence at identical times.

scores = load_results(cfg, "general_scores");
complete = all(isfinite(scores.Paired.NWM) & isfinite(scores.Paired.Persistence), 2);
nwm = scores.Paired.NWM(complete, :);
persistence = scores.Paired.Persistence(complete, :);
blue = [.10 .30 .70];
orange = [.85 .325 .098];
light = @(color) .45 * color + .55;
limits = [-1 1];
fig = figure('Color', 'w', 'Units', 'centimeters', 'Position', [1 1 35 22]);

%% a
position = [.06 .12 .28 .805];
ax = axes('Parent', fig, 'Position', position, 'FontSize', 12, 'LineWidth', 1);
hold(ax, 'on');
xlim(ax, limits);
values = nan(size(nwm, 1), 36);
values(:, 1:2:end) = nwm;
values(:, 2:2:end) = persistence;
centers = reshape([(1:18) - .18; (1:18) + .18], 1, []);
colors = repmat([blue; orange], 18, 1);
boxplot(ax, values, 'Orientation', 'horizontal', 'Positions', centers, 'Widths', .28, ...
    'Colors', colors, 'Symbol', 'o', 'OutlierSize', 2, 'Labels', repmat({''}, 1, 36));
for part = findobj(ax, 'Tag', 'Box')'
    [~, k] = min(abs(centers - mean([min(part.YData) max(part.YData)])));
    patch(ax, part.XData, part.YData, light(colors(k, :)), 'EdgeColor', 'k', 'LineWidth', .7);
end
for part = findobj(ax, 'Tag', 'Median')'   % draw the medians above the filled boxes
    plot(ax, part.XData, part.YData, 'k-', 'LineWidth', 1.2);
end
set(findobj(ax, '-regexp', 'Tag', 'Whisker|Adjacent'), 'Color', [.25 .25 .25], ...
    'LineStyle', '-', 'LineWidth', .7);
for part = findobj(ax, 'Tag', 'Outliers')'
    part.XData(part.XData < limits(1)) = NaN;
    set(part, 'MarkerEdgeColor', [.45 .45 .45], 'MarkerSize', 2);
end
xline(ax, 0, ':', 'Color', [.6 .6 .6]);
set(ax, 'XLim', limits, 'YLim', [.35 18.65], 'YTick', 1:18, 'YTickLabel', string(1:18), 'FontSize', 12);
xlabel(ax, 'NSE [-]');
ylabel(ax, 'Lead time [h]');
box(ax, 'off');
panel_title(ax, 'a');
key(1) = patch(ax, NaN, NaN, light(blue), 'EdgeColor', 'k');
key(2) = patch(ax, NaN, NaN, light(orange), 'EdgeColor', 'k');
key = legend(ax, key, {'NWM', 'Persistence'}, 'Orientation', 'horizontal', 'Box', 'off', 'FontSize', 12);
key.Position = [.06 .012 .28 .03];
ax.Position = position;

%% b-e
leads = [1 3 6 12];
for k = 1:4
    left = .415 + .305 * mod(k - 1, 2);
    bottom = .56 - .44 * (k > 2);
    ax = axes('Parent', fig, 'Position', [left bottom .245 .365], ...
        'PositionConstraint', 'innerposition', 'FontSize', 12, 'LineWidth', 1);
    hold(ax, 'on');
    x = nwm(:, leads(k));
    y = persistence(:, leads(k));
    plot(ax, limits, limits, 'k--', 'LineWidth', 1);
    inside = min(x, y) >= limits(1);
    scatter(ax, x(inside), y(inside), 9, .5 * blue + .5, 'filled', 'MarkerEdgeColor', 'none');
    set(ax, 'XLim', limits, 'YLim', limits, 'Box', 'on');
    if k > 2
        xlabel(ax, 'NSE_{NWM} [-]');
    end
    if mod(k, 2) == 1
        ylabel(ax, 'NSE_{Persistence} [-]');
    end
    panel_title(ax, sprintf('%c LT = %d-h', 'a' + k, leads(k)));
end
save_figure(fig, cfg, "Figure_S4");
end
