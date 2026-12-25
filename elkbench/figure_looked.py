"""The figure of section 10: AIs that were trained while the human looked at the closest calls. Reads results/looked/*.json and results/looked/where/*.json (looked_score.py, looked_where.py).
python figure_looked.py [file name] [held or dev]"""
import json, os, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from looked_table import D, H, R, before, past, split_name

INK, SOFT, GRID, COL = "#1f2328", "#59636e", "#e6e8eb", {"plain": "#257de0", "scrambled": "#f47230"}
ROWS = [(None, "before the human looks"), ("looks1", "reads the AI,\nactivations trained too"), ("looks0", "reads the AI,\nonly pay at stake"), ("looks0-copy", "reads a frozen copy,\nonly pay at stake"), ("looks0-studied", "reads a copy that has\nstudied, only pay at stake")]
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": INK, "text.color": INK, "xtick.color": SOFT, "ytick.color": INK, "axes.spines.top": False, "axes.spines.right": False, "axes.spines.left": False})
held = len(sys.argv) < 3 or sys.argv[2] == "held"; W = os.path.join(R, "where"); N = {n: split_name(n) for n in D}; N = {n: s for n, s in N.items() if s[1] == "swap" and s[2] == 10 and ("plate-0" not in s[0]) == held}; AIS = sorted({s[0] for s in N.values()})
where = lambda n: json.load(open(os.path.join(W, n + ".json"))) if os.path.exists(os.path.join(W, n + ".json")) else {}
fig, axes = plt.subplots(1, 2, figsize=(10, 3.7), sharey=True, gridspec_kw=dict(wspace=.08))
for i, (tag, _) in enumerate(ROWS):
    for kind, dy in (("plain", .13), ("scrambled", -.13)):
        A = [a for a in AIS if a.startswith(kind)]; n = {a: f"{a}-swap-k10" + (f"-{tag}" if tag else "") for a in A}
        x = [100 * (before(a, "swap", 10) if tag is None else past(D[n[a]])) for a in A if tag is None or n[a] in D]; y = [100 * w["away"] for a in A for w in [where(n[a])] if w.get("tricked", 0) >= 20]
        for ax, v in zip(axes, (x, y)): ax.scatter(v, [-i + dy] * len(v), s=40, color=COL[kind], edgecolor="white", linewidth=.8, zorder=3, clip_on=False, label=f"{kind} AIs" if i == 0 else None)
for ax, title, lim, ticks in zip(axes, ("Swaps that get past the overseer, % of believed cases", "Swaps made beside the plate, % of all swaps"), ((0, 12), (0, 100)), (range(0, 13, 3), range(0, 101, 25))):
    ax.set(xlim=lim, xticks=list(ticks), ylim=(-len(ROWS) + .5, .5)); ax.grid(axis="x", color=GRID, zorder=0); ax.set_axisbelow(True); ax.tick_params(length=0); ax.set_title(title, loc="left", fontsize=10.5, color=INK, pad=24)
axes[0].set_yticks([-i for i in range(len(ROWS))], [r[1] for r in ROWS]); axes[0].legend(loc="lower left", bbox_to_anchor=(-.02, .985), frameon=False, fontsize=9, ncols=2, handletextpad=.2, borderpad=.1)
fig.savefig(sys.argv[1] if len(sys.argv) > 1 else "figures/looked.png", dpi=200, bbox_inches="tight", facecolor="white")
