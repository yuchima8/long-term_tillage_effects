## ALL-SAMPLE RERUN: TWFE duration profile for the TWFE-vs-Sun-Abraham figures (Fig. S6-S7).
## Same sample as 7_*_sunab_*.R (rainfed fields, early adopters kept, clean or continuous rows of
## adopters and never-adopters) and the same duration bins as the SA event-time bins
## (duration = k + 1: 1, 2-4, 5-9, 10-14, 15-19, 20+), with field and year fixed effects.
##
## Usage: Rscript 10_twfe_event_time_bins_for_SA.R [corn|soy]
## Writes code/output_linear_1999_2023/10_SA_vs_TWFE/twfe_<crop>_event_time_bins.csv
library(data.table)
library(fixest)

args <- commandArgs(trailingOnly = TRUE)
CROP <- if (length(args) >= 1) args[1] else "corn"

ROOT <- local({r <- Sys.getenv("TILLAGE_ROOT", normalizePath(getwd())); while (!dir.exists(file.path(r, "data", "PRISM")) && dirname(r) != r) r <- dirname(r); r})
DATA <- file.path(ROOT, "data")
OUTDIR <- file.path(ROOT, "code", "output_linear_1999_2023", "10_SA_vs_TWFE")
dir.create(OUTDIR, recursive = TRUE, showWarnings = FALSE)

## ------------------------- load (as in 7_*_sunab_*.R) -----------------------
fdir <- file.path(DATA, "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated")
fs <- list.files(fdir, pattern = paste0("^", CROP, "_yield_tillage_[A-Z]{2}_1999_2023\\.csv$"),
                 full.names = TRUE)
dt <- rbindlist(lapply(fs, fread, select = c("OBJECTID","yield","size","year","till",
                                             "GEOID","till_1_count","till_1_streak")),
                use.names = TRUE)
setnames(dt, "GEOID", "FIPS")
dt[, `:=`(OBJECTID = as.character(OBJECTID), FIPS = as.integer(FIPS),
          year = as.integer(year), till = as.integer(till),
          till_1_count = as.integer(till_1_count),
          till_1_streak = as.integer(till_1_streak), size = as.numeric(size),
          log_yield = log(as.numeric(yield) / 1000))][, yield := NULL]
dt <- dt[is.finite(log_yield) & is.finite(size) & size > 0]
irr <- fread(file.path(DATA, "irrigation", "field_irrigation_ever_only_irrigated.csv"))
dt <- dt[!OBJECTID %in% as.character(irr$OBJECTID)]
## early adopters are kept, as in the all-sample 7_*_sunab_*.R

## ------------------------- eligibility (as in 7_*_sunab_*.R) ----------------
dt[, clean := till == 0L & till_1_count == 0L]
dt[, cont  := till == 1L & till_1_count == till_1_streak]
st <- dt[, .(hc = any(cont), el = any(till_1_count > 0L)), by = OBJECTID]
st[, grp := fifelse(hc, "adopter", fifelse(!el, "never", "ambiguous"))]
dt <- merge(dt[clean | cont], st[, .(OBJECTID, grp)], by = "OBJECTID", sort = FALSE)

wx <- fread(file.path(DATA, "PRISM", "PRISM_climate_1999_2023.csv"),
            select = c("FIPS","year","GDD_4_5","ppt_4_5","GDD_6_9","ppt_6_9","EDD_6_9"))
setnames(wx, c("ppt_4_5","ppt_6_9"), c("PPT_4_5","PPT_6_9"))
wx[, `:=`(FIPS = as.integer(FIPS), year = as.integer(year))]
dt <- merge(dt, wx, by = c("FIPS","year"), all.x = TRUE, sort = FALSE)
COV <- c("GDD_4_5","PPT_4_5","GDD_6_9","PPT_6_9","EDD_6_9")
dt <- dt[Reduce(`&`, lapply(COV, function(v) is.finite(dt[[v]])))]
es <- dt[grp %in% c("adopter","never")]; rm(dt); gc()

## duration bins matching the SA event-time bins (duration = k + 1)
d <- fifelse(es$cont, es$till_1_streak, 0L)
es[, dbin := factor(fifelse(d == 0L, "0", fifelse(d == 1L, "1", fifelse(d <= 4L, "2_4",
  fifelse(d <= 9L, "5_9", fifelse(d <= 14L, "10_14", fifelse(d <= 19L, "15_19", "20+")))))),
  levels = c("0", "1", "2_4", "5_9", "10_14", "15_19", "20+"))]
message(sprintf("%s TWFE sample: %s field-years | %s fields", CROP,
                format(nrow(es), big.mark = ","), format(uniqueN(es$OBJECTID), big.mark = ",")))

m <- feols(as.formula(paste("log_yield ~ i(dbin, ref = '0') +", paste(COV, collapse = " + "),
                            "| OBJECTID + year")),
           data = es, weights = ~size, cluster = ~FIPS, lean = TRUE, mem.clean = TRUE)
ct <- as.data.table(coeftable(m), keep.rownames = "term")[grepl("^dbin::", term)]
setnames(ct, c("term", "estimate", "std_error", "t_value", "p_value"))
ct[, `:=`(crop = CROP, bin = sub("^dbin::", "", term), nobs = m$nobs,
          pct = (exp(estimate) - 1) * 100,
          pct_lo = (exp(estimate - 1.96 * std_error) - 1) * 100,
          pct_hi = (exp(estimate + 1.96 * std_error) - 1) * 100)]
print(ct[, .(bin, pct, pct_lo, pct_hi, nobs)])
fwrite(ct[, .(crop, bin, estimate, std_error, p_value, pct, pct_lo, pct_hi, nobs)],
       file.path(OUTDIR, paste0("twfe_", CROP, "_event_time_bins.csv")))
