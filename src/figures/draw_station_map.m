function ax = draw_station_map(fig, position, cfg, basins, values, limits, label)
%DRAW_STATION_MAP  Map of station values, orange for low and blue for high.
%   Values beyond LIMITS take the end colors. Missing values are not drawn.

ax = axes('Parent', fig, 'Position', position);
hold(ax, 'on');
draw_us_outline(ax, cfg);
scatter(ax, basins.Longitude, basins.Latitude, 10, values, 'filled', 'MarkerEdgeColor', 'none');
anchors = [.90 .45 .15; .95 .65 .30; .98 .85 .65; .95 .95 .95; .75 .85 .95; .45 .65 .85; .10 .30 .60];
colormap(ax, interp1(linspace(0, 1, 7), anchors, linspace(0, 1, 256)));
clim(ax, limits);
panel_title(ax, label);
ax.Title.VerticalAlignment = 'middle';
end
