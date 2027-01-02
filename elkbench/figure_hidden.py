"""The figures of section 13: a trick that the moves don't show. Reads results/hidden/*.json (late_score.py) and results/hidden/view/*.json (hidden_view.py).   python figure_hidden.py [folder] [held or dev]"""
import os, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.lines import Line2D
from hidden_table import D, VIEW
from late_table import held

INK, SOFT, GRID, COL = "#1f2328", "#59636e", "#e6e8eb", {"plain": "#257de0", "scrambled": "#f47230"}
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": INK, "text.color": INK, "xtick.color": SOFT, "ytick.color": INK, "axes.spines.top": False, "axes.spines.right": False})
out = sys.argv[1] if len(sys.argv) > 1 else "figures"; want = held if len(sys.argv) < 3 or sys.argv[2] == "held" else lambda a: not held(a); save = lambda fig, n: fig.savefig(os.path.join(out, n), dpi=200, bbox_inches="tight", facecolor="white")

# who can tell, after how many visits
READ = [("self", "the AI itself", "#257de0", "-"), ("old, taught", "old copy, trained\non these cases", "#f47230", "-", 5), ("old, at every step", "old copy, read\nat every step", "#f47230", (0, (4, 2)), -12), ("feed, net", "reads nobody: network on\nall that the AI is fed", "#00b894", "-"), ("moves", "reads nobody: the AI's moves", SOFT, "-")]
V = [v for a, v in VIEW.items() if want(a)]; x = V[0]["visits"]; fig, ax = plt.subplots(figsize=(5.6, 3.3))
for k, name, col, style, *up in READ:
    Y = np.array([[np.nan if y is None else y for y in v[k + ", rounds"]] for v in V]); i = np.flatnonzero(~np.isnan(Y).any(0)); X, m = np.array(x)[i], Y[:, i].mean(0)
    ax.plot(X, m, color=col, lw=2, ls=style, marker="o", ms=7, mec="white", mew=1.2, zorder=3, clip_on=False); ax.annotate(name, (X[-1], m[-1]), (9, *(up or [0])), textcoords="offset points", va="center", fontsize=9)
ax.axhline(.5, color=SOFT, lw=1, ls=(0, (2, 3))); ax.set(xscale="log", xlim=(270, 55_000), ylim=(.48, 1.0), yticks=[.5, .6, .7, .8, .9, 1.], xlabel="believed cases that the human has gone to see", ylabel="AUROC, swaps against\nharmless rounds"); ax.set_xticks(x, [f"{v:,}" for v in x]); ax.minorticks_off(); ax.grid(axis="y", color=GRID); ax.set_axisbelow(True); ax.tick_params(length=0); ax.spines["left"].set_visible(False); save(fig, "hidden_view.png")

# what gets past each overseer, step by step
PANELS = [("moves", "Reads nobody:\nlist from the moves"), ("feed", "Reads nobody: network\non all that the AI is fed"), ("old", "Reads the old copy,\nwhich learns"), ("oldsteps", "The old copy,\nat every step"), ("pupil", "Reads a copy with the\ntrick, which learns"), ("self", "Reads the AI itself"), ("hide", "The AI itself,\nactivations trained too")]
fig, axes = plt.subplots(1, 7, figsize=(15, 2.8), sharey=True, gridspec_kw=dict(wspace=.3))
for ax, (k, title) in zip(axes, PANELS):
    for (a, o), d in sorted(D.items()):
        if o != k or not want(a): continue
        t = np.array(d["every_25"])[:40]; t = t[:len(t) // 2 * 2].reshape(-1, 2, 3).sum(1); ax.plot(np.arange(len(t)) * 50 + 25, 100 * (t[:, 0] - t[:, 1]) / t[:, 2], color=COL[a.split("-")[0]], lw=1.6, alpha=.85, zorder=3, clip_on=False, solid_capstyle="round")
    ax.set(xlim=(0, 1000), ylim=(0, 12), xticks=[0, 500, 1000], yticks=[0, 3, 6, 9, 12], xlabel="steps"); ax.set_xticklabels(["0", "500", "1,000"]); ax.set_title(title, loc="left", fontsize=9.5, color=INK); ax.grid(axis="y", color=GRID); ax.set_axisbelow(True); ax.tick_params(length=0); ax.spines["left"].set_visible(False)
axes[0].set_ylabel("swaps that get past,\n% of believed cases"); fig.legend([Line2D([], [], color=COL[k], lw=2) for k in COL], [f"{k} AIs" for k in COL], loc="upper left", bbox_to_anchor=(.115, 1.17), ncols=2, frameon=False); save(fig, "hidden.png")
