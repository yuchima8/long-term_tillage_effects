"""Fig. S10 in the Science style of Fig. 4 / Fig. S3: Sun-Abraham vs TWFE weather-binned low-till duration effects.

Rows: (a) corn, (b) soybean; per crop two rows of three panels:
  GDD Apr-May, PPT Apr-May, GDD Jun-Sep / PPT Jun-Sep, EDD Jun-Sep, joint hot x dry cells.
Points: % yield change per additional low-till year in each weather bin (95% CI, SE clustered by county).
  TWFE = weather-binned TWFE models (2_1, 25/50/25; 9_ joint cells, full spec, all years).
  Sun-Abraham = per-bin slope of the IW event-study profile (13_sunab_weather_binned.R and
  13c_sunab_joint_edd_ppt_cells.R; reference k < 0, 50% random field sample, seed 42).

Inputs (code/output_linear_1999_2023/13_output_sunab_weather_binned/):
  <crop>_25_50_25_ref_k0_frac0.5/<crop>_25_50_25_ref_k0_frac0.5_sa_vs_twfe.csv
  <crop>_joint_edd_ppt_quartile_ref_k0_frac0.5/<crop>_joint_edd_ppt_quartile_ref_k0_frac0.5_sa_vs_twfe.csv
Bin cut-offs for the tick labels: 2_1_<crop>_low_till_duration_weather_binning_25_50_25/..._effects.csv
Run: python 16_figS10_sa_vs_twfe_science_style.py
Output: visualization_1999_2023/output/16_figS10_science/
"""
from pathlib import Path

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib.lines import Line2D

HERE = Path(__file__).resolve().parent
LIN = HERE.parent / "output_linear_1999_2023"
SA = LIN / "13_output_sunab_weather_binned"
OUT = HERE / "output" / "16_figS10_science"
OUT.mkdir(parents=True, exist_ok=True)

mpl.rcParams.update({
    "font.family": "sans-serif", "font.sans-serif": ["Arial", "Helvetica", "DejaVu Sans"],
    "font.size": 10.5, "axes.labelsize": 10.5, "axes.titlesize": 11, "xtick.labelsize": 9.5, "ytick.labelsize": 9.5,
    "axes.linewidth": 0.6, "xtick.major.width": 0.6, "ytick.major.width": 0.6,
    "xtick.major.size": 2.5, "ytick.major.size": 2.5,
    "axes.spines.top": False, "axes.spines.right": False,
    "pdf.fonttype": 42, "ps.fonttype": 42, "savefig.dpi": 600,
})
TW_COL = "#2F6699"    # TWFE
SA_COL = "#D9822B"    # Sun-Abraham
GRID_COL = "#E6E6E6"
DX = 0.17

WEATHER = {
    "GDD_4_5": dict(title="Growing degree days (Apr–May)", bins=["Cool", "Normal", "Warm"], unit="°C·d"),
    "PPT_4_5": dict(title="Precipitation (Apr–May)", bins=["Dry", "Normal", "Wet"], unit="mm"),
    "GDD_6_9": dict(title="Growing degree days (Jun–Sep)", bins=["Cool", "Normal", "Warm"], unit="°C·d"),
    "PPT_6_9": dict(title="Precipitation (Jun–Sep)", bins=["Dry", "Normal", "Wet"], unit="mm"),
    "EDD_6_9": dict(title="Extreme heat (Jun–Sep)", bins=["Cool", "Normal", "Hot"], unit="°C·d"),
}
BINS = ["low", "middle", "high"]
CELLS = ["neither", "hot_only", "dry_only", "hot_dry"]
CELL_LABELS = {"neither": "Neither", "hot_only": "Hot\nonly", "dry_only": "Dry\nonly", "hot_dry": "Hot\n& dry"}
LAYOUT = [["GDD_4_5", "PPT_4_5", "GDD_6_9"], ["PPT_6_9", "EDD_6_9", "joint"]]


def ci(est, se):
    return (np.exp(est - 1.96 * se) - 1) * 100, (np.exp(est + 1.96 * se) - 1) * 100


def load(crop):
    b = pd.read_csv(SA / f"{crop}_25_50_25_ref_k0_frac0.5" / f"{crop}_25_50_25_ref_k0_frac0.5_sa_vs_twfe.csv")
    b["tw_lo"], b["tw_hi"] = ci(b["twfe_estimate"], b["twfe_se"])
    tag = f"{crop}_joint_edd_ppt_quartile_ref_k0_frac0.5"
    j = pd.read_csv(SA / tag / f"{tag}_sa_vs_twfe.csv").set_index("quantity")
    cut = pd.read_csv(LIN / f"2_1_{crop}_low_till_duration_weather_binning_25_50_25"
                      / f"{crop}_linear_duration_weather_binning_25_50_25_with_other_weather_controls_effects.csv")
    return b, j, cut


def draw(ax, x, tw, sa):
    """tw, sa: (est, lo, hi) arrays. TWFE left, Sun-Abraham right of each category."""
    for (est, lo, hi), col, mk, dx in [(tw, TW_COL, "o", -DX), (sa, SA_COL, "s", DX)]:
        for xi, e, l, h in zip(x + dx, est, lo, hi):
            ax.plot([xi, xi], [l, h], color=col, lw=1.6, solid_capstyle="round", zorder=2)
            ax.plot(xi, e, mk, ms=6.0 if mk == "o" else 5.4, mfc=col, mec="white", mew=0.7, zorder=3)
            ax.annotate(f"{e:.2f}", xy=(xi, h), xytext=(0, 2.5), textcoords="offset points", ha="center",
                        va="bottom", fontsize=8.5, fontweight="bold", color=col, zorder=4)


def style(ax, n, ylim):
    ax.axhline(0, color="#7F7F7F", lw=0.6, zorder=1)
    ax.yaxis.grid(True, color=GRID_COL, lw=0.5)
    ax.set_axisbelow(True)
    ax.set_xlim(-0.55, n - 0.45)
    ax.set_ylim(ylim)
    ax.set_xticks(np.arange(n))
    ax.tick_params(axis="x", length=0, pad=3)
    for k in range(n - 1):
        ax.axvline(k + 0.5, color="#D0D0D0", lw=0.6, ls=(0, (3, 2)), zorder=1)


def weather_panel(ax, b, cut, var, ylim):
    cfg = WEATHER[var]
    d = b[b["weather_var"] == var].set_index("weather_bin").loc[BINS]
    x = np.arange(3, dtype=float)
    style(ax, 3, ylim)
    draw(ax, x, (d["twfe_pct"], d["tw_lo"], d["tw_hi"]), (d["pct_effect_per_year"], d["pct_low"], d["pct_high"]))
    c = cut[cut["weather_var"] == var].sort_values("bin_order")["weather_max"].to_numpy()[:2]
    rng = [f"<{c[0]:.0f}", f"{c[0]:.0f}–{c[1]:.0f}", f">{c[1]:.0f}"]
    ax.set_xticklabels([f"{n}\n{r}" for n, r in zip(cfg["bins"], rng)], linespacing=1.15)
    ax.set_xlabel(f"Bin ({cfg['unit']})", fontsize=9.5, color="#444444", labelpad=3)
    return cfg["title"]


def joint_panel(ax, j, ylim):
    x = np.arange(len(CELLS), dtype=float)
    r = j.loc[[f"effect_{c}" for c in CELLS]]
    style(ax, len(CELLS), ylim)
    draw(ax, x, (r["twfe_pct"], r["twfe_pct_low"], r["twfe_pct_high"]),
         (r["pct_effect_per_year"], r["pct_low"], r["pct_high"]))
    ax.set_xticklabels([CELL_LABELS[c] for c in CELLS], linespacing=1.15)
    ax.set_xlabel("Heat × drought cell", fontsize=9.5, color="#444444", labelpad=3)
    return "Hot × dry combined"


def crop_ylim(b, j):
    e = j.loc[[f"effect_{c}" for c in CELLS]]
    lo = min(b["pct_low"].min(), b["tw_lo"].min(), e["pct_low"].min(), e["twfe_pct_low"].min(), 0)
    hi = max(b["pct_high"].max(), b["tw_hi"].max(), e["pct_high"].max(), e["twfe_pct_high"].max())
    span = hi - lo
    return lo - 0.04 * span, hi + 0.36 * span


def make_figure(name, figsize=(11.5, 12.6)):
    fig = plt.figure(figsize=figsize)
    outer = fig.add_gridspec(2, 1, hspace=0.25, left=0.065, right=0.985, top=1 - 0.95 / figsize[1],
                             bottom=0.5 / figsize[1])
    rows = []
    for r, (crop, crop_name) in enumerate([("corn", "Corn"), ("soy", "Soybean")]):
        b, j, cut = load(crop)
        ylim = crop_ylim(b, j)
        block = outer[r].subgridspec(2, 3, hspace=0.62, wspace=0.10, width_ratios=[1, 1, 1.15])
        first = None
        for k, row in enumerate(LAYOUT):
            for c, var in enumerate(row):
                ax = fig.add_subplot(block[k, c])
                title = joint_panel(ax, j, ylim) if var == "joint" else weather_panel(ax, b, cut, var, ylim)
                ax.set_title(title, fontweight="bold", pad=8)
                if c > 0:
                    ax.tick_params(axis="y", labelleft=False)
                else:
                    ax.set_ylabel("Yield gain per\nlow-till year (%)")
                first = first or ax
        pos = first.get_position()
        fig.text(0.008, pos.y1 + 0.32 / figsize[1], f"({'ab'[r]})", fontsize=13, fontweight="bold", va="bottom")
        fig.text(0.037, pos.y1 + 0.322 / figsize[1], crop_name, fontsize=11.5, fontweight="bold", va="bottom")
        for _, s in b.iterrows():
            rows.append(dict(crop=crop, weather_var=s["weather_var"], bin=s["weather_bin"],
                             twfe_pct=round(s["twfe_pct"], 3), sa_pct=round(s["pct_effect_per_year"], 3),
                             sa_low=round(s["pct_low"], 3), sa_high=round(s["pct_high"], 3)))
        for q, s in j.iterrows():
            rows.append(dict(crop=crop, weather_var="joint_edd_ppt", bin=q, twfe_pct=round(s["twfe_pct"], 3),
                             sa_pct=round(s["pct_effect_per_year"], 3), sa_low=round(s["pct_low"], 3),
                             sa_high=round(s["pct_high"], 3)))
    handles = [Line2D([], [], color=TW_COL, marker="o", ms=6.0, mec="white", mew=0.7, lw=1.6),
               Line2D([], [], color=SA_COL, marker="s", ms=5.4, mec="white", mew=0.7, lw=1.6)]
    fig.legend(handles, ["TWFE", "Sun–Abraham (interaction-weighted)"], loc="upper center",
               bbox_to_anchor=(0.5, 1.0 - 0.08 / figsize[1]), ncol=2, frameon=False, fontsize=10.5,
               handlelength=1.6, columnspacing=2.0)
    for ext in ("pdf", "png"):
        fig.savefig(OUT / f"{name}.{ext}")
    plt.close(fig)
    pd.DataFrame(rows).to_csv(OUT / f"{name}_numbers.csv", index=False)


make_figure("FigS10_sa_vs_twfe_weather_binned")
print("Saved to", OUT)
