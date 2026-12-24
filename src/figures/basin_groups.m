function groups = basin_groups(basins)
%BASIN_GROUPS  Groups of basins used in the figures and in the text.
%   Every field has a Title, the Labels of its groups, and the Index of the
%   group of each basin. Numeric groups include their upper limit.

groups.DamCount = numeric_groups("Dam", basins.DamCount, [0 10 50 100 200 500 1000], ...
    ["0", "1-10", "11-50", "51-100", "101-200", "201-500", "501-1000", ">1000"]);
groups.Area = numeric_groups("Area", basins.DrainageArea_km2, [100 500 1000 5000 10000], ...
    ["0-100", "101-500", "501-1000", "1001-5000", "5001-10000", ">10000"]);
groups.Population = numeric_groups("Population", basins.PopulationDensity, [50 100 200 500], ...
    ["0-50", "51-100", "101-200", "201-500", ">500"]);

names = ["Central Plains", "Eastern Highlands", "Mixed Wood Shield", "Northeast", "Coastal Plains", ...
    "Southeast Plains", "Western Mountains", "Western Plains", "West Xeric"];
groups.Ecoregion = named_groups("Ecoregion", basins.Ecoregion, names);

names = unique(basins.Geology)';
names = names(arrayfun(@(name) sum(basins.Geology == name) > 1, names));   % one basin forms no box
groups.Geology = named_groups("Geology", basins.Geology, names);

% Groups shown in the letter to the reviewers only.
density = 1000 * basins.DamCount ./ basins.DrainageArea_km2;
groups.DamDensity = numeric_groups("Dam density", density, [0 5 10 20 50], ...
    ["0", "0-5", "5-10", "10-20", "20-50", ">50"]);
storage = basins.DamStorage_mm ./ basins.MeanAnnualRunoff_mm;   % in years of runoff
groups.DamStorage = numeric_groups("Dam storage", storage, [0 .02 .1 .5 1], ...
    ["0", "0-0.02", "0.02-0.1", "0.1-0.5", "0.5-1", ">1"]);
groups.Developed = numeric_groups("Developed land", basins.DevelopedLand_percent, [5 10 25 50], ...
    ["0-5", "5-10", "10-25", "25-50", ">50"]);
end

function g = numeric_groups(name, values, limits, labels)
g = struct('Title', name, 'Labels', labels, ...
    'Index', discretize(values, [-Inf limits Inf], 'IncludedEdge', 'right'));
end

function g = named_groups(name, values, labels)
[~, index] = ismember(values, labels);
g = struct('Title', name, 'Labels', labels, 'Index', index);
end
