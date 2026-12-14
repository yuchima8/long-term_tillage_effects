#!/bin/bash
# Runs every R analysis behind the manuscript, in order; one log per run in logs/.
# Needs the field-year panel in data/1_Field_yield_tillage_all/processed_smooth_1999_2023_calibrated/ (not in this repository),
# and, for the data-quality robustness scripts (18-21), the field-level STaPL / QDANN quality files.
cd "$(dirname "$0")"
mkdir -p logs
L=code_linear_1999_2023

run() {  # run <log name> <command...>
  local log=$1; shift
  local start=$(date +%s)
  "$@" > "logs/${log}.log" 2>&1
  echo "$(date '+%H:%M:%S') rc=$? $(( $(date +%s) - start ))s ${log}" | tee -a logs/_status.txt
}

# Fig 3, Tables S1-S6: linear, duration-bin and cumulative TWFE models
for s in 1_1_ols_corn_low_till_linear_field_year_fe_all_fields 1_2_ols_soy_low_till_linear_field_year_fe_all_fields \
         1_1_ols_corn_low_till_bins_field_year_all_fields 1_2_ols_soy_low_till_bins_field_year_all_fields; do
  run $s Rscript $L/$s.R
done
run 1_1_ols_corn_cumulative_low_till_field_year env R_MAX_VSIZE=60Gb Rscript $L/1_1_ols_corn_cumulative_low_till_field_year.R
run 1_2_ols_soy_cumulative_low_till_field_year Rscript $L/1_2_ols_soy_cumulative_low_till_field_year.R
# Methods: field + state-by-year fixed effects
for s in 1_1_ols_corn_low_till_linear_field_state_year_fe_all_fields 1_2_ols_soy_low_till_linear_field_state_year_fe_all_fields; do
  run $s Rscript $L/$s.R
done

# Fig 4, Figs S3-S4, Tables S7-S8: weather-binned models (25/50/25 and terciles) and Hot & Dry cells
for s in 2_1_ols_corn_low_till_duration_weather_binning_25_50_25 2_1_ols_soy_low_till_duration_weather_binning_25_50_25 \
         2_1_ols_corn_low_till_duration_weather_binning_33_33_33 2_1_ols_soy_low_till_duration_weather_binning_33_33_33; do
  run $s Rscript $L/$s.R
done
for c in corn soy; do
  run 9_ols_low_till_duration_joint_edd_ppt_cells_$c env CROP=$c R_MAX_VSIZE=60Gb Rscript $L/9_ols_low_till_duration_joint_edd_ppt_cells.R
  run 9_ols_low_till_duration_joint_edd_ppt_cells_tercile_$c env CELL_SCHEME=tercile CROP=$c R_MAX_VSIZE=60Gb Rscript $L/9_ols_low_till_duration_joint_edd_ppt_cells.R
done

# Fig S5: leave one state out
run 8_leave_one_state_out_field_year Rscript $L/8_leave_one_state_out_field_year.R

# Figs S6-S8: Sun-Abraham event studies, TWFE event-time bins, figure inputs
for s in 7_1_sunab_corn_k_less_than_0 7_1_sunab_corn_k_m4_m1 7_2_sunab_soy_k_less_than_0 7_2_sunab_soy_k_m4_m1; do
  run $s Rscript $L/$s.R
done
for c in corn soy; do run 10_twfe_event_time_bins_for_SA_$c Rscript $L/10_twfe_event_time_bins_for_SA.R $c; done
run 11_assemble_SA_figure_inputs Rscript $L/11_assemble_SA_figure_inputs.R

# Fig S10: Sun-Abraham weather-binned models (50% field subsample), after 2_1 and 9
for c in corn soy; do
  run 13_sunab_weather_${c}_25_50_25_frac0.5 env SA_FIELD_FRAC=0.5 Rscript $L/13_sunab_weather_binned.R $c
  run 13c_sunab_joint_edd_ppt_${c}_frac0.5 env SA_FIELD_FRAC=0.5 Rscript $L/13c_sunab_joint_edd_ppt_cells.R $c
done

# Fig S9: irrigated fields included
for c in corn soy; do run irrigation_sensitivity_twfe_$c Rscript revision_R1_3_irrigation/irrigation_sensitivity_twfe.R $c; done

# Fig S2 and the early-adopter shares in the Methods: early adopters dropped
E=code_linear_1999_2023_early_adopters_dropped
for s in 1_1_ols_corn_low_till_linear_field_year_fe_high_till_initially 1_2_ols_soy_low_till_linear_field_year_fe_high_till_initially \
         1_1_ols_corn_low_till_bins_field_year_high_till_initially 1_2_ols_soy_low_till_bins_field_year_high_till_initially; do
  run $s Rscript $E/$s.R
done
for c in corn soy; do run 9_robustness_early_adopters_$c Rscript $E/9_robustness_early_adopters.R $c calibrated; done

# Tables S10-S13, Fig S11: data-quality robustness
for c in corn soy; do
  for s in 18_ols_low_till_linear_purity_robustness 19_ols_low_till_linear_obs_number_robustness \
           20_ols_low_till_linear_yield_cv_robustness 21_ols_low_till_linear_julaug_obs_robustness; do
    run ${s}_$c env CROP=$c Rscript $L/$s.R
  done
done
run 19_obs_number_boxplot_by_year Rscript visualization_1999_2023/19_obs_number_boxplot_by_year.R

# Fig 5, Figs S12-S13: full-form binned models exported for the scenario notebooks 4v and 5v
for c in corn soy; do
  run 19_full_binned_models_export_${c}_25_50_25 env BIN_SCHEME=25_50_25 CROP=$c R_MAX_VSIZE=60Gb Rscript $L/19_full_binned_models_export_for_scenarios.R
done

# SI tables (needs the outputs above and visualization_1999_2023/5c_weather_conditions_used_in_scenario_analysis_cmip6_clean.ipynb)
run make_table_data Rscript tables/make_table_data.R
echo ALL_DONE | tee -a logs/_status.txt
