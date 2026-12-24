function figure_S6(cfg)
%FIGURE_S6  Peak errors for forecasts issued 12 and 18 hours before the crest.

scores = load_results(cfg, "flood_scores");
basins = read_basins(cfg, scores.StationID);
fig = figure('Color', 'w', 'Position', [50 50 1200 900]);
draw_peak_maps(fig, cfg, basins, scores, 12, .70, 'ab');
draw_peak_maps(fig, cfg, basins, scores, 18, .37, 'cd');
save_figure(fig, cfg, "Figure_S6");
end
