function bias = percent_bias(observed, simulated)
%PERCENT_BIAS  Percent bias of every row (one forecast cycle per row).
%   100 * sum(simulated - observed) / sum(observed), over the lead times where
%   both values exist. At least two pairs are needed.

use = isfinite(observed) & isfinite(simulated);
observed(~use) = 0;
simulated(~use) = 0;
total = sum(observed, 2);
bias = 100 * sum(simulated - observed, 2) ./ total;
bias(sum(use, 2) < 2 | total == 0) = NaN;
end
