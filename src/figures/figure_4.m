function figure_4(cfg)
%FIGURE_4  The NWM compared with two regional forecast systems.
%   Top     difference in NSE at 6 hours for CNRFC (a) and TVA (b), and a map of
%           both regions
%   Bottom  POD, FAR and CSI for the Action threshold at 6 and 12 hours
%   The background maps need an internet connection.

scores = load_results(cfg, "regional_scores");
regions = ["CNRFC", "TVA"];
colors = [.05 .38 .58; .78 .30 .10];
markers = 'o^';
limits = {[31.5 43; -125.5 -113.5], []};   % latitude; longitude
positions = {[.055 .695 .22 .26], [.755 .695 .22 .26]};

fig = figure('Color', 'w', 'Units', 'centimeters', 'Position', [1 1 35 22]);
maps = cell(1, 2);
for k = 1:2
    r = scores.(regions(k));
    basins{k} = read_basins(cfg, r.StationID); %#ok<AGROW>
    if isempty(limits{k})
        limits{k} = [min(basins{k}.Latitude) - 1, max(basins{k}.Latitude) + 1; ...
            min(basins{k}.Longitude) - 1, max(basins{k}.Longitude) + 1];
    end
    maps{k} = draw_difference(fig, positions{k}, r, basins{k}, regions(k), limits{k}, 'a' + k - 1);
    draw_detection(fig, r, regions(k), colors(k, :), markers(k), k);
end
bar = colorbar(maps{2}, 'southoutside', 'Position', [.345 .686 .32 .012], 'Ticks', [-1 0 1], ...
    'TickLabels', {'\leq-1', '0', '\geq1'}, 'FontSize', 11);
bar.Label.String = '\DeltaNSE (6-h) [-]';
bar.Label.FontSize = 12;
for k = 1:2
    maps{k}.Position = positions{k};   % the color bar must not shrink the maps
end
drawnow;
for k = 1:2
    [latitude, longitude] = geolimits(maps{k});
    limits{k} = [latitude; longitude];
end
draw_locations(fig, basins, regions, colors, markers, limits);
annotation(fig, 'line', [.515 .515], [.075 .635], 'Color', [.82 .82 .82], 'LineWidth', .8);
save_figure(fig, cfg, "Figure_4");
end

function gx = draw_difference(fig, position, r, basins, region, limits, letter)
% NSE of the NWM minus NSE of the regional forecast at 6 hours.
gx = background_map(fig, position, 'grayterrain');
geolimits(gx, limits(1, :), limits(2, :));
difference = r.NSE(:, 6, 1) - r.NSE(:, 6, 2);
paired = isfinite(difference);
geoscatter(gx, basins.Latitude(~paired), basins.Longitude(~paired), 27, [.6 .6 .6], 'o', ...
    'filled', 'MarkerEdgeColor', [.15 .15 .15], 'LineWidth', .5, 'HandleVisibility', 'off');
geoscatter(gx, basins.Latitude(paired), basins.Longitude(paired), 35, difference(paired), 'o', ...
    'filled', 'MarkerEdgeColor', [.15 .15 .15], 'LineWidth', .5, 'HandleVisibility', 'off');
anchors = [.72 .24 .08; .88 .48 .20; .97 .78 .56; .98 .98 .96; .64 .82 .88; .22 .53 .68; .03 .26 .43];
colormap(gx, interp1(linspace(-1, 1, 7), anchors, linspace(-1, 1, 256)));
clim(gx, [-1 1]);
panel_title(gx, sprintf('%c %s', letter, region));

label = sprintf('%s better:\n%d/%d', region, sum(difference < 0), numel(difference));
note = annotation(fig, 'textbox', [position(1) + .006, position(2) + .008, .5 * position(3), .06], ...
    'String', label, 'FontSize', 11, 'FontWeight', 'bold', 'BackgroundColor', 'w', ...
    'EdgeColor', 'none', 'Margin', 1, 'FitBoxToText', 'on');
drawnow;
corner = note.Position;
corner(2) = position(2) + .008;
corner(1) = position(1) + .006;
if region == "TVA"
    corner(1) = position(1) + position(3) - corner(3) - .006;
end
note.Position = corner;
end

function draw_locations(fig, basins, regions, colors, markers, limits)
position = [.335 .74 .34 .215];
gx = background_map(fig, position, 'grayland');
geolimits(gx, [23 51], [-127 -65]);
for k = 1:2
    area = limits{k};
    geoplot(gx, area(1, [1 2 2 1 1]), area(2, [1 1 2 2 1]), '--', 'Color', colors(k, :), ...
        'LineWidth', 1.3, 'HandleVisibility', 'off');
    points(k) = geoscatter(gx, basins{k}.Latitude, basins{k}.Longitude, 19, colors(k, :), ...
        markers(k), 'filled', 'MarkerEdgeColor', 'w', 'LineWidth', .35); %#ok<AGROW>
    names(k) = regions(k) + " (n = " + height(basins{k}) + ")"; %#ok<AGROW>
end
key = legend(gx, points, names, 'Orientation', 'horizontal', 'Box', 'off', 'FontSize', 11);
key.Position = [.35 .748 .31 .027];
gx.Position = position;
end

function draw_detection(fig, r, region, color, marker, k)
% One set of stations in all six panels of a region: all scores are defined
% for both models at both lead times.
names = ["POD", "FAR", "CSI"];
leads = [6 12];
complete = complete_scores(r);
left = .06 + (k - 1) * .495;
annotation(fig, 'textbox', [left .600 .42 .038], 'String', region + " vs NWM", 'EdgeColor', 'none', ...
    'FontName', 'HelveticaNeue-CondensedBold', 'FontWeight', 'bold', 'FontSize', 14, ...
    'HorizontalAlignment', 'center');
bottom = [.370 .090];
for row = 1:2
    for column = 1:3
        values = squeeze(r.(names(column))(complete, leads(row), 1, :));   % 1 = Action
        ax = axes('Parent', fig, 'Position', [left + (column - 1) * .152, bottom(row), .122, .185], ...
            'PositionConstraint', 'innerposition', 'FontSize', 12, 'LineWidth', .8);
        hold(ax, 'on');
        plot(ax, [0 1], [0 1], '--', 'Color', [.3 .3 .3], 'LineWidth', .9);
        scatter(ax, values(:, 1), values(:, 2), 30, color, marker, 'filled', ...
            'MarkerEdgeColor', [.18 .18 .18], 'LineWidth', .45);
        set(ax, 'XLim', [0 1], 'YLim', [0 1], 'XTick', [0 .5 1], 'YTick', [0 .5 1], 'Box', 'on');
        if row == 2
            xlabel(ax, 'NWM');
        end
        if column == 1 && region == "CNRFC"
            ylabel(ax, 'RFC');
        elseif column == 1
            ylabel(ax, region);
        end
        letter = 'a' + 1 + (k - 1) * 6 + (row - 1) * 3 + column;
        panel_title(ax, sprintf('%c %s (%d-h)', letter, names(column), leads(row)));
        advantage = values(:, 1) - values(:, 2);
        if names(column) == "FAR"
            advantage = -advantage;   % lower is better
        end
        text(ax, .045, .95, sprintf('NWM  %d\n%s  %d\nTie  %d', sum(advantage > 1e-10), region, ...
            sum(advantage < -1e-10), sum(abs(advantage) <= 1e-10)), ...
            'VerticalAlignment', 'top', 'FontSize', 10);
    end
end
end

function gx = background_map(fig, position, basemap)
gx = geoaxes('Parent', fig, 'Position', position, 'Basemap', basemap, 'FontSize', 12, ...
    'LineWidth', .8, 'Grid', 'off');
hold(gx, 'on');
gx.LatitudeLabel.String = '';
gx.LongitudeLabel.String = '';
gx.Scalebar.Visible = 'off';
if ~isempty(which('usastatelo.shp'))   % part of the Mapping Toolbox
    states = shaperead('usastatelo.shp', 'UseGeoCoords', true);
    geoplot(gx, [states.Lat], [states.Lon], 'Color', [.42 .42 .42], 'LineWidth', .35, ...
        'HandleVisibility', 'off');
end
end
