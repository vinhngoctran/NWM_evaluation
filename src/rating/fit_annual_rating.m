function rating = fit_annual_rating(time, stage, flow)
%FIT_ANNUAL_RATING  Fit both curve forms to one year and select one of them.
%   The form with the lower error in blocked cross-validation is selected. The
%   record is divided into five consecutive blocks of equal length. Each block
%   is predicted from the others, and two days on either side are left out.
%
%   rating.PowerLaw, rating.Monotone, rating.Selected   fitted curves
%   rating.Validation   errors of both forms at the same left-out hours

use = isfinite(stage) & isfinite(flow);
time = time(use);
stage = stage(use);
flow = flow(use);

forms = ["power law", "monotone"];
none = struct('Form', "none", 'Valid', false);
rating = struct('PairedHours', numel(flow), ...
    'PairedDays', numel(unique(dateshift(time, 'start', 'day'))), ...
    'PowerLaw', none, 'Monotone', none, 'Selected', none, ...
    'Validation', struct('RMSE', [NaN NaN], 'RMSEHighStage', [NaN NaN]), 'R2', NaN);
if rating.PairedHours < 100 || rating.PairedDays < 30 || range(stage) <= 0 || range(flow) <= 0
    return
end
rating.PowerLaw = fit_rating_curve(stage, flow, forms(1));
rating.Monotone = fit_rating_curve(stage, flow, forms(2));

%% Blocked cross-validation
seconds = posixtime(time);
edges = linspace(min(seconds), max(seconds) + 1, 6);
gap = 2 * 86400;
predicted = nan(numel(flow), 2);
for block = 1:5
    test = seconds >= edges(block) & seconds < edges(block + 1);
    train = seconds < edges(block) - gap | seconds >= edges(block + 1) + gap;
    for k = 1:2
        curve = fit_rating_curve(stage(train), flow(train), forms(k));
        predicted(test, k) = apply_rating_curve(curve, stage(test));
    end
end
common = all(isfinite(predicted), 2);
high = common & stage >= prctile(stage, 90);
for k = 1:2
    rating.Validation.RMSE(k) = sqrt(mean((predicted(common, k) - flow(common)).^2));
    rating.Validation.RMSEHighStage(k) = sqrt(mean((predicted(high, k) - flow(high)).^2));
end

%% Selection
rating.Selected = rating.PowerLaw;
better = sum(common) >= 100 && rating.Validation.RMSE(2) < rating.Validation.RMSE(1);
if rating.Monotone.Valid && (~rating.PowerLaw.Valid || better)
    rating.Selected = rating.Monotone;
end
if rating.Selected.Valid
    rating.R2 = nse(flow, apply_rating_curve(rating.Selected, stage));
end
end
