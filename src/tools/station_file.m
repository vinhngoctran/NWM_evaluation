function file = station_file(cfg, source, stationID)
%STATION_FILE  Full name of an input file of one station.

switch source
    case "USGS",  file = fullfile(cfg.Observations, stationID + "_hourly.nc");
    case "NWM",   file = fullfile(cfg.NWM, stationID + "_NWM_Q_forecast.nc");
    case "CNRFC", file = fullfile(cfg.CNRFC, stationID + ".nc");
    case "TVA",   file = fullfile(cfg.TVA, stationID + ".nc");
end
file = char(file);
end
