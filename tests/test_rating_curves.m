function tests = test_rating_curves
%TEST_RATING_CURVES  Fit rating curves to synthetic data with known answers.

tests = functiontests(localfunctions);
end

function setupOnce(t)
addpath(fileparts(fileparts(mfilename('fullpath'))));
config;   % adds src to the path
random = RandStream('mt19937ar', 'Seed', 1);
t.TestData.Time = datetime(2025, 1, 1, 'TimeZone', 'UTC') + hours(0:2999)';
t.TestData.Stage = 1 + 3 * rand(random, 3000, 1);
end

function test_power_law(t)
stage = t.TestData.Stage;
curve = fit_rating_curve(stage, 12 * (stage - 0.4).^1.8, "power law");
verifyTrue(t, curve.Valid);
verifyEqual(t, [curve.a curve.b curve.h0], [12 1.8 0.4], 'RelTol', 0.01);
verifyEqual(t, apply_rating_curve(curve, 2), 12 * 1.6^1.8, 'RelTol', 1e-3);
end

function test_no_extrapolation(t)
stage = t.TestData.Stage;
for form = ["power law", "monotone"]
    curve = fit_rating_curve(stage, 10 * stage, form);
    verifyTrue(t, all(isnan(apply_rating_curve(curve, [0.5 4.5]))));
end
end

function test_monotone_curve_never_decreases(t)
stage = t.TestData.Stage;
flow = 5 * stage + sin(20 * stage);
curve = fit_rating_curve(stage, flow, "monotone");
predicted = apply_rating_curve(curve, linspace(min(stage), max(stage), 500));
verifyGreaterThanOrEqual(t, diff(predicted), -1e-9);
end

function test_selection(t)
% A step in the slope cannot be described by one power law.
stage = t.TestData.Stage;
rating = fit_annual_rating(t.TestData.Time, stage, stage + 40 * max(stage - 3, 0));
verifyEqual(t, rating.Selected.Form, "monotone");
verifyGreaterThan(t, rating.R2, 0.99);
end

function test_too_few_days(t)
few = 1:200;   % less than 30 days
rating = fit_annual_rating(t.TestData.Time(few), t.TestData.Stage(few), t.TestData.Stage(few));
verifyFalse(t, rating.Selected.Valid);
end
