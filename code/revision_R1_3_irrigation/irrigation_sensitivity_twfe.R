## REVIEWER 1, COMMENT 3: main TWFE models (Eq. 4) re-estimated WITHOUT excluding irrigated fields.
## Same data, filters and specification as
##   code/code_linear_1999_2023/1_{1,2}_ols_*_low_till_linear_field_year_fe_all_fields.R
##   code/code_linear_1999_2023/1_{1,2}_ols_*_low_till_bins_field_year_all_fields.R
## (calibrated tillage, early adopters kept). Only the irrigation filter changes.
## Samples:
##   rainfed      -- irrigated fields excluded (reproduces the main results)
##   all          -- irrigated fields kept
##   all_interact -- irrigated fields kept, duration (or bins) interacted with an irrigated indicator
##   all_interact_full -- as all_interact (linear only), plus year FE and weather coefficients by field type
## The county subsampling in the bins scripts (TARGET_ROWS = 80M) is a no-op for both crops
## (estimation samples are < 80M rows), so it is omitted here.
##
## Usage: Rscript irrigation_sensitivity_twfe.R corn|soy   (run from the project root or anywhere below it)

library(data.table)
library(fixest)

crop <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(crop) || !crop %in% c("corn", "soy")) stop("Usage: Rscript irrigation_sensitivity_twfe.R corn|soy")

find_root_dir <- function() {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  starts <- c(if (length(fa)) dirname(sub("^--file=", "", fa[1])), getwd())
  for (s in starts) {
    cur <- normalizePath(s, mustWork = FALSE)
    for (i in 1:12) {
      if (dir.exists(file.path(cur, "data", "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated")))
        return(cur)
      cur <- dirname(cur)
    }
  }
  stop("Could not locate the project root.")
}

root_dir <- find_root_dir()
data_dir <- file.path(root_dir, "data")
output_dir <- file.path(root_dir, "code", "revision_R1_3_irrigation", "output")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

field_dir <- file.path(data_dir, "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated")
field_files <- list.files(field_dir, pattern = paste0("^", crop, "_yield_tillage_[A-Z]{2}_1999_2023\\.csv$"),
                          full.names = TRUE)
if (length(field_files) == 0) stop("No field files found for crop = ", crop)

field_cols <- c("OBJECTID", "yield", "size", "year", "till", "GEOID",
                "till_1_count", "till_1_streak", "till_0_count", "till_0_streak")

message("Loading ", crop, " field files: ", length(field_files))
dt <- rbindlist(lapply(field_files, fread, select = field_cols), use.names = TRUE)
setnames(dt, "GEOID", "FIPS")
dt[, `:=`(
  OBJECTID = as.character(OBJECTID),
  FIPS = as.integer(FIPS),
  year = as.integer(year),
  till = as.integer(till),
  till_1_count = as.integer(till_1_count),
  till_1_streak = as.integer(till_1_streak),
  size = as.numeric(size),
  yield_bu = as.numeric(yield) / 1000
)]
dt[, c("yield", "till_0_count", "till_0_streak") := NULL]

# Irrigation flag instead of the exclusion filter
irrigated_ids <- as.character(fread(file.path(data_dir, "irrigation", "field_irrigation_ever_only_irrigated.csv"))$OBJECTID)
dt[, irrigated := as.integer(OBJECTID %in% irrigated_ids)]

dt <- dt[
  is.finite(yield_bu) & yield_bu > 0 &
    is.finite(size) & size > 0 &
    !is.na(OBJECTID) & !is.na(FIPS) & !is.na(year) & !is.na(till)
]

# ALL-SAMPLE (main specification): early adopters (low till in 1999 or 1999-2000) are kept

dt[, log_yield := log(yield_bu)]
dt[, clean_control := till == 0L & till_1_count == 0L]
dt[, continuous_low_till := till == 1L & till_1_count == till_1_streak]
dt <- dt[clean_control | continuous_low_till]

dt[, low_till_duration := fifelse(clean_control, 0L, till_1_streak)]
dt[, till_duration_bin := fcase(
  clean_control, "0",
  till_1_streak <= 4L, "1_4",
  till_1_streak <= 9L, "5_9",
  till_1_streak <= 14L, "10_14",
  till_1_streak <= 19L, "15_19",
  default = "20+"
)]
dt[, till_duration_bin := factor(till_duration_bin, levels = c("0", "1_4", "5_9", "10_14", "15_19", "20+"))]

weather <- fread(file.path(data_dir, "PRISM", "PRISM_climate_1999_2023.csv"),
                 select = c("FIPS", "year", "GDD_4_5", "ppt_4_5", "GDD_6_9", "ppt_6_9", "EDD_6_9"))
setnames(weather, c("ppt_4_5", "ppt_6_9"), c("PPT_4_5", "PPT_6_9"))
weather[, `:=`(FIPS = as.integer(FIPS), year = as.integer(year))]
dt <- merge(dt, weather, by = c("FIPS", "year"), all.x = TRUE, sort = FALSE)
dt <- dt[is.finite(GDD_4_5) & is.finite(PPT_4_5) & is.finite(GDD_6_9) & is.finite(PPT_6_9) & is.finite(EDD_6_9)]
rm(weather); gc()

covars <- "GDD_4_5 + PPT_4_5 + GDD_6_9 + PPT_6_9 + EDD_6_9"

sample_counts <- rbindlist(list(
  dt[irrigated == 0L, .(sample = "rainfed", observations = .N, fields = uniqueN(OBJECTID),
                         low_till_obs = sum(low_till_duration > 0), counties = uniqueN(FIPS), area = sum(size))],
  dt[irrigated == 1L, .(sample = "irrigated_only", observations = .N, fields = uniqueN(OBJECTID),
                         low_till_obs = sum(low_till_duration > 0), counties = uniqueN(FIPS), area = sum(size))],
  dt[, .(sample = "all", observations = .N, fields = uniqueN(OBJECTID),
         low_till_obs = sum(low_till_duration > 0), counties = uniqueN(FIPS), area = sum(size))]
))
sample_counts[, crop := crop]
print(sample_counts)
fwrite(sample_counts, file.path(output_dir, paste0(crop, "_sample_counts.csv")))

fit <- function(rhs, data, controls = covars, fe = "OBJECTID + year") {
  feols(as.formula(paste0("log_yield ~ ", rhs, " + ", controls, " | ", fe)),
        data = data, weights = ~size, cluster = ~FIPS, lean = TRUE, mem.clean = TRUE)
}

tidy <- function(model, spec, sample) {
  out <- as.data.table(coeftable(model), keep.rownames = "term")
  setnames(out, c("Estimate", "Std. Error", "t value", "Pr(>|t|)"), c("estimate", "std_error", "t_value", "p_value"))
  out[, `:=`(
    crop = crop, spec = spec, sample = sample, nobs = nobs(model),
    pct_effect = (exp(estimate) - 1) * 100,
    pct_effect_low = (exp(estimate - 1.96 * std_error) - 1) * 100,
    pct_effect_high = (exp(estimate + 1.96 * std_error) - 1) * 100
  )]
  setcolorder(out, c("crop", "spec", "sample", "term"))
  out[]
}

results <- list()
run <- function(spec, sample, rhs, data, ...) {
  message("== ", crop, " | ", spec, " | ", sample)
  m <- fit(rhs, data, ...)
  print(summary(m))
  results[[length(results) + 1L]] <<- tidy(m, spec, sample)
  # Implied irrigated-field slope (main + interaction) with its clustered SE
  if (sample %in% c("all_interact", "all_interact_full") && spec == "linear") {
    V <- vcov(m); b <- coef(m)
    k <- c("low_till_duration", "low_till_duration:irrigated")
    est <- sum(b[k]); se <- sqrt(sum(V[k, k]))
    results[[length(results) + 1L]] <<- data.table(
      crop = crop, spec = spec, sample = sample, term = "implied_irrigated_slope",
      estimate = est, std_error = se, t_value = est / se, p_value = 2 * pnorm(-abs(est / se)), nobs = nobs(m),
      pct_effect = (exp(est) - 1) * 100,
      pct_effect_low = (exp(est - 1.96 * se) - 1) * 100,
      pct_effect_high = (exp(est + 1.96 * se) - 1) * 100
    )
  }
  rm(m); gc()
}

run("linear", "rainfed", "low_till_duration", dt[irrigated == 0L])
run("linear", "all", "low_till_duration", dt)
run("linear", "all_interact", "low_till_duration + low_till_duration:irrigated", dt)
# Fully interacted: separate year effects and weather coefficients by field type
# (same design as irrigation_weather_binning_interaction.R)
run("linear", "all_interact_full", "low_till_duration + low_till_duration:irrigated", dt,
    controls = paste0("(", covars, ") * irrigated - irrigated"), fe = "OBJECTID + year^irrigated")
run("bins", "rainfed", "i(till_duration_bin, ref = '0')", dt[irrigated == 0L])
run("bins", "all", "i(till_duration_bin, ref = '0')", dt)
run("bins", "all_interact", "i(till_duration_bin, ref = '0') + i(till_duration_bin, irrigated, ref = '0')", dt)

fwrite(rbindlist(results, use.names = TRUE, fill = TRUE), file.path(output_dir, paste0(crop, "_terms.csv")))
message("Outputs written to: ", output_dir)
