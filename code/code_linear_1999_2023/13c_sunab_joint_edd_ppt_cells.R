## CALIBRATED RERUN (all fields, early adopters kept). 
###############################################################################
##  Sun-Abraham interaction-weighted (IW) event study BY JOINT HOT x DRY CELL
##
##  SA counterpart of the TWFE joint-cell model 9_ols_low_till_duration_joint_edd_ppt_cells.R
##  (cells: neither, hot_only, dry_only, hot_dry; hot = EDD_6_9 top 25%, dry = PPT_6_9 bottom 25%).
##  Estimator, sample, event-time bins and the per-cell slope are those of
##  13_sunab_weather_binned.R, with the weather bin replaced by the joint cell:
##    log y = sum_{c,r,cell} beta 1[cohort c, rel. period r, cell] + cell intercepts
##            + (EDD_c, PPT_c) x cell (centered at cell medians) + GDD_4_5 + PPT_4_5 + GDD_6_9
##            + field FE + year FE
##  As in 13_x there is no duration x within-cell weather slope.
##  Reports per-cell slopes, the differences vs neither and the compound interaction
##  (hot_dry - hot_only - dry_only + neither), all with the full IW covariance.
##
##  Run:  SA_FIELD_FRAC=0.5 Rscript 13c_sunab_joint_edd_ppt_cells.R corn   (CELL_SCHEME=tercile optional)
###############################################################################
ROOT_OVERRIDE <- ""

args       <- commandArgs(trailingOnly = TRUE)
CROP       <- if (length(args)) args[1] else Sys.getenv("CROP", "corn")
stopifnot(CROP %in% c("corn", "soy"))
ALLW       <- c("GDD_4_5", "PPT_4_5", "GDD_6_9", "PPT_6_9", "EDD_6_9")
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
tag  <- paste0(CROP, "_joint_edd_ppt_", Sys.getenv("CELL_SCHEME", "quartile"), "_ref_", gsub("[^A-Za-z0-9]+", "", REFERENCE),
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

BL <- c("neither", "hot_only", "dry_only", "hot_dry")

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
## joint hot x dry cells: identical rule to 9_x (hot = EDD_6_9 rank > HOT_Q, dry = PPT_6_9 rank <= DRY_Q)
CELL_SCHEME <- Sys.getenv("CELL_SCHEME", "quartile")
cq <- switch(CELL_SCHEME, quartile = c(0.75, 0.25), tercile = c(2/3, 1/3), stop("CELL_SCHEME must be quartile or tercile"))
er <- frank(dt$EDD_6_9, ties.method = "average") / nrow(dt)
pr <- frank(dt$PPT_6_9, ties.method = "average") / nrow(dt)
dt[, bin_joint := factor(fifelse(er > cq[1] & pr <= cq[2], "hot_dry", fifelse(er > cq[1], "hot_only",
                         fifelse(pr <= cq[2], "dry_only", "neither"))), levels = BL)]
rm(er, pr)

es <- dt[grp %in% c("adopter","never")]; rm(dt); invisible(gc())
es[, k   := fifelse(grp == "adopter", year - a, NA_integer_)]
es[, rel := fifelse(grp == "adopter", rbin(k), "NEVER")]
es[, coh := fifelse(grp == "adopter", cbin(a), "never")]
message(sprintf("Sample: %s field-years | %s fields | never-adopter fields %.1f%%",
                format(nrow(es), big.mark = ","), format(uniqueN(es$OBJECTID), big.mark = ","),
                100 * es[grp == "never", uniqueN(OBJECTID)] / uniqueN(es$OBJECTID)))


## ------------------------------- joint-cell model ---------------------------
es[, wbin := bin_joint]
med <- es[, .(me = median(EDD_6_9), mp = median(PPT_6_9)), by = wbin]
es[med, on = "wbin", `:=`(ec = EDD_6_9 - i.me, pc = PPT_6_9 - i.mp)]
for (bb in BL) {
  es[, (paste0("ec_", bb)) := as.numeric(wbin == bb) * ec]
  es[, (paste0("pc_", bb)) := as.numeric(wbin == bb) * pc]
  if (bb != "neither") es[, (paste0("b_", bb)) := as.integer(wbin == bb)]
}
es[, cell := fifelse(grp == "adopter" & !(rel %in% REFSET), paste0(coh, "|", rel, "|", wbin), "REF")]
cnt  <- es[cell != "REF", .(n = .N, w = sum(size)), by = .(cell, coh, rel, wbin)]
keep <- cnt[n >= MIN_CELL, cell]
folded <- cnt[n < MIN_CELL]
if (nrow(folded))
  message(sprintf("  %d thin cell(s) (%s obs, %.2f%% of treated) folded into the reference",
                  nrow(folded), format(sum(folded$n), big.mark = ","), 100 * sum(folded$n) / sum(cnt$n)))
es[!(cell %in% keep), cell := "REF"]
es[, cell := relevel(factor(cell), ref = "REF")]

rhs <- c("i(cell, ref = 'REF')", paste0("b_", BL[-1]), paste0("ec_", BL), paste0("pc_", BL),
         "GDD_4_5", "PPT_4_5", "GDD_6_9")
m <- feols(as.formula(paste("log_yield ~", paste(rhs, collapse = " + "), "| OBJECTID + year")),
           data = es, weights = ~size, cluster = ~FIPS, lean = TRUE, mem.clean = TRUE)
b <- coef(m); V <- vcov(m)
key <- data.table(term = grep("^cell::", names(b), value = TRUE))
key[, cell := sub("^cell::", "", term)]
key <- cnt[key, on = "cell"]

rows <- list(); arow <- list()
for (bb in BL) for (L in setdiff(RL, REFSET)) {
  s <- key[wbin == bb & rel == L]
  if (!nrow(s)) next
  a <- setNames(numeric(length(b)), names(b)); a[s$term] <- s$w / sum(s$w)
  rows[[length(rows) + 1]] <- data.table(weather_bin = bb, rel = L, n_cohorts = nrow(s), obs = sum(s$n), area = sum(s$w))
  arow[[length(arow) + 1]] <- a
}
agg <- rbindlist(rows); A <- do.call(rbind, arow)
est <- as.vector(A %*% b); S <- A %*% V %*% t(A)
agg[, `:=`(estimate = est, std_error = sqrt(pmax(diag(S), 0)))]
md <- es[grp == "adopter" & rel %in% POST, .(mean_duration = weighted.mean(k + 1, size)), by = .(weather_bin = wbin, rel)]
agg <- md[agg, on = c("weather_bin", "rel")]

C <- matrix(0, length(BL), nrow(agg), dimnames = list(BL, NULL))
for (bb in BL) {
  j <- which(agg$weather_bin == bb & agg$rel %in% POST)
  if (!length(j)) next
  d <- agg$mean_duration[j]; w <- agg$area[j] / sum(agg$area[j])
  C[bb, j] <- w * d / sum(w * d^2)
}
sl <- setNames(as.vector(C %*% est), BL); Ss <- C %*% S %*% t(C)
L <- rbind(diag(4),
           diff_hot_only_vs_neither = c(-1, 1, 0, 0), diff_dry_only_vs_neither = c(-1, 0, 1, 0),
           diff_hot_dry_vs_neither = c(-1, 0, 0, 1), compound_interaction = c(1, -1, -1, 1))
qn <- c(paste0("effect_", BL), rownames(L)[5:8])
slopes <- data.table(crop = CROP, model = "joint_edd_ppt_cells", cell_scheme = CELL_SCHEME, reference = REFERENCE,
                     quantity = qn, estimate_log_points_per_year = as.vector(L %*% sl),
                     std_error = sqrt(pmax(diag(L %*% Ss %*% t(L)), 0)))
slopes[, `:=`(pct_effect_per_year = (exp(estimate_log_points_per_year) - 1) * 100,
              pct_low  = (exp(estimate_log_points_per_year - 1.96 * std_error) - 1) * 100,
              pct_high = (exp(estimate_log_points_per_year + 1.96 * std_error) - 1) * 100,
              p_value  = 2 * pnorm(-abs(estimate_log_points_per_year / std_error)), nobs = m$nobs)]
print(slopes[, .(quantity, pct = round(pct_effect_per_year, 3), lo = round(pct_low, 3), hi = round(pct_high, 3), p = signif(p_value, 3))])

agg[, `:=`(crop = CROP, pct = (exp(estimate) - 1) * 100,
           pct_lo = (exp(estimate - 1.96 * std_error) - 1) * 100, pct_hi = (exp(estimate + 1.96 * std_error) - 1) * 100)]
fwrite(agg,    file.path(OUTDIR, paste0(tag, "_event_by_cell.csv")))
fwrite(slopes, file.path(OUTDIR, paste0(tag, "_slopes_by_cell.csv")))
fwrite(folded, file.path(OUTDIR, paste0(tag, "_folded_cells.csv")))

## comparison with the TWFE joint-cell model (full spec, all years)
tw_f <- file.path(ROOT, "code", "output_linear_1999_2023",
                  paste0("9_", CROP, "_low_till_duration_joint_edd_ppt_cells", if (CELL_SCHEME == "quartile") "" else "_tercile"),
                  paste0(CROP, "_low_till_duration_joint_edd_ppt_cells_effects.csv"))
if (file.exists(tw_f)) {
  tw <- fread(tw_f)[spec == "full" & sample == "all_years",
                    .(quantity, twfe_estimate = estimate_log_points_per_year, twfe_se = std_error, twfe_pct = pct_effect_per_year,
                      twfe_pct_low = pct_effect_low_per_year, twfe_pct_high = pct_effect_high_per_year)]
  cmp <- merge(slopes, tw, by = "quantity", all.x = TRUE)
  fwrite(cmp, file.path(OUTDIR, paste0(tag, "_sa_vs_twfe.csv")))
  print(cmp[, .(quantity, SA = round(pct_effect_per_year, 3), TWFE = round(twfe_pct, 3))])
}
message("Wrote ", OUTDIR)
