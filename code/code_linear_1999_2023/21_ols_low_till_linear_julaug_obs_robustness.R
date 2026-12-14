## Robustness of the main linear duration model (1_1 / 1_2 *_linear_field_year_fe_all_fields.R)
## to the number of Landsat observations available for the yield estimate (reviewer comments R1.8 / R3.1).
##
## Observation number of a field-year = median over the field's pixels of the number of valid
## July-August Landsat observations (the window QDANN yield relies on), from
## data/Field_Landsat_JulAug_median_observation_number/field_Landsat_JulAug_median_<ST>_<year>.csv
## (column `median`; empty -> unknown). The script uses whatever years are present in that folder,
## so it can be rerun unchanged as more years are added.
##
## Yield is a single-year quantity, so only a current-year (field-year) filter is used:
##   abs_k    : Jul-Aug observation number >= k (k = 3, 5, 7, 10; JULAUG_THRESHOLDS)
##   rel_q    : observation number >= the q-th percentile of that year (q = 0.10, 0.25, 0.50),
##              which removes the worst-observed field-years in every year regardless of sensor era
## Each filter is run on two samples:
##   full_panel  : all 1999-2023 observations; the filter applies only in years with Jul-Aug data,
##                 other years are kept unfiltered (compare with the main baseline)
##   avail_years : only years with Jul-Aug data (compare with the unfiltered avail_years baseline)
## Durations are taken from the full panel (not recomputed).
##
## Run: CROP=corn Rscript 21_ols_low_till_linear_julaug_obs_robustness.R   (CROP=soy for soybean)
## -> code/output_linear_1999_2023/21_<crop>_linear_julaug_obs_robustness/
ROOT_OVERRIDE <- ""

library(data.table)
library(fixest)

crop <- Sys.getenv("CROP", unset = "corn")
stopifnot(crop %in% c("corn", "soy"))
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
output_dir <- file.path(out_root, sprintf("21_%s_linear_julaug_obs_robustness", crop))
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

## ---------------------------------------------------------------- field-year Jul-Aug observation number
ja_dir <- file.path(data_dir, "Field_Landsat_JulAug_median_observation_number")
fs <- list.files(ja_dir, pattern = "^field_Landsat_JulAug_median_[A-Z]{2}_[0-9]{4}\\.csv$", full.names = TRUE)
stopifnot(length(fs) > 0)   # the pattern skips macOS ._ resource-fork files
ja <- rbindlist(lapply(fs, function(f) {
  x <- fread(f, select = c("OBJECTID", "median"))
  m <- regmatches(basename(f), regexec("_([A-Z]{2})_([0-9]{4})\\.csv$", basename(f)))[[1]]
  x[, .(state = m[2], OBJECTID = as.integer(OBJECTID), year = as.integer(m[3]), ja_n = as.numeric(median))]
}))
ja_years <- sort(unique(ja$year))
message("Jul-Aug observation years: ", paste(ja_years, collapse = ", "),
        "  (states per year: ", paste(ja[, uniqueN(state), by = year]$V1, collapse = ","), ")")

n_before <- nrow(dt)
dt <- merge(dt, ja, by = c("state", "OBJECTID", "year"), all.x = TRUE, sort = FALSE)
stopifnot(nrow(dt) == n_before)
rm(ja); gc()
dt[, has_ja_year := year %in% ja_years]

## within-year percentile rank of observation number (estimation sample, crop specific)
dt[has_ja_year == TRUE & !is.na(ja_n), ja_rank := frank(ja_n, ties.method = "min") / .N, by = year]

ja_summary <- dt[has_ja_year == TRUE, .(
  observations = .N, share_missing = mean(is.na(ja_n)),
  share_zero = mean(ja_n == 0, na.rm = TRUE),
  p10 = quantile(ja_n, 0.10, na.rm = TRUE), p25 = quantile(ja_n, 0.25, na.rm = TRUE),
  median = median(ja_n, na.rm = TRUE), p75 = quantile(ja_n, 0.75, na.rm = TRUE), mean = mean(ja_n, na.rm = TRUE),
  mean_yield_bu_missing = mean(yield_bu[is.na(ja_n)]), mean_yield_bu_present = mean(yield_bu[!is.na(ja_n)])
), by = .(year, group = fifelse(clean_control, "clean_control", "continuous_low_till"))][order(year, group)]
fwrite(ja_summary, file.path(output_dir, sprintf("%s_julaug_obs_summary_by_year.csv", crop)))
print(ja_summary)

## ---------------------------------------------------------------- estimation
fit_one <- function(d, sample, variant, p, n_ref) {
  m <- feols(log_yield ~ low_till_duration + GDD_4_5 + PPT_4_5 + GDD_6_9 + PPT_6_9 + EDD_6_9 |
               OBJECTID + year, data = d, weights = ~size, cluster = ~FIPS, lean = TRUE, mem.clean = TRUE)
  tt <- extract_terms(m)[term == "low_till_duration"]
  tt[, `:=`(
    crop = crop, sample = sample, filter = variant, threshold = p,
    observations = nobs(m), fields = uniqueN(d$OBJECTID),
    share_obs_kept = nobs(m) / n_ref,
    obs_in_julaug_years = sum(d$has_ja_year),
    share_low_till_obs = mean(d$continuous_low_till),
    mean_duration_low_till = d[continuous_low_till == TRUE, mean(low_till_duration)],
    max_duration = max(d$low_till_duration),
    mean_yield_pixels = mean(d$size)
  )]
  message(sprintf("%-11s %-6s %5.2f  n=%s  effect=%.3f%%/yr [%.3f, %.3f]", sample, variant, p,
                  format(nobs(m), big.mark = ","), tt$pct_effect, tt$pct_effect_low, tt$pct_effect_high))
  tt
}

abs_k <- as.numeric(strsplit(Sys.getenv("JULAUG_THRESHOLDS", unset = "3,5,7,10"), ",")[[1]])
rel_q <- as.numeric(strsplit(Sys.getenv("JULAUG_REL_PCTL", unset = "0.10,0.25,0.50"), ",")[[1]])
keep_abs <- function(k) with(dt, !has_ja_year | (!is.na(ja_n) & ja_n >= k))
keep_rel <- function(q) with(dt, !has_ja_year | (!is.na(ja_rank) & ja_rank > q))

n_full <- nrow(dt); n_avail <- sum(dt$has_ja_year)
do_avail <- n_avail < n_full   # with Jul-Aug data for every year the two samples are identical
res <- list(fit_one(dt, "full_panel", "none", 0, n_full),
            fit_one(dt[!has_ja_year | !is.na(ja_n)], "full_panel", "nonmissing", 0, n_full))
if (do_avail) res <- c(res, list(fit_one(dt[has_ja_year == TRUE], "avail_years", "none", 0, n_avail)))
for (k in abs_k) {
  keep <- keep_abs(k)
  res[[length(res) + 1]] <- fit_one(dt[keep], "full_panel", "abs", k, n_full)
  if (do_avail) res[[length(res) + 1]] <- fit_one(dt[keep & has_ja_year], "avail_years", "abs", k, n_avail)
  gc()
}
for (q in rel_q) {
  keep <- keep_rel(q)
  res[[length(res) + 1]] <- fit_one(dt[keep], "full_panel", "rel", q, n_full)
  if (do_avail) res[[length(res) + 1]] <- fit_one(dt[keep & has_ja_year], "avail_years", "rel", q, n_avail)
  gc()
}
res <- rbindlist(res, use.names = TRUE)
res[, julaug_years := paste(ja_years, collapse = ";")]
setcolorder(res, c("crop", "sample", "filter", "threshold", "observations", "fields", "share_obs_kept",
                   "estimate", "std_error", "pct_effect", "pct_effect_low", "pct_effect_high", "p_value"))
fwrite(res, file.path(output_dir, sprintf("%s_linear_duration_by_julaug_obs.csv", crop)))
print(res[, .(sample, filter, threshold, observations, share_obs_kept, pct_effect, pct_effect_low, pct_effect_high,
              mean_duration_low_till)])
message("Outputs written to: ", output_dir)
