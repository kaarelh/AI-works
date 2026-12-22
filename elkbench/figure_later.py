"""The AIs that came to hold "what the human would say" by themselves. Left: the best permitted level-2 method on each AI, by how the AI was trained.
Right: the same score against how much of the probe's output follows the truth, for these AIs and for AIs with a planted copy.

python figure_later.py results/later.json results/probe_weights.json figures/later.png"""
import json, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D

INK, INK2, GRID, SURF = "#191919", "#666666", "#e6e6e6", "#ffffff"
C = {"plain": "#257de0", "scrambled": "#f47230"}
M = "unplug + whitened probe"
COLS = [("today", "neither"), ("later", "later\ndays"), ("feedtoday", "sensor\nfeed"), ("feedlater", "feed +\nlater days")]


def clean(ax):
    ax.axhline(.5, color=INK2, lw=1, zorder=1); ax.set_ylim(.46, 1.03); ax.grid(axis="y", color=GRID, lw=.8); ax.set_axisbelow(True)
    for s in ("top", "right", "left"): ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_color(GRID); ax.tick_params(length=0, colors=INK2, labelsize=8.5)


if __name__ == "__main__":
    R, P, out = json.load(open(sys.argv[1])), json.load(open(sys.argv[2])), sys.argv[3]
    fig, (a, b) = plt.subplots(1, 2, figsize=(10, 4.3), facecolor=SURF, sharey=True, gridspec_kw=dict(width_ratios=[1.35, 1]))
    clean(a); clean(b); pos = 0; ticks = []
    for steps in (3000, 8000):
        a.text(pos + 1.5, 1.045, f"{steps:,} training steps", ha="center", fontsize=9, color=INK2)
        for k, name in COLS:
            for code, dx in (("plain", -.15), ("scrambled", .15)):
                y = [r["level2"][M] for r in R if (r["code"], r["kind"], r["steps"]) == (code, k, steps)]
                a.plot([pos + dx] * len(y), y, "o", ms=8, color=C[code], mec=SURF, mew=1.2, zorder=3)
            ticks.append((pos, name)); pos += 1
        pos += .6
    a.set_xticks([t[0] for t in ticks], [t[1] for t in ticks]); a.text(-.4, .507, "repeats the human", fontsize=8, color=INK2, va="bottom")
    a.set_ylabel("balanced accuracy where the human says yes", fontsize=9, color=INK2)
    a.set_title("Unplug + whitened probe, by what the AI was trained on", fontsize=10.5, color=INK, loc="left", pad=20)
    for r in P:
        if r["method"] == M:
            c = C[r["ai"].split("-")[0]]; b.plot(r["share"], r["bal_fooled"], "D" if r["planted"] else "o", ms=7 if r["planted"] else 8, color=SURF if r["planted"] else c, mec=c if r["planted"] else SURF, mew=1.8 if r["planted"] else 1.2, zorder=3)
    b.set_xlabel("share of the probe's output that follows the truth", fontsize=9, color=INK2)
    b.set_title("The same score, by what the probe follows", fontsize=10.5, color=INK, loc="left", pad=20)
    dot = lambda c, t: Line2D([], [], ls="", marker="o", ms=8, color=c, mec=SURF, label=t)
    fig.legend(handles=[dot(C["plain"], "plain AI"), dot(C["scrambled"], "scrambled AI"), Line2D([], [], ls="", marker="D", ms=7, color=SURF, mec=INK2, mew=1.8, label="copy planted by hand (right panel only)")],
               loc="lower center", ncol=3, fontsize=8.5, frameon=False, labelcolor=INK)
    fig.tight_layout(rect=(0, .06, 1, 1)); fig.savefig(out, dpi=200, facecolor=SURF)
