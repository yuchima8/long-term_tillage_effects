## Robustness check.
## How much do the main estimates depend on dropping fields already low till at the start
## of the record (low till in 1999, or in 1999 and 2000)? The calibration raised that share
## from ~2% to ~14% of fields.
##
## For each crop and each dataset (original and calibrated field panels):
##   (a) baseline: early adopters dropped (as in 1_1 / 1_2)
##   (b) early adopters kept; their duration is left-censored (counted from 1999)
##   (c) early adopters kept with their own duration slope
## (a) and (b) are fit as linear and as duration-bin models.
##
## Usage: Rscript 9_robustness_early_adopters.R [corn|soy] [calibrated|original]
## Writes code/output_linear_1999_2023_early_adopters_dropped/9_robustness_early_adopters/<crop>_<dataset>_terms.csv
library(data.table)
library(fixest)

args <- commandArgs(trailingOnly = TRUE)
CROP <- if (length(args) >= 1) args[1] else "corn"
DATASET <- if (length(args) >= 2) args[2] else "calibrated"

root_dir <- local({r <- Sys.getenv("TILLAGE_ROOT", normalizePath(getwd())); while (!dir.exists(file.path(r, "data", "PRISM")) && dirname(r) != r) r <- dirname(r); r})
data_dir <- file.path(root_dir, "data")
field_dir <- switch(DATASET,
  calibrated = file.path(data_dir, "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated"),
  original = file.path(data_dir, "Field_yield_tillage", "processed_smooth_1999_2023"),
  stop("dataset must be 'calibrated' or 'original'"))
output_dir <- file.path(root_dir, "code", "output_linear_1999_2023_early_adopters_dropped", "9_robustness_early_adopters")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

field_files <- list.files(field_dir, pattern = paste0("^", CROP, "_yield_tillage_[A-Z]{2}_1999_2023\\.csv$"),
                          full.names = TRUE)
message(CROP, " / ", DATASET, ": ", length(field_files), " files")
dt <- rbindlist(lapply(field_files, fread, select = c("OBJECTID", "yield", "size", "year", "till", "GEOID",
                                                      "till_1_count", "till_1_streak")), use.names = TRUE)
setnames(dt, "GEOID", "FIPS")
dt[, `:=`(OBJECTID = as.character(OBJECTID), FIPS = as.integer(FIPS), year = as.integer(year),
          till = as.integer(till), till_1_count = as.integer(till_1_count),
          till_1_streak = as.integer(till_1_streak), size = as.numeric(size),
          yield_bu = as.numeric(yield) / 1000)]

irr <- fread(file.path(data_dir, "irrigation", "field_irrigation_ever_only_irrigated.csv"), select = "OBJECTID")
dt <- dt[!OBJECTID %in% as.character(irr$OBJECTID)]
dt <- dt[is.finite(yield_bu) & yield_bu > 0 & is.finite(size) & size > 0 &
           !is.na(OBJECTID) & !is.na(FIPS) & !is.na(year) & !is.na(till)]

early <- unique(c(dt[year == 1999 & till_1_count == 1, OBJECTID],
                  dt[year == 2000 & till_1_count == 2, OBJECTID]))
dt[, early_adopter := OBJECTID %in% early]
dt[, log_yield := log(yield_bu)]
dt[, clean_control := till == 0L & till_1_count == 0L]
dt[, continuous_low_till := till == 1L & till_1_count == till_1_streak]
dt <- dt[clean_control | continuous_low_till]
dt[, low_till_duration := fifelse(clean_control, 0L, till_1_streak)]
dt[, duration_early := fifelse(early_adopter, low_till_duration, 0L)]
dt[, till_duration_bin := factor(fifelse(clean_control, "0",
  fifelse(till_1_streak <= 4L, "1_4", fifelse(till_1_streak <= 9L, "5_9",
  fifelse(till_1_streak <= 14L, "10_14", fifelse(till_1_streak <= 19L, "15_19", "20+"))))),
  levels = c("0", "1_4", "5_9", "10_14", "15_19", "20+"))]

wx <- fread(file.path(data_dir, "PRISM", "PRISM_climate_1999_2023.csv"),
            select = c("FIPS", "year", "GDD_4_5", "ppt_4_5", "GDD_6_9", "ppt_6_9", "EDD_6_9"))
setnames(wx, c("ppt_4_5", "ppt_6_9"), c("PPT_4_5", "PPT_6_9"))
wx[, `:=`(FIPS = as.integer(FIPS), year = as.integer(year))]
dt <- merge(dt, wx, by = c("FIPS", "year"), all.x = FALSE, sort = FALSE)
covars <- c("GDD_4_5", "PPT_4_5", "GDD_6_9", "PPT_6_9", "EDD_6_9")
dt <- dt[Reduce(`&`, lapply(covars, function(v) is.finite(dt[[v]])))]
covf <- paste(covars, collapse = " + ")

fit <- function(rhs, d) feols(as.formula(paste("log_yield ~", rhs, "+", covf, "| OBJECTID + year")),
                              data = d, weights = ~size, cluster = ~FIPS, lean = TRUE, mem.clean = TRUE)
grab <- function(m, spec, d) {
  ct <- as.data.table(coeftable(m), keep.rownames = "term")
  setnames(ct, c("term", "estimate", "std_error", "t_value", "p_value"))
  ct <- ct[!term %in% covars]
  ct[, `:=`(crop = CROP, dataset = DATASET, spec = spec, nobs = m$nobs,
            fields = uniqueN(d$OBJECTID), early_fields = uniqueN(d[early_adopter == TRUE, OBJECTID]),
            pct_effect = (exp(estimate) - 1) * 100,
            pct_lo = (exp(estimate - 1.96 * std_error) - 1) * 100,
            pct_hi = (exp(estimate + 1.96 * std_error) - 1) * 100)]
  print(ct[, .(spec, term, pct_effect, pct_lo, pct_hi, nobs)])
  ct
}

base <- dt[early_adopter == FALSE]
res <- list(
  grab(fit("low_till_duration", base), "(a) linear, early adopters dropped", base),
  grab(fit("low_till_duration", dt), "(b) linear, early adopters kept", dt),
  grab(fit("low_till_duration + duration_early", dt), "(c) linear, early adopters own slope", dt),
  grab(fit("i(till_duration_bin, ref = '0')", base), "(a) bins, early adopters dropped", base),
  grab(fit("i(till_duration_bin, ref = '0')", dt), "(b) bins, early adopters kept", dt)
)
out <- rbindlist(res)
setcolorder(out, c("crop", "dataset", "spec", "term"))
fwrite(out, file.path(output_dir, paste0(CROP, "_", DATASET, "_terms.csv")))
message("Wrote ", file.path(output_dir, paste0(CROP, "_", DATASET, "_terms.csv")))
