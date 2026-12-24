"""Find the gauges whose observations were assimilated by the NWM.

The variable "nudge" in the NWM analysis files is the change in streamflow made
by assimilation on a river reach. A nonzero value on the reach of a gauge means
that an observation was used there. The script samples the analyses at 06, 12 and
18 UTC on the 15th of every month from October 2023 to August 2026.

Output: assimilation_status.csv with the number of analyses that were sampled at
each gauge and the number in which an observation was used.

Archive: https://storage.googleapis.com/national-water-model (public)

Example
  python check_assimilation.py --download analyses --output ../data/assimilation_status.csv
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import netCDF4
import numpy as np
import pandas as pd
import requests

ARCHIVE = "https://storage.googleapis.com/national-water-model"


def download(time, folder):
    file = folder / f"{time:%Y%m%d_%H}_analysis.nc"
    if not file.exists():
        url = (f"{ARCHIVE}/nwm.{time:%Y%m%d}/analysis_assim/"
               f"nwm.t{time:%H}z.analysis_assim.channel_rt.tm00.conus.nc")
        response = requests.get(url, timeout=300)
        if not response.ok:
            print(f"Not available: {url}")
            return None
        part = file.with_suffix(".part")
        part.write_bytes(response.content)
        part.rename(file)
    return file


def read_nudge(file, reaches):
    with netCDF4.Dataset(file) as data:
        feature = np.ma.filled(data["feature_id"][:], -1)
        nudge = np.ma.filled(data["nudge"][:].astype("f8"), np.nan)
    order = np.argsort(feature)
    row = order[np.clip(np.searchsorted(feature, reaches, sorter=order), 0, len(order) - 1)]
    return np.where(feature[row] == reaches, nudge[row], np.nan)


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--download", type=Path, required=True, help="folder for the analysis files")
    parser.add_argument("--output", type=Path, required=True, help="name of the CSV file")
    parser.add_argument("--first", default="2023-10", help="first month")
    parser.add_argument("--last", default="2026-08", help="last month")
    parser.add_argument("--basins", type=Path,
                        default=Path(__file__).resolve().parents[1] / "data" / "basins.csv")
    args = parser.parse_args()

    basins = pd.read_csv(args.basins, dtype={"StationID": str})
    reaches = basins["NWMReach"].fillna(-1).to_numpy("int64")   # -1: no NWM reach
    months = pd.date_range(args.first, args.last, freq="MS")
    times = [month + pd.Timedelta(days=14, hours=hour) for month in months for hour in (6, 12, 18)]
    args.download.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(8) as pool:
        files = list(pool.map(lambda time: download(time, args.download), times))

    sampled = np.zeros(len(basins), int)
    used = np.zeros(len(basins), int)
    for file in filter(None, files):
        nudge = read_nudge(file, reaches)
        sampled += np.isfinite(nudge)
        used += np.isfinite(nudge) & (nudge != 0)
    status = pd.DataFrame({"StationID": basins["StationID"], "AnalysesSampled": sampled,
                           "AnalysesWithObservation": used})
    status.to_csv(args.output, index=False)
    print(f"{sum(used > 0)} of {len(basins)} gauges were used at least once")


if __name__ == "__main__":
    main()
