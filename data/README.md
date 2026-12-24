# Data tables

Station IDs are text with leading zeros. Read them as text, not as numbers.

## basins.csv

One row for each of the 9,008 candidate stations. Built by `python/build_data_tables.py`.

| Column | Meaning | Source |
|---|---|---|
| StationID, StationName | USGS station number and name | GAGES-II |
| NWMReach | NWM river reach (`feature_id`) at the gauge, empty if there is none | this study |
| Latitude, Longitude | gauge location in degrees | GAGES-II |
| DrainageArea_km2 | drainage area | GAGES-II |
| ReferenceClass | `Ref` = near-natural, `Non-ref` = human-altered | GAGES-II |
| Ecoregion | aggregated ecoregion | GAGES-II |
| Geology | dominant geology | GAGES-II |
| DamCount | number of dams in the basin (2009) | GAGES-II |
| DamStorage_mm | total dam storage divided by drainage area | GAGES-II |
| MeanAnnualRunoff_mm | mean annual runoff, 1971-2000 | GAGES-II |
| DevelopedLand_percent | developed land (2006) | GAGES-II |
| PopulationDensity | people per km2 | HydroATLAS |
| AridityIndex | mean potential evapotranspiration divided by mean precipitation | NLDAS-2 |

## flood_stages.csv

Rows of the 2025 "all gauges" report of the NOAA National Water Prediction Service for the candidate stations. Stages are in the unit given in `Unit`, relative to the gauge datum of the report. A few stations have several rows. They are used only if all rows give the same stages.

## assimilation_status.csv

How often the NWM used the observations of each candidate station. `AnalysesSampled` is the number of NWM analyses that were checked (06, 12 and 18 UTC on the 15th of each month, October 2023 to August 2026). `AnalysesWithObservation` is the number in which assimilation changed the streamflow at the gauge. Made by `python/check_assimilation.py`.

## basin_selection.csv

Streamflow coverage in the study period and number of valid NWM values of each candidate station, and whether the station was selected for the main analysis (1). Written by `select_basins.m`.

## flood_thresholds.csv

Flood stage and converted streamflow for each station, year and flood category. `Flow_m3s` is the value used in the paper. It is empty if the stage lies outside the range observed in that year (`StageRangeCheck`). The other flow columns are the alternatives of the sensitivity test in Text S2. Written by `convert_flood_stages.m`.

## rating_curves.csv and rating_curve_knots.csv

Form, parameters, stage range and errors of each annual rating curve. A power-law curve is `Q = a * (H - h0)^b`, with streamflow Q in m3/s and stage H in m. The points of the monotone curves are in `rating_curve_knots.csv` and are joined by shape-preserving cubic interpolation (`pchip` in MATLAB). Written by `convert_flood_stages.m`.

The curves describe one calendar year each. They are reconstructions from observations of that year and must not be used outside the stage range in the table.

## ecoregion_outlines.csv and state_borders.csv

Outlines of the nine aggregated ecoregions and borders between the states, used in Figure S3. Coordinates are in km in the Albers equal-area projection EPSG:5070 (`src/figures/albers.m`). An ecoregion has several closed rings (`Ring`). A ring inside another one is a hole.

GAGES-II gives each basin the aggregated ecoregion of the EPA Level III ecoregion that covers most of the basin. The Level III ecoregions were grouped in the same way and simplified to 300 m. Islands and holes smaller than 20 km2 were left out. The outlines are for maps only. The ecoregion of a station is the one in `basins.csv`.

## us_outline.csv

Outline of the contiguous United States from Natural Earth (1:110 million), used as background of the maps.
