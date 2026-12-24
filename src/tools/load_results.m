function data = load_results(cfg, name)
%LOAD_RESULTS  Load a file written by SAVE_RESULTS.
%   Files in cfg.Results are used first. The basin selection, rating curves and
%   flood thresholds of the paper are in cfg.Data, and are read from there if
%   they were not computed again.

for folder = [string(cfg.Results) string(cfg.Data)]
    file = fullfile(folder, name);
    if isfile(file + ".mat")
        data = load(file + ".mat");
        return
    elseif isfile(file + ".csv")
        data = read_station_table(file + ".csv");
        return
    end
end
error('load_results:missing', ['%s is not in %s.\nThe scores are not part of this package. ' ...
    'Compute them with run_analysis.m (see README.md).'], name, cfg.Results);
end
