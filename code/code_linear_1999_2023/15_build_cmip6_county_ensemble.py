"""Build cleaned CMIP6 (NASA NEX-GDDP-CMIP6) county ensembles for the scenario analysis.

Inputs (data/SSP/), one CSV per scenario x variable x model x period, exported from GEE:
  {scenario}_US_county_{EDD,GDD,ppt}_by_model/{scenario}_US_county_{var}_{model}_{y0}_{y1}.csv
      columns FIPS, year, model, scenario, mean
  Only the 2000-2009 baseline and 2030-2039 projections are used.

Models dropped from every variable:
  GFDL-CM4      every value is ~2x the other models (each day is counted twice: the model is on two grids)
  CMCC-CM2-SR5  temperatures ~5 C/day warmer than every other model in 2000-2009 (GDD_6_9 x1.37,
                EDD_6_9 x2.9 vs the model median) despite bias correction; dropped from all variables
                so that every variable uses the same model set
  NESM3         no near-surface humidity variable (hurs/huss) in NEX-GDDP-CMIP6. It was dropped when the
                ensemble was built for an exploratory moisture-index check that is not part of the paper, and
                it stays out so that the 27-model set matches the published scenario results

Ensemble = mean across models of each model's county decade mean. Because the model set is the same in
the baseline and the future, the ensemble future - 2000s change equals the mean of the per-model changes.

Outputs (data/SSP/):
  climate_future_scenario_2030s_clean.csv             county ensemble means: {var}_ssp585, {var}_ssp245, {var}_2000s
  cmip6_county_decade_means_by_model_clean.csv        per-model county decade means (long format)
  cmip6_ensemble_models_used_clean.csv                model list per variable and period
"""
import glob
import os
import re

import pandas as pd

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SSP_DIR = os.path.join(ROOT, "data", "SSP")
DROP_MODELS = ["GFDL-CM4", "CMCC-CM2-SR5", "NESM3"]
PERIODS = ["2000_2009", "2030_2039"]

# column prefix used in climate_future_scenario_*.csv for each raw variable
OUT_PREFIX = {"EDD_6_9": "EDD", "GDD_4_5": "GDD_4_5", "GDD_6_9": "GDD_6_9", "ppt_4_5": "ppt_4_5",
              "ppt_6_9": "ppt_6_9"}


def read_raw():
    frames = []
    pat = re.compile(r"(historical|ssp245|ssp585)_US_county_(GDD_4_5|GDD_6_9|EDD_6_9|ppt_4_5|ppt_6_9)_(.+)_(\d{4})_(\d{4})\.csv$")
    for f in sorted(glob.glob(os.path.join(SSP_DIR, "*_US_county_*_by_model", "*.csv"))):
        b = os.path.basename(f)
        if b.startswith("._") or "original_backup" in f or "_ppet_by_model" in f:
            continue
        m = pat.match(b)
        if not m:
            raise ValueError(f"Unrecognised file name: {b}")
        scenario, var, model, y0, y1 = m.groups()
        if f"{y0}_{y1}" not in PERIODS:
            continue
        d = pd.read_csv(f)
        assert (d["model"] == model).all() and (d["scenario"] == scenario).all(), b
        d["year"] = d["year"].astype(int)
        assert sorted(d["year"].unique()) == list(range(int(y0), int(y1) + 1)), b
        assert not d.duplicated(["FIPS", "year"]).any(), b
        d = d.rename(columns={"mean": "value"})
        d["var"] = var
        d["period"] = f"{y0}_{y1}"
        frames.append(d[["FIPS", "year", "model", "scenario", "period", "var", "value"]])
    raw = pd.concat(frames, ignore_index=True)
    assert raw["value"].notna().all()
    return raw


def main():
    raw = read_raw()
    raw = raw[~raw["model"].isin(DROP_MODELS)]

    decade = (raw.groupby(["scenario", "period", "var", "model", "FIPS"], as_index=False)["value"].mean())
    decade.to_csv(os.path.join(SSP_DIR, "cmip6_county_decade_means_by_model_clean.csv"), index=False)

    models_used = (decade.groupby(["scenario", "period", "var"])["model"]
                   .agg(n_models="nunique", models=lambda s: ";".join(sorted(s.unique()))).reset_index())
    models_used.to_csv(os.path.join(SSP_DIR, "cmip6_ensemble_models_used_clean.csv"), index=False)

    # same model set in the baseline and every future period for each variable
    for var, g in models_used.groupby("var"):
        assert g["models"].nunique() == 1, f"model set differs across scenarios for {var}"
    # every model must have every county
    n_cty = decade.groupby(["scenario", "period", "var", "model"])["FIPS"].nunique()
    assert n_cty.nunique() == 1, "county coverage differs across models"

    ens = decade.groupby(["scenario", "period", "var", "FIPS"])["value"].mean().reset_index()
    ens["col"] = ens.apply(lambda r: f"{OUT_PREFIX[r['var']]}_"
                           + ("2000s" if r["scenario"] == "historical" else r["scenario"]), axis=1)

    base = ens[ens["scenario"] == "historical"]
    fut = ens[ens["period"] == "2030_2039"]
    wide = pd.concat([fut, base]).pivot(index="FIPS", columns="col", values="value")
    order = [f"{pre}_{sc}" for pre in ["EDD", "GDD_4_5", "GDD_6_9", "ppt_4_5", "ppt_6_9"]
             for sc in ["ssp585", "ssp245", "2000s"]]
    wide = wide[order].reset_index()
    assert wide.notna().all().all()
    out = os.path.join(SSP_DIR, "climate_future_scenario_2030s_clean.csv")
    wide.to_csv(out, index=False)
    print(f"wrote {out}: {wide.shape}")

    print(models_used[["scenario", "period", "var", "n_models"]].to_string(index=False))


if __name__ == "__main__":
    main()
