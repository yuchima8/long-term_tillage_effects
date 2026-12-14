"""Fig. 5 and Fig. S12 in a Science-style layout, using the cleaned 27-model CMIP6 ensemble.

Fig. 5  : linear duration effect (main).
Fig. S12: no yield gain after 25 years of low till (effective duration = min(d, 25)).

(a) 2012-like weather vs 2010-2019 average weather; durations as of 2012 / 2023 / continued to 2035.
(b) 2030s SSP5-8.5 vs 2000s average weather; durations as of 2005 / continued to 2035.

Model: full-form EDD-binned interaction model (25/50/25), calibrated all-fields sample.
Sources (code/output_scenario_1999_2023/):
  drought_2012_full_binned_models_25_50_25_duration_saturation_sensitivity_no_irrigation/
  full_binned_models_25_50_25_duration_saturation_sensitivity_no_irrigation_cmip6_<CMIP6_ENSEMBLE>/

Run: python 14_fig5_figS12_science_style.py        (CMIP6_ENSEMBLE=original to use the 30-model inputs)
Output: visualization_1999_2023/output/14_fig5_figS12_science/
"""
import os
from pathlib import Path

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib.lines import Line2D

CMIP6_ENSEMBLE = os.environ.get("CMIP6_ENSEMBLE", "clean")
MODEL = os.environ.get("MODEL", "edd_bins")   # edd_bins (main) or joint_cells (hot x dry cells)
SUFFIX = "" if MODEL == "edd_bins" else f"_{MODEL}"

HERE = Path(__file__).resolve().parent
SCEN = HERE.parent / "output_scenario_1999_2023"
SRC_2012 = (SCEN / "drought_2012_full_binned_models_25_50_25_duration_saturation_sensitivity_no_irrigation"
            / "fitted_yield_summary_duration_variants_full.csv")
SRC_2030 = (SCEN / f"full_binned_models_25_50_25_duration_saturation_sensitivity_no_irrigation_cmip6_{CMIP6_ENSEMBLE}"
            / "fitted_yield_summary_duration_variants_full_models.csv")
OUT = HERE / "output" / "14_fig5_figS12_science"
OUT.mkdir(parents=True, exist_ok=True)

## ---------------------------------------------------------------- style (Science: sans serif, 7-9 pt, 18.3 cm wide)
mpl.rcParams.update({
    "font.family": "sans-serif",
    "font.sans-serif": ["Arial", "Helvetica", "DejaVu Sans"],
    "font.size": 10.5,
    "axes.labelsize": 11,
    "axes.titlesize": 11.5,
    "xtick.labelsize": 10,
    "ytick.labelsize": 10,
    "axes.linewidth": 0.6,
    "xtick.major.width": 0.6,
    "ytick.major.width": 0.6,
    "xtick.major.size": 2.5,
    "ytick.major.size": 2.5,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "pdf.fonttype": 42,   # editable text in the PDF
    "ps.fonttype": 42,
    "savefig.dpi": 600,
})
BASE_COL = "#3C6E9F"    # reference weather
STRESS_COL = "#C0392B"  # 2012 / SSP5-8.5 weather
GRID_COL = "#E6E6E6"

PANELS = {
    "A": dict(src=SRC_2012, base="2010-2019 average weather", stress="2012 weather",
              durations=["duration_2012", "duration_2023", "continued_to_2035"],
              ticks=["Low-till durations\nas of 2012", "Low-till durations\nas of 2023", "Continued low till\nto 2035"],
              legend=["2010–2019 average weather", "2012 weather"],
              title="2012-like drought", ref_dur="duration_2012"),
    "B": dict(src=SRC_2030, base="2000s weather (2000-2009)", stress="2030s weather (SSP5-8.5)",
              durations=["duration_2005", "continued_to_2035"],
              ticks=["Low-till durations\nas of 2005", "Continued low till\nto 2035"],
              legend=["2000s average weather", "2030s weather (SSP5-8.5)"],
              title="Climate change by the 2030s (SSP5-8.5)", ref_dur="duration_2005"),
}


def load(src, variant):
    d = pd.read_csv(src)
    d = d.loc[d["model"].eq(MODEL)].copy()
    d[["dur", "variant"]] = d["duration_scenario"].str.split("__", expand=True)
    return d.loc[d["variant"].eq(variant)]


def draw_panel(ax, d, cfg, crop_label, show_ylabel):
    d = d.loc[d["crop_label"].eq(crop_label)]
    n = len(cfg["durations"])
    x = np.arange(n, dtype=float)
    dx = 0.14

    def series(scen):
        s = d.loc[d["scenario_label"].eq(scen)].set_index("dur").reindex(cfg["durations"])
        return (s["area_weighted_fitted_yield"].to_numpy(float),
                s["area_weighted_fitted_yield_ci_low"].to_numpy(float),
                s["area_weighted_fitted_yield_ci_high"].to_numpy(float))

    yb, lb, hb = series(cfg["base"])
    ys, ls, hs = series(cfg["stress"])
    for xv, y, lo, hi, col, mk in [(x - dx, yb, lb, hb, BASE_COL, "o"), (x + dx, ys, ls, hs, STRESS_COL, "^")]:
        ax.errorbar(xv, y, yerr=[y - lo, hi - y], fmt="none", ecolor=col, elinewidth=0.9, capsize=2.2,
                    capthick=0.9, zorder=2)
        ax.plot(xv, y, mk, ms=6.2, mfc=col, mec="white", mew=0.6, zorder=3, ls="none")

    change = 100 * (ys / yb - 1)
    for xv, y, c in zip(x + dx, ys, change):
        ax.annotate(f"{c:.1f}%".replace("-", "−"), xy=(xv, y), xytext=(5, 0), textcoords="offset points",
                    ha="left", va="center", fontsize=11, fontweight="bold", color=STRESS_COL, zorder=5,
                    bbox=dict(boxstyle="round,pad=0.15", fc="white", ec="none", alpha=0.9))

    ## loss avoided by continued low till, relative to the reference duration (written to the CSV only)
    i_ref, i_end = cfg["durations"].index(cfg["ref_dur"]), n - 1
    pp = change[i_end] - change[i_ref]
    share = 100 * pp / abs(change[i_ref])

    lo_all, hi_all = np.nanmin(np.r_[lb, ls]), np.nanmax(np.r_[hb, hs])
    span = hi_all - lo_all
    ax.set_ylim(lo_all - 0.06 * span, hi_all + 0.12 * span)
    ax.set_xlim(-0.45, n - 0.25)   # room for the right-most label
    ax.set_xticks(x)
    ax.set_xticklabels(cfg["ticks"])
    ax.tick_params(axis="x", length=0, pad=4)
    ax.yaxis.set_major_formatter(mpl.ticker.FormatStrFormatter("%.0f" if crop_label == "Corn" else "%.1f"))
    ax.yaxis.grid(True, color=GRID_COL, lw=0.5)
    ax.set_axisbelow(True)
    ax.set_title(crop_label, fontweight="bold", loc="center", pad=4)
    if show_ylabel:
        ax.set_ylabel("Yield (t ha$^{-1}$)")
    return change, pp, share


def make_figure(variant, fig_name):
    fig = plt.figure(figsize=(9.0, 6.6))   # wider than the 7.25-in Science page; scale to fit
    gs = fig.add_gridspec(2, 2, hspace=0.66, wspace=0.17, left=0.07, right=0.99, top=0.885, bottom=0.08)
    rows = []
    for r, (letter, cfg) in enumerate(PANELS.items()):
        d = load(cfg["src"], variant)
        axes = [fig.add_subplot(gs[r, c]) for c in range(2)]
        for c, crop in enumerate(["Corn", "Soybean"]):
            change, pp, share = draw_panel(axes[c], d, cfg, crop, show_ylabel=(c == 0))
            for dur, ch in zip(cfg["durations"], change):
                rows.append(dict(panel=letter, crop=crop, duration=dur, change_pct=round(ch, 2),
                                 loss_avoided_pp=round(pp, 2), loss_avoided_share_pct=round(share, 1)))
        ## row label and legend above the row
        top = axes[0].get_position().y1
        fig.text(0.008, top + 0.045, f"({letter.lower()})", fontsize=13, fontweight="bold", va="bottom")
        title = fig.text(0.045, top + 0.048, cfg["title"], fontsize=11.5, va="bottom")
        ## legend on the same line, just after the row title
        x_end = title.get_window_extent(fig.canvas.get_renderer()).transformed(fig.transFigure.inverted()).x1
        handles = [Line2D([], [], marker="o", ls="none", ms=6.2, mfc=BASE_COL, mec="white", mew=0.6),
                   Line2D([], [], marker="^", ls="none", ms=6.2, mfc=STRESS_COL, mec="white", mew=0.6)]
        fig.legend(handles, cfg["legend"], loc="lower left", bbox_to_anchor=(x_end + 0.025, top + 0.036), ncol=2,
                   frameon=False, fontsize=10, handletextpad=0.3, columnspacing=1.4)
    for ext in ("pdf", "png"):
        fig.savefig(OUT / f"{fig_name}.{ext}")
    plt.close(fig)
    pd.DataFrame(rows).to_csv(OUT / f"{fig_name}_numbers.csv", index=False)
    print(pd.DataFrame(rows).to_string(index=False))


make_figure("linear", f"Fig5_cmip6_{CMIP6_ENSEMBLE}{SUFFIX}")
make_figure("cap_25", f"FigS12_no_gain_after_25_cmip6_{CMIP6_ENSEMBLE}{SUFFIX}")
print("Saved to", OUT)
