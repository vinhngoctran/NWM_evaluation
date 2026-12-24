"""Download USGS streamflow and gauge height as hourly means.

Instantaneous values are averaged over each hour, [HH:00, HH+1:00), and labeled
by the start of the hour, in UTC. Missing hours stay missing (NaN).

Service: https://waterservices.usgs.gov/nwis/iv (parameters 00060 and 00065)

Example
  python download_usgs_observations.py --start 2023-01-01 --end 2026-12-20 \
      --stations 08167000 --output ../inputs/usgs
"""

import argparse
import time
from pathlib import Path

import netCDF4
import numpy as np
import pandas as pd
import requests

SERVICE = "https://nwis.waterservices.usgs.gov/nwis/iv/"
PARAMETERS = {
    # code: (name, factor from feet, units, units in the USGS response)
    "00060": ("streamflow_cms", 0.3048 ** 3, "cubic meters per second", "ft3/s"),
    "00065": ("gage_height_m", 0.3048, "meters", "ft"),
}


def request_values(station, start, stop):
    # The service can shift the ends of a period by one hour during daylight saving
    # time, so one more day is requested on either side and removed later.
    start = start - pd.Timedelta(days=1)
    stop = stop + pd.Timedelta(days=1)
    query = {"format": "json", "sites": station, "siteStatus": "all", "parameterCd": "00060,00065",
             "startDT": start.isoformat(), "endDT": stop.isoformat()}
    for attempt in range(5):
        response = requests.get(SERVICE, params=query, timeout=180)
        if response.status_code != 429 and response.status_code < 500:
            break
        time.sleep(2 ** (attempt + 1))
    response.raise_for_status()
    return response.json()["value"]["timeSeries"]


def read_series(series):
    """One table with all readings. At equal times, approved readings come first."""
    rows = []
    for one in series:
        code = one["variable"]["variableCode"][0]["value"]
        if one["variable"]["unit"]["unitCode"] != PARAMETERS[code][3]:
            raise ValueError("Unexpected units in the USGS response")
        no_data = float(one["variable"]["noDataValue"])
        for block in one["values"]:
            for item in block["value"]:
                value = pd.to_numeric(item["value"], errors="coerce")
                if np.isfinite(value) and value != no_data:
                    approved = "A" in item["qualifiers"]
                    rows.append((code, item["dateTime"], not approved, value * PARAMETERS[code][1]))
    table = pd.DataFrame(rows, columns=["code", "time", "provisional", "value"])
    table["time"] = pd.to_datetime(table["time"], utc=True, format="mixed")
    table = table.sort_values(["code", "time", "provisional"], kind="stable")
    return table.drop_duplicates(["code", "time"])


def download_station(station, start, stop, output):
    hours = pd.date_range(start, stop, freq="h", inclusive="left")
    parts = []
    for year in range(start.year, stop.year + 1):
        first = max(start, pd.Timestamp(year, 1, 1, tz="UTC"))
        last = min(stop, pd.Timestamp(year + 1, 1, 1, tz="UTC"))
        if first < last:
            parts.append(read_series(request_values(station, first, last)))
            time.sleep(0.5)   # be polite to the public service
    readings = pd.concat(parts).drop_duplicates(["code", "time"])

    with netCDF4.Dataset(output / f"{station}_hourly.nc", "w") as data:
        data.site_id = station
        data.source = "USGS National Water Information System, instantaneous values"
        data.createDimension("time", len(hours))
        variable = data.createVariable("time", "i8", ("time",))
        variable.units = f"hours since {start:%Y-%m-%d %H:%M:%S}"
        variable[:] = np.arange(len(hours))
        for code, (name, _, units, _) in PARAMETERS.items():
            value = readings[readings["code"] == code].set_index("time")["value"]
            variable = data.createVariable(name, "f8", ("time",), zlib=True, fill_value=np.nan)
            variable.units = units
            variable[:] = value.resample("h").mean().reindex(hours).to_numpy()


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--start", required=True, help="first day, YYYY-MM-DD")
    parser.add_argument("--end", required=True, help="last day, YYYY-MM-DD (included)")
    parser.add_argument("--stations", nargs="*", help="station IDs; default: all in basins.csv")
    parser.add_argument("--output", type=Path, required=True, help="folder for the station files")
    parser.add_argument("--basins", type=Path,
                        default=Path(__file__).resolve().parents[1] / "data" / "basins.csv")
    args = parser.parse_args()

    stations = args.stations or pd.read_csv(args.basins, dtype={"StationID": str})["StationID"]
    start = pd.Timestamp(args.start, tz="UTC")
    stop = pd.Timestamp(args.end, tz="UTC") + pd.Timedelta(days=1)
    args.output.mkdir(parents=True, exist_ok=True)
    for station in stations:
        if (args.output / f"{station}_hourly.nc").exists():
            continue
        try:
            download_station(station, start, stop, args.output)
            print(f"{station}: done", flush=True)
        except (requests.RequestException, ValueError, KeyError) as error:
            print(f"{station}: failed, {error}", flush=True)


if __name__ == "__main__":
    main()
