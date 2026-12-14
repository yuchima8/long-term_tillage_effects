# code/ — analysis scripts

All models use the calibrated field-year panel
(`data/1_Field_yield_tillage_all/processed_smooth_1999_2023_calibrated/`), exclude fields with any irrigation history,
and keep fields that were already low till at the start of the record (low till in 1999, or 1999–2000). Their duration
is counted from 1999. Every model has field and year fixed effects, is weighted by field area, and clusters standard
errors by county. The map from manuscript results to scripts is in the top-level `README.md`; `run_all_R.sh` runs all
R scripts in order.

## Duration models (Fig. 3, Tables S1–S6, Fig. S2, S5, S9)

- `1_1` / `1_2` (corn / soy): `*_linear_field_year_fe_all_fields.R` (one duration slope), `*_bins_field_year_all_fields.R`
  (duration bins 1–4, 5–9, …, 20+ years against never-low-till fields), `*_cumulative_low_till_field_year.R` (cumulative
  low-till years, keeping fields that reverted; run the corn one with `R_MAX_VSIZE=60Gb`),
  `*_linear_field_state_year_fe_all_fields.R` (field and state-by-year fixed effects).
- `code_linear_1999_2023_early_adopters_dropped/`: the linear and bin models with the early adopters dropped (Fig. S2),
  and `9_robustness_early_adopters.R`, which gives the early-adopter shares quoted in the Methods.
- `8_leave_one_state_out_field_year.R` (Fig. S5); `revision_R1_3_irrigation/irrigation_sensitivity_twfe.R` (Fig. S9).

## Staggered adoption (Figs. S6–S8, S10)

- `7_*_sunab_*.R`: Sun–Abraham interaction-weighted event studies, references k < 0 and k = −4:−1.
- `10_twfe_event_time_bins_for_SA.R` (TWFE estimates on the same event-time bins) and `11_assemble_SA_figure_inputs.R`
  write the inputs of `visualization_1999_2023/10_*` and `11_*`.
- `13_sunab_weather_binned.R` and `13c_sunab_joint_edd_ppt_cells.R`: Sun–Abraham versions of the weather-binned and
  Hot & Dry models (Fig. S10), run with `SA_FIELD_FRAC=0.5` (random half of the fields) after scripts 2_1 and 9.

## Weather-binned models (Fig. 4, Figs. S3–S4, Tables S7–S8)

- `2_1_*_weather_binning_25_50_25.R`: each of the five weather variables (Apr–May GDD and PPT, Jun–Sep GDD, PPT, EDD) in
  turn is split into its bottom 25% / middle 50% / top 25%; within each bin a duration effect, a weather slope and a
  duration × weather slope (weather centred at the bin median); the other four variables enter as linear controls.
  `*_33_33_33.R`: the same with terciles (Fig. S4).
- `9_ols_low_till_duration_joint_edd_ppt_cells.R` (`CROP=corn|soy`): Hot & Dry / Hot only / Dry only / Neither cells
  (Jun–Sep EDD top 25%, PPT bottom 25%); `CELL_SCHEME=tercile` gives the tercile version used in Fig. S4.

## Scenarios (Fig. 5, Figs. S12–S13, Table S9)

- `15_build_cmip6_county_ensemble.py`: county NEX-GDDP-CMIP6 ensembles from the by-model exports; GFDL-CM4, CMCC-CM2-SR5
  and NESM3 are dropped (27 models; see the script header for why) -> `data/SSP/climate_future_scenario_2030s_clean.csv`.
- `19_full_binned_models_export_for_scenarios.R` (`BIN_SCHEME=25_50_25 CROP=corn|soy`): refits the full-form binned
  models (EDD bins for Fig. S12; Hot & Dry joint cells for Fig. 5 and Fig. S13) and exports coefficients,
  covariances and field / year fixed effects -> `output_linear_1999_2023/19_{crop}_full_binned_models_25_50_25/`.
- `4v_2012_weather_*.ipynb`: 2012 weather against the 2010–2019 average, 2012 year FE, low-till durations as of 2012,
  2023 and continued to 2035. `5v_*_cmip6_clean.ipynb`: 2030s (CMIP6 delta added to PRISM 2000s) against the 2000s,
  2005 year FE, durations as of 2005 and continued to 2035. Both also run duration-saturation variants
  (`linear`, `half_after_20`, `cap_25`, `cap_20`, `cap_15`); Fig. 5 and S12 use `linear`, Fig. S13 uses `cap_25`.
- `visualization_1999_2023/5c_weather_conditions_used_in_scenario_analysis_cmip6_clean.ipynb`: the weather summary behind
  Table S9 (same clean ensemble and SSP5-8.5 delta as the scenarios).

## Data-quality robustness (Tables S10–S13, Fig. S11)

`18_*_purity_*` (STaPL pixel purity), `19_ols_*_obs_number_*` (Apr–Jun Landsat observations), `20_*_yield_cv_*`
(within-field yield CV), `21_*_julaug_obs_*` (Jul–Aug Landsat observations), each with `CROP=corn|soy`.

## Tables

`tables/make_table_data.R` (reads the outputs, `logs/` and the Table S9 weather summary) -> `tables/table_data.json`
-> `python tables/make_tables_docx.py` (SI tables in Word).
