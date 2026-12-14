## ALL-SAMPLE RERUN: assembles the inputs of visualization_1999_2023/10_SA_vs_TWFE.ipynb (Fig. S6-S7)
## and 11_SA_event_study_references.ipynb (Fig. S8), in the column layout of the original files in
## code/output_linear_1999_2023/10_SA_vs_TWFE/ and 11_SA/.
## Inputs: 7_output_sunab/sunab_<crop>_<reference>_<fe>.csv (7_*_sunab_*.R, run with SUNAB_FE unset
##         and SUNAB_FE=field_year_state) and 10_SA_vs_TWFE/twfe_<crop>_event_time_bins.csv
##         (10_twfe_event_time_bins_for_SA.R).
library(data.table)

out <- file.path(local({r <- Sys.getenv("TILLAGE_ROOT", normalizePath(getwd())); while (!dir.exists(file.path(r, "data", "PRISM")) && dirname(r) != r) r <- dirname(r); r}), "code", "output_linear_1999_2023")
sa_dir <- file.path(out, "7_output_sunab")
RL <- c("<=-11","-10:-8","-7:-5","-4:-3","-2","-1","0","1:3","4:8","9:13","14:18",">=19")
FE_LABEL <- c("OBJECTID + year" = "field + year", "OBJECTID + year^state" = "field + year^state")
BINS <- c("0", "1", "2_4", "5_9", "10_14", "15_19", "20+")

sa <- rbindlist(lapply(list.files(sa_dir, pattern = "^sunab_.*\\.csv$", full.names = TRUE), fread))
sa[, fe := FE_LABEL[fe]]
stopifnot(!anyNA(sa$fe))
sa[, k_order := match(rel, RL) - 6L]

## Fig. S8: SA event study under each reference and fixed-effect setting
s8 <- sa[order(crop, reference, fe, k_order),
         .(crop, reference, fe, rel, k_order, period, duration, is_reference, n_cohorts,
           estimate, std_error, pct, pct_lo, pct_hi)]
dir.create(file.path(out, "11_SA"), showWarnings = FALSE)
fwrite(s8, file.path(out, "11_SA", "SA_event_study_all_references.csv"))
print(s8[, .N, by = .(crop, reference, fe)])

## Fig. S6-S7: TWFE vs SA (field + year FE) by duration bin
tw <- rbindlist(lapply(c("corn", "soy"), function(cr)
  fread(file.path(out, "10_SA_vs_TWFE", paste0("twfe_", cr, "_event_time_bins.csv")))))
zero <- function(cr, est) data.table(crop = cr, estimator = est, bin = "0", pct = 0,
                                     pct_lo = NA_real_, pct_hi = NA_real_)
for (ref in c("k<0", "k=-4:-1")) {
  s <- sa[reference == ref & fe == "field + year" & period == "post"]
  s[, bin := gsub("-", "_", duration)]
  d <- rbindlist(lapply(c("corn", "soy"), function(cr) rbind(
    zero(cr, "TWFE"), tw[crop == cr, .(crop, estimator = "TWFE", bin, pct, pct_lo, pct_hi)],
    zero(cr, "Sun-Abraham IW"), s[crop == cr, .(crop, estimator = "Sun-Abraham IW", bin, pct, pct_lo, pct_hi)])))
  d <- d[order(crop, -(estimator == "TWFE"), match(bin, BINS))]
  stopifnot(d[, .N, by = .(crop, estimator)]$N == length(BINS))
  f <- file.path(out, "10_SA_vs_TWFE",
                 if (ref == "k<0") "FigS_SA_vs_TWFE_all_k_lt_0_data.csv" else "FigS_SA_vs_TWFE_k_m4_m1_data.csv")
  fwrite(d, f)
  message("wrote ", f)
}
