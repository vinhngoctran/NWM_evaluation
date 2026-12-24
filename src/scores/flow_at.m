function flow = flow_at(observed, time)
%FLOW_AT  Observed streamflow at exactly these times, NaN where missing.
%   Nothing is interpolated.

flow = nan(size(time));
[found, row] = ismember(time, observed.Time);
flow(found) = observed.Flow(row(found));
end
