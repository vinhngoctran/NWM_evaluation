function figure_S3(cfg)
%FIGURE_S3  Aggregated ecoregions of GAGES-II and the forecast locations.
%   Each area has a number that is repeated in the legend, so the figure can be
%   read without color. The legend counts locations by the ecoregion that covers
%   most of the basin. A gauge can therefore lie in a neighboring ecoregion.

basins = read_basins(cfg, selected_stations(cfg));
region = basin_groups(basins).Ecoregion;
outlines = readtable(fullfile(cfg.Data, 'ecoregion_outlines.csv'), 'TextType', 'string');
borders = readmatrix(fullfile(cfg.Data, 'state_borders.csv'));
colors = ["#3796E7", "#118A6B", "#006E8C", "#935CA9", "#67C180", "#FFC74B", "#BE4B52", "#D48706", "#C0C79E"];
textSize = 19;

fig = figure('Color', 'w', 'Position', [50 50 1150 800]);
ax = axes('Parent', fig, 'Position', [.01 .01 .98 .98]);
hold(ax, 'on');
warningState = warning('off', 'MATLAB:polyshape:repairedBySimplify');
restore = onCleanup(@() warning(warningState));
for k = 1:numel(region.Labels)
    part = outlines(outlines.Ecoregion == region.Labels(k), :);
    [~, ~, ring] = unique(part.Ring);
    x = splitapply(@(v) {v}, part.x_km, ring);
    y = splitapply(@(v) {v}, part.y_km, ring);
    plot(ax, polyshape(x, y), 'FaceColor', colors(k), 'FaceAlpha', 1, 'EdgeColor', 'w', 'LineWidth', .8);
end
plot(ax, borders(:, 1), borders(:, 2), '-', 'Color', [.25 .25 .25 .55], 'LineWidth', .5);
[x, y] = albers(basins.Latitude, basins.Longitude);
scatter(ax, x, y, 5, 'k', 'filled', 'MarkerFaceAlpha', .65);

% Numbers on the map: ecoregion, x and y in km. Large separate areas have their own number.
places = [1 220 2060; 2 1240 1720; 2 200 1450; 3 250 2690; 4 1720 2440; 5 475 1293; 5 1500 480; ...
    6 778 1500; 6 268 1049; 7 -2039 2463; 7 -1335 2598; 7 -898 1732; 8 -480 2000; ...
    9 -1760 2829; 9 -1700 1900; 9 -1540 1230];
angle = linspace(0, 2 * pi, 60);
for place = places'
    patch(ax, place(2) + 55 * cos(angle), place(3) + 55 * sin(angle), 'w', 'EdgeColor', 'k', 'LineWidth', .8);
    text(ax, place(2), place(3), string(place(1)), 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', 'FontSize', textSize - 5, 'FontWeight', 'bold');
end
axis(ax, 'equal', 'off');
xlim(ax, [-2400 2300]);
ylim(ax, [60 3200]);

%% Legend in the empty corner below the southwestern states
counts = accumarray(region.Index, 1, [numel(region.Labels) 1]);
for k = 1:numel(region.Labels)
    row = 930 - (k - 1) * 102;
    patch(ax, -2350 + [0 68 68 0], row + [-34 -34 34 34], 'w', 'FaceColor', colors(k), 'EdgeColor', 'none');
    count = regexprep(string(counts(k)), '(\d)(\d{3})$', '$1,$2');
    text(ax, -2250, row, k + "  " + region.Labels(k) + " (n = " + count + ")", ...
        'FontSize', textSize, 'VerticalAlignment', 'middle');
end
save_figure(fig, cfg, "Figure_S3");
end
