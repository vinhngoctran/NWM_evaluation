%RUN_ANALYSIS  Compute every score of the paper from the input files.
%   Download the input files first (README.md) and set their folders in
%   config.m. The steps can also be run one at a time and in this order: each
%   one reads the files that the steps before it saved in cfg.Results.
%
%   For a trial, put a few station IDs in cfg.StationIDs in config.m and set
%   cfg.Results to a new folder.

cfg = config;

%% NWM versions and years (Figure S1)
compare_versions(cfg);

%% Forecast locations of the main analysis
select_basins(cfg);

%% Rating curves and flood thresholds (Table S1, Text S2)
% The tables of the paper are in data/. They are used if select_basins and
% convert_flood_stages are left out.
convert_flood_stages(cfg);
threshold_sensitivity(cfg);

%% NSE and percent bias (Figures 1, 2, S4, S5)
evaluate_general(cfg);

%% Flood peaks and flood detection (Figures 3, S6, S7)
evaluate_floods(cfg);

%% Comparison with CNRFC and TVA (Figure 4)
evaluate_regional(cfg);

%% Hourly series of single events (Figures S7, S8)
extract_event_series(cfg);

%% Figures and numbers of the paper
make_figures;
report_numbers;
