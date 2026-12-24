# Evaluation of National Water Model short-range streamflow forecasts

Code and data tables for the paper

> Persistent Challenges Remain in Real-Time Short-Range Flood Forecasting by the U.S. National Water Model

We compare the streamflow forecasts that the National Water Model (NWM) version 3.0 issued every hour from 19 September 2023 to 18 August 2026 with hourly USGS observations at 4,758 locations. The forecasts are also compared with persistence and with the forecasts of two regional centers, the California-Nevada River Forecast Center (CNRFC) and the Tennessee Valley Authority (TVA).

## What is included

- the MATLAB code that computes all scores and draws all figures of the paper
- the Python scripts that download the forecasts and observations
- the tables needed to repeat the evaluation: the NWM reach of each gauge, basin attributes, the selected locations, flood stages, annual rating curves with their stage ranges, and the flood thresholds in m3/s

The forecast scores are not included. They are computed from the downloaded data as described below. The forecasts of the CNRFC and the TVA belong to the two centers and are not included either.

## Folders

```
config.m              folders and settings, the only file to edit
run_analysis.m        computes all scores from the input files
make_figures.m        draws the figures from the computed scores
report_numbers.m      prints the numbers quoted in the paper

data/                 basins, flood stages, rating curves, flood thresholds
results/              output of run_analysis
figures/              output of make_figures
inputs/               place for the downloaded forecasts and observations

src/analysis/         the steps of run_analysis.m
src/figures/          one function per figure
src/input/            reading of the input files
src/rating/           stage-discharge rating curves
src/scores/           NSE, percent bias, PE and TPE, POD, FAR and CSI, persistence
src/tools/            loops over stations, loading and saving

python/               download scripts, data tables and check of the rating curves
tests/                checks with small examples of known result
```

`data/`, `results/` and `inputs/` each have a README that describes their files.

## Figures

| Figure | Function | File read | Written by |
|---|---|---|---|
| 1, 2, S4, S5 | `figure_1`, `figure_2`, `figure_S4`, `figure_S5` | `general_scores.mat` | `evaluate_general` |
| 3, S6 | `figure_3`, `figure_S6` | `flood_scores.mat` | `evaluate_floods` |
| 4 | `figure_4` | `regional_scores.mat` | `evaluate_regional` |
| S1 | `figure_S1` | `version_scores.mat` | `compare_versions` |
| S2, S3 | `figure_S2`, `figure_S3` | `basin_selection.csv` | `select_basins` |
| S7 | `figure_S7` | `event_series.mat`, `flood_scores.mat` | `extract_event_series`, `evaluate_floods` |
| S8 | `figure_S8` | `event_series.mat` | `extract_event_series` |
| Letter | `response_figure_1` | `general_scores.mat` | `evaluate_general` |

Table S1 comes from `flood_thresholds.csv` and is printed by `report_numbers`. The letter figure appears only in the response to the reviewers.

## Run the analysis

1. Install the Python packages: `pip install -r python/requirements.txt`.
2. Download the observations and the NWM forecasts. Each script explains its options with `--help`.

   ```
   cd python
   python download_usgs_observations.py --start 2019-01-01 --end 2026-12-20 --output ../inputs/usgs
   python download_nwm_forecasts.py --start 2019-01-01 --end 2026-12-20 --cycles ../inputs/nwm_cycles --output ../inputs/nwm
   ```

   The NWM archive stores one file of about 13 MB per cycle and lead time. One day is about 6 GB of download, of which a few MB are kept, so the full period takes a long time. The years before 2023 are needed only for Figure S1. To test the code, use a few days and the option `--stations`.
3. Check the folders in `config.m`. The scores are written to `results/`.
4. Run `run_analysis` in MATLAB. Without the CNRFC and TVA forecasts, leave out `evaluate_regional`. The format of these files is described in `inputs/README.md`.

`run_analysis` also draws the figures and prints the numbers quoted in the paper. Both can be repeated without computing the scores again:

```matlab
make_figures                % all figures, about 1 minute
make_figures("Figure_3")    % one figure
report_numbers              % the numbers quoted in the paper
```

The PNG files are written to `figures/`. Figure 4 needs an internet connection for its background maps. Figures S2 and S3 show the forecast locations and can be drawn before any score is computed.

## How the scores are computed

- **Matching.** Forecasts and observations are paired at exactly the same valid hour in UTC. Missing values stay missing.
- **Persistence** (`persistence_forecast.m`). The latest complete hourly mean at the issue time, held constant for 18 hours.
- **PE and TPE** (`peak_error.m`, `evaluate_floods.m`). For the largest flow of each year, the single forecast issued *h* hours before the crest is searched over its full 18-hour horizon. A forecast issued after the crest is never used. `tests/test_scores.m` holds the worked example of the paper.
- **POD, FAR and CSI** (`exceedance_scores.m`). Single hours at or above a flood threshold are counted. Hours are not grouped into events, and no timing tolerance is applied. Undefined scores are NaN.
- **Flood thresholds** (`convert_flood_stages.m`). NOAA flood stages are converted to streamflow with one empirical rating curve per station and calendar year. A stage outside the range observed in that year is not converted. Rating curves are not applied to any forecast.
- **Check of the rating curves** (`python/verify_rating_curves_with_usgs.py`). The converted thresholds are compared with the current USGS ratings at the same stage (Text S2). The script downloads the ratings and needs only `data/flood_thresholds.csv`. The USGS ratings are not used for the conversion.

## Software

MATLAB R2024b with the Statistics and Machine Learning Toolbox. The Parallel Computing Toolbox is optional (`cfg.NumWorkers = 0` runs in series). The Mapping Toolbox is optional and adds the state borders in Figure 4. The Python scripts were tested with Python 3.12.

To check the installation, run `runtests('tests')`. It takes a few seconds and needs no input files.

## Sources

| Data | Source |
|---|---|
| NWM forecasts and analyses | [NOAA archive on Google Cloud](https://console.cloud.google.com/storage/browser/national-water-model) |
| Streamflow and gauge height | [USGS National Water Information System](https://waterdata.usgs.gov) |
| Flood stages | [NOAA National Water Prediction Service](https://water.noaa.gov/resources/downloads/reports/nwps_all_gauges_report.csv), 2025 report |
| Basin attributes | CAMELSH (Tran et al., 2025, [doi:10.1038/s41597-025-05612-6](https://doi.org/10.1038/s41597-025-05612-6)), including GAGES-II (Falcone, 2011) and HydroATLAS |
| Ecoregion outlines | [EPA Level III ecoregions](https://www.epa.gov/eco-research/level-iii-and-iv-ecoregions-continental-united-states), grouped as in GAGES-II |
| State borders | [US Census Bureau](https://www.census.gov/geographies/mapping-files/time-series/geo/cartographic-boundary.html), 2018, 1:20 million |
| US outline | [Natural Earth](https://www.naturalearthdata.com), 1:110 million, public domain |
| CNRFC and TVA forecasts | Provided by the [CNRFC](https://www.cnrfc.noaa.gov) and the [TVA](https://www.tva.com/environment/managing-the-river/flood-management/river-forecast-center) |

## License

The code is free to use, change and share under the MIT license (`LICENSE`). The tables in `data/` are derived from the sources above and follow their terms. Please cite those sources if you use the tables.

## Citation

Please cite the paper. The full reference and the DOI of this repository will be added when they are available.
