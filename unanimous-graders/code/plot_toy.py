"""python plot_toy.py out.png grid.jsonl : true quality over training, one panel per grader coverage"""
import json, sys
import numpy as np, matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
R = [json.loads(l) for l in open(sys.argv[2])]; cov = [0, 1, 2, 4]
S = [("mean", "best mean score", "#257de0"), ("min", "best worst-grader score", "#f47230"), ("all", "all pass, else skip (the proposal)", "#00b894")]
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "axes.spines.top": False, "axes.spines.right": False, "axes.edgecolor": "#c8c8c8", "xtick.color": "#666666", "ytick.color": "#666666"})
fig, ax = plt.subplots(1, 4, figsize=(11, 3.4), sharey=True)
for a, c in zip(ax, cov):
    a.axhline(0, color="#9c9c9c", lw=1, zorder=1); a.grid(axis="y", color="#ececec", lw=.8); a.set_axisbelow(True)
    for r, name, col in S:
        M = np.array([[m["gold"] - d["hist"][0]["gold"] for m in d["hist"]] for d in R if d["rule"] == r and d["coverage"] == c])
        if len(M) == 0: continue
        for row in M: a.plot(row, color=col, lw=.7, alpha=.3, zorder=2)
        a.plot(M.mean(0), color=col, lw=2, label=name, zorder=3)
    a.set_title({0: "No grader notices", 1: "1 of 5 graders notices", 2: "2 of 5 notice", 4: "4 of 5 notice"}[c], fontsize=9.5, color="#191919", loc="left"); a.set_xlabel("round of expert iteration", color="#666666")
ax[0].set_ylabel("change in true quality (base s.d.)", color="#666666")
h, l = ax[0].get_legend_handles_labels(); fig.legend(h, l, loc="upper left", ncol=3, frameon=False, bbox_to_anchor=(0.04, 0.9), fontsize=9)
fig.suptitle("Requiring every grader to pass beats averaging when some, but not most, graders notice an exploit", x=0.05, ha="left", fontsize=11.5, color="#191919")
fig.tight_layout(rect=(0, 0, 1, 0.87)); fig.savefig(sys.argv[1], dpi=200)
