# Results

This folder is empty in the package. `run_analysis.m` writes its output here. The forecast scores of the paper are not included. The basin selection, rating curves and flood thresholds of the paper are in `data/`, and are used unless this folder has newer ones.

The scores are saved as MAT files, which can be opened with `load`. Arrays have one row per station, in the order of `StationID` in the same file, and one column per lead time (1 to 18 hours) unless noted. NaN means that a score is not defined.

| File | Content |
|---|---|
| `basin_selection.csv`, `flood_thresholds.csv`, `rating_curves.csv`, `rating_curve_knots.csv` | see `data/README.md` |
| `general_scores.mat` | NSE of all forecasts, by flow condition, and against persistence at identical times (`Paired`, `PairedHigh`); `AbsoluteBias` summarizes the percent bias of each hourly cycle |
| `flood_scores.mat` | PE, TPE and the PE of persistence (station x hours before the crest x year); hits, misses, false alarms, POD, FAR and CSI (station x lead time x flood category); `PairedCSI` compares the NWM with persistence at identical hours |
| `regional_scores.mat` | scores of the NWM and of the regional forecast in `CNRFC` and `TVA`; the last dimension is the model (1 = NWM, 2 = regional) |
| `version_scores.mat` | NSE by calendar year and by NWM version at a fixed set of stations, for lead times of 1, 6, 12 and 18 hours |
| `event_series.mat` | hourly series of the peak example in Figure S7 and of the three floods in Figure S8 |
| `threshold_sensitivity.csv` | change in the 6-hour CSI with other conversions of the flood stages |
