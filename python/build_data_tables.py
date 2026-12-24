"""Build basins.csv and flood_stages.csv in data/ from their public sources.

Both tables are already included in this package. This script documents where
every column comes from and is needed only to rebuild them.

Sources
  attributes   CAMELSH attribute tables (GAGES-II, HydroATLAS and NLDAS-2)
  candidates   CSV with the candidate stations in column STAID
  reaches      MAT file with STAID and NWMID, the NWM reach of every station
  nwps         "All gauges" report of the NOAA National Water Prediction Service

Example
  python build_data_tables.py --attributes CAMELSH/attributes --candidates stations.csv \
      --reaches matched_ids.mat --nwps nwps_all_gauges_report.csv --output ../data
"""

import argparse
import csv
from pathlib import Path

import pandas as pd
import scipy.io

ECOREGIONS = {
    "CntlPlains": "Central Plains",
    "EastHghlnds": "Eastern Highlands",
    "MxWdShld": "Mixed Wood Shield",
    "NorthEast": "Northeast",
    "SECstPlain": "Coastal Plains",
    "SEPlains": "Southeast Plains",
    "WestMnts": "Western Mountains",
    "WestPlains": "Western Plains",
    "WestXeric": "West Xeric",
}

# (table, column, name in basins.csv)
ATTRIBUTES = [
    ("attributes_gageii_BasinID.csv", "STANAME", "StationName"),
    ("attributes_gageii_BasinID.csv", "LAT_GAGE", "Latitude"),
    ("attributes_gageii_BasinID.csv", "LNG_GAGE", "Longitude"),
    ("attributes_gageii_BasinID.csv", "DRAIN_SQKM", "DrainageArea_km2"),
    ("gagesii/attributes_gageii_Bas_Classif.csv", "CLASS", "ReferenceClass"),
    ("gagesii/attributes_gageii_Bas_Classif.csv", "AGGECOREGION", "Ecoregion"),
    ("gagesii/attributes_gageii_Geology.csv", "GEOL_REEDBUSH_DOM", "Geology"),
    ("gagesii/attributes_gageii_HydroMod_Dams.csv", "NDAMS_2009", "DamCount"),
    ("gagesii/attributes_gageii_HydroMod_Dams.csv", "STOR_NID_2009", "DamStorage_mm"),
    ("gagesii/attributes_gageii_Hydro.csv", "RUNAVE7100", "MeanAnnualRunoff_mm"),
    ("gagesii/attributes_gageii_LC06_Basin.csv", "DEVNLCD06", "DevelopedLand_percent"),
    ("attributes_hydroATLAS.csv", "ppd_pk_uav", "PopulationDensity"),
    ("attributes_nldas2_climate.csv", "aridity_index", "AridityIndex"),
]


def station_ids(values):
    """USGS station numbers are text with at least eight digits."""
    return values.astype(str).str.strip().str.zfill(8)


def build_basins(attributes, candidates, reaches):
    table = pd.read_csv(candidates, dtype={"STAID": str}, encoding="latin-1")
    basins = pd.DataFrame({"StationID": station_ids(table["STAID"])})

    matched = scipy.io.loadmat(reaches, simplify_cells=True)
    reach = pd.Series(matched["NWMID"], index=station_ids(pd.Series(matched["STAID"])))
    basins["NWMReach"] = basins["StationID"].map(reach).astype("Int64")   # empty if unmatched

    for file, column, name in ATTRIBUTES:
        source = pd.read_csv(attributes / file, dtype={"STAID": str},
                             usecols=["STAID", column], encoding="latin-1")
        source.index = station_ids(source["STAID"])
        values = basins["StationID"].map(source[column])
        if pd.api.types.is_numeric_dtype(values):
            values = values.where(values > -999)
        else:
            values = values.str.strip()
        basins[name] = values

    basins["Ecoregion"] = basins["Ecoregion"].map(ECOREGIONS)
    basins["Geology"] = basins["Geology"].str.replace("quarternary", "quaternary")
    first = ["StationID", "StationName", "NWMReach"]
    return basins[first + [name for name in basins if name not in first]]


def build_flood_stages(report, stations):
    # Data rows have one more field than the header, so columns are read by position.
    with open(report, newline="", encoding="utf-8-sig") as file:
        rows = list(csv.reader(file))
    position = {name.strip(): k for k, name in enumerate(rows[0])}
    columns = {
        "StationID": "usgs id",
        "NWSID": "nws shef id",
        "Unit": "flood stage unit",
        "ActionStage": "action stage",
        "MinorStage": "flood stage",
        "ModerateStage": "moderate flood stage",
        "MajorStage": "major flood stage",
        "Datum": "nrldb vertical datum name",
    }
    stages = pd.DataFrame({name: [row[position[source]].strip() for row in rows[1:]]
                           for name, source in columns.items()})
    stages = stages[stages["StationID"].isin(stations)]
    for name in ["ActionStage", "MinorStage", "ModerateStage", "MajorStage"]:
        value = pd.to_numeric(stages[name], errors="coerce")
        stages[name] = value.where(value > -999)
    return stages.sort_values(["StationID", "NWSID"])


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ["attributes", "candidates", "reaches", "nwps", "output"]:
        parser.add_argument("--" + name, type=Path, required=True)
    args = parser.parse_args()

    basins = build_basins(args.attributes, args.candidates, args.reaches)
    basins.to_csv(args.output / "basins.csv", index=False)
    stages = build_flood_stages(args.nwps, set(basins["StationID"]))
    stages.to_csv(args.output / "flood_stages.csv", index=False)
    print(f"{len(basins)} stations, {len(stages)} rows of flood stages")


if __name__ == "__main__":
    main()
