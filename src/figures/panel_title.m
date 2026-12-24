function panel_title(ax, label)
%PANEL_TITLE  Left-aligned panel title, two points larger than the axes text.

title(ax, label, 'FontName', 'HelveticaNeue-CondensedBold', 'FontWeight', 'bold', ...
    'FontSize', ax.FontSize + 2, 'Color', 'k');
ax.TitleHorizontalAlignment = 'left';
end
