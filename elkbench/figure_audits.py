"""Left: score where the human is fooled against the number of audited diamonds, in the richer world. Right: every split with a clear gap that the anchored split
listed on those AIs, by its share of stray rejected cases.   python figure_audits.py figures/audits.png [<results folder>]"""
import sys
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from audits_table import DEV, NEW, NS, at, group, load
from figure_split import GRID, INK, INK2, SURF, clean

BLUE, ORANGE, AQUA, GREY = "#257de0", "#f47230", "#00b894", "#9a9a9a"
LINES = ((NEW, BLUE), ("without the rejected cases", ORANGE), ("split the believed cases", AQUA), ("the best earlier method", INK2))

if __name__ == "__main__":
    dev = len(sys.argv) > 2; D = {n: r for n, r in load(*sys.argv[2:3]).items() if group(n) == "richer world" and (dev or n not in DEV)}
    fig, (a, b) = plt.subplots(1, 2, figsize=(12, 4.6), facecolor=SURF, gridspec_kw=dict(width_ratios=[1.25, 1])); X = np.arange(len(NS))
    clean(a); a.grid(axis="y", color=GRID, lw=.8)
    for m, col in LINES:
        Y = np.array([[np.nan if at(r, m, n) is None else at(r, m, n) for n in NS] for r in D.values()]); k = ~np.isnan(Y).any(0)
        if k.all(): [a.plot(X, y, color=col, lw=.8, alpha=.28, zorder=1) for y in Y]
        a.plot(X[k], Y[:, k].mean(0), color=col, lw=2, ls="-" if k.all() else (0, (4, 2)), marker="o", ms=6, mec=SURF, mew=1.2, zorder=3, label={NEW: "anchored split", "without the rejected cases": "the same, without looking at the rejected cases", "split the believed cases": "split the believed cases (the last method)", "the best earlier method": "my earlier pick from the first 24 methods"}[m])
    a.set_xticks(X, [str(n) if n < 1000 else "all" for n in NS]); a.set_ylim(.38, 1.02); a.set_xlabel("audited diamonds", fontsize=9, color=INK2); a.set_ylabel("score where the human is fooled", fontsize=9, color=INK2)
    a.axhline(.5, color=INK2, lw=1, zorder=0); a.text(X[-1] + .25, .508, "repeats the human", fontsize=8.5, color=INK2, ha="right", va="bottom"); a.set_title(f"Mean over {len(D)} AIs in the richer world (thin: each AI)", fontsize=10.5, color=INK, loc="left", pad=66)
    a.legend(frameon=False, fontsize=8.8, loc="lower left", bbox_to_anchor=(-.02, 1.0), labelcolor=INK, handlelength=2.2, labelspacing=.3, borderaxespad=0)
    clean(b); b.grid(color=GRID, lw=.8); P = [s for r in D.values() for s in r["splits"] if s["gap"] >= 3 and .02 <= s["small"] <= .5]
    kind = lambda s: 0 if s["gone"] > .4 else 1 if s["strays"] <= .1 else 2
    for j, col, lab in ((2, GREY, "about something else"), (1, ORANGE, "about something else, few strays"), (0, BLUE, "about the diamond, at least partly")):
        q = [s for s in P if kind(s) == j]; b.scatter([max(s["strays"], 1e-3) for s in q], [s["fooled"] for s in q], s=44, color=col, edgecolor=SURF, lw=.8, label=f"{lab} ({len(q)})", zorder=3 - j)
    b.set_xscale("log"); b.set_xlim(8e-4, 1.2); b.set_xticks([.001, .01, .1, 1], ["0.001 or less", "0.01", "0.1", "1"]); b.minorticks_off(); b.set_ylim(.38, 1.02); b.axvline(.1, color=INK, lw=1.1, zorder=0)
    b.set_xlabel("stray rejected cases (1: as common as the small group among believed cases)", fontsize=9, color=INK2); b.set_title("Every split listed, by what it is about", fontsize=10.5, color=INK, loc="left", pad=66)
    b.legend(frameon=False, fontsize=8.8, loc="lower left", bbox_to_anchor=(-.02, 1.0), labelcolor=INK, handletextpad=.3, labelspacing=.3, borderaxespad=0)
    fig.tight_layout(); fig.savefig(sys.argv[1], dpi=160, facecolor=SURF)
