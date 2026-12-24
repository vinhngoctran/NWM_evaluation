"""Download archived NWM short-range streamflow forecasts at the gauges.

Every hourly cycle has 18 files, one per lead time, each with streamflow on all
river reaches (about 13 MB). The script keeps only the reaches in basins.csv.

  1. Each cycle is saved as one small file in the folder CYCLES. Cycles that are
     already there are skipped, so an interrupted download can be restarted.
  2. The cycles are combined into one file per station in the folder OUTPUT, in
     the format that the MATLAB code reads.

Archive: https://storage.googleapis.com/national-water-model (public)

Example, one day and two stations
  python download_nwm_forecasts.py --start 2025-07-04 --end 2025-07-04 \
      --stations 08167000 08165500 --cycles cycles --output ../inputs/nwm
"""

import argparse
import re
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import netCDF4
import numpy as np
import pandas as pd
import requests

ARCHIVE = "https://storage.googleapis.com/national-water-model"
LEADS = np.arange(1, 19)
SUCCESS, NOT_FOUND, FAILED = 1, 2, 3


def read_version(data):
    """NWM version label of a file. The WRF-Hydro code version is a different number."""
    for name in ["NWM_version_number", "model_version", "TITLE"]:
        match = re.search(r"(?:NWM\s*|v)?(\d+\.\d+)", str(getattr(data, name, "")), re.IGNORECASE)
        if match:
            return "v" + match.group(1)
    return ""


def request_lead(cycle, lead):
    """Download the file of one cycle and lead time into memory."""
    url = (f"{ARCHIVE}/nwm.{cycle:%Y%m%d}/short_range/"
           f"nwm.t{cycle:%H}z.short_range.channel_rt.f{lead:03d}.conus.nc")
    for attempt in range(3):
        try:
            response = requests.get(url, timeout=120)
            if response.status_code == 404:
                return NOT_FOUND, None
            response.raise_for_status()
            return SUCCESS, response.content
        except requests.RequestException as error:
            if attempt == 2:
                print(f"{url}: {error}")
    return FAILED, None


def read_lead(content, valid_time, reaches):
    """Return the model version and the streamflow [m3/s] at the reaches."""
    if content is None:
        return "", np.full(len(reaches), np.nan, "f4")
    with netCDF4.Dataset("forecast.nc", memory=content) as data:
        time = netCDF4.num2date(data["time"][0], data["time"].units)
        if pd.Timestamp(time.isoformat()) != valid_time:
            raise ValueError(f"Expected a forecast for {valid_time}, found {time}")
        feature = np.ma.filled(data["feature_id"][:], -1)
        flow = np.ma.filled(data["streamflow"][:].astype("f8"), np.nan).ravel()
        version = read_version(data)
    order = np.argsort(feature)
    row = order[np.clip(np.searchsorted(feature, reaches, sorter=order), 0, len(order) - 1)]
    flow = np.where(feature[row] == reaches, flow[row], np.nan)
    return version, np.where(flow >= 0, flow, np.nan).astype("f4")


def download_cycle(cycle, reaches, folder, pool):
    file = folder / f"{cycle:%Y%m%d_%H}.npz"
    if file.exists():
        return
    # Download in parallel, but read one file at a time: NetCDF is not thread-safe.
    status, contents = zip(*pool.map(lambda lead: request_lead(cycle, lead), LEADS))
    if FAILED in status:
        return   # try again in the next run
    valid_times = cycle + pd.to_timedelta(LEADS, unit="h")
    version, flow = zip(*[read_lead(content, valid, reaches)
                          for content, valid in zip(contents, valid_times)])
    np.savez_compressed(file, status=np.array(status, "i1"), version=np.array(version, "S16"),
                        flow=np.stack(flow), reaches=reaches)


def write_station(file, station, cycles, status, version, flow):
    issue = cycles.as_unit("s").asi8
    with netCDF4.Dataset(file, "w") as data:
        data.station_id = station
        data.createDimension("time", len(cycles))
        data.createDimension("lead_time", len(LEADS))
        data.createDimension("version_strlen", 16)

        def add(name, kind, dimensions, values, **attributes):
            fill = np.nan if kind == "f4" else None
            variable = data.createVariable(name, kind, dimensions, zlib=True, fill_value=fill)
            variable.setncatts(attributes)
            variable[:] = values

        seconds = "seconds since 1970-01-01 00:00:00 UTC"
        both = ("time", "lead_time")
        add("forecast_reference_time", "i8", ("time",), issue, units=seconds)
        add("lead_time", "i2", ("lead_time",), LEADS, units="hours")
        add("valid_time", "i8", both, issue[:, None] + 3600 * LEADS, units=seconds)
        add("lead_status", "i1", both, status, comment="1 success, 2 not in archive, 0 not requested")
        add("nwm_version", "S1", both + ("version_strlen",),
            version.view("S1").reshape(len(cycles), len(LEADS), 16))
        add("streamflow", "f4", both, flow, units="m3 s-1")


def combine_cycles(cycles, basins, folder, output):
    status = np.zeros((len(cycles), len(LEADS)), "i1")
    version = np.zeros((len(cycles), len(LEADS)), "S16")
    shape = (len(basins), len(cycles), len(LEADS))   # a file on disk, not in memory
    scratch = folder / "combined.npy"
    flow = np.lib.format.open_memmap(scratch, "w+", "f4", shape)
    flow[:] = np.nan
    for k, cycle in enumerate(cycles):
        file = folder / f"{cycle:%Y%m%d_%H}.npz"
        if not file.exists():
            continue
        with np.load(file) as part:
            if not np.array_equal(part["reaches"], basins["NWMReach"]):
                raise ValueError(f"{file} was made for other stations. Use a new --cycles folder.")
            status[k] = part["status"]
            version[k] = part["version"]
            flow[:, k, :] = part["flow"].T
    for k, station in enumerate(basins["StationID"]):
        write_station(output / f"{station}_NWM_Q_forecast.nc", station, cycles, status, version, flow[k])
    del flow
    scratch.unlink()


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--start", required=True, help="first day, YYYY-MM-DD")
    parser.add_argument("--end", required=True, help="last day, YYYY-MM-DD (included)")
    parser.add_argument("--stations", nargs="*", help="station IDs; default: all in basins.csv")
    parser.add_argument("--cycles", type=Path, required=True, help="folder for the cycle files")
    parser.add_argument("--output", type=Path, required=True, help="folder for the station files")
    parser.add_argument("--basins", type=Path,
                        default=Path(__file__).resolve().parents[1] / "data" / "basins.csv")
    args = parser.parse_args()

    basins = pd.read_csv(args.basins, dtype={"StationID": str})
    if args.stations:
        basins = basins[basins["StationID"].isin(args.stations)]
    basins["NWMReach"] = basins["NWMReach"].fillna(-1).astype("int64")   # -1: no NWM reach
    cycles = pd.date_range(args.start, pd.Timestamp(args.end) + pd.Timedelta(hours=23), freq="h")
    args.cycles.mkdir(parents=True, exist_ok=True)
    args.output.mkdir(parents=True, exist_ok=True)

    with ThreadPoolExecutor(18) as pool:
        for k, cycle in enumerate(cycles, 1):
            download_cycle(cycle, basins["NWMReach"].to_numpy(), args.cycles, pool)
            if k % 24 == 0:
                print(f"{k} of {len(cycles)} cycles", flush=True)
    combine_cycles(cycles, basins, args.cycles, args.output)
    print(f"{len(basins)} station files in {args.output}")


if __name__ == "__main__":
    main()
