function out = stack(results, field)
%STACK  Join one field of the station results along the first dimension.
%   Stations without a result give a row of NaN.

present = ~cellfun(@isempty, results);
assert(any(present), 'No station has results.');
values = cell(size(results));
values(present) = cellfun(@(r) r.(field), results(present), 'UniformOutput', false);
example = values{find(present, 1)};
blank = nan(size(example));
if isdatetime(example)
    blank = NaT(size(example), 'TimeZone', example.TimeZone);
end
values(~present) = {blank};
out = cat(1, values{:});
end
