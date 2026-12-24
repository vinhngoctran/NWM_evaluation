function tests = test_saving
%TEST_SAVING  Results must be the same after they are saved and loaded.

tests = functiontests(localfunctions);
end

function test_table_is_read_back_exactly(t)
addpath(fileparts(fileparts(mfilename('fullpath'))));
cfg = config;
fixture = matlab.unittest.fixtures.TemporaryFolderFixture;
cfg.Results = t.applyFixture(fixture).Folder;
random = RandStream('mt19937ar', 'Seed', 1);
flow = [NaN; 1 / 3; 14425 * 0.3048^3; 1000 * rand(random, 5000, 1)];
station = compose("%08d", (1:numel(flow))');
data = table(station, flow, 'VariableNames', {'StationID', 'Flow'});
save_results(cfg, "example", data);
verifyEqual(t, load_results(cfg, "example"), data);
verifyError(t, @() save_results(cfg, "example", data), ?MException);   % no silent replacement
end

function test_tables_of_the_paper_are_used_if_not_computed(t)
addpath(fileparts(fileparts(mfilename('fullpath'))));
cfg = config;
cfg.Results = t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
verifyEqual(t, numel(selected_stations(cfg)), 4758);
own = table("01013500", 1, 'VariableNames', {'StationID', 'Selected'});
save_results(cfg, "basin_selection", own);
verifyEqual(t, selected_stations(cfg), "01013500");   % a new selection comes first
end

function test_missing_scores_are_reported(t)
addpath(fileparts(fileparts(mfilename('fullpath'))));
cfg = config;
cfg.Results = t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
load_scores = @() load_results(cfg, "general_scores");
verifyError(t, load_scores, 'load_results:missing');
message = evalc('run_if_computed(load_scores, "Figure_1")');
verifyTrue(t, startsWith(message, "Figure_1 left out."));
verifyError(t, @() run_if_computed(@() error('other:problem', 'x'), "Figure_1"), 'other:problem');
end
