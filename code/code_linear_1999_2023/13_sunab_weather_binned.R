## CALIBRATED RERUN (all fields, early adopters kept). Reviewer comment R1.7:
## "the weather-binned and scenario analyses are not re-estimated within the SA
## framework". This script does that for the weather-binned models.
###############################################################################
##  Sun-Abraham interaction-weighted (IW) event study BY WEATHER BIN
##
##  Mirrors the TWFE weather-binned models
##    2_x  25/50/25 bins of each weather variable (GDD/PPT Apr-May, GDD/PPT/EDD
##         Jun-Sep), other weather variables as additive controls
##    3_x  EDD_6_9 bins -- the model that feeds the 2012 and 2035 scenarios. NOTE:
##         despite its name, make_tercile_bins() in 3_x uses 25/50/25 breaks, so
##         3_x is numerically identical to the EDD_6_9 model in 2_x (same bins,
##         same coefficients). The EDD_6_9 rows here are therefore the SA
##         counterpart of the scenario model too.
##  and replaces their per-bin linear duration slope with the SA estimator of 7_x.
##
##  Sample: identical to 7_x and to the published duration models -- never-adopted
##  field-years plus field-years in an unbroken low-till spell (continuous
##  adopters). Like every SA estimate this needs an absorbing treatment, so it says
##  nothing about fields that revert; see the cumulative models (1_x) for those.
##
##  Stage 1 (saturated):
##     log y = sum_{c,r,b} beta_{c,r,b} 1[cohort c, rel. period r, weather bin b]
##             + bin intercepts + bin-specific centered focal weather
##             + other weather variables + field FE + year FE
##     Reference: never-adopters and the REFERENCE pre-adoption cells, in every bin.
##     Cohort x period x bin cells are never compared with already-treated cells.
##  Stage 2 (IW): within each weather bin, average the cohort cells of each
##     relative period with that bin's cohort area shares (non-negative weights).
##  Stage 3 (slope): per bin, a weighted least-squares line through the origin of the
##     post-adoption IW estimates on mean duration (k + 1) in each relative-period
##     bin, weights = area in that period bin. This is the SA counterpart of the
##     TWFE per-bin coefficient "duration_years_<bin>" (log points per low-till year).
##     Its SE uses the full covariance of the IW estimates, and so does the
##     high-minus-low difference.
##
##  Differences from the TWFE models, to state in the SI:
##   * no duration x (within-bin centered weather) slope: the SA version keeps the
##     per-bin profile only;
##   * duration enters as event-time bins aggregated by IW, not linearly; the
##     per-year slope is a summary of that profile.
##
##  HOW TO RUN
##    Rscript 13_sunab_weather_binned.R corn            # 25/50/25, all five variables
##    SA_WEATHER_VARS=EDD_6_9 Rscript 13_sunab_weather_binned.R corn  # scenario model only
##  Env: SA_WEATHER_VARS="EDD_6_9,PPT_6_9"  SA_REFERENCE="k<0" (default; matches the
##       TWFE reference group) or "k=-4:-1"  SA_STATES="IA"  SA_FIELD_FRAC=0.25
##       SA_MIN_CELL=2000
##  MEMORY: one model per weather variable, about as large as 7_x (~20-25 GB for
##  the full corn panel). On a laptop use SA_FIELD_FRAC or SA_STATES.
###############################################################################
ROOT_OVERRIDE <- ""

args       <- commandArgs(trailingOnly = TRUE)
CROP       <- if (length(args)) args[1] else Sys.getenv("CROP", "corn")
stopifnot(CROP %in% c("corn", "soy"))
BINNING    <- "25_50_25"   # same breaks as 2_x and 3_x
ALLW       <- c("GDD_4_5", "PPT_4_5", "GDD_6_9", "PPT_6_9", "EDD_6_9")
wv_env     <- Sys.getenv("SA_WEATHER_VARS", "")
WVARS      <- if (nzchar(wv_env)) strsplit(wv_env, ",")[[1]] else ALLW
stopifnot(all(WVARS %in% ALLW))
REFERENCE  <- Sys.getenv("SA_REFERENCE", "k<0")
st_env     <- Sys.getenv("SA_STATES", "")
STATES     <- if (nzchar(st_env)) strsplit(st_env, ",")[[1]] else NULL
FIELD_FRAC <- as.numeric(Sys.getenv("SA_FIELD_FRAC", "1"))
MIN_CELL   <- as.integer(Sys.getenv("SA_MIN_CELL", "2000"))
SEED       <- 42

suppressPackageStartupMessages({ library(data.table); library(fixest); library(ggplot2) })
setDTthreads(0L)

find_root_dir <- function() {
  looks_like_root <- function(p)
    dir.exists(file.path(p, "data", "1_Field_yield_tillage_all",
                         "processed_smooth_1999_2023_calibrated")) &&
    file.exists(file.path(p, "data", "PRISM", "PRISM_climate_1999_2023.csv"))
  if (nzchar(ROOT_OVERRIDE)) {
    if (!looks_like_root(ROOT_OVERRIDE)) stop("ROOT_OVERRIDE does not contain data/")
    return(normalizePath(ROOT_OVERRIDE))
  }
  starts <- c(Sys.getenv("PROJECT_ROOT", ""), getwd())
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa)) starts <- c(dirname(sub("^--file=", "", fa[1])), starts)
  for (s in starts[nzchar(starts)]) {
    cur <- normalizePath(s, mustWork = FALSE)
    for (i in 1:12) {
      if (looks_like_root(cur)) return(cur)
      if (identical(dirname(cur), cur)) break
      cur <- dirname(cur)
    }
  }
  stop("Could not locate the project root; set ROOT_OVERRIDE.")
}
ROOT <- find_root_dir()
DATA <- file.path(ROOT, "data")
tag  <- paste0(CROP, "_", BINNING, "_ref_", gsub("[^A-Za-z0-9]+", "", REFERENCE),
               if (!is.null(STATES)) paste0("_", paste(STATES, collapse = "")) else "",
               if (FIELD_FRAC < 1) paste0("_frac", FIELD_FRAC) else "")
OUTDIR <- file.path(ROOT, "code", "output_linear_1999_2023",
                    "13_output_sunab_weather_binned", tag)
dir.create(OUTDIR, recursive = TRUE, showWarnings = FALSE)
message("Output: ", OUTDIR)

## relative-period and cohort bins: identical to 7_x
RL <- c("<=-11","-10:-8","-7:-5","-4:-3","-2","-1","0","1:3","4:8","9:13","14:18",">=19")
POST <- RL[7:12]
REFSETS <- list("k<0"     = RL[1:6],
                "k=-4:-1" = c("-4:-3","-2","-1"),
                "k=-4:-3" = c("-4:-3"))
if (!REFERENCE %in% names(REFSETS)) stop("SA_REFERENCE must be one of ", paste(names(REFSETS), collapse = ", "))
REFSET <- REFSETS[[REFERENCE]]
rbin <- function(k) fifelse(k <= -11, "<=-11", fifelse(k <= -8, "-10:-8",
  fifelse(k <= -5, "-7:-5", fifelse(k <= -3, "-4:-3", fifelse(k == -2, "-2",
  fifelse(k == -1, "-1", fifelse(k == 0, "0", fifelse(k <= 3, "1:3",
  fifelse(k <= 8, "4:8", fifelse(k <= 13, "9:13",
  fifelse(k <= 18, "14:18", ">=19")))))))))))
cbin <- function(a) fifelse(a <= 2004, "2000-04", fifelse(a <= 2009, "2005-09",
  fifelse(a <= 2014, "2010-14", fifelse(a <= 2019, "2015-19", "2020-23"))))

## weather bins: identical rule to 2_x and 3_x (25/50/25 of field-year ranks)
BL <- c("low", "middle", "high")
make_bins <- function(x) {
  r <- frank(x, ties.method = "average", na.last = "keep") / sum(!is.na(x))
  br <- c(0, 0.25, 0.75, 1)
  factor(as.character(cut(r, br, include.lowest = TRUE, labels = BL)), levels = BL)
}

## ------------------------------- load ---------------------------------------
fdir <- file.path(DATA, "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated")
fs <- list.files(fdir, pattern = paste0("^", CROP, "_yield_tillage_[A-Z]{2}_1999_2023\\.csv$"),
                 full.names = TRUE)
if (!is.null(STATES))
  fs <- fs[sub(paste0("^", CROP, "_yield_tillage_([A-Z]{2})_.*"), "\\1", basename(fs)) %in% STATES]
if (!length(fs)) stop("No panel files found")
dt <- rbindlist(lapply(fs, fread, select = c("OBJECTID","yield","size","year","till",
                                             "GEOID","till_1_count","till_1_streak")))
setnames(dt, "GEOID", "FIPS")
## keep OBJECTID integer: as.character() makes the %in% filters below take minutes
dt[, `:=`(log_yield = log(as.numeric(yield) / 1000), size = as.numeric(size))][, yield := NULL]
dt <- dt[is.finite(log_yield) & is.finite(size) & size > 0]
irr <- fread(file.path(DATA, "irrigation", "field_irrigation_ever_only_irrigated.csv"))
dt <- dt[!OBJECTID %in% irr$OBJECTID]
if (FIELD_FRAC < 1) {
  set.seed(SEED); ids <- unique(dt$OBJECTID)
  dt <- dt[OBJECTID %in% sample(ids, max(1L, floor(length(ids) * FIELD_FRAC)))]
}

## eligibility & event time: identical to 7_x
dt[, clean := till == 0L & till_1_count == 0L]
dt[, cont  := till == 1L & till_1_count == till_1_streak]
st <- dt[, .(hc = any(cont), el = any(till_1_count > 0L),
             a = if (any(cont)) min(year[cont] - till_1_streak[cont] + 1L) else NA_integer_),
         by = OBJECTID]
st[, grp := fifelse(hc, "adopter", fifelse(!el, "never", "ambiguous"))]
dt <- merge(dt[clean | cont], st[, .(OBJECTID, grp, a)], by = "OBJECTID", sort = FALSE)

wx <- fread(file.path(DATA, "PRISM", "PRISM_climate_1999_2023.csv"),
            select = c("FIPS","year","GDD_4_5","ppt_4_5","GDD_6_9","ppt_6_9","EDD_6_9"))
setnames(wx, c("ppt_4_5","ppt_6_9"), c("PPT_4_5","PPT_6_9"))
dt <- merge(dt, wx, by = c("FIPS","year"), sort = FALSE)
dt <- dt[Reduce(`&`, lapply(ALLW, function(v) is.finite(dt[[v]])))]

## bins are ranked on the same clean | continuous sample as the TWFE models,
## BEFORE dropping the "ambiguous" fields that SA cannot use
for (v in WVARS) dt[, (paste0("bin_", v)) := make_bins(get(v))]

es <- dt[grp %in% c("adopter","never")]; rm(dt); invisible(gc())
es[, k   := fifelse(grp == "adopter", year - a, NA_integer_)]
es[, rel := fifelse(grp == "adopter", rbin(k), "NEVER")]
es[, coh := fifelse(grp == "adopter", cbin(a), "never")]
message(sprintf("Sample: %s field-years | %s fields | never-adopter fields %.1f%%",
                format(nrow(es), big.mark = ","), format(uniqueN(es$OBJECTID), big.mark = ","),
                100 * es[grp == "never", uniqueN(OBJECTID)] / uniqueN(es$OBJECTID)))

## ------------------------------- one weather variable -----------------------
run_var <- function(v) {
  message("\n=== ", v, " (", BINNING, ") ===")
  bv <- paste0("bin_", v)
  es[, wbin := get(bv)]
  med <- es[, .(med = median(get(v))), by = wbin]
  es[med, on = "wbin", wc := get(v) - i.med]
  for (b in BL) {
    es[, (paste0("wc_", b)) := as.numeric(wbin == b) * wc]
    if (b != "low") es[, (paste0("b_", b)) := as.integer(wbin == b)]
  }
  es[, cell := fifelse(grp == "adopter" & !(rel %in% REFSET),
                       paste0(coh, "|", rel, "|", wbin), "REF")]
  cnt  <- es[cell != "REF", .(n = .N, w = sum(size)), by = .(cell, coh, rel, wbin)]
  keep <- cnt[n >= MIN_CELL, cell]
  folded <- cnt[n < MIN_CELL]
  if (nrow(folded))
    message(sprintf("  %d thin cell(s) (%s obs, %.2f%% of treated) folded into the reference",
                    nrow(folded), format(sum(folded$n), big.mark = ","),
                    100 * sum(folded$n) / sum(cnt$n)))
  es[!(cell %in% keep), cell := "REF"]
  es[, cell := relevel(factor(cell), ref = "REF")]

  others <- setdiff(ALLW, v)
  rhs <- c("i(cell, ref = 'REF')", "b_middle", "b_high", paste0("wc_", BL), others)
  m <- feols(as.formula(paste("log_yield ~", paste(rhs, collapse = " + "), "| OBJECTID + year")),
             data = es, weights = ~size, cluster = ~FIPS, lean = TRUE, mem.clean = TRUE)
  b <- coef(m); V <- vcov(m)

  key <- data.table(term = grep("^cell::", names(b), value = TRUE))
  key[, cell := sub("^cell::", "", term)]
  key <- cnt[key, on = "cell"]

  ## stage 2: IW within bin -> one linear combination (row of A) per bin x rel
  rows <- list(); arow <- list()
  for (bb in BL) for (L in setdiff(RL, REFSET)) {
    s <- key[wbin == bb & rel == L]
    if (!nrow(s)) next
    a <- setNames(numeric(length(b)), names(b)); a[s$term] <- s$w / sum(s$w)
    rows[[length(rows) + 1]] <- data.table(weather_bin = bb, rel = L, n_cohorts = nrow(s),
                                           obs = sum(s$n), area = sum(s$w))
    arow[[length(arow) + 1]] <- a
  }
  agg <- rbindlist(rows); A <- do.call(rbind, arow)
  est <- as.vector(A %*% b); S <- A %*% V %*% t(A)
  agg[, `:=`(estimate = est, std_error = sqrt(pmax(diag(S), 0)))]

  ## mean duration (k + 1) of the treated field-years in each bin x rel cell
  md <- es[grp == "adopter" & rel %in% POST, .(mean_duration = weighted.mean(k + 1, size)),
           by = .(weather_bin = wbin, rel)]
  agg <- md[agg, on = c("weather_bin", "rel")]

  ## stage 3: per-bin slope through the origin over the post-adoption profile
  C <- matrix(0, length(BL), nrow(agg), dimnames = list(BL, NULL))
  for (bb in BL) {
    j <- which(agg$weather_bin == bb & agg$rel %in% POST)
    if (!length(j)) next
    d <- agg$mean_duration[j]; w <- agg$area[j] / sum(agg$area[j])
    C[bb, j] <- w * d / sum(w * d^2)
  }
  sl  <- as.vector(C %*% est); Ss <- C %*% S %*% t(C)
  slopes <- data.table(crop = CROP, weather_var = v, binning = BINNING, reference = REFERENCE,
                       weather_bin = BL, estimate_log_points_per_year = sl,
                       std_error = sqrt(pmax(diag(Ss), 0)))
  dhl <- c(-1, 0, 1); diff_est <- sum(dhl * sl); diff_se <- sqrt(max(t(dhl) %*% Ss %*% dhl, 0))
  slopes <- rbind(slopes, data.table(crop = CROP, weather_var = v, binning = BINNING,
                  reference = REFERENCE, weather_bin = "high_minus_low",
                  estimate_log_points_per_year = diff_est, std_error = diff_se))
  slopes[, `:=`(pct_effect_per_year = (exp(estimate_log_points_per_year) - 1) * 100,
                pct_low  = (exp(estimate_log_points_per_year - 1.96 * std_error) - 1) * 100,
                pct_high = (exp(estimate_log_points_per_year + 1.96 * std_error) - 1) * 100,
                p_value  = 2 * pnorm(-abs(estimate_log_points_per_year / std_error)),
                nobs = m$nobs)]

  agg <- rbind(agg, CJ(weather_bin = BL, rel = REFSET)[, `:=`(estimate = 0, std_error = NA_real_)],
               fill = TRUE)
  agg[, `:=`(crop = CROP, weather_var = v, binning = BINNING, reference = REFERENCE,
             is_reference = rel %in% REFSET,
             pct = (exp(estimate) - 1) * 100,
             pct_lo = (exp(estimate - 1.96 * std_error) - 1) * 100,
             pct_hi = (exp(estimate + 1.96 * std_error) - 1) * 100)]
  agg[, rel := factor(rel, levels = RL)]; setorder(agg, weather_bin, rel)

  bstats <- es[, .(obs = .N, treated_obs = sum(grp == "adopter" & !(rel %in% REFSET)),
                   weather_min = min(get(v)), weather_median = median(get(v)),
                   weather_max = max(get(v))), by = .(weather_bin = wbin)][, weather_var := v]

  print(slopes[, .(weather_var, weather_bin, slope = round(estimate_log_points_per_year, 6),
                   se = round(std_error, 6), pct = round(pct_effect_per_year, 3), p = signif(p_value, 3))])
  es[, c("wbin", "wc", paste0("wc_", BL), "b_middle", "b_high", "cell") := NULL]
  rm(m, V); invisible(gc())
  list(event = agg, slopes = slopes, bins = bstats, folded = folded[, weather_var := v])
}

res <- lapply(WVARS, run_var)
event  <- rbindlist(lapply(res, `[[`, "event"), fill = TRUE)
slopes <- rbindlist(lapply(res, `[[`, "slopes"))
bins   <- rbindlist(lapply(res, `[[`, "bins"))
fwrite(event,  file.path(OUTDIR, paste0(tag, "_event_by_bin.csv")))
fwrite(slopes, file.path(OUTDIR, paste0(tag, "_slopes_by_bin.csv")))
fwrite(bins,   file.path(OUTDIR, paste0(tag, "_bin_stats.csv")))
fwrite(rbindlist(lapply(res, `[[`, "folded")), file.path(OUTDIR, paste0(tag, "_folded_cells.csv")))

## ---------------- comparison with the TWFE per-bin slopes, if present -----------
tw_dir <- file.path(ROOT, "code", "output_linear_1999_2023",
                    paste0("2_1_", CROP, "_low_till_duration_weather_binning_25_50_25"))
tw_f <- list.files(tw_dir, pattern = "_effects\\.csv$", full.names = TRUE)
if (length(tw_f)) {
  tw <- fread(tw_f[1])[, .(weather_var, weather_bin, twfe_estimate = estimate_log_points_per_year,
                           twfe_se = std_error, twfe_pct = pct_effect_per_year)]
  cmp <- merge(slopes[weather_bin %in% BL], tw, by = c("weather_var", "weather_bin"), all.x = TRUE)
  fwrite(cmp, file.path(OUTDIR, paste0(tag, "_sa_vs_twfe.csv")))
  cat("\nSA vs TWFE per-year slopes (% per low-till year)\n")
  print(cmp[, .(weather_var, weather_bin, SA = round(pct_effect_per_year, 3),
                SA_lo = round(pct_low, 3), SA_hi = round(pct_high, 3), TWFE = round(twfe_pct, 3))])
} else message("TWFE results not found in ", tw_dir, " -- comparison skipped")

## ------------------------------- figures ------------------------------------
pd <- event[!is.na(estimate)]
pd[, weather_bin := factor(weather_bin, levels = BL)]
g <- ggplot(pd, aes(rel, pct, colour = weather_bin, group = weather_bin)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_vline(xintercept = 6.5, linetype = 2, colour = "grey60") +
  geom_pointrange(aes(ymin = pct_lo, ymax = pct_hi), position = position_dodge(0.5), size = 0.25) +
  facet_wrap(~weather_var, scales = "free_y") +
  scale_colour_manual(values = c(low = "#3B7DD8", middle = "#7F7F7F", high = "#D8573B")) +
  labs(x = "Years relative to adoption (k)", y = "Effect on yield (%)", colour = "Weather bin",
       title = paste0(tools::toTitleCase(CROP), ": Sun-Abraham IW event study by weather bin (",
                      BINNING, ", reference ", REFERENCE, ")")) +
  theme_bw() + theme(axis.text.x = element_text(angle = 45, hjust = 1), legend.position = "bottom")
ggsave(file.path(OUTDIR, paste0(tag, "_event_by_bin.png")), g,
       width = if (length(WVARS) > 1) 13 else 7, height = if (length(WVARS) > 2) 8 else 4.5, dpi = 200)

sp <- slopes[weather_bin %in% BL][, weather_bin := factor(weather_bin, levels = BL)]
if (exists("cmp")) sp <- rbind(sp[, .(weather_var, weather_bin, est = pct_effect_per_year, lo = pct_low,
                                      hi = pct_high, method = "Sun-Abraham")],
                               cmp[, .(weather_var, weather_bin = factor(weather_bin, levels = BL),
                                       est = twfe_pct, lo = (exp(twfe_estimate - 1.96 * twfe_se) - 1) * 100,
                                       hi = (exp(twfe_estimate + 1.96 * twfe_se) - 1) * 100, method = "TWFE")]) else
  sp <- sp[, .(weather_var, weather_bin, est = pct_effect_per_year, lo = pct_low, hi = pct_high,
               method = "Sun-Abraham")]
g2 <- ggplot(sp, aes(weather_bin, est, colour = method)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(0.4)) +
  facet_wrap(~weather_var, nrow = 1) +
  scale_colour_manual(values = c("Sun-Abraham" = "#1B7837", "TWFE" = "#762A83")) +
  labs(x = "Weather bin", y = "Effect per low-till year (%)", colour = NULL,
       title = paste0(tools::toTitleCase(CROP), ": per-year duration effect by weather bin")) +
  theme_bw() + theme(legend.position = "bottom")
ggsave(file.path(OUTDIR, paste0(tag, "_slopes_sa_vs_twfe.png")), g2,
       width = max(5, 2.6 * length(WVARS)), height = 4, dpi = 200)
message("Wrote ", OUTDIR)
