# Input files

The raw forecasts and observations are too large for this package or belong to other institutions. Put them here, or set other folders in `config.m`. There is one NetCDF file per station.

## usgs/ - hourly observations, `<StationID>_hourly.nc`

Made by `python/download_usgs_observations.py`.

| Variable | Dimensions | Meaning |
|---|---|---|
| time | time | start of the hour, UTC, for example `hours since 2018-01-01 00:00:00` |
| streamflow_cms | time | hourly mean streamflow in m3/s, unit `cubic meters per second` |
| gage_height_m | time | hourly mean gauge height, unit `meters` |

## nwm/ - NWM short-range forecasts, `<StationID>_NWM_Q_forecast.nc`

Made by `python/download_nwm_forecasts.py`.

| Variable | Dimensions | Meaning |
|---|---|---|
| forecast_reference_time | time | issue time, UTC, `seconds since 1970-01-01 00:00:00` |
| lead_time | lead_time | 1 to 18 hours |
| valid_time | time, lead_time | issue time plus lead time |
| lead_status | time, lead_time | 1 where a value was extracted |
| nwm_version | time, lead_time, version_strlen | version label of the archived file, for example `v3.0` |
| streamflow | time, lead_time | streamflow, unit `m3 s-1` |

## cnrfc/ - CNRFC forecasts, `<StationID>.nc`

As the NWM files, without `lead_status` and `nwm_version`. Lead times beyond 18 hours are ignored.

## tva/ - TVA forecasts, `<StationID>.nc`

| Variable | Dimensions | Meaning |
|---|---|---|
| forecast_time | forecast_time | issue time, UTC, in hours since 1970-01-01 |
| lead_time | lead_time | hours, in steps of six |
| valid_time | forecast_time, lead_time | hours since 1970-01-01 |
| forecastQ | forecast_time, lead_time | streamflow, unit `m3 s-1` |
