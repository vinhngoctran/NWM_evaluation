function flow = threshold_array(cfg, stationIDs, column)
%THRESHOLD_ARRAY  Flood thresholds as station x category x year, in m3/s.
%   COLUMN is a column of flood_thresholds.csv; the default is the conversion
%   used in the paper. Missing or excluded thresholds are NaN.

if nargin < 3
    column = "Flow_m3s";
end
source = load_results(cfg, "flood_thresholds");
[used, station] = ismember(source.StationID, stationIDs);
[~, category] = ismember(source.Category, cfg.Categories);
[~, y] = ismember(source.Year, cfg.Years);
flow = nan(numel(stationIDs), numel(cfg.Categories), numel(cfg.Years));
flow(sub2ind(size(flow), station(used), category(used), y(used))) = source.(column)(used);
end
