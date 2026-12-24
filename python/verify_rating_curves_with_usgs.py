"""Verify the annual rating curves against the current USGS rating curves.

The USGS rating curves are used only for this check. They are not used to
convert the flood thresholds. For each flood threshold used in the paper, the
script reads the streamflow at the same stage from the current shift-adjusted
USGS rating (file type "exsa") and compares it with the streamflow from our
annual curve.

The USGS publishes only the current rating. Each file gives the date on which
this rating started, so the main result uses only the years that began after
this date ("Applicable"). The other years are listed for information.

Source of the USGS ratings: https://api.waterdata.usgs.gov/docs/stac

Example (run in the folder python/ of the repository NWM_evaluation)
  python verify_rating_curves_with_usgs.py

Downloaded files are kept in --cache, so the script can be stopped and restarted.

Without a key, the USGS service accepts only a limited number of requests before
it asks for a pause of up to one hour. The script then waits as long as the server
asks. A free key (https://api.waterdata.usgs.gov/signup/) avoids most of the
waiting. Give it with --key or in the environment variable USGS_API_KEY.
"""

import argparse
import os
import re
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pandas as pd
import requests

URL = "https://api.waterdata.usgs.gov/stac-files/ratings/USGS.{}.exsa.rdb"
FOOT = 0.3048
CATEGORIES = ["Action", "Minor", "Moderate", "Major"]


def download(station, cache, key):
    """Text of the USGS rating file. Empty if the USGS has none for this gauge."""
    file = cache / f"{station}.rdb"
    if file.exists():
        return file.read_text()
    errors = 0
    while errors < 6:
        try:
            answer = requests.get(URL.format(station), timeout=60,
                                  headers={"X-Api-Key": key} if key else None)
        except requests.RequestException:
            errors += 1
            time.sleep(2 ** errors)
            continue
        if answer.status_code in (200, 404):   # 404: no rating for this gauge
            text = answer.text if answer.status_code == 200 else ""
            file.write_text(text)
            return text
        if answer.status_code in (401, 403):   # not saved as "no rating"
            raise RuntimeError(f"The USGS refused the request (HTTP {answer.status_code}). "
                               "Check the API key.")
        if answer.status_code == 429:          # too many requests: wait as long as asked
            wait = int(answer.headers.get("Retry-After", 600))
            print(f"Request limit reached, waiting {wait / 60:.0f} minutes", flush=True)
            time.sleep(wait + 5)
            continue
        errors += 1
        time.sleep(2 ** errors)
    return None                          # not saved, so the next run tries again


def read_rating(text):
    """Stage (ft), streamflow (ft3/s) and start date of a rating, or None."""
    header = [line for line in text.splitlines() if line.startswith("#")]
    rows = [line.split("\t") for line in text.splitlines() if line and not line.startswith("#")]
    if len(rows) < 4 or "INDEP" not in rows[0] or "DEP" not in rows[0]:
        return None
    dep = [line for line in header if "RATING_DEP" in line]
    if dep and "discharge" not in dep[0].lower():
        return None                      # rating for another variable, such as velocity
    table = pd.DataFrame([r[:len(rows[0])] for r in rows[2:]], columns=rows[0])
    table = table[["INDEP", "DEP"]].apply(pd.to_numeric, errors="coerce").dropna()
    table = table.drop_duplicates("INDEP").sort_values("INDEP")
    if len(table) < 2:
        return None
    begin = re.findall(r'RATING_DATETIME BEGIN="?(\d{8})', text)
    return table, pd.to_datetime(max(begin), format="%Y%m%d") if begin else pd.NaT


def summarize(name, table):
    if table.empty:
        return {"Group": name, "Locations": 0, "Thresholds": 0}
    d = table["Difference_percent"].abs()
    return {"Group": name, "Locations": table["StationID"].nunique(), "Thresholds": len(d),
            "Median_abs_diff_%": round(d.median(), 1), "P95_abs_diff_%": round(d.quantile(0.95), 1),
            "Within_10%_share_%": round((d <= 10).mean() * 100, 1),
            "Median_diff_%": round(table["Difference_percent"].median(), 1)}


def main():
    root = Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--data", type=Path, default=root / "data",
                        help="folder with flood_thresholds.csv")
    parser.add_argument("--cache", type=Path, default=root / "inputs" / "usgs_ratings",
                        help="folder for the downloaded ratings")
    parser.add_argument("--output", type=Path, default=root / "results" / "rating_verification.csv")
    parser.add_argument("--stations", nargs="*", help="station IDs; default: all with a threshold")
    parser.add_argument("--workers", type=int, default=4)
    parser.add_argument("--key", default=os.environ.get("USGS_API_KEY", ""),
                        help="optional USGS API key")
    args = parser.parse_args()

    used = pd.read_csv(args.data / "flood_thresholds.csv", dtype={"StationID": str})
    used = used[(used["StageRangeCheck"] == "within range") & (used["Flow_m3s"] > 0)]
    if args.stations:
        used = used[used["StationID"].isin(args.stations)]
    stations = sorted(used["StationID"].unique())
    args.cache.mkdir(parents=True, exist_ok=True)

    parts, failed, missing = [], [], 0
    with ThreadPoolExecutor(args.workers) as pool:
        texts = pool.map(lambda s: download(s, args.cache, args.key), stations)
        for count, (station, text) in enumerate(zip(stations, texts), 1):
            if count % 100 == 0:
                print(f"{count} of {len(stations)} gauges", flush=True)
            if text is None:
                failed.append(station)
                continue
            rating = read_rating(text)
            if rating is None:
                missing += 1
                continue
            rating, begin = rating
            rows = used[used["StationID"] == station].copy()
            # Stages outside the published rating give NaN. Nothing is extrapolated.
            flow = np.interp(rows["Stage_m"] / FOOT, rating["INDEP"], rating["DEP"],
                             left=np.nan, right=np.nan)
            rows["USGSFlow_m3s"] = flow * FOOT ** 3
            rows["USGSRatingBegin"] = begin
            rows["Applicable"] = begin <= pd.to_datetime(rows["Year"].astype(str) + "-01-01")
            parts.append(rows)
    if not parts:
        raise SystemExit("No USGS rating could be read. Check the internet connection.")

    result = pd.concat(parts)
    result = result[result["USGSFlow_m3s"] > 0]
    result["Difference_percent"] = 100 * (result["Flow_m3s"] / result["USGSFlow_m3s"] - 1)
    result[["StationID", "Year", "Category", "Stage_m", "Flow_m3s", "USGSFlow_m3s",
            "Difference_percent", "USGSRatingBegin", "Applicable"]].to_csv(args.output, index=False)

    applicable = result[result["Applicable"]]
    summary = [summarize("Applicable, all", applicable)]
    summary += [summarize(f"Applicable, {c}", applicable[applicable["Category"] == c])
                for c in CATEGORIES]
    summary += [summarize("All years", result)]
    summary += [summarize(str(y), g) for y, g in result.groupby("Year")]
    print(f"\n{len(stations)} gauges, {missing} without a USGS stage-discharge rating, "
          f"{len(failed)} not downloaded")
    print(pd.DataFrame(summary).to_string(index=False))
    if failed:
        print("Run the script again to download the remaining gauges.")
    a, major = summary[0], summary[4]
    if a["Thresholds"]:
        print(f"\nSummary (years in which the current USGS rating was in force): "
              f"{a['Thresholds']:,} thresholds at {a['Locations']:,} locations, median absolute "
              f"difference {a['Median_abs_diff_%']}%, 95th percentile {a['P95_abs_diff_%']}%, "
              f"{a['Within_10%_share_%']}% within 10%, Major Flood median "
              f"{major.get('Median_abs_diff_%', 'not available')}%")


if __name__ == "__main__":
    main()
