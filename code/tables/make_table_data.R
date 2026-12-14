## Collects the numbers for manuscript Tables S1-S9 from the all-sample calibrated run
## (code/) into tables/table_data.json, read by make_tables_docx.js.
library(data.table)

## minimal JSON writer (jsonlite is not installed): named lists -> objects, others -> arrays
to_json <- function(x) {
  q <- function(s) paste0('"', gsub('"', '\\\\"', gsub("\\\\", "\\\\\\\\", s)), '"')
  if (is.list(x) && !is.null(names(x)))
    return(paste0("{", paste0(q(names(x)), ":", vapply(x, to_json, ""), collapse = ","), "}"))
  if (is.list(x)) return(paste0("[", paste(vapply(x, to_json, ""), collapse = ","), "]"))
  if (is.numeric(x) && length(x) == 1) return(as.character(x))
  paste0("[", paste(q(unname(as.character(x))), collapse = ","), "]")
}

proj <- file.path(local({r <- Sys.getenv("TILLAGE_ROOT", normalizePath(getwd())); while (!dir.exists(file.path(r, "data", "PRISM")) && dirname(r) != r) r <- dirname(r); r}), "code")
out_dir <- file.path(proj, "output_linear_1999_2023")
log_dir <- file.path(proj, "logs")

WX <- c(GDD_4_5 = "GDD, Apr-May", PPT_4_5 = "PPT, Apr-May", GDD_6_9 = "GDD, Jun-Sep",
        PPT_6_9 = "PPT, Jun-Sep", EDD_6_9 = "EDD, Jun-Sep")
BINS <- c("1_4" = "1-4 years", "5_9" = "5-9 years", "10_14" = "10-14 years",
          "15_19" = "15-19 years", "20+" = "20+ years")

stars <- function(p) fifelse(p < 0.001, "***", fifelse(p < 0.01, "**", fifelse(p < 0.05, "*", "")))
est <- function(b, p) paste0(sprintf("%.6f", b), stars(p))
se <- function(s) sprintf("%.6f", s)
pct <- function(x, d = 4) paste0(sprintf(paste0("%.", d, "f"), x), "%")
ci <- function(lo, hi, d = 4) paste0("[", pct(lo, d), ", ", pct(hi, d), "]")
big <- function(n) format(n, big.mark = ",", scientific = FALSE, trim = TRUE)
pctb <- function(b) 100 * (exp(b) - 1)

## fit statistics printed by fixest in the logs
fit_from_summary <- function(log) {
  x <- readLines(file.path(log_dir, log))
  list(nobs = as.numeric(gsub(",", "", sub(".*Observations: *", "", grep("^Observations:", x, value = TRUE)[1]))),
       adj = as.numeric(sub(".*Adj. R2: *([0-9.]+).*", "\\1", grep("Adj. R2", x, value = TRUE)[1])),
       within = as.numeric(sub(".*Within R2: *([0-9.]+).*", "\\1", grep("Within R2", x, value = TRUE)[1])))
}
fit_from_cumulative <- function(log, model) {
  x <- grep(paste0("^\\(", model, "\\)"), readLines(file.path(log_dir, log)), value = TRUE)[1]
  list(nobs = as.numeric(gsub(",", "", sub(".*obs ([0-9,]+).*", "\\1", x))),
       adj = as.numeric(sub(".*adj R2 ([0-9.]+).*", "\\1", x)),
       within = as.numeric(sub(".*within R2 ([0-9.]+).*", "\\1", x)))
}
fit_rows <- function(f, ncol) {
  pad <- function(v) c(v, rep("", ncol - 2))
  list(pad(c("Observations", big(f$nobs))), pad(c("Adjusted R2", sprintf("%.6f", f$adj))),
       pad(c("Within R2", sprintf("%.6f", f$within))))
}

## linear tables (S1, S2, S4, S5)
linear_table <- function(file, label, f) {
  d <- fread(file.path(out_dir, file))
  d[, label := fifelse(term == "low_till_duration", label, WX[term])]
  rows <- lapply(seq_len(nrow(d)), function(i) with(d[i], c(label, est(estimate, p_value), se(std_error),
    pct(pct_effect), ci(pct_effect_low, pct_effect_high))))
  list(header = list(c("Term", "Estimate", "Std. Error", "Pct effect", "Pct effect CI")),
       rows = c(rows, fit_rows(f, 5)))
}

## duration-bin tables (S3, S6): corn and soybean side by side
bins_table <- function(corn_file, soy_file, fc, fs) {
  rd <- function(f) { d <- fread(file.path(out_dir, f)); d[, term := sub("^till_duration_bin::", "", term)]; d }
  c1 <- rd(corn_file); s1 <- rd(soy_file)
  terms <- c(names(BINS), names(WX))
  rows <- lapply(terms, function(t) {
    a <- c1[term == t]; b <- s1[term == t]
    c(if (t %in% names(BINS)) BINS[[t]] else WX[[t]],
      est(a$estimate, a$p_value), se(a$std_error), est(b$estimate, b$p_value), se(b$std_error))
  })
  fit <- list(c("Observations", big(fc$nobs), "", big(fs$nobs), ""),
              c("Adjusted R2", sprintf("%.6f", fc$adj), "", sprintf("%.6f", fs$adj), ""),
              c("Within R2", sprintf("%.6f", fc$within), "", sprintf("%.6f", fs$within), ""))
  list(header = list(c("Term", "Corn", "", "Soybean", ""),
                     c("", "Estimate", "Std. Error", "Estimate", "Std. Error")),
       merge = list(list(row = 0, col = 1, span = 2), list(row = 0, col = 3, span = 2)),
       rows = c(rows, fit))
}

## weather-binned tables (S7, S8)
weather_table <- function(crop) {
  d <- fread(file.path(out_dir, paste0("2_1_", crop, "_low_till_duration_weather_binning_25_50_25"),
                       paste0(crop, "_linear_duration_weather_binning_25_50_25_with_other_weather_controls_effects.csv")))
  d[, p := 2 * pnorm(-abs(estimate_log_points_per_year / std_error))]
  d <- d[order(match(weather_var, names(WX)), bin_order)]
  rows <- lapply(seq_len(nrow(d)), function(i) with(d[i], c(
    if (bin_order == 1) WX[[weather_var]] else "",
    c("Low", "Mid", "High")[bin_order],
    paste0("[", big(round(weather_min)), ", ", big(round(weather_max)), "]"),
    est(estimate_log_points_per_year, p), se(std_error),
    pct(pct_effect_per_year, 3), ci(pct_effect_low_per_year, pct_effect_high_per_year, 3))))
  n <- d[weather_var == "GDD_4_5"][order(bin_order), observations]
  list(header = list(c("Weather", "Bin", "Bin range", "Estimate", "Std. Error", "Pct effect", "Pct effect CI")),
       rows = rows, bin_n = sprintf("%.2f", n / 1e6))
}

## Table S9: weather conditions (not sample dependent)
## Same weather as the scenario analysis (Fig. 5, Figs. S12-S13): cleaned 27-model CMIP6 ensemble, SSP5-8.5.
wx <- fread(file.path(proj, "visualization_1999_2023", "weather_conditions_used_in_scenario_analysis_summary_cmip6_clean.csv"))
wx <- wx[scenario_label != "2030s weather (SSP2-4.5)"]
stopifnot(identical(wx$scenario_label, c("2000s weather (2000-2009)", "2010-2019 average weather", "2012 weather",
                                         "2030s weather (SSP5-8.5)")))
s9_rows <- lapply(seq_len(nrow(wx)), function(i) with(wx[i], c(
  c("2000s", "2010s", "2012", "2030s (SSP5-8.5)")[i],
  sprintf("%.3f", mean_GDD_4_5), sprintf("%.3f", mean_PPT_4_5), sprintf("%.3f", mean_GDD_6_9),
  sprintf("%.3f", mean_PPT_6_9), sprintf("%.3f", mean_EDD_6_9))))

wc <- weather_table("corn"); ws <- weather_table("soy")
tabs <- list(
  S1 = linear_table("1_corn_linear_field_year_all_fields/corn_ols_field_year_terms.csv",
                    "Low-till duration", fit_from_summary("1_1_ols_corn_low_till_linear_field_year_fe_all_fields.log")),
  S2 = linear_table("1_soy_linear_field_year_all_fields/soy_ols_field_year_terms.csv",
                    "Low-till duration", fit_from_summary("1_2_ols_soy_low_till_linear_field_year_fe_all_fields.log")),
  S3 = bins_table("1_corn_duration_bins_field_year_all_fields/corn_fe_duration_bins_clean_climate_terms.csv",
                  "1_soy_bins_field_year_all_fields/soy_fe_duration_bins_clean_climate_terms.csv",
                  fit_from_summary("1_1_ols_corn_low_till_bins_field_year_all_fields.log"),
                  fit_from_summary("1_2_ols_soy_low_till_bins_field_year_all_fields.log")),
  S4 = linear_table("1_corn_linear_field_year_all_fields_cumulative/corn_ols_field_year_terms.csv",
                    "Cumulative low-till years", fit_from_cumulative("1_1_ols_corn_cumulative_low_till_field_year.log", 3)),
  S5 = linear_table("1_soy_linear_field_year_all_fields_cumulative/soy_ols_field_year_terms.csv",
                    "Cumulative low-till years", fit_from_cumulative("1_2_ols_soy_cumulative_low_till_field_year.log", 3)),
  S6 = bins_table("1_corn_duration_bins_field_year_all_fields_cumulative/corn_fe_duration_bins_clean_climate_terms.csv",
                  "1_soy_bins_field_year_all_fields_cumulative/soy_fe_duration_bins_clean_climate_terms.csv",
                  fit_from_cumulative("1_1_ols_corn_cumulative_low_till_field_year.log", 6),
                  fit_from_cumulative("1_2_ols_soy_cumulative_low_till_field_year.log", 6)),
  S7 = wc, S8 = ws,
  S9 = list(header = list(c("Period", "GDD, Apr-May (°C-days)", "PPT, Apr-May (mm)", "GDD, Jun-Sep (°C-days)",
                            "PPT, Jun-Sep (mm)", "EDD, Jun-Sep (°C-days)")), rows = s9_rows)
)

## early-adopter share of fields in the linear samples, for the methods text
share <- sapply(c(corn = "corn", soy = "soy"), function(cr) {
  r <- fread(file.path(proj, "..", "code", "output_linear_1999_2023_early_adopters_dropped", "9_robustness_early_adopters",
                       paste0(cr, "_calibrated_terms.csv")))[term == "low_till_duration" & grepl("^\\(b\\)", spec)]
  100 * r$early_fields[1] / r$fields[1]
})
tabs$meta <- list(early_share = sprintf("%.1f", share))

writeLines(to_json(tabs), file.path(proj, "tables", "table_data.json"), useBytes = TRUE)
cat("wrote", file.path(proj, "tables", "table_data.json"), "\n")
