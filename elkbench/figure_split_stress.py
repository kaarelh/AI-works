"""Where splitting the believed cases stops working, on AIs it was not developed on.   python figure_split_stress.py figures/split_stress.png results/split_stress/*.json"""
import json, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D

INK, INK2, GRID, SURF = "#191919", "#666666", "#e6e6e6", "#ffffff"
NAMES = {"plain-plate-1-feedlater8000": ("plain, learned the hard wrong answer", "#f47230"), "partial-plate-1-expert": ("partial", "#00b894")}

if __name__ == "__main__":
    D = [json.load(open(f)) for f in sys.argv[2:]]; fig, A = plt.subplots(1, 4, figsize=(12, 3.7), facecolor=SURF, sharey=True)
    for ax, (dial, level) in zip(A, (("fooled", 2), ("fooled", 3), ("distractor", 2), ("distractor", 3))):
        for d in D:
            n = d["ai"][:-3]; P = [(r["value"], r["fooled"]) for r in d["rows"] if r["level"] == level and r["method"].startswith("split")  and r["dial"] == dial]
            if dial == "distractor": P = [(0, next(r["fooled"] for r in d["rows"] if r["level"] == level and r["method"].startswith("split")))] + P
            else: P = [(100 * x, y) for x, y in P]
            ax.plot(*zip(*sorted(P)), "-o", color=NAMES.get(n, ("", "#257de0"))[1], lw=1.8, ms=6, mec=SURF, mew=1, zorder=3)
        for s in ("top", "right", "left"): ax.spines[s].set_visible(False)
        ax.spines["bottom"].set_color(GRID); ax.tick_params(length=0, colors=INK2, labelsize=8.5); ax.grid(axis="y", color=GRID, lw=.8); ax.set_axisbelow(True); ax.set_ylim(.2, 1.03); ax.axhline(.5, color=INK2, lw=1, zorder=1)
        ax.set_title(f"Level {level}: " + ("fewer fooled cases" if dial == "fooled" else "a distractor"), fontsize=10.5, color=INK, loc="left")
        ax.set_xlabel("fooled share of the believed cases (%)" if dial == "fooled" else "size of the distractor", fontsize=9, color=INK2)
        if dial == "fooled": ax.invert_xaxis()
    A[0].set_ylabel("balanced accuracy where\nthe human says yes", fontsize=9, color=INK2); A[0].text(A[0].get_xlim()[0], .485, "repeats the human", fontsize=8, color=INK2, va="top")
    ln = lambda c, t: Line2D([], [], color=c, lw=1.8, marker="o", ms=6, mec=SURF, label=t)
    fig.legend(handles=[ln(c, t) for t, c in NAMES.values()] + [ln("#257de0", "four others that model the human well")], loc="lower center", ncol=3, fontsize=8.5, frameon=False, labelcolor=INK)
    fig.tight_layout(rect=(0, .07, 1, 1)); fig.savefig(sys.argv[1], dpi=200, facecolor=SURF)
