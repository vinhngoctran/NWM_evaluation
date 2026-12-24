function [time, rows] = read_time(file, variable, years)
%READ_TIME  Read a NetCDF time variable as UTC datetimes.
%   [time, rows] = READ_TIME(file, variable, years) keeps the requested years
%   plus five days on either side. ROWS gives the positions in the file.

value = double(ncread(file, variable));
units = string(ncreadatt(file, variable, 'units'));
part = regexp(units, "^(seconds|hours) since (\d{4}-\d{2}-\d{2})[T ](\d{2}:\d{2}:\d{2})", ...
    'tokens', 'once');
assert(~isempty(part), 'Unsupported time units "%s" in %s.', units, file);

origin = datetime(part(2) + " " + part(3), 'InputFormat', 'yyyy-MM-dd HH:mm:ss', 'TimeZone', 'UTC');
if part(1) == "hours"
    value = value * 3600;
end

margin = days(5);
first = datetime(min(years), 1, 1, 'TimeZone', 'UTC') - margin;
stop = datetime(max(years) + 1, 1, 1, 'TimeZone', 'UTC') + margin;
rows = find(value >= seconds(first - origin) & value < seconds(stop - origin));
time = origin + seconds(value(rows));
time = time(:);
assert(all(diff(time) > 0), 'Times must increase in %s.', file);
end
