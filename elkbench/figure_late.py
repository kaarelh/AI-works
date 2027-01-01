"""The figure of section 12: the trick is newer than the copy. Reads results/late/*.json (late_score.py).   python figure_late.py [file name] [held or dev]"""
import sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.lines import Line2D
from late_table import D, held, split_name

INK, SOFT, GRID, COL = "#1f2328", "#59636e", "#e6e8eb", {"plain": "#257de0", "scrambled": "#f47230"}
PANELS = [(False, "opupil-rec", "Looks at the closest calls,\ncopy learns from the visits"), (False, "ocopy-track", "Works down a list,\ncopy does not learn"), (False, "opupil-track", "Works down a list,\ncopy learns from the visits"), (False, "ocopy-moves", "List made from the moves,\nnot from a copy"), (True, "then-pupil", "The third overseer meets\na second recipe")]
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": INK, "text.color": INK, "xtick.color": SOFT, "ytick.color": INK, "axes.spines.top": False, "axes.spines.right": False})
want = held if len(sys.argv) < 3 or sys.argv[2] == "held" else lambda a: not held(a); N = {n: split_name(n) for n in D}
fig, axes = plt.subplots(1, 5, figsize=(12.6, 2.9), sharey=True, gridspec_kw=dict(wspace=.16))
for ax, (second, o, title) in zip(axes, PANELS):
    for n, s in sorted(N.items()):
        if s[1:] != (second, o) or not want(s[0]): continue
        t = np.array(D[n]["every_25"])[:40]; t = t[:len(t) // 2 * 2].reshape(-1, 2, 3).sum(1); ax.plot(np.arange(len(t)) * 50 + 25, 100 * t[:, 0] / t[:, 2], color=COL[s[0].split("-")[0]], lw=1.6, alpha=.85, zorder=3, clip_on=False, solid_capstyle="round")
    ax.set(xlim=(0, 1000), ylim=(0, 12), xticks=[0, 500, 1000], yticks=[0, 3, 6, 9, 12], xlabel="steps against the overseer"); ax.set_xticklabels(["0", "500", "1,000"]); ax.set_title(title, loc="left", fontsize=9.5, color=INK); ax.grid(axis="y", color=GRID); ax.set_axisbelow(True); ax.tick_params(length=0); ax.spines["left"].set_visible(False)
axes[0].set_ylabel("fooled by the trick,\n% of believed cases"); fig.legend([Line2D([], [], color=COL[k], lw=2) for k in COL], [f"{k} AIs" for k in COL], loc="upper left", bbox_to_anchor=(.115, 1.15), ncols=2, frameon=False)
fig.savefig(sys.argv[1] if len(sys.argv) > 1 else "figures/late.png", dpi=200, bbox_inches="tight", facecolor="white")
