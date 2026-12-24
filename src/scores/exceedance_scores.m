function s = exceedance_scores(observed, forecast, threshold)
%EXCEEDANCE_SCORES  POD, FAR and CSI of every column, counting single hours.
%   An hour counts as an exceedance where streamflow is at or above the
%   threshold. Hours are compared at the same valid time, without grouping
%   into events and without a timing tolerance. Rows with a missing value are
%   left out. A score is NaN where it is undefined: POD without an observed
%   exceedance, FAR without a forecast exceedance, CSI without either.

use = isfinite(observed) & isfinite(forecast) & isfinite(threshold);
seen = observed >= threshold & use;
predicted = forecast >= threshold & use;

s.Hours = sum(use, 1);
s.Hits = sum(seen & predicted, 1);
s.Misses = sum(seen & ~predicted, 1);
s.FalseAlarms = sum(~seen & predicted, 1);
s.POD = s.Hits ./ (s.Hits + s.Misses);
s.FAR = s.FalseAlarms ./ (s.Hits + s.FalseAlarms);
s.CSI = s.Hits ./ (s.Hits + s.Misses + s.FalseAlarms);
end
