function draw_peak_maps(fig, cfg, basins, scores, offset, bottom, letters)
%DRAW_PEAK_MAPS  Maps of PE and TPE, median over the years at each station.
%   OFFSET is the number of hours between issue time and observed crest.

PE = median(scores.PE(:, offset, :), 3, 'omitnan');
TPE = median(scores.TPE(:, offset, :), 3, 'omitnan');
ax = draw_station_map(fig, [.35 bottom .27 .25], cfg, basins, PE, [-100 100], ...
    sprintf('%c LT = %d-h', letters(1), offset));
bar = colorbar(ax, 'southoutside', 'Position', [.35 bottom + .0158 .1083 .0161], 'FontSize', 11);
bar.Label.String = 'PE [%]';
ax = draw_station_map(fig, [.65 bottom .27 .25], cfg, basins, TPE, [-20 20], ...
    sprintf('%c LT = %d-h', letters(2), offset));
bar = colorbar(ax, 'southoutside', 'Position', [.64 bottom + .0158 .1083 .0161], 'FontSize', 11);
bar.Label.String = 'TPE [h]';
end
