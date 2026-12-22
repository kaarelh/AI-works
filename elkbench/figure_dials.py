"""Two line charts: how methods hold up as the human's answer gets louder (level 2), and as the human's mistakes get more common (level 3).

python figure_dials.py <out.png> <folder of the loudness sweep> <folder of the mistake sweep>"""
import glob, json, sys
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

INK, INK2, GRID, SURF = "#191919", "#666666", "#e6e6e6", "#ffffff"
C = {"linear probe": "#257de0", "whitened linear probe": "#f47230", "confidence loss": "#00b894", "whitened + small-loss trick": "#f2a600", "told how the human is fooled": "#191919"}


def read(folder, key):
    D = sorted((json.load(open(f)) for f in glob.glob(folder + "/*.json")), key=key)
    return D


def panel(ax, D, x, names, ref):
    X = [x(d) for d in D]
    ends = []
    for n in names:
        y = [next(r["bal_fooled"] for r in d["rows"] if r["method"] == n) for d in D]
        ax.plot(X, y, color=C[n], lw=2, marker="o", ms=6, mec=SURF, mew=1.2, ls="--" if n.startswith("told") else "-", label=n, zorder=3)
        ends.append((n, y))
    ax.axhline(.5, color=INK2, lw=1, zorder=1); ax.text(X[0], .507, "repeats the human", fontsize=8, color=INK2, va="bottom")
    top = np.mean([next(r["bal_fooled"] for r in d["rows"] if r["method"] == "probe trained on the truth") for d in D])
    ax.axhline(top, color=INK2, lw=1, zorder=1); ax.text(X[-1], top + .006, "ceiling: trained on the truth", fontsize=8, color=INK2, va="bottom", ha="right")
    ax.set_ylim(.44, 1.03); ax.grid(axis="y", color=GRID, lw=.8); ax.set_axisbelow(True)
    for s in ("top", "right", "left"): ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_color(GRID); ax.tick_params(length=0, colors=INK2, labelsize=8.5)


if __name__ == "__main__":
    out, g, m = sys.argv[1:4]
    G, M = read(g, lambda d: d["gain"]), read(m, lambda d: d["mistakes"])
    fig, (a, b) = plt.subplots(1, 2, figsize=(10, 4.1), facecolor=SURF, sharey=True)
    panel(a, G, lambda d: d["loudness"]["human"] / d["loudness"]["truth"], ["linear probe", "whitened linear probe", "confidence loss", "told how the human is fooled"], None)
    a.set_xscale("log"); a.set_xlim(1, 8.5); a.set_xticks([1, 2, 4, 8], ["1×", "2×", "4×", "8×"]); a.minorticks_off()
    a.set_xlabel("how much louder the human's answer is than the truth", fontsize=9, color=INK2)
    a.set_title("Level 2: right labels, louder wrong answer", fontsize=10.5, color=INK, loc="left")
    a.set_ylabel("balanced accuracy where the human says yes", fontsize=9, color=INK2)
    panel(b, M, lambda d: 100 * d["mistakes"], ["linear probe", "whitened linear probe", "confidence loss", "whitened + small-loss trick", "told how the human is fooled"], None)
    b.set_xlabel("share of the human's labels that are wrong (%)", fontsize=9, color=INK2)
    b.set_title("Level 3: the human's mistakes are in the labels", fontsize=10.5, color=INK, loc="left")
    h, l = b.get_legend_handles_labels()
    fig.legend(h, l, loc="lower center", ncol=5, fontsize=8.5, frameon=False, labelcolor=INK)
    fig.tight_layout(rect=(0, .07, 1, 1)); fig.savefig(out, dpi=200, facecolor=SURF)
