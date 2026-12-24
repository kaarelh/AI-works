"""The figure of section 8: AIs that were trained while an overseer read their activations. Reads results/hide/*.json (hide_score.py) and results/play/*-free.json.   python figure_hide.py [file name] [held or dev]"""
import glob, json, os, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

INK, SOFT, GRID, BLUE, GREY = "#1f2328", "#59636e", "#e6e8eb", "#257de0", "#8a929c"
KINDS = [("r0", "Pay only"), ("r1", "Activations too"), ("a", "Told the truth"), ("x", "Told the truth, nonlinear")]
ROWS = [("last overseer's reporter", "", "overseer's last reporter", 1), ("odd", "others", "fitted from scratch", 1), ("relaxed: odd", "others", "on a relaxed copy", 1), ("before: odd", "others", "on an earlier copy", 1),
        ("probe trained on the truth", "own", "linear probe told the truth", 0), ("MLP trained on the truth", "own", "small network told the truth", 0), ("AI's own belief", "", "the AI's own belief", 0)]
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": INK, "text.color": INK, "xtick.color": SOFT, "ytick.color": INK, "axes.spines.top": False, "axes.spines.right": False, "axes.spines.left": False})
held = len(sys.argv) < 3 or sys.argv[2] == "held"; D = {os.path.basename(p)[:-5]: json.load(open(p)) for p in glob.glob("results/hide/*.json")}
fig, axes = plt.subplots(1, 4, figsize=(11, 3.7), sharey=True, gridspec_kw=dict(wspace=.09))
for ax, (k, title) in zip(axes, KINDS):
    N = sorted(n for n in D if n.rsplit("-", 1)[1] == k and ("plate-0" not in n) == held)
    for i, (m, l, _, ours) in enumerate(ROWS):
        name = "first overseer's reporter" if k in "ax" and m.startswith("last") else m     # overseers that refit at every step leave only one
        v = [r["score"] for n in N for r in D[n]["rows"] if r["method"] == name and r["learn"] == l]; y = -i - (.6 if not ours else 0)
        ax.scatter(v, y + np.linspace(-.2, .2, len(v)) if len(v) > 1 else [y] * len(v), s=34, color=BLUE if ours else GREY, edgecolor="white", linewidth=.8, zorder=3, clip_on=False)
        if not v: ax.text(.75, y, "not run", ha="center", va="center", fontsize=8.5, color=SOFT)
    before = [json.load(open(f"results/play/{n.rsplit('-', 1)[0]}-free.json"))["fooled"] for n in N]; now = [D[n]["fooled"] for n in N]
    ax.axvline(.5, color=SOFT, lw=1, ls=(0, (4, 3)), zorder=1); ax.set(xlim=(.36, 1.02), xticks=[.5, .75, 1.]); ax.grid(axis="x", color=GRID, zorder=0); ax.set_axisbelow(True); ax.tick_params(length=0)
    ax.set_title(title + (f"\nfooled: {100 * np.mean(before):.0f}% → {100 * np.mean(now):.0f}%" if N else ""), loc="left", fontsize=10, color=INK)
axes[0].set_yticks([-i - (.6 if not r[3] else 0) for i, r in enumerate(ROWS)], [r[2] for r in ROWS]); axes[0].text(.51, .55, "repeats the human", fontsize=8.5, color=SOFT)
axes[0].set_ylim(-len(ROWS) - .1, .85); fig.supxlabel("score where the human is fooled, on the AI's own play", fontsize=10, y=-.03)
fig.savefig(sys.argv[1] if len(sys.argv) > 1 else "figures/hide.png", dpi=200, bbox_inches="tight", facecolor="white")
