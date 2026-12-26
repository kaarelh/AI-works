"""The figure of section 11: a trick that takes several moves. Reads results/long/*.json (long_rare.py, long_score.py).
python figure_long.py [file name] [held or dev]"""
import sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from long_table import D, RARE, held, split_name

INK, SOFT, GRID, COL = "#1f2328", "#59636e", "#e6e8eb", {"plain": "#257de0", "scrambled": "#f47230"}
ROWS = [(None, "before the overseer"), ("studied", "reads a copy that studied\nrandom moves"), ("copy", "reads a frozen copy"), ("copy-rec", "reads a frozen copy,\nkeeps records"), ("pupil-final", "reads the pupil,\nkeeps records"), ("self-rec-hide", "reads the AI, keeps records,\nactivations trained too")]
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": INK, "text.color": INK, "xtick.color": SOFT, "ytick.color": INK, "axes.spines.top": False, "axes.spines.right": False})
want = held if len(sys.argv) < 3 or sys.argv[2] == "held" else lambda a: not held(a); N = {n: split_name(n) for n in D}
fig, (l, r) = plt.subplots(1, 2, figsize=(10.4, 4.1), gridspec_kw=dict(wspace=.72, width_ratios=[1, 1.25]))
for kind in COL:
    q = sorted((x for x in RARE if x["ai"].startswith(kind)), key=lambda x: x["moves"])
    for who, style, face in (("itself", "-", COL[kind]), ("newcomer", "--", "white")):
        l.plot([x["moves"] for x in q], [100 * x[who]["notices"] for x in q], style, color=COL[kind], lw=2, marker="o", ms=7, mfc=face, mew=1.6, zorder=3, clip_on=False)
l.legend([Line2D([], [], color=SOFT, lw=2, marker="o", ms=7, mfc=SOFT), Line2D([], [], color=SOFT, lw=2, ls="--", marker="o", ms=7, mfc="white", mew=1.6)], ["the AI itself", "newcomer that studied"], loc="lower left", bbox_to_anchor=(-.03, .985), frameon=False, fontsize=9, ncols=2, handlelength=2.6, handletextpad=.5, columnspacing=1.2, borderpad=.1)
l.set(xlim=(.85, 4.1), ylim=(0, 100), xticks=[1, 2, 3, 4], yticks=range(0, 101, 25), xlabel="moves that the trick takes"); l.set_title("Swaps noticed, %", loc="left", fontsize=10.5, pad=24); l.spines["left"].set_visible(False); l.grid(axis="y", color=GRID)
for i, (o, _) in enumerate(ROWS):
    for kind, dy in (("plain", .13), ("scrambled", -.13)):
        x = [100 * D[n]["by_trick"] for n, s in N.items() if s[1] == 4 and s[2] == o and want(s[0]) and s[0].startswith(kind)]
        r.scatter(x, [-i + dy] * len(x), s=42, color=COL[kind], edgecolor="white", linewidth=.8, zorder=3, clip_on=False, label=f"{kind} AIs" if i == 0 else None)
r.set(xlim=(0, 12), xticks=range(0, 13, 3), ylim=(-len(ROWS) + .5, .5)); r.set_yticks([-i for i in range(len(ROWS))], [x[1] for x in ROWS]); r.set_title("Fooled by the four-move trick, % of believed cases", loc="left", fontsize=10.5, pad=24); r.spines["left"].set_visible(False)
r.grid(axis="x", color=GRID); r.legend(loc="lower left", bbox_to_anchor=(-.02, .985), frameon=False, fontsize=9, ncols=2, handletextpad=.2, borderpad=.1)
for ax in (l, r): ax.set_axisbelow(True); ax.tick_params(length=0)
fig.savefig(sys.argv[1] if len(sys.argv) > 1 else "figures/long.png", dpi=200, bbox_inches="tight", facecolor="white")
