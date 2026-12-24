function forecast = read_forecast(file, source, years, leads)
%READ_FORECAST  Read archived streamflow forecasts of one station.
%   forecast = READ_FORECAST(file, source, years, leads) reads "NWM", "CNRFC"
%   or "TVA" files. Only lead times that exist in the file are returned.
%
%   forecast.Issue    issue times, UTC (one row per forecast)
%   forecast.Lead     lead times in hours (one column per lead time)
%   forecast.Valid    valid times, UTC
%   forecast.Flow     streamflow in m3/s, NaN where no value is available
%   forecast.Version  model version label of every value (NWM only)

if source == "TVA"
    timeName = "forecast_time";
    flowName = "forecastQ";
    rowName = "forecast_time";
    secondsPerUnit = 3600;
else
    timeName = "forecast_reference_time";
    flowName = "streamflow";
    rowName = "time";
    secondsPerUnit = 1;
end

fileLeads = double(ncread(file, 'lead_time'));
columns = find(ismember(fileLeads, leads));
forecast.Lead = fileLeads(columns)';
[forecast.Issue, rows] = read_time(file, timeName, years);
forecast.Valid = forecast.Issue + hours(forecast.Lead);
shape = [numel(rows) numel(columns)];
if isempty(rows)
    forecast.Flow = nan(shape);
    forecast.Version = strings(shape);
    return
end

units = string(ncreadatt(file, flowName, 'units'));
assert(startsWith(units, "m3"), 'Streamflow must be in m3/s in %s.', file);
flow = read_matrix(file, flowName, rowName, rows, columns);
flow(~isfinite(flow) | flow < 0) = NaN;

% The stored valid times must agree with issue time plus lead time.
valid = read_matrix(file, "valid_time", rowName, rows, columns) * secondsPerUnit;
assert(all(abs(valid - posixtime(forecast.Valid)) < 1, 'all'), 'Inconsistent valid times in %s.', file);

forecast.Version = strings(shape);
if source == "NWM"
    status = read_matrix(file, "lead_status", rowName, rows, columns);
    flow(status ~= 1) = NaN;    % 1 = value was extracted successfully
    forecast.Version = read_versions(file, rows, columns);
end
forecast.Flow = flow;
end

function version = read_versions(file, rows, columns)
% Version labels are stored as characters: time x lead_time x text length.
info = ncinfo(file, 'nwm_version');
names = string({info.Dimensions.Name});
order = [find(names == "version_strlen") find(names == "time") find(names == "lead_time")];
start = [1 1 1];
count = [info.Dimensions.Length];
start(order(2)) = rows(1);
count(order(2)) = numel(rows);
text = permute(ncread(file, 'nwm_version', start, count), order);
text = text(:, :, columns);
labels = string(cellstr(reshape(text, size(text, 1), [])'));
version = reshape(strip(erase(labels, char(0))), numel(rows), numel(columns));
end
