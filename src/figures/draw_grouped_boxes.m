function [ax, boxes] = draw_grouped_boxes(fig, position, data, groupLabels, leadLabels, limits, fontSize)
%DRAW_GROUPED_BOXES  Boxplots grouped by category, one box per lead time.
%   data{i} is a station x lead time array for group i. NaN is left out. Every
%   second group is shaded, and a dashed line marks 0.5.

spacing = 1.3;
n = numel(data);
[x, y, lead] = deal(cell(n, 1));
for i = 1:n
    [~, column] = ndgrid(1:size(data{i}, 1), 1:numel(leadLabels));
    use = ~isnan(data{i});
    x{i} = repmat(i * spacing, nnz(use), 1);
    y{i} = reshape(data{i}(use), [], 1);
    lead{i} = reshape(column(use), [], 1);
end
lead = categorical(vertcat(lead{:}), 1:numel(leadLabels), leadLabels);

ax = axes('Parent', fig, 'Position', position);
hold(ax, 'on');
for i = 1:2:n
    patch(ax, spacing * (i + [-.5 .5 .5 -.5]), limits([1 1 2 2]), [.8 .8 .8], ...
        'EdgeColor', 'none', 'FaceAlpha', .5);
end
boxes = boxchart(ax, vertcat(x{:}), vertcat(y{:}), 'GroupByColor', lead);
colors = figure_colors;
for k = 1:numel(boxes)
    set(boxes(k), 'BoxFaceColor', colors(k, :), 'MarkerStyle', 'o', 'MarkerSize', 4, ...
        'MarkerColor', 'k', 'LineWidth', .5);
end
xlim(ax, spacing * [.5 n + .5]);
ylim(ax, limits);
plot(ax, xlim(ax), [.5 .5], '--', 'Color', [.5 .5 .5], 'LineWidth', 1);
set(ax, 'XTick', spacing * (1:n), 'XTickLabel', groupLabels, 'FontSize', fontSize, ...
    'LineWidth', 1, 'Layer', 'top');
end
