function curve = fit_rating_curve(stage, flow, form)
%FIT_RATING_CURVE  Fit one stage-discharge curve.
%   curve = FIT_RATING_CURVE(stage, flow, "power law") fits
%       Q = a * (H - h0)^b
%   by least squares on discharge, with 0 < b < 5 and h0 below the lowest stage.
%
%   curve = FIT_RATING_CURVE(stage, flow, "monotone") takes the medians of up to
%   60 stage bins with equal numbers of values, makes them non-decreasing, and
%   joins them with a monotone cubic curve.
%
%   At least 100 paired values are needed. Use APPLY_RATING_CURVE for discharge.

curve = struct('Form', form, 'Valid', false, 'StageRange', [NaN NaN], ...
    'a', NaN, 'b', NaN, 'h0', NaN, 'KnotStage', [], 'KnotFlow', []);
if numel(flow) < 100 || range(stage) <= 0 || range(flow) <= 0
    return
end
curve.StageRange = [min(stage) max(stage)];
if form == "power law"
    curve = fit_power_law(curve, stage, flow);
else
    curve = fit_monotone(curve, stage, flow);
end
end

function curve = fit_power_law(curve, stage, flow)
% The search uses transformed parameters, so the bounds always hold.
scale = max(flow);
lowest = min(stage);
offset = max(0.1 * range(stage), 0.01);
b = 1.5;
a = max(median((flow / scale) ./ max(stage - (lowest - offset), eps).^b), eps);

decode = @(p) [exp(p(1)), 5 / (1 + exp(-p(2))), lowest - exp(p(3))];
options = optimset('Display', 'off', 'MaxIter', 1000, 'MaxFunEvals', 3000, ...
    'TolX', 1e-8, 'TolFun', 1e-10);
[p, ~, flag] = fminsearch(@(p) mean_square(decode(p), stage, flow / scale), ...
    [log(a), log(b / (5 - b)), log(offset)], options);
p = decode(p);
curve.a = p(1) * scale;
curve.b = p(2);
curve.h0 = p(3);
curve.Valid = flag > 0 && all(isfinite(p));
end

function value = mean_square(p, stage, flow)
fitted = p(1) * max(stage - p(3), 0).^p(2);
value = mean((flow - fitted).^2);
if any(~isfinite(fitted))
    value = realmax / 1e10;
end
end

function curve = fit_monotone(curve, stage, flow)
edges = unique(prctile(stage, linspace(0, 100, 61)));
if numel(edges) < 3
    return
end
bin = discretize(stage, edges);
bins = unique(bin(~isnan(bin)));
x = arrayfun(@(k) median(stage(bin == k)), bins);
y = arrayfun(@(k) median(flow(bin == k)), bins);
weight = arrayfun(@(k) sum(bin == k), bins);

% The curve also passes through the lowest and the highest observed stage.
x = [min(stage); x; max(stage)];
y = [median(flow(stage == min(stage))); y; median(flow(stage == max(stage)))];
weight = [1; weight; 1];
[x, ~, group] = unique(x);
total = accumarray(group, weight);
y = accumarray(group, y .* weight) ./ total;

curve.KnotStage = x;
curve.KnotFlow = non_decreasing(y, total);
curve.Valid = numel(x) >= 3;
end

function y = non_decreasing(y, weight)
% Pool adjacent violators: average neighbors until the values never decrease.
first = (1:numel(y))';
last = first;
value = y;
k = 1;
while k < numel(value)
    if value(k) <= value(k + 1)
        k = k + 1;
        continue
    end
    value(k) = (weight(k) * value(k) + weight(k + 1) * value(k + 1)) / (weight(k) + weight(k + 1));
    weight(k) = weight(k) + weight(k + 1);
    last(k) = last(k + 1);
    value(k + 1) = [];
    weight(k + 1) = [];
    first(k + 1) = [];
    last(k + 1) = [];
    k = max(1, k - 1);
end
for k = 1:numel(value)
    y(first(k):last(k)) = value(k);
end
end
