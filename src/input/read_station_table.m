function data = read_station_table(file)
%READ_STATION_TABLE  Read a CSV file. Station IDs stay text with leading zeros.

assert(isfile(file), 'File not found: %s', file);
options = detectImportOptions(file, 'TextType', 'string');
if ismember("StationID", options.VariableNames)
    options = setvartype(options, 'StationID', 'string');
end
data = readtable(file, options);
end
