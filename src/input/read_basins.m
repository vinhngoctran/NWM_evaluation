function basins = read_basins(cfg, stationIDs)
%READ_BASINS  Read the basin table, one row per candidate station.
%   basins = READ_BASINS(cfg)              all candidate stations
%   basins = READ_BASINS(cfg, stationIDs)  these stations, in this order

file = fullfile(cfg.Data, 'basins.csv');
basins = read_station_table(file);

if nargin > 1
    [found, row] = ismember(stationIDs, basins.StationID);
    assert(all(found), 'Some stations are missing in %s.', file);
    basins = basins(row, :);
end
end
