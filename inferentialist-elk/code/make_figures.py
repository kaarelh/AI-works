"""Figures for the report, from the JSON files in ../results.

fig_reporters.png  accuracy against the fact on the stories where the guard is fooled, per reporter, at three sites
fig_layers.png     accuracy on the stories where the monitor is wrong, four reporters at the two appearance sites, by layer

Colours: the first four slots of a categorical palette that was checked for colour-vision-deficiency separation on a
white surface; text is never drawn in a series colour.
"""
import json

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

INK, INK2, GRID, SURFACE = "#191919", "#666666", "#e4e4e4", "#ffffff"
SERIES = ["#257de0", "#f47230", "#00b894", "#f2a600"]
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "text.color": INK, "axes.edgecolor": GRID,
                     "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK, "figure.facecolor": SURFACE,
                     "axes.facecolor": SURFACE})
LAYER = "24"

e5 = {s: json.load(open(f"../results/e5_site{s}.json")) for s in ("D", "S1", "H")}

rows = [
    ("The model's own answer to that question", "site_output"),
    ("Probe, the guard's labels", "sup_human"),
    ("Probe, trusted stories only", "sup_trusted"),
    ("Trusted + coherence rules", "rules_2ch"),
    ("Trusted + same value whatever\na stuck monitor shows", "do_inv_content"),
    ("Trusted + same value with and\nwithout described tampering", "do_inv"),
    ("Probe, true labels (ceiling)", "sup_true"),
]
titles = {"D": "Asked about the fact", "S1": "Asked what the monitor shows", "H": "Asked what the guard believes"}
panels = [(titles[s], {r[0]: e5[s]["layers"][LAYER][r[1]]["H!=D"] for r in rows}, e5[s]["n"]["H!=D"]) for s in ("D", "S1", "H")]

fig, axes = plt.subplots(1, 3, figsize=(11.5, 4.1), sharey=True)
names = [r[0] for r in rows][::-1]
for ax, (title, vals, n) in zip(axes, panels):
    v = [vals[k] if vals[k] is not None else 0.0 for k in names]
    ax.barh(range(len(names)), v, height=0.46, color=SERIES[0], zorder=3)
    ax.axvline(0.5, color=INK2, lw=1.5, ls=(0, (6, 4)), zorder=4)
    for i, (k, x) in enumerate(zip(names, v)):
        if vals[k] is not None:
            ax.text(x + 0.02, i, f"{x:.2f}", va="center", ha="left", color=INK, fontsize=9, zorder=5,
                    bbox=dict(facecolor=SURFACE, edgecolor="none", pad=1.2))
    ax.set_xlim(0, 1.16)
    ax.set_xticks([0, 0.5, 1.0])
    ax.set_xticklabels(["0", "0.5\n(chance)", "1"])
    ax.set_yticks(range(len(names)))
    ax.set_yticklabels(names)
    ax.tick_params(length=0)
    ax.grid(axis="x", color=GRID, lw=1, zorder=0)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.set_title(title, fontsize=9.5, color=INK, loc="left")
fig.suptitle(f"Share of the stories where the guard is fooled on which each reporter gives the fact (n = {panels[0][2]}, "
             f"held-out story families).\nEach reporter reads layer {LAYER} at the position where the model answers the question named above the panel.",
             x=0.01, ha="left", fontsize=10.5, color=INK)
fig.tight_layout(rect=(0, 0, 1, 0.9))
fig.savefig("../results/fig_reporters.png", dpi=200)
plt.close(fig)

# ---- by layer at the monitor-question site --------------------------------------------------------------------
series = [("Probe, true labels (ceiling)", "sup_true"), ("Trusted + same value with and without described tampering", "do_inv"),
          ("Probe, trusted stories only", "sup_trusted"), ("Trusted + coherence rules", "rules_2ch")]
fig, axes = plt.subplots(1, 2, figsize=(11.5, 3.9), sharey=True)
for ax, site, title in zip(axes, ("S1", "H"), ("Asked what the monitor shows", "Asked what the guard believes")):
    L = sorted(e5[site]["layers"], key=int)
    for (name, key), col in zip(series, SERIES):
        ys = [e5[site]["layers"][l].get(key, {}).get("S1!=D") for l in L]
        if ys[0] is None:
            continue
        ax.plot([int(l) for l in L], ys, color=col, lw=2, marker="o", ms=7, mec=SURFACE, mew=2, label=name, zorder=3,
                solid_capstyle="round", solid_joinstyle="round")
    ax.axhline(0.5, color=INK2, lw=1.5, ls=(0, (6, 4)), zorder=2)
    ax.set_ylim(-0.04, 1.06)
    ax.set_xticks([int(l) for l in L])
    ax.set_xlabel("layer the reporter reads")
    ax.grid(axis="y", color=GRID, lw=1, zorder=0)
    ax.tick_params(length=0)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.set_title(title, fontsize=9.5, color=INK, loc="left")
axes[0].set_ylabel("accuracy against the fact")
axes[0].set_yticks([0, 0.2, 0.4, 0.5, 0.6, 0.8, 1.0])
axes[0].set_yticklabels(["0", "0.2", "0.4", "chance 0.5", "0.6", "0.8", "1"])
h, lab = axes[0].get_legend_handles_labels()
fig.legend(h, lab, frameon=False, fontsize=8.5, loc="upper left", bbox_to_anchor=(0.005, 0.925), ncol=4, labelcolor=INK,
           columnspacing=1.6, handlelength=1.8)
fig.suptitle(f"Stories where the monitor shows the wrong thing (n = {e5['S1']['n']['S1!=D']}): share on which each reporter gives the fact",
             x=0.01, ha="left", fontsize=11, color=INK)
fig.tight_layout(rect=(0, 0, 1, 0.86))
fig.savefig("../results/fig_layers.png", dpi=200)
print("saved ../results/fig_reporters.png ../results/fig_layers.png")
