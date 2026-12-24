function save_figure(fig, cfg, name)
%SAVE_FIGURE  Save a figure as PNG at 500 dpi in cfg.Figures.

if ~isfolder(cfg.Figures)
    mkdir(cfg.Figures);
end
for ax = findall(fig, 'Type', 'axes')'
    ax.Title.FontSize = ax.FontSize + 2;
end
file = fullfile(cfg.Figures, name + ".png");
drawnow;
exportgraphics(fig, file, 'Resolution', 500);
fprintf('Saved %s\n', file);
end
