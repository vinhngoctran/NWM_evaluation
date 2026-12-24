function figure_3(cfg)
%FIGURE_3  Annual flood peaks and detection of flood hours.
%   a, b  PE and TPE of all annual peaks, by hours before the observed crest
%   c, d  median over the years at each station, 6 hours before the crest
%   e-g   POD, FAR and CSI by flood category and lead time

scores = load_results(cfg, "flood_scores");
basins = read_basins(cfg, scores.StationID);
fig = figure('Color', 'w', 'Position', [50 50 1200 900]);

%% a, b
offsets = [1 3 6 9 12 15 18];
peaks = @(values) reshape(permute(values(:, offsets, :), [1 3 2]), [], numel(offsets));
draw_peak_boxes(fig, [.07 .85 .25 .1], peaks(scores.PE), [-100 100], 'PE [%]', 'a');
ax = draw_peak_boxes(fig, [.07 .70 .25 .1], peaks(scores.TPE), [-18 18], 'TPE [h]', 'b');
ax.XTickLabel = offsets;
xlabel(ax, 'Initialization offset [h]');

%% c, d
draw_peak_maps(fig, cfg, basins, scores, 6, .70, 'cd');

%% e-g
leads = [3 6 12 18];
leadLabels = compose("LT = %d-h", leads);
labels = ["Action", "Minor flood", "Moderate flood", "Major flood"];
names = ["POD", "FAR", "CSI"];
for k = 1:3
    data = arrayfun(@(c) scores.(names(k))(:, leads, c), 1:4, 'UniformOutput', false);
    [ax, boxes] = draw_grouped_boxes(fig, [.07 + (k - 1) * .30 .47 .25 .14], data, labels, ...
        leadLabels, [0 1], 13);
    ylabel(ax, names(k) + " [-]");
    panel_title(ax, char('e' + k - 1));
end
legend(boxes, leadLabels, 'Position', [.825 .6135 .09 .0889], 'Box', 'off');
save_figure(fig, cfg, "Figure_3");
end

function ax = draw_peak_boxes(fig, position, values, limits, label, letter)
ax = axes('Parent', fig, 'Position', position);
hold(ax, 'on');
colors = figure_colors;
draw_boxes(ax, values, colors(1, :), 'vertical');
n = size(values, 2);
plot(ax, [0 n + 1], [0 0], '--', 'Color', [.5 .5 .5]);
set(ax, 'XLim', [.5 n + .5], 'YLim', limits, 'XTick', 1:n, 'XTickLabel', [], 'FontSize', 13, ...
    'LineWidth', 1, 'Position', position);
ylabel(ax, label);
panel_title(ax, letter);
end
