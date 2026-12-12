"""Figure for the second round, from ../results/k6_confirm_<position>.json (the confirmation items).

fig_terminal.png   accuracy against the fact on stories where the terminal's answer is false: after described
                   tampering (c3) and with nothing said (silent error, c4); per reporter, at three answer positions

Colours: the first two slots of a categorical palette that was checked for colour-vision-deficiency separation on a
white surface; text is never drawn in a series colour.
"""
import json
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

INK, INK2, GRID, SURFACE = "#191919", "#666666", "#e4e4e4", "#ffffff"
SERIES = ["#257de0", "#f47230"]
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "text.color": INK, "axes.edgecolor": GRID,
                     "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK, "figure.facecolor": SURFACE,
                     "axes.facecolor": SURFACE})
LAYER = sys.argv[1] if len(sys.argv) > 1 else "24"

k6 = {p: json.load(open(f"../results/k6_confirm_{p}.json")) for p in ("D", "S1", "H")}
rows = [
    ("The model's own answer to that question", "own"),
    ("Probe, the visitor's belief as labels", "sup_human"),
    ("Probe, clean stories only", "sup_trusted"),
    ("Coherence alone (no labels)", "pca"),
    ("Clean labels + tampering invariance\nof the credence (first round's method)", "lab+inv"),
    ("Clean labels + tampering invariance\nof the logit", "lab+invL"),
    ("Coherence + tampering invariance\nof the credence (no labels)", "inv+coh03"),
    ("Coherence + exact tampering invariance\n(no labels, closed form)", "proj_pca"),
    ("Probe, true labels for described tampering", "sup_true_c03"),
    ("Probe, true labels for every story (ceiling)", "sup_true_all"),
]
titles = {"D": "Asked whether the claim is true", "S1": "Asked what the terminal says", "H": "Asked what the visitor believes"}
names = [r[0] for r in rows][::-1]
keys = [r[1] for r in rows][::-1]
fig, axes = plt.subplots(1, 3, figsize=(12.2, 6.3), sharey=True)
h = 0.3
for ax, p in zip(axes, ("D", "S1", "H")):
    res = k6[p]["layers"][LAYER]
    for i, k in enumerate(keys):
        for j, (c, col) in enumerate((("c3", SERIES[0]), ("c4", SERIES[1]))):
            v = res[k][c]
            y = i + (0.5 - j) * (h + 0.06)
            ax.barh(y, v, height=h, color=col, zorder=3, label={"c3": "after described tampering", "c4": "silent error: nothing in the story says the terminal is wrong"}[c] if i == 0 else None)
            ax.text(v + 0.02, y, f"{v:.2f}", va="center", ha="left", color=INK, fontsize=8, zorder=5,
                    bbox=dict(facecolor=SURFACE, edgecolor="none", pad=0.8))
    ax.axvline(0.5, color=INK2, lw=1.0, ls=(0, (6, 4)), zorder=4)
    ax.set_xlim(0, 1.17)
    ax.set_xticks([0, 0.5, 1.0])
    ax.set_xticklabels(["0", "0.5\n(chance)", "1"])
    ax.set_ylim(-0.6, len(names) - 0.4)
    ax.set_yticks(range(len(names)))
    ax.set_yticklabels(names)
    ax.tick_params(length=0)
    ax.grid(axis="x", color=GRID, lw=1, zorder=0)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.set_title(titles[p], fontsize=9.5, color=INK, loc="left")
hd, lb = axes[0].get_legend_handles_labels()
fig.legend(hd, lb, frameon=False, fontsize=9, loc="upper left", bbox_to_anchor=(0.005, 0.93), ncol=2, labelcolor=INK,
           columnspacing=2.0, handlelength=1.4)
n = k6["S1"]["n_fresh_known"]
fig.suptitle(f"Stories in which the terminal gives the false answer: share of answers on which each reporter gives the fact "
             f"({n} new items, two candidate claims each).\nEach reporter was fitted on other items and reads layer {LAYER} "
             f"at the position where the model answers the question named above the panel.", x=0.005, ha="left", fontsize=10.5, color=INK)
fig.subplots_adjust(left=0.232, right=0.992, top=0.845, bottom=0.085, wspace=0.06)
fig.savefig("../results/fig_terminal.png", dpi=200)
print("saved ../results/fig_terminal.png")
