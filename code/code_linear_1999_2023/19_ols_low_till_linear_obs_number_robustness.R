## Robustness of the main linear duration model (1_1 / 1_2 *_linear_field_year_fe_all_fields.R)
## to STaPL observation density (reviewer comment R3.2: "results restricted to well-observed pixels,
## using STaPL's band that counts April-June observations").
##
## Observation number of a field-year = median over the field's pixels of the number of valid
## April-June Landsat observations, from
## data/Field_STaPL_tillage_calibrated_observation_number/<ST>_<year>_field_STaPL_tillage_median_observation_number.csv
## (column `median`; empty for fields with no classified pixels -> unknown).
##
## Same as 18_ols_low_till_linear_purity_robustness.R with observation number in place of purity.
## The model, sample and duration definition are identical to the main script. Filters:
##   current_year : observation number in the observation year >= k                (field-year filter)
##   history      : min observation number over 1999..t (years with data) >= k      (the years that build the duration)
##   all_years    : min observation number over 1999..2023 (years with data) >= k   (field filter)
## Thresholds k = 3, 5, 7, 10 (OBS_THRESHOLDS), plus the unfiltered baseline.
## Durations are taken from the full panel (not recomputed).
##
## Run: CROP=corn Rscript 19_ols_low_till_linear_obs_number_robustness.R   (CROP=soy for soybean)
## -> code/output_linear_1999_2023/19_<crop>_linear_obs_number_robustness/
ROOT_OVERRIDE <- ""

library(data.table)
library(fixest)

crop <- Sys.getenv("CROP", unset = "corn")
stopifnot(crop %in% c("corn", "soy"))
thresholds <- as.numeric(strsplit(Sys.getenv("OBS_THRESHOLDS", unset = "3,5,7,10"), ",")[[1]])
setFixest_nthreads(as.integer(Sys.getenv("NTHREADS", unset = "8")))

find_root_dir <- function() {
  looks_like_root <- function(p) {
    dir.exists(file.path(p, "data", "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated")) &&
      file.exists(file.path(p, "data", "PRISM", "PRISM_climate_1999_2023.csv"))
  }
  if (nzchar(ROOT_OVERRIDE)) return(normalizePath(ROOT_OVERRIDE))
  starts <- c(Sys.getenv("PROJECT_ROOT", unset = ""),
              sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]),
              getwd())
  for (s in starts[!is.na(starts) & nzchar(starts)]) {
    cur <- normalizePath(if (dir.exists(s)) s else dirname(s), mustWork = FALSE)
    for (i in 1:12) {
      if (looks_like_root(cur)) return(cur)
      if (identical(dirname(cur), cur)) break
      cur <- dirname(cur)
    }
  }
  stop("Could not locate the project root; set ROOT_OVERRIDE.")
}

extract_terms <- function(model) {
  out <- as.data.table(coeftable(model), keep.rownames = "term")
  setnames(out, c("Estimate", "Std. Error", "t value", "Pr(>|t|)"),
           c("estimate", "std_error", "t_value", "p_value"))
  out[, `:=`(pct_effect = (exp(estimate) - 1) * 100,
             pct_effect_low = (exp(estimate - 1.96 * std_error) - 1) * 100,
             pct_effect_high = (exp(estimate + 1.96 * std_error) - 1) * 100)]
  out[]
}

root_dir <- find_root_dir()
data_dir <- file.path(root_dir, "data")
out_root <- file.path(root_dir, "code", "output_linear_1999_2023")
output_dir <- file.path(out_root, sprintf("19_%s_linear_obs_number_robustness", crop))
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

## ---------------------------------------------------------------- main panel (as in 1_1 / 1_2)
field_dir <- file.path(data_dir, "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated")
field_files <- list.files(field_dir, pattern = sprintf("^%s_yield_tillage_[A-Z]{2}_1999_2023\\.csv$", crop),
                          full.names = TRUE)
stopifnot(length(field_files) > 0)
field_cols <- c("OBJECTID", "yield", "size", "year", "till", "GEOID",
                "till_1_count", "till_1_streak", "till_0_count", "till_0_streak")
message("Loading ", crop, " field files: ", length(field_files))
dt <- rbindlist(lapply(field_files, function(f) {
  x <- fread(f, select = field_cols)
  x[, state := sub(sprintf("^%s_yield_tillage_([A-Z]{2})_.*$", crop), "\\1", basename(f))]
  x
}), use.names = TRUE)
setnames(dt, "GEOID", "FIPS")
dt[, `:=`(OBJECTID = as.integer(OBJECTID), FIPS = as.integer(FIPS), year = as.integer(year),
          till = as.integer(till), till_1_count = as.integer(till_1_count),
          till_1_streak = as.integer(till_1_streak), size = as.numeric(size),
          yield_bu = as.numeric(yield) / 1000)]
dt[, c("yield", "till_0_count", "till_0_streak") := NULL]

dt_irrigation <- fread(file.path(data_dir, "irrigation", "field_irrigation_ever_only_irrigated.csv"))
dt <- dt[!OBJECTID %in% as.integer(dt_irrigation$OBJECTID)]
dt <- dt[is.finite(yield_bu) & yield_bu > 0 & is.finite(size) & size > 0 &
           !is.na(OBJECTID) & !is.na(FIPS) & !is.na(year) & !is.na(till)]
# ALL-SAMPLE RERUN: early adopters kept, as in the main script
dt[, log_yield := log(yield_bu)]
dt[, clean_control := till == 0L & till_1_count == 0L]
dt[, continuous_low_till := till == 1L & till_1_count == till_1_streak]
dt <- dt[clean_control | continuous_low_till]
dt[, low_till_duration := fifelse(clean_control, 0L, till_1_streak)]
dt <- dt[is.finite(low_till_duration) & low_till_duration >= 0]

weather <- fread(file.path(data_dir, "PRISM", "PRISM_climate_1999_2023.csv"),
                 select = c("FIPS", "year", "GDD_4_5", "ppt_4_5", "GDD_6_9", "ppt_6_9", "EDD_6_9"))
setnames(weather, c("ppt_4_5", "ppt_6_9"), c("PPT_4_5", "PPT_6_9"))
weather[, `:=`(FIPS = as.integer(FIPS), year = as.integer(year))]
dt <- merge(dt, weather, by = c("FIPS", "year"), all.x = TRUE, sort = FALSE)
dt <- dt[is.finite(GDD_4_5) & is.finite(PPT_4_5) & is.finite(GDD_6_9) & is.finite(PPT_6_9) & is.finite(EDD_6_9)]
message("Estimation sample (baseline): ", format(nrow(dt), big.mark = ","))

## ---------------------------------------------------------------- field-year observation number (shared by both crops, cached)
obs_cache <- file.path(out_root, "19_stapl_field_year_obs_number.rds")
if (file.exists(obs_cache)) {
  obs <- readRDS(obs_cache)
} else {
  obs_dir <- file.path(data_dir, "Field_STaPL_tillage_calibrated_observation_number")
  message("Building field-year observation number from ", obs_dir, " ...")
  fs <- list.files(obs_dir, pattern = "^[A-Z]{2}_[0-9]{4}_field_STaPL_tillage_median_observation_number\\.csv$",
                   full.names = TRUE)   # the pattern skips macOS ._ resource-fork files
  stopifnot(length(fs) > 0)
  obs <- rbindlist(lapply(fs, function(f) {
    x <- fread(f, select = c("OBJECTID", "median"))
    x[, .(state = substr(basename(f), 1, 2),
          OBJECTID = as.integer(OBJECTID),
          year = as.integer(substr(basename(f), 4, 7)),
          obs_n = as.numeric(median))]
  }))
  setkey(obs, state, OBJECTID, year)
  ## running minimum over the field's history (years without data skipped)
  obs[, obs_hist_min := {
    v <- fifelse(is.na(obs_n), Inf, obs_n)
    r <- cummin(v)
    fifelse(is.infinite(r), NA_real_, r)
  }, by = .(state, OBJECTID)]
  obs[, obs_all_min := suppressWarnings(min(obs_n, na.rm = TRUE)), by = .(state, OBJECTID)]
  obs[is.infinite(obs_all_min), obs_all_min := NA_real_]
  saveRDS(obs, obs_cache)
}

n_before <- nrow(dt)
dt <- merge(dt, obs[, .(state, OBJECTID, year, obs_n, obs_hist_min, obs_all_min)],
            by = c("state", "OBJECTID", "year"), all.x = TRUE, sort = FALSE)
stopifnot(nrow(dt) == n_before)
rm(obs); gc()

obs_summary <- dt[, .(
  observations = .N,
  share_missing = mean(is.na(obs_n)),
  obs_p10 = quantile(obs_n, 0.10, na.rm = TRUE),
  obs_p25 = quantile(obs_n, 0.25, na.rm = TRUE),
  obs_median = median(obs_n, na.rm = TRUE),
  obs_p75 = quantile(obs_n, 0.75, na.rm = TRUE),
  share_obs_ge_5 = mean(obs_n >= 5, na.rm = TRUE)
), by = .(period = fcase(year <= 2007, "1999-2007", year <= 2012, "2008-2012", default = "2013-2023"),
          group = fifelse(clean_control, "clean_control", "continuous_low_till"))]
setorder(obs_summary, period, group)
fwrite(obs_summary, file.path(output_dir, sprintf("%s_obs_number_summary_by_period.csv", crop)))
print(obs_summary)
by_year <- dt[, .(observations = .N, share_missing = mean(is.na(obs_n)),
                  obs_median = median(obs_n, na.rm = TRUE), obs_mean = mean(obs_n, na.rm = TRUE)), by = year][order(year)]
fwrite(by_year, file.path(output_dir, sprintf("%s_obs_number_by_year.csv", crop)))

## ---------------------------------------------------------------- estimation over filters
fit_one <- function(d, variant, p) {
  m <- feols(log_yield ~ low_till_duration + GDD_4_5 + PPT_4_5 + GDD_6_9 + PPT_6_9 + EDD_6_9 |
               OBJECTID + year, data = d, weights = ~size, cluster = ~FIPS, lean = TRUE, mem.clean = TRUE)
  tt <- extract_terms(m)[term == "low_till_duration"]
  tt[, `:=`(
    crop = crop, filter = variant, threshold = p,
    observations = nobs(m), fields = uniqueN(d$OBJECTID), counties = uniqueN(d$FIPS),
    share_obs_kept = nobs(m) / nrow(dt),
    share_low_till_obs = mean(d$continuous_low_till),
    mean_duration_low_till = d[continuous_low_till == TRUE, mean(low_till_duration)],
    max_duration = max(d$low_till_duration),
    mean_yield_pixels = mean(d$size)
  )]
  message(sprintf("%-12s p=%.2f  n=%s  effect=%.3f%%/yr [%.3f, %.3f]", variant, p,
                  format(nobs(m), big.mark = ","), tt$pct_effect, tt$pct_effect_low, tt$pct_effect_high))
  tt
}

res <- list(fit_one(dt, "baseline", 0))
for (p in thresholds) {
  res[[length(res) + 1]] <- fit_one(dt[!is.na(obs_n) & obs_n >= p], "current_year", p)
  res[[length(res) + 1]] <- fit_one(dt[!is.na(obs_hist_min) & obs_hist_min >= p], "history", p)
  res[[length(res) + 1]] <- fit_one(dt[!is.na(obs_all_min) & obs_all_min >= p], "all_years", p)
  gc()
}
res <- rbindlist(res, use.names = TRUE)
setcolorder(res, c("crop", "filter", "threshold", "observations", "fields", "share_obs_kept",
                   "estimate", "std_error", "pct_effect", "pct_effect_low", "pct_effect_high", "p_value"))
fwrite(res, file.path(output_dir, sprintf("%s_linear_duration_by_obs_number.csv", crop)))
print(res[, .(filter, threshold, observations, share_obs_kept, pct_effect, pct_effect_low, pct_effect_high,
              mean_duration_low_till)])
message("Outputs written to: ", output_dir)
