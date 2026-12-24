function status = read_assimilation_status(cfg, stationIDs)
%READ_ASSIMILATION_STATUS  Group stations by how often the NWM used their data.
%   Based on data/assimilation_status.csv, made by python/check_assimilation.py.
%   Regular: in at least half of the sampled analyses. Occasional: in fewer.
%   None found: in none of them.

source = read_station_table(fullfile(cfg.Data, 'assimilation_status.csv'));
[found, row] = ismember(stationIDs, source.StationID);
assert(all(found), 'Assimilation status is missing for some stations.');
share = source.AnalysesWithObservation(row) ./ source.AnalysesSampled(row);
status = struct('Title', "Assimilation", 'Labels', ["Regular", "Occasional", "None found"], ...
    'Index', 1 + (share < .5) + (share == 0));
end
