function cfg = config
%CONFIG  Folders and settings used by every step. Edit this file only.

root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root, 'src')));

%% Input files that must be downloaded (see README.md)
cfg.Observations = fullfile(root, 'inputs', 'usgs');   % <StationID>_hourly.nc
cfg.NWM          = fullfile(root, 'inputs', 'nwm');    % <StationID>_NWM_Q_forecast.nc
cfg.CNRFC        = fullfile(root, 'inputs', 'cnrfc');  % <StationID>.nc
cfg.TVA          = fullfile(root, 'inputs', 'tva');    % <StationID>.nc

%% Folders of this package
cfg.Data    = fullfile(root, 'data');       % basin table, flood stages, thresholds
cfg.Results = fullfile(root, 'results');    % output of run_analysis.m
cfg.Figures = fullfile(root, 'figures');    % PNG files

%% Study period: all hourly cycles labeled v3.0 in the archived files
cfg.Version    = "v3.0";
cfg.StudyStart = datetime(2023, 9, 19, 11, 0, 0, 'TimeZone', 'UTC');
cfg.StudyEnd   = datetime(2026, 8, 18, 10, 0, 0, 'TimeZone', 'UTC');  % last cycle, included
cfg.Years      = 2023:2026;

%% Verification
cfg.LeadHours   = 1:18;
cfg.MinCoverage = 0.90;     % required share of hours with observed streamflow
cfg.Categories  = ["Action", "Minor", "Moderate", "Major"];

%% Computing
cfg.NumWorkers = 8;             % parallel workers; 0 runs in series
cfg.StationIDs = strings(0, 1); % a few IDs for a trial, empty for all stations
cfg.Overwrite  = false;         % true replaces files that already exist in results
end
