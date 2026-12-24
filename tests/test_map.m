function tests = test_map
%TEST_MAP  Check the map projection and the ecoregion outlines.

tests = functiontests(localfunctions);
end

function setupOnce(~)
addpath(fileparts(fileparts(mfilename('fullpath'))));
config;   % adds src to the path
end

function test_projection(t)
% Reference values from PROJCRS(5070) of the Mapping Toolbox, in km.
[x, y] = albers([29.9649; 47.6; 23], [-98.8972; -122.3; -96]);
verifyEqual(t, [x y], [-279.31561 769.73774; -1965.84078 3007.78816; 0 0], 'AbsTol', 1e-4);
end

function test_every_ecoregion_has_an_outline(t)
cfg = config;
outlines = readtable(fullfile(cfg.Data, 'ecoregion_outlines.csv'), 'TextType', 'string');
region = basin_groups(read_basins(cfg, selected_stations(cfg))).Ecoregion;
verifyEqual(t, sort(unique(outlines.Ecoregion)), sort(region.Labels(:)));
end
