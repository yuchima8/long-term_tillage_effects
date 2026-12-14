## Input: calibrated field-year panel, data/1_Field_yield_tillage_all/processed_smooth_1999_2023_calibrated/;
## all fields kept (incl. early adopters); outputs go to code/output_*_1999_2023/.
## =============================== PORTABLE PATHS ==============================
## Set ROOT_OVERRIDE to the folder that contains "data/" and leave everything else
## alone. If you leave it as "", the script locates the project automatically.
##
##
## Required layout under that folder:
##   data/1_Field_yield_tillage_all/processed_smooth_1999_2023_calibrated/<crop>_yield_tillage_XX_1999_2023.csv
##   data/PRISM/PRISM_climate_1999_2023.csv
##   data/irrigation/field_irrigation_ever_only_irrigated.csv
##
## Automatic detection tries, in order: ROOT_OVERRIDE, the PROJECT_ROOT environment
## variable, the folder of this script (works when source()d in RStudio and when run
## with Rscript), then the working directory -- ascending up to 12 levels from each.
## ============================================================================
ROOT_OVERRIDE <- ""

library(data.table)
library(fixest)
library(ggplot2)

find_root_dir <- function() {
  ascend_paths <- function(path, max_up = 12L) {
    out <- character()
    cur <- normalizePath(path, winslash = "/", mustWork = FALSE)
    for (i in seq_len(max_up)) {
      if (nzchar(cur)) out <- c(out, cur)
      parent <- dirname(cur)
      if (identical(parent, cur)) break
      cur <- parent
    }
    unique(out)
  }

  ## the project is identified by its DATA, not by a code/ subfolder, so the
  ## scripts can sit anywhere relative to the data
  looks_like_root <- function(p) {
    dir.exists(file.path(p, "data", "1_Field_yield_tillage_all",
                         "processed_smooth_1999_2023_calibrated")) &&
      file.exists(file.path(p, "data", "PRISM", "PRISM_climate_1999_2023.csv"))
  }

  candidates <- character()

  ## 1. explicit override
  if (exists("ROOT_OVERRIDE", inherits = TRUE)) {
    ov <- get("ROOT_OVERRIDE", inherits = TRUE)
    if (is.character(ov) && length(ov) == 1L && nzchar(ov)) {
      if (!looks_like_root(ov))
        stop("ROOT_OVERRIDE is set to '", ov, "' but that folder does not contain\n",
             "  data/1_Field_yield_tillage_all/processed_smooth_1999_2023_calibrated/  and\n",
             "  data/PRISM/PRISM_climate_1999_2023.csv\n",
             "Fix the path or set it back to \"\" for automatic detection.")
      return(normalizePath(ov))
    }
  }

  ## 2. environment variable
  env <- Sys.getenv("PROJECT_ROOT", unset = "")
  if (nzchar(env)) candidates <- c(candidates, ascend_paths(env))

  ## 3. this script's own folder -- source() in RStudio populates sys.frames()$ofile
  frame_files <- character()
  for (fr in sys.frames()) {
    of <- tryCatch(fr$ofile, error = function(e) NULL)
    if (!is.null(of)) frame_files <- c(frame_files, as.character(of))
  }
  ## RStudio "Run selection" leaves no ofile; fall back to the editor context
  if (!length(frame_files) && requireNamespace("rstudioapi", quietly = TRUE)) {
    p <- tryCatch(rstudioapi::getActiveDocumentContext()$path,
                  error = function(e) "")
    if (is.character(p) && length(p) == 1L && nzchar(p)) frame_files <- p
  }
  ## Rscript / R CMD BATCH
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa)) frame_files <- c(frame_files, sub("^--file=", "", fa[1]))
  for (f in unique(frame_files))
    candidates <- c(candidates, ascend_paths(dirname(f)))

  ## 4. working directory
  candidates <- unique(c(candidates, ascend_paths(getwd())))

  for (cand in candidates) if (looks_like_root(cand)) return(normalizePath(cand))

  stop("Could not locate the project root.\n",
       "Set ROOT_OVERRIDE at the top of this script to the folder containing data/.\n",
       "Searched ", length(candidates), " candidate folder(s), starting from:\n  ",
       paste(utils::head(candidates, 4), collapse = "\n  "))
}

sample_counties_by_state <- function(x, n_rows, seed) {
  if (is.na(n_rows) || n_rows <= 0 || n_rows >= nrow(x)) return(copy(x))

  state_targets <- x[, .(rows = .N), by = .(state = FIPS %/% 1000L)]
  state_targets[, target_rows := pmax(1L, as.integer(round(rows / sum(rows) * n_rows)))]
  sampled_parts <- vector("list", nrow(state_targets))

  for (i in seq_len(nrow(state_targets))) {
    state_id <- state_targets$state[i]
    state_target <- state_targets$target_rows[i]
    county_rows <- x[FIPS %/% 1000L == state_id, .(rows = .N), by = FIPS]
    set.seed(seed + i)
    county_rows <- county_rows[sample.int(.N)]
    county_rows[, cumulative_rows := cumsum(rows)]
    keep_fips <- county_rows[cumulative_rows <= state_target, FIPS]
    if (length(keep_fips) == 0) keep_fips <- county_rows[1, FIPS]
    sampled_parts[[i]] <- x[FIPS %in% keep_fips]
  }

  rbindlist(sampled_parts, use.names = TRUE)
}

## ============ FULL-FORM BINNED MODELS: FULL-SAMPLE FITS FOR THE SCENARIO NOTEBOOKS (4v, 5v) ============
## The full form (within-bin slopes) of the two binned models used in the scenarios, as in 2_1 (EDD) and 9 (joint
## cells), refitted with fixed effects exported for notebooks 4v and 5v:
##   bin / cell dummies + duration x bin + weather_c x bin + duration x bin x weather_c
##   (weather_c = focal weather minus the bin / cell median), field + year FE, field-size weights, clustered by FIPS.
##   edd_bins       EDD_6_9 bins (EDD-binned model, Fig. S12)            + GDD_4_5, ppt_4_5, GDD_6_9, ppt_6_9
##   joint_cells    EDD x PPT cells, EDD_c and PPT_c slopes in each cell
##                  (HotDry-binned model, Fig. 5 and Fig. S13)          + GDD_4_5, ppt_4_5, GDD_6_9
## Run with BIN_SCHEME=25_50_25 (the manuscript models; joint hot = EDD top 25%, dry = PPT bottom 25%) and CROP=corn or
## CROP=soy. BIN_SCHEME=33_33_33 (the script default) gives equal terciles. Bins are assigned on pooled ranks.
## Output: output_linear_1999_2023/19_<crop>_full_binned_models_<scheme>/
##   <crop>_<model>_full_{terms,vcov,field_fixed_effects,year_fixed_effects}.csv,
##   <crop>_full_binned_models_{bin_support,effects}.csv  (bin_support: thresholds and bin / cell medians)
## ============================================================================
root_dir <- find_root_dir()
data_dir <- file.path(root_dir, "data")

crop <- Sys.getenv("CROP", unset = "corn")
if (!(crop %in% c("corn", "soy"))) stop("CROP must be corn or soy. Received: ", crop)
target_rows <- as.integer(Sys.getenv("TARGET_ROWS", unset = "50000000"))
sample_seed <- as.integer(Sys.getenv("SAMPLE_SEED", unset = "42"))
cluster_var <- Sys.getenv("CLUSTER_VAR", unset = "FIPS")


bin_scheme <- Sys.getenv("BIN_SCHEME", unset = "33_33_33")
cuts <- switch(bin_scheme, "33_33_33" = c(1 / 3, 2 / 3), "25_50_25" = c(0.25, 0.75),
               stop("BIN_SCHEME must be 33_33_33 or 25_50_25. Received: ", bin_scheme))
model_form <- "full"
output_dir <- file.path(root_dir, "code", "output_linear_1999_2023", paste0("19_", crop, "_", model_form, "_binned_models_", bin_scheme))
message("Bin scheme: ", bin_scheme)
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

message("Root directory: ", root_dir)
message("Crop: ", crop)
message("Cluster variable: ", cluster_var)

field_dir <- file.path(data_dir, "1_Field_yield_tillage_all", "processed_smooth_1999_2023_calibrated")
pattern <- paste0("^", crop, "_yield_tillage_[A-Z]{2}_1999_2023\\.csv$")
field_files <- list.files(field_dir, pattern = pattern, full.names = TRUE)
if (length(field_files) == 0) stop("No field files found for crop = ", crop)

field_cols <- c(
  "OBJECTID", "yield", "size", "year", "till", "GEOID",
  "till_1_count", "till_1_streak", "till_0_count", "till_0_streak"
)

dt <- rbindlist(lapply(field_files, fread, select = field_cols), use.names = TRUE)
setnames(dt, "GEOID", "FIPS")

dt[, `:=`(
  OBJECTID = as.character(OBJECTID),
  FIPS = as.integer(FIPS),
  year = as.integer(year),
  till = as.integer(till),
  till_1_count = as.integer(till_1_count),
  till_1_streak = as.integer(till_1_streak),
  till_0_count = as.integer(till_0_count),
  till_0_streak = as.integer(till_0_streak),
  size = as.numeric(size),
  yield_bu = as.numeric(yield) / 1000
)]

dt <- dt[is.finite(yield_bu) & yield_bu > 0 & is.finite(size) & size > 0]

omit.fields = c(unique(dt[year == 1999 &
                            till_1_count == 1]$OBJECTID), unique(dt[year == 2000 &
                                                                      till_1_count == 2]$OBJECTID))

# ALL-SAMPLE RERUN: early adopters (low till in 1999 or 1999-2000) are kept
# dt <- dt[!OBJECTID %in% omit.fields]

dt[, log_y := log(yield_bu)]

dt[, clean_control := till == 0L & till_1_count == 0L]
dt[, continuous_low_till := till == 1L & till_1_count == till_1_streak]
dt_duration <- dt[clean_control | continuous_low_till]
dt_duration[, low_till_duration := fifelse(clean_control, 0L, till_1_streak)]
dt_duration <- dt_duration[is.finite(low_till_duration) & low_till_duration >= 0]
rm(dt); invisible(gc())

climate_source_cols <- c("FIPS", "year", "GDD_4_5", "ppt_4_5", "GDD_6_9", "ppt_6_9", "EDD_6_9")
dt_climate <- fread(file.path(data_dir, "PRISM", "PRISM_climate_1999_2023.csv"), select = climate_source_cols)
dt_climate[, `:=`(
  FIPS = as.integer(FIPS),
  year = as.integer(year),
  GDD_4_5 = as.numeric(GDD_4_5),
  ppt_4_5 = as.numeric(ppt_4_5),
  GDD_6_9 = as.numeric(GDD_6_9),
  ppt_6_9 = as.numeric(ppt_6_9),
  EDD_6_9 = as.numeric(EDD_6_9)
)]

dt_duration <- merge(dt_duration, dt_climate, by = c("FIPS", "year"), all.x = TRUE)
dt_duration <- dt_duration[
  is.finite(GDD_4_5) &
    is.finite(ppt_4_5) &
    is.finite(GDD_6_9) &
    is.finite(ppt_6_9) &
    is.finite(EDD_6_9)
]

dt_sample <- sample_counties_by_state(dt_duration, target_rows, sample_seed)
rm(dt_duration); invisible(gc())

dt_irrigation <- fread(file.path(data_dir, "irrigation", "field_irrigation_ever_only_irrigated.csv"))
dt_sample <- dt_sample[!dt_sample$OBJECTID %in% dt_irrigation$OBJECTID, ]
dt_sample <- dt_sample[, .(OBJECTID, FIPS, year, size, log_y, low_till_duration,
                           GDD_4_5, ppt_4_5, GDD_6_9, ppt_6_9, EDD_6_9)]
message(sprintf("Estimation sample: %d field-years, %d fields, %d counties", nrow(dt_sample),
                uniqueN(dt_sample$OBJECTID), uniqueN(dt_sample$FIPS)))

bin_levels <- c("low", "middle", "high")
cell_levels <- c("neither", "hot_only", "dry_only", "hot_dry")
other3 <- c("GDD_4_5", "ppt_4_5", "GDD_6_9")
rank_pct <- function(x) frank(x, ties.method = "average") / length(x)
rank_bins <- function(x) { r <- rank_pct(x); fifelse(r <= cuts[1], "low", fifelse(r > cuts[2], "high", "middle")) }

eb <- rank_bins(dt_sample$EDD_6_9)
hot <- rank_pct(dt_sample$EDD_6_9) > cuts[2]; dry <- rank_pct(dt_sample$ppt_6_9) <= cuts[1]
jc <- fifelse(hot & dry, "hot_dry", fifelse(hot, "hot_only", fifelse(dry, "dry_only", "neither")))

## thresholds in weather units for the scenario assignment (x <= lower -> low, x > upper -> high)
support <- rbind(
  data.table(model = "edd_bins", group = bin_levels, var = "EDD_6_9",
             lower = max(dt_sample$EDD_6_9[eb == "low"]), upper = max(dt_sample$EDD_6_9[eb != "high"]),
             median = sapply(bin_levels, function(l) median(dt_sample$EDD_6_9[eb == l])),
             share = sapply(bin_levels, function(l) mean(eb == l))),
  data.table(model = "joint_cells", group = cell_levels, var = "EDD_6_9",
             lower = NA_real_, upper = max(dt_sample$EDD_6_9[!hot]),
             median = sapply(cell_levels, function(k) median(dt_sample$EDD_6_9[jc == k])),
             share = sapply(cell_levels, function(k) mean(jc == k))),
  data.table(model = "joint_cells", group = cell_levels, var = "ppt_6_9",
             lower = max(dt_sample$ppt_6_9[dry]), upper = NA_real_,
             median = sapply(cell_levels, function(k) median(dt_sample$ppt_6_9[jc == k])),
             share = sapply(cell_levels, function(k) mean(jc == k)))
)
support[, `:=`(crop = crop, bin_scheme = bin_scheme)]
print(support)
med <- function(m, v, g) support[model == m & var == v][match(g, group), median]

add_bins <- function(pre, b, x, m, v) {
  xc <- x - med(m, v, b)
  for (l in bin_levels) {
    ib <- as.numeric(b == l)
    if (l != "low") dt_sample[, (paste0(pre, "_bin_", l)) := ib]
    dt_sample[, (paste0(pre, "_dur_", l)) := ib * low_till_duration]
    dt_sample[, (paste0(pre, "_c_", l)) := ib * xc]
    dt_sample[, (paste0(pre, "_dxc_", l)) := ib * low_till_duration * xc]
  }
}
add_bins("eb", eb, dt_sample$EDD_6_9, "edd_bins", "EDD_6_9")
ec <- dt_sample$EDD_6_9 - med("joint_cells", "EDD_6_9", jc); pc <- dt_sample$ppt_6_9 - med("joint_cells", "ppt_6_9", jc)
for (k in cell_levels) {
  ic <- as.numeric(jc == k)
  if (k != "neither") dt_sample[, (paste0("jc_cell_", k)) := ic]
  dt_sample[, (paste0("jc_dur_", k)) := ic * low_till_duration]
  dt_sample[, (paste0("jc_ec_", k)) := ic * ec]
  dt_sample[, (paste0("jc_pc_", k)) := ic * pc]
  dt_sample[, (paste0("jc_dxe_", k)) := ic * low_till_duration * ec]
  dt_sample[, (paste0("jc_dxp_", k)) := ic * low_till_duration * pc]
}
rm(eb, hot, dry, jc, ec, pc); invisible(gc())

bin_terms <- function(pre) c(paste0(pre, "_bin_", c("middle", "high")), paste0(pre, c("_dur_", "_c_", "_dxc_"), rep(bin_levels, each = 3)))
specs <- list(
  edd_bins = list(rhs = c(bin_terms("eb"), "GDD_4_5", "ppt_4_5", "GDD_6_9", "ppt_6_9"), dur = paste0("eb_dur_", bin_levels)),
  joint_cells = list(rhs = c(paste0("jc_cell_", cell_levels[-1]), paste0("jc_", c("dur_", "ec_", "pc_", "dxe_", "dxp_"), rep(cell_levels, each = 5)), other3),
                     dur = paste0("jc_dur_", cell_levels))
)

prefix <- file.path(output_dir, crop)
effects_all <- list()
for (m in names(specs)) {
  message("Estimating ", crop, " ", model_form, " ", m, " (", bin_scheme, "): ", length(specs[[m]]$rhs), " terms")
  fit <- feols(as.formula(paste0("log_y ~ ", paste(specs[[m]]$rhs, collapse = " + "), " | OBJECTID + year")),
               data = dt_sample, weights = ~size, cluster = as.formula(paste0("~", cluster_var)),
               lean = FALSE, mem.clean = TRUE)
  terms <- as.data.table(coeftable(fit), keep.rownames = "term")
  setnames(terms, c("Estimate", "Std. Error", "t value", "Pr(>|t|)"), c("estimate", "std_error", "t_value", "p_value"))
  vc <- as.data.table(as.table(vcov(fit))); setnames(vc, c("term_1", "term_2", "covariance"))
  fe <- fixef(fit)
  fwrite(terms, paste0(prefix, "_", m, "_", model_form, "_terms.csv"))
  fwrite(vc, paste0(prefix, "_", m, "_", model_form, "_vcov.csv"))
  fwrite(data.table(OBJECTID = names(fe$OBJECTID), field_fixed_effect = as.numeric(fe$OBJECTID)), paste0(prefix, "_", m, "_", model_form, "_field_fixed_effects.csv"))
  fwrite(data.table(year = as.integer(names(fe$year)), year_fixed_effect = as.numeric(fe$year)), paste0(prefix, "_", m, "_", model_form, "_year_fixed_effects.csv"))
  eff <- terms[term %in% specs[[m]]$dur, .(model = m, term, estimate, std_error, p_value,
                                           pct_effect_per_year = 100 * expm1(estimate),
                                           pct_low = 100 * expm1(estimate - 1.96 * std_error),
                                           pct_high = 100 * expm1(estimate + 1.96 * std_error))]
  eff[, `:=`(observations = nobs(fit), r2_within = unname(fitstat(fit, "wr2")[[1]]))]
  print(eff)
  effects_all[[m]] <- eff
  rm(fit, fe, vc); invisible(gc())
}
effects_all <- rbindlist(effects_all); effects_all[, `:=`(crop = crop, bin_scheme = bin_scheme, model_form = model_form)]
fwrite(effects_all, paste0(prefix, "_", model_form, "_binned_models_effects.csv"))
fwrite(support, paste0(prefix, "_", model_form, "_binned_models_bin_support.csv"))
message("Wrote outputs to ", output_dir)
