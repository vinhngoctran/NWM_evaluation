function [value, pairs] = nse(observed, simulated, minPairs)
%NSE  Nash-Sutcliffe Efficiency of every column.
%   [value, pairs] = NSE(observed, simulated, minPairs) uses the rows where
%   both values exist. NSE is NaN with fewer than MINPAIRS pairs (default 2)
%   or when the observed values are constant.

if nargin < 3
    minPairs = 2;
end
use = isfinite(observed) & isfinite(simulated);
pairs = sum(use, 1);
observed(~use) = NaN;
error = simulated - observed;
error(~use) = 0;

deviation = observed - sum(observed, 1, 'omitnan') ./ pairs;
deviation(~use) = 0;
variation = sum(deviation.^2, 1);
constant = max(observed, [], 1) == min(observed, [], 1);

value = 1 - sum(error.^2, 1) ./ variation;
value(pairs < minPairs | constant | ~isfinite(value)) = NaN;
end
