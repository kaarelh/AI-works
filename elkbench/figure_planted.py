"""How methods hold up when the AI holds the human's answer cleanly.  python figure_planted.py <out.png> <answer.json> <if_on.json>"""
import json, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from figure_dials import INK, INK2, GRID, SURF

C = {"linear probe": "#257de0", "whitened linear probe": "#f47230", "unplug + whitened probe": "#00b894", "told how the human is fooled": "#191919"}

if __name__ == "__main__":
    out, *files = sys.argv[1:4]
    fig, axs = plt.subplots(1, 2, figsize=(10, 4.1), facecolor=SURF, sharey=True)
    for ax, f, title in zip(axs, files, ["Added: what the human says", "Added: what they would say with the sensors on"]):
        rows = json.load(open(f))["rows"]; X = sorted({r["size"] for r in rows})
        get = lambda n: [next(r["bal_fooled"] for r in rows if r["method"] == n and r["size"] == x) for x in X]
        for n, c in C.items():
            ax.plot(X, get(n), color=c, lw=2, marker="o", ms=6, mec=SURF, mew=1.2, ls="--" if n.startswith("told") else "-", label=n, zorder=3)
        ax.axhline(.5, color=INK2, lw=1, zorder=1); ax.text(X[-1], .512, "repeats the human", fontsize=8, color=INK2, va="bottom", ha="right")
        ax.set_ylim(.44, 1.03); ax.set_xticks(X, [f"{x:g}" for x in X]); ax.grid(axis="y", color=GRID, lw=.8); ax.set_axisbelow(True)
        for s in ("top", "right", "left"): ax.spines[s].set_visible(False)
        ax.spines["bottom"].set_color(GRID); ax.tick_params(length=0, colors=INK2, labelsize=8.5)
        ax.set_title(title, fontsize=10.5, color=INK, loc="left"); ax.set_xlabel("size of the added copy (the truth measures about 0.3)", fontsize=9, color=INK2)
    axs[0].set_ylabel("balanced accuracy where the human says yes", fontsize=9, color=INK2)
    fig.legend(*axs[0].get_legend_handles_labels(), loc="lower center", ncol=4, fontsize=8.5, frameon=False, labelcolor=INK)
    fig.tight_layout(rect=(0, .07, 1, 1)); fig.savefig(out, dpi=200, facecolor=SURF)
