function tests = test_scores
%TEST_SCORES  Check the scores against small examples with known answers.
%   Run all tests with: runtests('tests')

tests = functiontests(localfunctions);
end

function setupOnce(~)
addpath(fileparts(fileparts(mfilename('fullpath'))));
config;   % adds src to the path
end

function test_nse(t)
observed = [1 2 3 4]';
verifyEqual(t, nse(observed, observed), 1);
verifyEqual(t, nse(observed, repmat(2.5, 4, 1)), 0, 'AbsTol', 1e-12);   % the mean gives 0
verifyEqual(t, nse(observed, [2 2 3 4]'), 1 - 1 / 5, 'AbsTol', 1e-12);
verifyTrue(t, isnan(nse([2 2 2]', [1 2 3]')));                          % constant observations
[value, pairs] = nse([1 NaN 3 4]', [1 2 NaN 4]');
verifyEqual(t, [value pairs], [1 2]);
end

function test_percent_bias(t)
verifyEqual(t, percent_bias([1 1 2], [2 2 2]), 50);
verifyTrue(t, isnan(percent_bias([1 NaN], [2 2])));   % one pair is not enough
end

function test_persistence_uses_complete_hours_only(t)
time = datetime(2025, 1, 1, 0:4, 0, 0, 'TimeZone', 'UTC')';
observed = struct('Time', time, 'Flow', [10 20 NaN 40 50]');
issue = datetime(2025, 1, 1, [2 3 4], 0, 0, 'TimeZone', 'UTC')';
% At 02:00 the newest complete hour starts at 01:00. At 03:00 the hour that
% starts at 02:00 is missing, so the hour before it is used.
verifyEqual(t, persistence_forecast(observed, issue), [20 20 40]');
end

function test_exceedance_scores(t)
observed = [5 5 5 1 1 NaN]';
forecast = [5 1 6 6 1 6]';
s = exceedance_scores(observed, forecast, repmat(5, 6, 1));   % at or above the threshold
verifyEqual(t, [s.Hits s.Misses s.FalseAlarms s.Hours], [2 1 1 5]);
verifyEqual(t, [s.POD s.FAR s.CSI], [2/3 1/3 1/2], 'AbsTol', 1e-12);
none = exceedance_scores([1 1]', [1 1]', [5 5]');
verifyTrue(t, all(isnan([none.POD none.FAR none.CSI])));
end

function test_peak_error(t)
% Guadalupe River at Comfort, 4 July 2025 (Text S3): the forecast issued at
% 13:00 has its peak at 22:00, the observed crest is at 16:00.
issue = datetime(2025, 7, 4, 13, 0, 0, 'TimeZone', 'UTC');
valid = issue + hours(1:18);
forecast = 1277 - 50 * abs((1:18) - 9);
[PE, TPE] = peak_error(forecast, valid, 3794, issue + hours(3));
verifyEqual(t, PE, -66, 'AbsTol', 0.5);
verifyEqual(t, TPE, 6);
end

function test_study_period(t)
cfg = config;
issue = [cfg.StudyStart - hours(1); cfg.StudyStart; cfg.StudyEnd];
forecast = struct('Issue', issue, 'Valid', issue + hours([1 2]), 'Flow', ones(3, 2), ...
    'Version', ["v3.0" "v3.0"; "v3.0" "v2.2"; "v3.0" "v3.0"]);
kept = keep_study_period(forecast, cfg);
verifyEqual(t, isfinite(kept.Flow), logical([0 0; 1 0; 0 0]));
end
