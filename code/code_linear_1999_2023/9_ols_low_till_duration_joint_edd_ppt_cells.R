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

## ======================= JOINT HEAT x DROUGHT CELLS ==========================
## Field-years are classified on the pooled (whole study region) distribution of
## Jun-Sep weather, matching the ranking used by the 2_1 25/50/25 bins:
##   hot = EDD_6_9 in the top 25%, dry = ppt_6_9 in the bottom 25%
##   cells: neither (reference), hot_only, dry_only, hot_dry
## Low-till duration is interacted with each cell. Two specifications:
##   simple: cell dummies + duration x cell + linear EDD_6_9, ppt_6_9 + other controls
##   full:   cell dummies + duration x cell + (EDD_c, PPT_c) x cell
##           + duration x cell x EDD_c + duration x cell x PPT_c + other controls
##           (EDD_c, PPT_c centered at cell medians, mirroring the 2_1 bin models)
## Each is estimated on all years and excluding 2012 (cell thresholds fixed from
## the all-years sample). Run with CROP=corn or CROP=soy.
## CELL_SCHEME=tercile uses hot = EDD top third, dry = PPT bottom third (default quartile: top / bottom 25%);
## tercile outputs go to 9_<crop>_low_till_duration_joint_edd_ppt_cells_tercile/.
## ============================================================================

make_joint_cells <- function(edd, ppt, hot_q = 0.75, dry_q = 0.25) {
  edd_rank <- frank(edd, ties.method = "average") / length(edd)
  ppt_rank <- frank(ppt, ties.method = "average") / length(ppt)
  hot <- edd_rank > hot_q
  dry <- ppt_rank <= dry_q
  factor(
    fifelse(hot & dry, "hot_dry", fifelse(hot, "hot_only", fifelse(dry, "dry_only", "neither"))),
    levels = cell_levels
  )
}

cell_levels <- c("neither", "hot_only", "dry_only", "hot_dry")

cell_scheme <- Sys.getenv("CELL_SCHEME", unset = "quartile")
cell_q <- switch(cell_scheme, quartile = c(hot = 0.75, dry = 0.25), tercile = c(hot = 2 / 3, dry = 1 / 3),
                 stop("CELL_SCHEME must be quartile or tercile. Received: ", cell_scheme))
scheme_suffix <- if (cell_scheme == "quartile") "" else paste0("_", cell_scheme)

lincom <- function(model, weights_by_term) {
  b <- coef(model)
  vc <- vcov(model)
  terms <- names(weights_by_term)
  w <- unname(weights_by_term)
  est <- sum(w * b[terms])
  se <- sqrt(as.numeric(t(w) %*% vc[terms, terms, drop = FALSE] %*% w))
  c(estimate = est, std_error = se)
}

estimate_joint_model <- function(work, spec, sample_label, cluster_var) {
  other_controls <- c("GDD_4_5", "ppt_4_5", "GDD_6_9")
  dur_terms <- paste0("duration_", cell_levels)
  rhs <- c(paste0("cell_", setdiff(cell_levels, "neither")), dur_terms)
  if (spec == "simple") {
    rhs <- c(rhs, "EDD_6_9", "ppt_6_9", other_controls)
  } else {
    rhs <- c(rhs,
             paste0("edd_c_", cell_levels), paste0("ppt_c_", cell_levels),
             paste0("duration_x_edd_c_", cell_levels), paste0("duration_x_ppt_c_", cell_levels),
             other_controls)
  }

  model <- feols(
    as.formula(paste0("log_y ~ ", paste(rhs, collapse = " + "), " | OBJECTID + year")),
    cluster = as.formula(paste0("~", cluster_var)),
    weights = ~size,
    lean = TRUE,
    mem.clean = TRUE,
    data = work
  )

  to_row <- function(quantity, est) {
    data.table(
      spec = spec, sample = sample_label, quantity = quantity,
      estimate_log_points_per_year = est[["estimate"]],
      std_error = est[["std_error"]],
      p_value = 2 * pnorm(-abs(est[["estimate"]] / est[["std_error"]])),
      pct_effect_per_year = (exp(est[["estimate"]]) - 1) * 100,
      pct_effect_low_per_year = (exp(est[["estimate"]] - 1.96 * est[["std_error"]]) - 1) * 100,
      pct_effect_high_per_year = (exp(est[["estimate"]] + 1.96 * est[["std_error"]]) - 1) * 100
    )
  }
  d <- setNames(dur_terms, cell_levels)

  effects <- rbindlist(c(
    lapply(cell_levels, function(cl) to_row(paste0("effect_", cl), lincom(model, setNames(1, d[[cl]])))),
    lapply(setdiff(cell_levels, "neither"), function(cl)
      to_row(paste0("diff_", cl, "_vs_neither"), lincom(model, setNames(c(1, -1), d[c(cl, "neither")])))),
    list(
      to_row("diff_hot_dry_vs_hot_only", lincom(model, setNames(c(1, -1), d[c("hot_dry", "hot_only")]))),
      to_row("diff_hot_dry_vs_dry_only", lincom(model, setNames(c(1, -1), d[c("hot_dry", "dry_only")]))),
      ## compound (super-additivity) test: (HD - N) - [(H - N) + (D - N)]
      to_row("compound_interaction", lincom(model, setNames(c(1, -1, -1, 1), d[c("hot_dry", "hot_only", "dry_only", "neither")])))
    )
  ))

  terms <- as.data.table(coeftable(model), keep.rownames = "term")
  setnames(terms, c("Estimate", "Std. Error", "t value", "Pr(>|t|)"), c("estimate", "std_error", "t_value", "p_value"))
  terms[, `:=`(spec = spec, sample = sample_label)]

  list(
    effects = effects,
    terms = terms,
    fit = data.table(spec = spec, sample = sample_label, observations = nobs(model),
                     r2_within = unname(fitstat(model, "wr2")[[1]]))
  )
}

root_dir <- find_root_dir()
data_dir <- file.path(root_dir, "data")

crop <- Sys.getenv("CROP", unset = "corn")
if (!(crop %in% c("corn", "soy"))) stop("CROP must be corn or soy. Received: ", crop)
target_rows <- as.integer(Sys.getenv("TARGET_ROWS", unset = "50000000"))
sample_seed <- as.integer(Sys.getenv("SAMPLE_SEED", unset = "42"))
cluster_var <- Sys.getenv("CLUSTER_VAR", unset = "FIPS")

output_dir <- file.path(root_dir, "code", "output_linear_1999_2023", paste0("9_", crop, "_low_till_duration_joint_edd_ppt_cells", scheme_suffix))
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

## ---- cells on the pooled distribution of the estimation sample --------------
dt_sample[, cell := make_joint_cells(EDD_6_9, ppt_6_9, hot_q = cell_q[["hot"]], dry_q = cell_q[["dry"]])]

cell_stats <- dt_sample[, .(
  observations = .N,
  fields = uniqueN(OBJECTID),
  counties = uniqueN(FIPS),
  years = uniqueN(year),
  control_observations = sum(low_till_duration == 0),
  low_till_observations = sum(low_till_duration > 0),
  mean_low_till_duration = mean(low_till_duration[low_till_duration > 0]),
  share_2012 = mean(year == 2012),
  edd_median = median(EDD_6_9), edd_min = min(EDD_6_9), edd_max = max(EDD_6_9),
  ppt_median = median(ppt_6_9), ppt_min = min(ppt_6_9), ppt_max = max(ppt_6_9)
), by = cell]
setorder(cell_stats, cell)
cell_stats[, `:=`(
  edd_threshold_hot = as.numeric(quantile(dt_sample$EDD_6_9, cell_q[["hot"]])),
  ppt_threshold_dry = as.numeric(quantile(dt_sample$ppt_6_9, cell_q[["dry"]]))
)]
print(cell_stats)

dt_sample <- merge(dt_sample, cell_stats[, .(cell, edd_median, ppt_median)], by = "cell", sort = FALSE)
dt_sample[, `:=`(edd_c = EDD_6_9 - edd_median, ppt_c = ppt_6_9 - ppt_median)]
dt_sample[, c("edd_median", "ppt_median") := NULL]

for (cl in cell_levels) {
  in_cell <- as.integer(dt_sample$cell == cl)
  if (cl != "neither") dt_sample[, (paste0("cell_", cl)) := in_cell]
  dt_sample[, (paste0("duration_", cl)) := in_cell * low_till_duration]
  dt_sample[, (paste0("edd_c_", cl)) := in_cell * edd_c]
  dt_sample[, (paste0("ppt_c_", cl)) := in_cell * ppt_c]
  dt_sample[, (paste0("duration_x_edd_c_", cl)) := in_cell * low_till_duration * edd_c]
  dt_sample[, (paste0("duration_x_ppt_c_", cl)) := in_cell * low_till_duration * ppt_c]
}

runs <- CJ(spec = c("simple", "full"), sample = c("all_years", "excl_2012"), sorted = FALSE)
results <- lapply(seq_len(nrow(runs)), function(i) {
  sp <- runs$spec[i]; sa <- runs$sample[i]
  message("Estimating ", crop, " joint-cell model: spec = ", sp, ", sample = ", sa)
  work <- if (sa == "excl_2012") dt_sample[year != 2012] else dt_sample
  out <- estimate_joint_model(work, sp, sa, cluster_var)
  print(out$effects[, .(spec, sample, quantity, pct_effect_per_year, pct_effect_low_per_year, pct_effect_high_per_year, p_value)])
  out
})

effects <- rbindlist(lapply(results, `[[`, "effects"))
terms <- rbindlist(lapply(results, `[[`, "terms"))
fits <- rbindlist(lapply(results, `[[`, "fit"))
effects[, crop := crop]; terms[, crop := crop]; fits[, crop := crop]; cell_stats[, `:=`(crop = crop, cell_scheme = cell_scheme)]

prefix <- file.path(output_dir, paste0(crop, "_low_till_duration_joint_edd_ppt_cells"))
fwrite(effects, paste0(prefix, "_effects.csv"))
fwrite(terms, paste0(prefix, "_terms.csv"))
fwrite(fits, paste0(prefix, "_fit.csv"))
fwrite(cell_stats, paste0(prefix, "_cell_stats.csv"))
message("Wrote outputs to ", output_dir)
