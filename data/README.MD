

Inputs included here:

- `PRISM/PRISM_climate_1999_2023.csv`: county growing-season weather (GDD, EDD, precipitation), 1999–2023.
- `SSP/climate_future_scenario_2030s_clean.csv`: NEX-GDDP-CMIP6 county ensemble (2030s) after dropping GFDL-CM4, CMCC-CM2-SR5 and NESM3 (`cmip6_ensemble_models_used_clean.csv`); built by `code/code_linear_1999_2023/15_build_cmip6_county_ensemble.py`, used by the scenario notebooks 4v / 5v (Fig. 5, Figs. S12–S13) and Table S9.
- `irrigation/field_irrigation_ever_only_irrigated.csv`: fields with any irrigation history (LANID), excluded from the main sample.
- `1_Field_yield_tillage_all/field_yield_tillage_processing_smooth_1999_2023_calibrated.ipynb` and `0_tillage_duration/field_tillage_durations_smooth_1999_2023_calibrated.ipynb`: build the calibrated field-year panel and tillage durations.
