function colors = figure_colors
%FIGURE_COLORS  Colors shared by the figures, one per row.
%   1 orange (human-altered, 1-hour lead time), 2 blue (near-natural, 6-hour
%   lead time), 3 green, 4 black. Rows 5 to 7 are used for the event series.

colors = [230 178 128; 101 162 254; 177 246 109; 52 51 68; ...
    16 153 121; 159 21 41; 175 139 41] / 255;
end
