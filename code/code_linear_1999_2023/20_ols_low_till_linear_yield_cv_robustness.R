## Robustness of the main linear duration model (1_1 / 1_2 *_linear_field_year_fe_all_fields.R)
## to QDANN yield quality (reviewer comment R3.1): drop field-years with high within-field yield variation.
##
## Within-field CV of a field-year = stdDev / mean of the QDANN pixel yields inside the field, from
## data/Field_yield/<Crop>/<ST>/field_<crop>_yield_<ST>_<year>.csv (the same files that give the panel's
## field-mean `yield` and pixel count `size`). A high CV flags mixed or edge pixels, crop-mask errors or
## noisy predictions, i.e. a less reliable field mean.
##
## CV falls over time (newer sensors, better masks), so the main filter uses YEAR-SPECIFIC percentiles of
## CV in the estimation sample: drop field-years above the year's 90th / 75th / 50th percentile
## ("year_pctl"). A pooled-percentile version ("pooled_pctl", same percentiles over all years) is reported too.
## The model, sample and duration definition are identical to the main script.
##
## Run: CROP=corn Rscript 20_ols_low_till_linear_yield_cv_robustness.R   (CROP=soy for soybean)
## -> code/output_linear_1999_2023/20_<crop>_linear_yield_cv_robustness/
ROOT_OVERRIDE <- ""

library(data.table)
library(fixest)

crop <- Sys.getenv("CROP", unset = "corn")
stopifnot(crop %in% c("corn", "soy"))
keep_pctl <- as.numeric(strsplit(Sys.getenv("CV_KEEP_PCTL", unset = "0.9,0.75,0.5"), ",")[[1]])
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
output_dir <- file.path(out_root, sprintf("20_%s_linear_yield_cv_robustness", crop))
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

## ---------------------------------------------------------------- within-field yield CV
crop_dir <- c(corn = "Corn", soy = "Soy")[[crop]]
yfiles <- list.files(file.path(data_dir, "Field_yield", crop_dir), recursive = TRUE, full.names = TRUE,
                     pattern = sprintf("^field_%s_yield_[A-Z]{2}_[0-9]{4}\\.csv$", crop))
stopifnot(length(yfiles) > 0)
message("Reading within-field yield SD from ", length(yfiles), " files")
ycv <- rbindlist(lapply(yfiles, function(f) {
  x <- fread(f, select = c("OBJECTID", "mean", "stdDev"))
  b <- basename(f)
  x[is.finite(mean) & mean > 0, .(state = sub(".*_yield_([A-Z]{2})_.*", "\\1", b),
                                  OBJECTID = as.integer(OBJECTID),
                                  year = as.integer(sub(".*_([0-9]{4})\\.csv$", "\\1", b)),
                                  yield_cv = stdDev / mean)]
}))
n_before <- nrow(dt)
dt <- merge(dt, ycv, by = c("state", "OBJECTID", "year"), all.x = TRUE, sort = FALSE)
stopifnot(nrow(dt) == n_before)
rm(ycv); gc()
message("Share of estimation sample without CV: ", round(mean(is.na(dt$yield_cv)), 6))

cv_by_year <- dt[, .(observations = .N, cv_p10 = quantile(yield_cv, 0.10, na.rm = TRUE),
                     cv_p25 = quantile(yield_cv, 0.25, na.rm = TRUE), cv_median = median(yield_cv, na.rm = TRUE),
                     cv_p75 = quantile(yield_cv, 0.75, na.rm = TRUE), cv_p90 = quantile(yield_cv, 0.90, na.rm = TRUE),
                     cv_median_low_till = median(yield_cv[continuous_low_till], na.rm = TRUE),
                     cv_median_control = median(yield_cv[clean_control], na.rm = TRUE)), by = year][order(year)]
fwrite(cv_by_year, file.path(output_dir, sprintf("%s_yield_cv_by_year.csv", crop)))
print(cv_by_year)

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


## Field-average CV (persistent within-field heterogeneity: mixed/edge pixels, crop-mask fit), which does not
## select on a single year's yield. CV falls over time and fields rotate between crops in different years, so
## each field-year CV is first expressed relative to that year's median CV (rel_cv = CV / median CV of the year).
##   field_mean     : field mean of rel_cv over its years in the estimation sample; drop fields above the
##                    k-th percentile of fields (one value per field)
##   field_mean_loo : leave-one-out field mean of rel_cv (excluding the observation's own year), so the filter
##                    never uses the outcome year; cutoff = k-th percentile over observations; fields observed
##                    in a single year have no value and are dropped
filters <- strsplit(Sys.getenv("CV_FILTERS", unset = "year_pctl,pooled_pctl,field_mean,field_mean_loo"), ",")[[1]]
dt[, rel_cv := yield_cv / median(yield_cv, na.rm = TRUE), by = year]
dt[, `:=`(n_cv = sum(!is.na(rel_cv)), sum_cv = sum(rel_cv, na.rm = TRUE)), by = OBJECTID]
dt[, field_mean_cv := fifelse(n_cv > 0, sum_cv / n_cv, NA_real_)]
dt[, field_mean_cv_loo := fifelse(!is.na(rel_cv) & n_cv > 1, (sum_cv - rel_cv) / (n_cv - 1), NA_real_)]
field_cv <- unique(dt[!is.na(field_mean_cv), .(OBJECTID, field_mean_cv, n_cv)])
fwrite(field_cv[, .(fields = .N, years_per_field_mean = mean(n_cv),
                    p10 = quantile(field_mean_cv, 0.1), p25 = quantile(field_mean_cv, 0.25),
                    p50 = median(field_mean_cv), p75 = quantile(field_mean_cv, 0.75),
                    p90 = quantile(field_mean_cv, 0.9))],
       file.path(output_dir, sprintf("%s_field_mean_relative_cv_summary.csv", crop)))

res <- list(fit_one(dt, "baseline", 1))
for (k in keep_pctl) {
  if ("year_pctl" %in% filters) {
    dt[, cut_year := quantile(yield_cv, k, na.rm = TRUE), by = year]
    res[[length(res) + 1]] <- fit_one(dt[!is.na(yield_cv) & yield_cv <= cut_year], "year_pctl", k)
  }
  if ("pooled_pctl" %in% filters) {
    cut_pool <- quantile(dt$yield_cv, k, na.rm = TRUE)
    r <- fit_one(dt[!is.na(yield_cv) & yield_cv <= cut_pool], "pooled_pctl", k)
    r[, cv_cutoff := cut_pool]
    res[[length(res) + 1]] <- r
  }
  if ("field_mean" %in% filters) {
    cut_f <- quantile(field_cv$field_mean_cv, k)
    r <- fit_one(dt[!is.na(field_mean_cv) & field_mean_cv <= cut_f], "field_mean", k)
    r[, cv_cutoff := cut_f]
    res[[length(res) + 1]] <- r
  }
  if ("field_mean_loo" %in% filters) {
    cut_l <- quantile(dt$field_mean_cv_loo, k, na.rm = TRUE)
    r <- fit_one(dt[!is.na(field_mean_cv_loo) & field_mean_cv_loo <= cut_l], "field_mean_loo", k)
    r[, cv_cutoff := cut_l]
    res[[length(res) + 1]] <- r
  }
  gc()
}
res <- rbindlist(res, use.names = TRUE, fill = TRUE)
setnames(res, "threshold", "keep_percentile")
setcolorder(res, c("crop", "filter", "keep_percentile", "observations", "fields", "share_obs_kept",
                   "estimate", "std_error", "pct_effect", "pct_effect_low", "pct_effect_high", "p_value"))
out_name <- Sys.getenv("CV_OUT_NAME", unset = sprintf("%s_linear_duration_by_yield_cv.csv", crop))
fwrite(res, file.path(output_dir, out_name))
print(res[, .(filter, keep_percentile, observations, share_obs_kept, pct_effect, pct_effect_low, pct_effect_high,
              mean_duration_low_till)])
message("Outputs written to: ", output_dir)
