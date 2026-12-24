function draw_boxes(ax, values, color, orientation)
%DRAW_BOXES  Filled boxplot of every column of VALUES in existing axes.

position = ax.Position;
boxplot(ax, values, 'Orientation', orientation);
for part = findobj(ax, 'Tag', 'Box')'
    patch(ax, part.XData, part.YData, color, 'FaceAlpha', .5, 'EdgeColor', 'k', 'LineWidth', 1);
end
set(findobj(ax, 'Tag', 'Outliers'), 'Marker', 'o', 'MarkerEdgeColor', 'k', ...
    'MarkerFaceColor', 'none', 'MarkerSize', 4);
set(findobj(ax, 'Tag', 'Whisker'), 'Color', 'k');
set(findobj(ax, 'Tag', 'Median'), 'Color', 'k', 'LineWidth', 1.5);
ax.Position = position;
box(ax, 'off');
end
