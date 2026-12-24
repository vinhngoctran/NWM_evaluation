function figure_1(cfg)
%FIGURE_1  General performance of the NWM.
%   a-c  NSE at 1, 6 and 12 hours, with distributions by basin class
%   d    NSE at every lead time
%   e    |PBIAS| of every forecast cycle, full range and zoom to 0-100%

scores = load_results(cfg, "general_scores");
basins = read_basins(cfg, scores.StationID);
natural = basins.ReferenceClass == "Ref";
colors = figure_colors;
blue = [.1 .3 .7];
gray = [.5 .5 .5];
fig = figure('Color', 'w', 'Position', [50 50 1200 900]);

%% a-c
leads = [1 6 12];
for k = 1:3
    left = .085 + (k - 1) * .32;
    values = scores.NSE(:, leads(k));
    ax = draw_station_map(fig, [left .72 .25 .25], cfg, basins, values, [-1 1], ...
        sprintf('%c LT = %d-h', 'a' + k - 1, leads(k)));
    if k == 3
        bar = colorbar(ax, 'Position', [.9422 .7248 .0128 .1035], 'FontSize', 11);
        bar.Label.String = 'NSE [-]';
    end
    ax = axes('Parent', fig, 'Position', [left - .027 .725 .0767 .073]);
    hold(ax, 'on');
    [f, x] = ecdf(values(~natural));
    altered = plot(ax, x, f, 'Color', colors(1, :), 'LineWidth', 1.5);
    [f, x] = ecdf(values(natural));
    near = plot(ax, x, f, 'Color', colors(2, :), 'LineWidth', 1.5);
    plot(ax, [.5 .5], [0 1], '--', 'Color', gray, 'LineWidth', 1);
    xlim(ax, [-1 1]);
    ylim(ax, [0 1]);
    xlabel(ax, 'NSE [-]');
    ylabel(ax, 'CDF [-]');
    set(ax, 'FontSize', 10, 'LineWidth', 1);
end
legend([near altered], {'Near-natural', 'Human-altered'}, ...
    'Position', [.7456 .7211 .08 .0441], 'Box', 'off');

%% d
position = [.055 .16 .25 .475];
ax = axes('Parent', fig, 'Position', position);
hold(ax, 'on');
draw_boxes(ax, scores.NSE, blue, 'horizontal');
plot(ax, [.5 .5], [0 19], '--', 'Color', gray, 'LineWidth', 1);
xlabel(ax, 'NSE [-]');
ylabel(ax, 'Lead time [h]');
set(ax, 'XLim', [-1 1], 'YLim', [.5 18.5], 'FontSize', 13, 'LineWidth', 1, 'Position', position);
panel_title(ax, 'd');

%% e
bias = scores.AbsoluteBias;
ax = draw_bias(fig, [.375 .16 .25 .475], bias, blue);
legend(ax, {'95%', '75%', '50%', '25%', 'Median'}, 'Location', 'southeast', 'Box', 'off');
panel_title(ax, 'e');
ax = draw_bias(fig, [.695 .16 .25 .475], bias, blue);
xlim(ax, [0 100]);
annotation(fig, 'rectangle', [.3718 .1544 .0198 .4833], 'LineWidth', 2, 'LineStyle', '--');
annotation(fig, 'arrow', [.4017 .6558], [.4178 .4178], 'LineWidth', 2, 'LineStyle', '--', ...
    'HeadWidth', 15, 'HeadLength', 15);
save_figure(fig, cfg, "Figure_1");
end

function ax = draw_bias(fig, position, bias, color)
ax = axes('Parent', fig, 'Position', position);
hold(ax, 'on');
transparency = [.15 .25 .40 .60];
for k = 1:4   % 95%, 75%, 50% and 25% ranges
    fill_range(ax, bias.Percentiles(k, :), bias.Percentiles(10 - k, :), bias.Cycle', ...
        color, transparency(k));
end
plot(ax, bias.Percentiles(5, :), bias.Cycle, 'Color', color, 'LineWidth', 2);
xlabel(ax, '|PBIAS| [%]');
ylim(ax, bias.Cycle([1 end]));
set(ax, 'FontSize', 13, 'LineWidth', 1);
box(ax, 'off');
end

function fill_range(ax, lower, upper, time, color, transparency)
% Fill each run of cycles with data. One NaN would hide the whole range.
change = diff([false, isfinite(lower) & isfinite(upper), false]);
first = find(change == 1);
last = find(change == -1) - 1;
for k = 1:numel(first)
    i = first(k):last(k);
    p = fill(ax, [lower(i) fliplr(upper(i))], [time(i) fliplr(time(i))], color, ...
        'EdgeColor', 'none', 'FaceAlpha', transparency);
    if k > 1
        p.HandleVisibility = 'off';
    end
end
end
