function figure_S8(cfg)
%FIGURE_S8  Observed and forecast streamflow in three floods of 2025.
%   Each forecast line joins the values with one lead time from successive
%   forecasts. Dashed lines are the flood thresholds inside the rating range.

events = load_results(cfg, "event_series").Events;
colors = figure_colors;
colors = colors(5:7, :);
thresholdColors = [.95 .85 .4; .95 .6 .2; .85 .3 .2; .6 .2 .5];
fig = figure('Color', 'w', 'Position', [50 50 1200 900]);
layout = tiledlayout(fig, 3, 3, 'TileSpacing', 'compact', 'Padding', 'compact');

for row = 1:3
    for e = 1:3
        if row > numel(events(e).Stations)
            continue
        end
        station = events(e).Stations(row);
        time = events(e).Time;
        ax = nexttile(layout, 3 * (row - 1) + e);
        hold(ax, 'on');
        set(ax, 'FontSize', 11, 'LineWidth', 1);
        curves = plot(ax, time, station.Observed, 'k', 'LineWidth', 1.5);
        for k = 1:3
            curves(1 + k) = plot(ax, time, station.Forecast(:, k), 'Color', colors(k, :), 'LineWidth', 1.4);
        end
        for c = 1:4
            curves(4 + c) = plot(ax, time, repmat(station.Thresholds(c), size(time)), '--', ...
                'Color', thresholdColors(c, :), 'LineWidth', 1);
        end
        xtickformat(ax, 'MM/dd-HH');
        xtickangle(ax, 25);
        xlim(ax, time([1 end]));
        if e == 1
            ylabel(ax, 'Streamflow [m^3/s]');
        end
        if row == 3
            xlabel(ax, 'Valid time (UTC)');
        end
        grid(ax, 'on');
        box(ax, 'on');
        letter = char('a' + 3 * (row - 1) + e - 1);
        panel_title(ax, {char(letter + " " + events(e).Name), char("USGS " + station.StationID)});
    end
end
names = ["Observation", "NWM, 1-h lead", "NWM, 6-h lead", "NWM, 12-h lead", ...
    "Action", "Minor flood", "Moderate flood", "Major flood"];
key = legend(curves, names, 'Orientation', 'horizontal', 'NumColumns', 4, 'Box', 'off', 'FontSize', 11);
key.Layout.Tile = 'south';
save_figure(fig, cfg, "Figure_S8");
end
