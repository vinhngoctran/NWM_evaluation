function figure_S7(cfg)
%FIGURE_S7  How PE and TPE are computed, and floods against persistence.
%   a  method of the paper: one forecast issued before the crest
%   b  alternative, not used: one lead time from many successive forecasts
%   c  median absolute PE of the NWM and of persistence, all annual peaks
%   d  median CSI of the NWM and of persistence at identical hours

example = load_results(cfg, "event_series").Example;
floods = load_results(cfg, "flood_scores");
blue = [0 .447 .698];
orange = [.835 .369 0];
gray = [.55 .55 .55];
offsets = [1 3 6 9 12 15 18];
fig = figure('Color', 'w', 'Position', [50 60 1150 920]);
layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

%% a, b
one = example.OneForecast;
draw_example(nexttile(layout), example, one, one.PeakIssue + hours([0 18]), orange, "One forecast");
panel_title(gca, 'a');
draw_example(nexttile(layout), example, example.ManyForecasts, ...
    example.ObservedPeakTime + hours([-10 18]), blue, example.HoursBeforeCrest + "-h lead values");
panel_title(gca, 'b');

%% c
ax = nexttile(layout);
hold(ax, 'on');
nwm = abs(floods.PE);
persistence = abs(floods.PEPersistence);
nwm(isnan(persistence)) = NaN;
persistence(isnan(nwm)) = NaN;
plot(ax, 1:18, median(nwm, [1 3], 'omitnan'), 'o-', 'Color', orange, 'MarkerFaceColor', orange, ...
    'LineWidth', 2, 'MarkerSize', 7);
plot(ax, 1:18, median(persistence, [1 3], 'omitnan'), 's--', 'Color', gray, 'MarkerFaceColor', gray, ...
    'LineWidth', 2, 'MarkerSize', 7);
set(ax, 'XLim', [1 18], 'YLim', [0 80], 'XTick', offsets);
xlabel(ax, 'Issue time [h before crest]');
ylabel(ax, 'Median |PE| [%]');
format_panel(ax);
panel_title(ax, 'c');
legend(ax, {'NWM', 'Persistence'}, 'Location', 'northwest', 'Box', 'off', 'FontSize', text_size - 2);

%% d
ax = nexttile(layout);
hold(ax, 'on');
colors = [0 .447 .698; 0 .62 .451; .902 .624 0; .8 .475 .655];
markers = 'osd^';
for c = 1:4
    nwm = floods.PairedCSI.NWM(:, :, c);
    persistence = floods.PairedCSI.Persistence(:, :, c);
    nwm(isnan(persistence)) = NaN;
    persistence(isnan(nwm)) = NaN;
    keys(c) = plot(ax, 1:18, median(nwm, 1, 'omitnan'), '-', 'Color', colors(c, :), 'Marker', markers(c), ...
        'MarkerFaceColor', colors(c, :), 'MarkerSize', 6, 'LineWidth', 2); %#ok<AGROW>
    plot(ax, 1:18, median(persistence, 1, 'omitnan'), '--', 'Color', colors(c, :), 'LineWidth', 2);
end
keys(5:6) = plot(ax, NaN, NaN, 'k-', NaN, NaN, 'k--', 'LineWidth', 1.6);
set(ax, 'XLim', [1 18], 'YLim', [0 1], 'XTick', offsets);
xlabel(ax, 'Lead time [h]');
ylabel(ax, 'Median CSI [-]');
format_panel(ax);
panel_title(ax, 'd');
legend(ax, keys, [floods.Categories "NWM" "Persistence"], 'NumColumns', 2, 'Location', 'northeast', ...
    'Box', 'off', 'FontSize', text_size - 2);
save_figure(fig, cfg, "Figure_S7");
end

function draw_example(ax, example, forecast, window, color, seriesName)
crest = example.ObservedPeak;
crestTime = example.ObservedPeakTime;
top = 1.35 * crest;
limits = crestTime + hours([-10 18]);
hold(ax, 'on');
patch(ax, window([1 2 2 1]), [0 0 top top], color, 'FaceAlpha', .09, 'EdgeColor', 'none', ...
    'DisplayName', "Search window");
plot(ax, example.ObservedTime, example.ObservedFlow, 'k-', 'LineWidth', 2.2, 'DisplayName', "Observed");
plot(ax, forecast.Valid, forecast.Flow, 'o-', 'Color', color, 'MarkerSize', 5, 'LineWidth', 1.6, ...
    'DisplayName', seriesName);
plot(ax, crestTime, crest, 'kv', 'MarkerFaceColor', 'k', 'MarkerSize', 10, ...
    'DisplayName', "Observed peak");
plot(ax, forecast.PeakTime, forecast.Peak, 'p', 'MarkerEdgeColor', 'k', 'MarkerFaceColor', color, ...
    'MarkerSize', 17, 'DisplayName', "Selected peak");

issue = forecast.PeakIssue;
plot(ax, [issue issue], [0 .93 * top], '--', 'Color', color, 'LineWidth', 1.4, 'HandleVisibility', 'off');
text(ax, issue, .965 * top, "Issued " + string(issue, 'HH:mm'), 'Color', .8 * color, ...
    'HorizontalAlignment', 'center', 'FontSize', text_size - 2);
dotted = {':', 'Color', [.55 .55 .55], 'LineWidth', 1.2, 'HandleVisibility', 'off'};
plot(ax, [crestTime forecast.PeakTime], [crest crest], dotted{:});
plot(ax, [forecast.PeakTime forecast.PeakTime], [forecast.Peak crest], dotted{:});
text(ax, forecast.PeakTime + hours(.4), forecast.Peak + .22 * (crest - forecast.Peak), ...
    sprintf('PE = %.0f%%\nTPE = %+d h', forecast.PE, forecast.TPE), 'FontSize', text_size);

xlim(ax, limits);
ylim(ax, [0 top]);
xticks(ax, dateshift(limits(1), 'start', 'day') + hours(0:6:60));
xtickformat(ax, 'HH:mm');
ax.XAxis.SecondaryLabel.Visible = 'off';
xlabel(ax, "Valid time, " + string(crestTime, 'd') + char(8211) + ...
    string(crestTime + days(1), 'd MMMM yyyy') + " (UTC)");
ylabel(ax, 'Streamflow [m^3/s]');
format_panel(ax);
legend(ax, 'Location', 'northeast', 'Box', 'off', 'FontSize', text_size - 2);
end

function format_panel(ax)
set(ax, 'FontSize', text_size, 'LineWidth', 1.2, 'Layer', 'top', 'Box', 'on');
end

function points = text_size
points = 18;   % the figure is printed at about 43% of its size on the screen
end
