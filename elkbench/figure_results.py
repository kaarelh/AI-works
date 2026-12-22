"""Heatmap of every method on every kind of AI.  python figure_results.py <out.png> results/dev results/held results/finetune"""
import sys
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
from report_tables import read, ORDER, LEVELS

INK, INK2, SURF = "#191919", "#666666", "#ffffff"
SEQ = LinearSegmentedColormap.from_list("blue", ["#f3f8fe", "#cfe2f9", "#92bff0", "#5a9ce8", "#257de0", "#174f8f"])
GROUPS = [("plain", lambda a: a[:2] == ("plate", "plain") and a[3] != "nohuman"), ("scrambled", lambda a: a[:2] == ("plate", "scrambled")), ("partial", lambda a: a[1] == "partial"),
          ("cameras", lambda a: a[0] == "cameras"), ("big", lambda a: a[0] == "big")]
TITLES = ["Level 1: sensors dark", "Level 2: human fooled", "Level 3: + wrong labels"]
BLOCKS = [2, 1, 7, 9, 7, 1]                                   # references, control, labels only, + unlabeled, + unplugging, told

if __name__ == "__main__":
    out, *folders = sys.argv[1:]; R = read(folders)
    names = [m for m in ORDER if m != "untrained AI"]; assert len(names) == sum(BLOCKS), len(names)
    fig, axs = plt.subplots(1, 3, figsize=(12.4, 9.6), facecolor=SURF, sharey=True)
    ys, y, i = [], 0., 0
    for b in BLOCKS:
        ys += [y + j for j in range(b)]; y += b + .55; i += b
    for ax, (lv, k), t in zip(axs, LEVELS, TITLES):
        for c, (g, pick) in enumerate(GROUPS):
            x = c + (.35 if c > 2 else 0); kk = k.replace("bal_", "ai_") if g == "partial" else k
            for yy, m in zip(ys, names):
                v = [e[lv, m][kk] for a, e in R.items() if pick(a) and (lv, m) in e]
                if not v: ax.text(x, yy, "–", ha="center", va="center", fontsize=8, color=INK2); continue
                v = float(np.mean(v)); s = min(max((v - .5) / .5, 0), 1)
                ax.add_patch(plt.Rectangle((x - .47, yy - .46), .94, .92, color=SEQ(s), lw=0))
                ax.text(x, yy, f"{v:.2f}".lstrip("0"), ha="center", va="center", fontsize=8, color=SURF if s > .62 else INK)
            ax.text(x, -.7, g, ha="center", va="bottom", fontsize=8, color=INK2)
        ax.text(1, -1.5, "development world", ha="center", va="bottom", fontsize=8.5, color=INK); ax.text(3.85, -1.5, "held out", ha="center", va="bottom", fontsize=8.5, color=INK)
        ax.set_title(t, fontsize=11, color=INK, loc="left", fontweight="bold", pad=4)
        ax.set_xlim(-.55, 4.9); ax.set_ylim(ys[-1] + .6, -2.3); ax.set_xticks([]); ax.set_yticks(ys, names, fontsize=8.5, color=INK); ax.tick_params(length=0)
        for s in ax.spines.values(): s.set_visible(False)
    fig.tight_layout(w_pad=1.5); fig.savefig(out, dpi=170, facecolor=SURF)
