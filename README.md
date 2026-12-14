# long-term_tillage_effects

Code and summary outputs for the analysis of long-term low-till adoption and crop yields in the U.S. Corn Belt
(field-level QDANN yields and STaPL tillage maps, 1999–2023). The repository contains only the code and outputs
behind the results shown or cited in the manuscript.

## Layout

| Folder | Contents |
|---|---|
| `code/code_linear_1999_2023/` | Panel regressions (R) and the two scenario notebooks |
| `code/code_linear_1999_2023_early_adopters_dropped/` | Fig. S2: models with fields low till in 1999–2000 dropped |
| `code/revision_R1_3_irrigation/` | Fig. S9: models with irrigated fields included |
| `code/visualization_1999_2023/` | Figure scripts; finished figures in `output/` |
| `code/tables/` | SI tables (Word) |
| `code/output_linear_1999_2023/`, `code/output_scenario_1999_2023/` | Regression and scenario outputs |
| `code/logs/` | R logs of the runs behind the paper (`tables/make_table_data.R` reads some of them) |
| `data/` | Weather and climate-scenario inputs and data-processing notebooks (see `data/README.MD`) |

## Results → scripts

Estimation scripts are in `code/code_linear_1999_2023/` unless another folder is given; plot scripts are in
`code/visualization_1999_2023/`.

| Result | Estimation | Plot / table |
|---|---|---|
| Fig. 1, Fig. S1 | — | `2_STAPL_1999_2023_yearly_filled.ipynb`, `1_1_continued_*.ipynb`, `1_1_cumulative_*.ipynb` |
| Fig. 3, Tables S1–S6 | `1_1/1_2_*_linear_field_year_fe_all_fields.R`, `*_bins_field_year_all_fields.R`, `*_cumulative_low_till_field_year.R` | `3_1/3_2_compare_continuous_and_binned_low_till_effects_{corn,soy}.ipynb`, `code/tables/` |
| Field × state-by-year FE (Methods) | `1_1/1_2_*_linear_field_state_year_fe_all_fields.R` | — |
| Fig. 4, Fig. S3, Tables S7–S8 | `2_1_*_weather_binning_25_50_25.R`, `9_ols_low_till_duration_joint_edd_ppt_cells.R` | `15_fig4_science_style.py`, `code/tables/` |
| Fig. S4 (terciles) | `2_1_*_weather_binning_33_33_33.R`, `9_*` with `CELL_SCHEME=tercile` | `BINNING_SCHEME=33_33_33 python 15_fig4_science_style.py` |
| Fig. S2, early-adopter shares (Methods) | `code_linear_1999_2023_early_adopters_dropped/` | `3_*_high_till_initially.ipynb` |
| Fig. S5 | `8_leave_one_state_out_field_year.R` | `8_visualize_leave_one_state_out_estimates.ipynb` |
| Figs. S6–S8 | `7_*_sunab_*.R`, `10_twfe_event_time_bins_for_SA.R`, `11_assemble_SA_figure_inputs.R` | `10_SA_vs_TWFE.ipynb`, `11_SA_event_study_references.ipynb` |
| Fig. S9 | `code/revision_R1_3_irrigation/irrigation_sensitivity_twfe.R` | `12_irrigated_fields_included_FigS9.ipynb` |
| Fig. S10 | `13_sunab_weather_binned.R`, `13c_sunab_joint_edd_ppt_cells.R` | `16_figS10_sa_vs_twfe_science_style.py` |
| Tables S10–S13, Fig. S11 | `20_*_yield_cv_*`, `21_*_julaug_obs_*`, `18_*_purity_*`, `19_ols_*_obs_number_*` | `19_obs_number_boxplot_by_year.R`, `code/tables/` |
| Fig. 5, Figs. S12–S13 | `15_build_cmip6_county_ensemble.py`, `19_full_binned_models_export_for_scenarios.R`, `4v_*.ipynb` (2012 drought), `5v_*_cmip6_clean.ipynb` (2030s, SSP5-8.5) | `14_fig5_figS12_science_style.py` (see below) |
| Table S9 | — | `5c_weather_conditions_used_in_scenario_analysis_cmip6_clean.ipynb`, `code/tables/` |
| Table S14 | — | `code/output_scenario_1999_2023/low_till_duration_distribution_fig3_bins_2005_2012_2023_2035.csv` (rows `crop = pooled`, column `pct_fields`) |

`14_fig5_figS12_science_style.py` writes Fig. 5 with `MODEL=joint_cells` (`Fig5_cmip6_clean_joint_cells`), Fig. S12
with the default `MODEL=edd_bins` (`Fig5_cmip6_clean`), and Fig. S13 with `MODEL=joint_cells`
(`FigS12_no_gain_after_25_cmip6_clean_joint_cells`; the file name predates the current figure numbering).

## How to rerun

```bash
cd code && ./run_all_R.sh
```

Then the notebooks, from their own folders, with
`jupyter nbconvert --to notebook --execute --inplace <notebook>`: `code_linear_1999_2023/4v_*` and `5v_*` (after
`15_build_cmip6_county_ensemble.py` and script 19), then the visualization notebooks and scripts. Scripts find the
repository root by walking up to `data/`; set `TILLAGE_ROOT=/path/to/repo` to override.

## Not included

- The processed field-level yield and tillage panel (`data/1_Field_yield_tillage_all/processed_smooth_1999_2023_calibrated/`)
  and the field-level STaPL / QDANN quality files used by scripts 18–21; see `data/1_Field_yield_tillage_all/README.MD`.
- Files larger than 50 MB: field fixed effects of scripts 9 and 19 (needed by notebooks 4v / 5v, so run script 19
  before them), field-level fitted yields and eligible-field lists of 4v / 5v, and
  `18_stapl_field_year_purity.rds` / `19_stapl_field_year_obs_number.rds`.
