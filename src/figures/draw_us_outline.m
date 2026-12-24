function draw_us_outline(ax, cfg)
%DRAW_US_OUTLINE  Draw the outline of the contiguous United States.

outline = readmatrix(fullfile(cfg.Data, 'us_outline.csv'));
patch(ax, outline(:, 1), outline(:, 2), 'w', 'EdgeColor', 'k', 'LineWidth', 1, ...
    'HandleVisibility', 'off');
xlim(ax, [-126 -66]);
ylim(ax, [24 51]);
set(ax, 'XColor', 'w', 'YColor', 'w', 'FontSize', 13);
end
