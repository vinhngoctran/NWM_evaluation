function save_results(cfg, name, data)
%SAVE_RESULTS  Save a structure as MAT file or a table as CSV file.
%   Existing files are replaced only if cfg.Overwrite is true, so that scores
%   that took hours to compute cannot be lost by accident.

if istable(data)
    file = fullfile(cfg.Results, name + ".csv");
else
    file = fullfile(cfg.Results, name + ".mat");
end
assert(cfg.Overwrite || ~isfile(file), ['%s already exists. Set cfg.Results to a new ' ...
    'folder, or set cfg.Overwrite to true in config.m.'], file);
if ~isfolder(cfg.Results)
    mkdir(cfg.Results);
end
if istable(data)
    writetable(convertvars(data, @isfloat, @exact_text), file);
else
    save(file, '-struct', 'data', '-v7.3');
end
fprintf('Saved %s\n', file);
end

function text = exact_text(value)
% Write enough digits to read back the same number. An hour with streamflow
% equal to a threshold would otherwise depend on the rounding in the file.
text = compose("%.15g", value);
rounded = isfinite(value) & str2double(text) ~= value;
text(rounded) = compose("%.17g", value(rounded));
text(~isfinite(value)) = "";
end
