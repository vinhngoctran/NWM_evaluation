function observed = read_observations(file, years)
%READ_OBSERVATIONS  Read hourly USGS streamflow and stage of one station.
%   observed.Time       start of each hour, UTC
%   observed.Flow       hourly mean streamflow in m3/s; negative values are NaN
%   observed.Stage      hourly mean gauge height in m
%   observed.HasRecord  true where the file holds a streamflow value

[observed.Time, rows] = read_time(file, 'time', years);
observed.Flow = zeros(0, 1);
observed.Stage = zeros(0, 1);
if ~isempty(rows)
    observed.Flow = double(ncread(file, 'streamflow_cms', rows(1), numel(rows)));
    observed.Stage = double(ncread(file, 'gage_height_m', rows(1), numel(rows)));
end
assert(startsWith(string(ncreadatt(file, 'streamflow_cms', 'units')), "cubic meters"), ...
    'Streamflow must be in m3/s in %s.', file);
assert(string(ncreadatt(file, 'gage_height_m', 'units')) == "meters", ...
    'Stage must be in meters in %s.', file);

observed.HasRecord = ~isnan(observed.Flow);
observed.Flow(~isfinite(observed.Flow) | observed.Flow < 0) = NaN;
observed.Stage(~isfinite(observed.Stage) | observed.Stage <= -999) = NaN;
end
