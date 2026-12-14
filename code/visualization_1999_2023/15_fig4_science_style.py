"""Fig. 4 and Fig. S3/S4 in a Science-style layout: low-till duration effect by growing-season weather.

Rows: (a) corn, (b) soybean.
Columns: Jun-Sep precipitation bins, Jun-Sep extreme degree days (EDD) bins, joint heat x drought cells.
Points: % yield change per additional low-till year at the bin median (95% CI, SE clustered by county).
Strip under each panel: distribution of field-years (weather histogram, middle 95%; for the joint cells, the share
of field-years in each cell). The largest effect in each panel is shown in red.

Inputs (code/output_linear_1999_2023/):
  2_1_<crop>_low_till_duration_weather_binning_<scheme>/<crop>_linear_duration_weather_binning_<tag>_effects.csv
  2_1_<crop>_low_till_duration_weather_binning_<scheme>/<crop>_weather_covariate_histograms_middle95.csv
  9_<crop>_low_till_duration_joint_edd_ppt_cells/<crop>_low_till_duration_joint_edd_ppt_cells_{effects,cell_stats}.csv
Run: python 15_fig4_science_style.py        (BINNING_SCHEME=33_33_33 for terciles)
Fig. S3 (25/50/25) / Fig. S4 (33/33/33): all five weather variables plus the joint heat x drought cells,
  two rows of three panels per crop. With terciles the joint cells use EDD top third / PPT bottom third.
Output: visualization_1999_2023/output/15_fig4_science/
"""
import os
from pathlib import Path

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

SCHEME = os.environ.get("BINNING_SCHEME", "25_50_25")
TAG = "25_50_25_with_other_weather_controls" if SCHEME == "25_50_25" else "with_other_weather_controls"
JOINT_SUFFIX = "" if SCHEME == "25_50_25" else "_tercile"   # joint cells use the same cut-offs as the bins
HERE = Path(__file__).resolve().parent
LIN = HERE.parent / "output_linear_1999_2023"
OUT = HERE / "output" / "15_fig4_science"
OUT.mkdir(parents=True, exist_ok=True)

mpl.rcParams.update({
    "font.family": "sans-serif", "font.sans-serif": ["Arial", "Helvetica", "DejaVu Sans"],
    "font.size": 10.5, "axes.labelsize": 10.5, "axes.titlesize": 11, "xtick.labelsize": 9.5, "ytick.labelsize": 9.5,
    "axes.linewidth": 0.6, "xtick.major.width": 0.6, "ytick.major.width": 0.6,
    "xtick.major.size": 2.5, "ytick.major.size": 2.5,
    "axes.spines.top": False, "axes.spines.right": False,
    "pdf.fonttype": 42, "ps.fonttype": 42, "savefig.dpi": 600,
})
PT_COL = "#2F6699"     # effects
HI_COL = "#C0392B"     # largest effect in the panel
HIST_COL = "#C9CED6"
GRID_COL = "#E6E6E6"
MINUS = "−"

WEATHER = {
    "PPT_6_9": dict(title="Precipitation (Jun–Sep)", xlabel="Precipitation, Jun–Sep (mm)",
                    bins=["Dry", "Normal", "Wet"], unit="mm"),
    "EDD_6_9": dict(title="Extreme heat (Jun–Sep)", xlabel="Extreme degree days, Jun–Sep (°C·d)",
                    bins=["Cool", "Normal", "Hot"], unit="°C·d"),
    "GDD_4_5": dict(title="Growing degree days (Apr–May)", xlabel="Growing degree days, Apr–May (°C·d)",
                    bins=["Cool", "Normal", "Warm"], unit="°C·d"),
    "PPT_4_5": dict(title="Precipitation (Apr–May)", xlabel="Precipitation, Apr–May (mm)",
                    bins=["Dry", "Normal", "Wet"], unit="mm"),
    "GDD_6_9": dict(title="Growing degree days (Jun–Sep)", xlabel="Growing degree days, Jun–Sep (°C·d)",
                    bins=["Cool", "Normal", "Warm"], unit="°C·d"),
}
CELLS = ["neither", "hot_only", "dry_only", "hot_dry"]
CELL_LABELS = {"neither": "Neither", "hot_only": "Hot only", "dry_only": "Dry only", "hot_dry": "Hot & dry"}


def load(crop):
    d = LIN / f"2_1_{crop}_low_till_duration_weather_binning_{SCHEME}"
    eff = pd.read_csv(d / f"{crop}_linear_duration_weather_binning_{TAG}_effects.csv")
    hist = pd.read_csv(d / f"{crop}_weather_covariate_histograms_middle95.csv")
    j = LIN / f"9_{crop}_low_till_duration_joint_edd_ppt_cells{JOINT_SUFFIX}"
    je = pd.read_csv(j / f"{crop}_low_till_duration_joint_edd_ppt_cells_effects.csv")
    je = je[(je["spec"] == "full") & (je["sample"] == "all_years")]
    cs = pd.read_csv(j / f"{crop}_low_till_duration_joint_edd_ppt_cells_cell_stats.csv").set_index("cell")
    return eff, hist, je, cs


def value_labels(ax, x, y, lo, hi):
    top = np.argmax(y)
    x0, x1 = ax.get_xlim()
    y0, y1 = ax.get_ylim()
    below = np.zeros(len(x), bool)
    ## two neighbouring points close in x and in label height: put the lower one's label under its CI
    for i in range(1, len(x)):
        if abs(x[i] - x[i - 1]) < 0.15 * (x1 - x0) and abs(hi[i] - hi[i - 1]) < 0.12 * (y1 - y0):
            below[i if hi[i] < hi[i - 1] else i - 1] = True
    for i, (xi, yi, l, h) in enumerate(zip(x, y, lo, hi)):
        near_left = (xi - x0) / (x1 - x0) < 0.08   # keep labels of points at the left edge inside the panel
        ax.annotate(f"{yi:.2f}%", xy=(xi, l if below[i] else h), xytext=(-6 if near_left else 0, -3 if below[i] else 3),
                    textcoords="offset points", ha="left" if near_left else "center",
                    va="top" if below[i] else "bottom", fontsize=10, fontweight="bold",
                    color=HI_COL if i == top else "#1A1A1A")


def points(ax, x, y, lo, hi):
    top = np.argmax(y)
    cols = [HI_COL if i == top else PT_COL for i in range(len(y))]
    for xi, yi, l, h, c in zip(x, y, lo, hi, cols):
        ax.plot([xi, xi], [l, h], color=c, lw=1.6, solid_capstyle="round", zorder=2)
        ax.plot(xi, yi, "o", ms=6.5, mfc=c, mec="white", mew=0.7, zorder=3)
    value_labels(ax, x, y, lo, hi)


def style_main(ax):
    ax.axhline(0, color="#7F7F7F", lw=0.6, zorder=1)
    ax.yaxis.grid(True, color=GRID_COL, lw=0.5)
    ax.set_axisbelow(True)
    ax.tick_params(axis="x", which="both", bottom=False, labelbottom=False)
    ax.spines["bottom"].set_visible(False)


def style_strip(ax):
    ax.set_yticks([])
    ax.spines["left"].set_visible(False)
    ax.set_ylim(0, 1.08)


def weather_panel(ax, axh, eff, hist, var, ylim):
    cfg = WEATHER[var]
    e = eff[eff["weather_var"] == var].sort_values("bin_order")
    h = hist[hist["weather_var"] == var]
    x = e["weather_median"].to_numpy()
    xmin, xmax = h["xmin"].min(), h["xmax"].max()
    pad = 0.03 * (xmax - xmin)
    lim = (min(xmin, x.min()) - pad, max(xmax, x.max()) + pad)
    cuts = e["weather_max"].to_numpy()[:2]
    for a in (ax, axh):
        for c in cuts:
            a.axvline(c, color="#8C8C8C", lw=0.7, ls=(0, (3, 2)), zorder=1)
        a.set_xlim(lim)
    points(ax, x, e["pct_effect_per_year"].to_numpy(), e["pct_effect_low_per_year"].to_numpy(),
           e["pct_effect_high_per_year"].to_numpy())
    ## bin names and ranges along the top of the panel
    edges = [lim[0], *cuts, lim[1]]
    rng = [f"<{cuts[0]:.0f}", f"{cuts[0]:.0f}–{cuts[1]:.0f}", f">{cuts[1]:.0f}"]
    width = lim[1] - lim[0]
    for k in range(3):
        narrow = (edges[k + 1] - edges[k]) < 0.12 * width   # e.g. the cool EDD bin: left-align at the axis edge
        xk = edges[k] + 0.01 * width if narrow else (edges[k] + edges[k + 1]) / 2
        ax.text(xk, ylim[1], f"{cfg['bins'][k]}\n{rng[k]}", ha="left" if narrow else "center", va="top",
                fontsize=8.5, color="#555555", linespacing=1.1, zorder=4,
                bbox=dict(boxstyle="square,pad=0.05", fc="white", ec="none"))
    ## histogram of field-years on the x-axis
    axh.bar(h["xmin"], h["count"] / h["count"].max(), width=h["xmax"] - h["xmin"], align="edge",
            color=HIST_COL, edgecolor="white", linewidth=0.3)
    style_strip(axh)
    axh.set_xlabel(cfg["xlabel"])
    return cfg["title"]


def joint_panel(ax, axh, je, cs, ylim):
    q = je.set_index("quantity")
    x = np.arange(len(CELLS))
    rows = q.loc[[f"effect_{c}" for c in CELLS]]
    ax.set_xlim(-0.6, len(CELLS) - 0.4)
    points(ax, x, rows["pct_effect_per_year"].to_numpy(), rows["pct_effect_low_per_year"].to_numpy(),
           rows["pct_effect_high_per_year"].to_numpy())
    share = cs.loc[CELLS, "observations"] / cs.loc[CELLS, "observations"].sum()
    axh.bar(x, share / share.max(), width=0.55, color=HIST_COL, edgecolor="none")
    for xi, s, hgt in zip(x, share, share / share.max()):
        inside = hgt > 0.6   # label inside tall bars, just above short ones
        axh.text(xi, hgt - 0.08 if inside else hgt + 0.06, f"{100 * s:.0f}%", ha="center",
                 va="top" if inside else "bottom", fontsize=8.5, color="#333333")
    for a in (ax, axh):
        a.set_xlim(-0.6, len(CELLS) - 0.4)
    style_strip(axh)
    axh.set_xticks(x)
    axh.set_xticklabels([CELL_LABELS[c] for c in CELLS])
    axh.tick_params(axis="x", length=0)
    axh.set_xlabel("Heat × drought cell (share of field-years)")
    return "Hot × dry combined"


def row_ylim(eff, je):
    e = eff[eff["weather_var"].isin(WEATHER)]
    j = je[je["quantity"].str.startswith("effect_")]
    lo = min(e["pct_effect_low_per_year"].min(), j["pct_effect_low_per_year"].min(), 0)
    hi = max(e["pct_effect_high_per_year"].max(), j["pct_effect_high_per_year"].max())
    span = hi - lo
    return lo - 0.04 * span, hi + 0.42 * span   # headroom for value and bin labels


FIG4 = [["PPT_6_9", "EDD_6_9", "joint"]]
FIG_SI = [["GDD_4_5", "PPT_4_5", "GDD_6_9"], ["PPT_6_9", "EDD_6_9", "joint"]]


def make_figure(layout, name, figsize, block_hspace):
    """layout: sub-rows of panels drawn for each crop; 'joint' is the heat x drought cell panel."""
    fig = plt.figure(figsize=figsize)
    n_sub = len(layout)
    outer = fig.add_gridspec(2, 1, hspace=block_hspace, left=0.06, right=0.98, top=1 - 0.75 / figsize[1],
                             bottom=0.55 / figsize[1])
    for r, (crop, crop_name) in enumerate([("corn", "Corn"), ("soy", "Soybean")]):
        eff, hist, je, cs = load(crop)
        ylim = row_ylim(eff, je)
        block = outer[r].subgridspec(n_sub, 1, hspace=0.55)
        first_ax = None
        for k, row in enumerate(layout):
            g = block[k].subgridspec(2, 3, height_ratios=[1, 0.17], hspace=0.04, wspace=0.10,
                                     width_ratios=[1, 1, 1.05])
            for c, var in enumerate(row):
                ax = fig.add_subplot(g[0, c])
                axh = fig.add_subplot(g[1, c])
                ax.set_ylim(ylim)
                style_main(ax)
                title = joint_panel(ax, axh, je, cs, ylim) if var == "joint" else \
                    weather_panel(ax, axh, eff, hist, var, ylim)
                if n_sub > 1 or r == 0:   # Fig 4: column titles on the top row only
                    ax.set_title(title, fontweight="bold", pad=8)
                if c > 0:
                    ax.tick_params(axis="y", labelleft=False)
                else:
                    ax.set_ylabel("Yield gain per\nlow-till year (%)")
                first_ax = first_ax or ax
        pos = first_ax.get_position()
        dy = (0.32 if (n_sub > 1 or r == 0) else 0.12) / figsize[1]   # row label above the column titles
        fig.text(0.008, pos.y1 + dy, f"({'ab'[r]})", fontsize=13, fontweight="bold", va="bottom")
        fig.text(0.037, pos.y1 + dy + 0.002, crop_name, fontsize=11.5, fontweight="bold", va="bottom")
    for ext in ("pdf", "png"):
        fig.savefig(OUT / f"{name}.{ext}")
    plt.close(fig)


make_figure(FIG4, f"Fig4_weather_binned_{SCHEME}", (11.5, 7.0), 0.36)
make_figure(FIG_SI, f"{'FigS3' if SCHEME == '25_50_25' else 'FigS4'}_all_weather_binned_{SCHEME}", (11.5, 13.0), 0.22)
print("Saved to", OUT)
