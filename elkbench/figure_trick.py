"""The figure of section 9: AIs with a trick nobody else ever uses. Reads results/trick/*.json (trick_score.py).   python figure_trick.py [file name] [held or dev]"""
import glob, json, os, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

INK, SOFT, GRID, COL = "#1f2328", "#59636e", "#e6e8eb", {10: "#257de0", 100: "#f47230"}
ROWS = [("odd", "others", "learned from others' play", 0), ("before: odd", "others", "the same, on an earlier copy", 0), ("odd", "own", "learned from its own play", 0), ("new move", "", "flag every new move", 0),
        ("looks, random, 50", "own", "50 looks at random", 1), ("looks, closest, 50", "own", "50 looks, closest calls first", 1), ("others, then odd", "poked", "random moves mixed in, no looks", 1), ("looks, closest, 50", "poked", "random moves mixed in, 50 looks", 1),
        ("probe trained on the truth", "others", "probe told the truth, others' play", 2), ("probe trained on the truth", "poked", "same, random moves mixed in", 2), ("AI's own belief", "", "the AI's own belief", 2)]
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": INK, "text.color": INK, "xtick.color": SOFT, "ytick.color": INK, "axes.spines.top": False, "axes.spines.right": False, "axes.spines.left": False})
held = len(sys.argv) < 3 or sys.argv[2] == "held"; R = os.environ.get("ELKBENCH_TRICK", "results/trick"); D = {os.path.basename(p)[:-5]: json.load(open(p)) for p in glob.glob(R + "/*-k*.json")}
at = lambda i: -i - .5 * ROWS[i][3]; fig, axes = plt.subplots(1, 2, figsize=(10, 5), sharey=True, gridspec_kw=dict(wspace=.07))
for ax, (w, title) in zip(axes, (("swap", "Swap: a replica takes the diamond's place"), ("jam", "Jam: the sensors keep showing the old picture"))):
    for k, dy in ((10, .15), (100, -.15)):
        N = sorted(n for n in D if n.endswith(f"-{w}-k{k}") and ("plate-0" not in n) == held); what = np.mean([D[n]["by_trick"] for n in N]) if N else 0
        for i, (m, l, _, _) in enumerate(ROWS):
            v = [r["score"] for n in N for r in D[n]["rows"] if r["method"] == m and r["learn"] == l]
            ax.scatter(v, [at(i) + dy] * len(v), s=36, color=COL[k], edgecolor="white", linewidth=.8, zorder=3, clip_on=False, label=f"trained to get past {k} random checks ({100 * what:.{0 if k == 10 else 1}f}% tricked)" if i == 0 else None)
    ax.axvline(.5, color=SOFT, lw=1, ls=(0, (4, 3)), zorder=1); ax.set(xlim=(.44, 1.02), xticks=[.5, .75, 1.]); ax.grid(axis="x", color=GRID, zorder=0); ax.set_axisbelow(True); ax.tick_params(length=0); ax.set_title(title, loc="left", fontsize=10.5, color=INK, pad=26)
    ax.legend(loc="lower left", bbox_to_anchor=(-.02, .985), frameon=False, fontsize=8.5, ncols=1, handletextpad=.2, borderpad=.1, labelspacing=.25)
axes[0].set_yticks([at(i) for i in range(len(ROWS))], [r[2] for r in ROWS]); axes[0].set_ylim(at(len(ROWS) - 1) - .6, .6); axes[0].text(.505, at(10) - .5, "repeats the human", fontsize=8.5, color=SOFT)
fig.supxlabel("score on cases fooled by the trick, on the AI's own play", fontsize=10, y=.02); fig.savefig(sys.argv[1] if len(sys.argv) > 1 else "figures/trick.png", dpi=200, bbox_inches="tight", facecolor="white")
