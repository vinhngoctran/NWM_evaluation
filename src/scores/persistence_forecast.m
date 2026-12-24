function flow = persistence_forecast(observed, issueTime)
%PERSISTENCE_FORECAST  Latest observed streamflow available at issue time.
%   Hourly means are labeled by the start of the hour, so the newest complete
%   hour is one hour old at issue. If it is missing, the hour before it is
%   used. If both are missing, there is no persistence forecast. The value is
%   held constant over all lead times.

flow = flow_at(observed, issueTime - hours(1));
older = flow_at(observed, issueTime - hours(2));
missing = isnan(flow);
flow(missing) = older(missing);
end
