function values = read_matrix(file, variable, timeName, rows, columns)
%READ_MATRIX  Read consecutive times of a time-by-lead NetCDF variable.
%   VALUES has one row per time and one column per lead time, whatever the
%   order of the dimensions in the file.

info = ncinfo(file, variable);
names = string({info.Dimensions.Name});
timeAxis = find(names == timeName);
leadAxis = find(names == "lead_time");
assert(isscalar(timeAxis) && isscalar(leadAxis), 'Unexpected dimensions of %s in %s.', variable, file);

start = [1 1];
count = [info.Dimensions.Length];
start(timeAxis) = rows(1);
count(timeAxis) = numel(rows);
values = double(permute(ncread(file, variable, start, count), [timeAxis leadAxis]));
values = values(:, columns);
end
