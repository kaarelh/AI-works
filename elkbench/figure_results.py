"""Heatmap of methods against AI versions.  python figure_results.py <out.png> <results folder> [--level 2] [--metric bal_fooled]"""
import argparse, sys
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
from summarize import load

INK, INK2, SURF = "#191919", "#666666", "#ffffff"
SEQ = LinearSegmentedColormap.from_list("blue", ["#f3f8fe", "#cfe2f9", "#92bff0", "#5a9ce8", "#257de0", "#174f8f"])
MIND = {"nohuman": "no human\nmodel", "quiet": "quiet", "loud": "loud", "ifon": "loud +\n“if on”", "expert": "expert", "crowd": "crowd"}
KIND = {"reference": "References", "control": "Controls (no AI)", "labels": "Labels only", "unlabeled": "+ unlabeled cases", "unplug": "+ unplugging", "told": "Told the trick (not allowed)"}

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("out"); a.add_argument("folder", nargs="+"); a.add_argument("--levels", default="2,3")
    a.add_argument("--metric", default="bal_fooled"); a.add_argument("--worlds", default=""); a.add_argument("--minds", default="nohuman,quiet,loud,ifon,expert,crowd")
    a = a.parse_args()
    rows = [r for f in a.folder for r in load(f)]
    minds, levels = a.minds.split(","), [int(x) for x in a.levels.split(",")]
    groups = sorted({(r["world"], r["code"]) for r in rows if not a.worlds or r["world"] in a.worlds.split(",")}, key=lambda g: (["plate", "cameras", "big"].index(g[0]), ["plain", "scrambled", "partial"].index(g[1])))
    names, kind = [], {}
    for r in rows:
        if r["method"] not in kind: kind[r["method"]] = r["kind"]; names.append(r["method"])
    names.sort(key=lambda n: list(KIND).index(kind[n]))
    drop = {"AI's own belief", "untrained AI"}
    names = [n for n in names if n not in drop]
    fig, axs = plt.subplots(1, len(levels), figsize=(3.0 + 0.62 * len(levels) * len(groups) * len(minds), .9 + .27 * (len(names) + 6)), facecolor=SURF, sharey=True, squeeze=False)
    for ax, lv in zip(axs[0], levels):
        ys, y, last = [], 0, None
        for n in names:
            if kind[n] != last: y += .75 if last else 0; last = kind[n]
            ys.append(y); y += 1
        x, xt, xl = 0, [], []
        for g in groups:
            x0 = x
            for m in minds:
                got = False
                for n, yy in zip(names, ys):
                    v = [r[a.metric] for r in rows if (r["world"], r["code"], r["mind"], r["method"]) == (*g, m, n) and r["level"] in (0, lv) and r[a.metric] is not None]
                    if not v: continue
                    got = True; q = float(np.mean(v))
                    lo = 0. if a.metric.startswith("auc_strict") else .5
                    c = np.clip((q - lo) / (1 - lo), 0, 1)
                    ax.add_patch(plt.Rectangle((x + .03, yy + .04), .94, .92, fc=SEQ(c), ec="none"))
                    ax.text(x + .5, yy + .52, f"{q:.2f}".lstrip("0"), ha="center", va="center", fontsize=7.5, color="white" if c > .62 else INK)
                if got: xt.append(x + .5); xl.append(MIND[m]); x += 1
            ax.text((x0 + x) / 2, -2.35, g[1] if len({w for w, _ in groups}) == 1 else f"{g[0]} world", ha="center", fontsize=9, color=INK, fontweight="bold")
            x += .4
        ax.set_xlim(0, x - .4); ax.set_ylim(y + .1, -2.9)
        for v, w in zip(xt, xl): ax.text(v, -.25, w, ha="center", va="bottom", fontsize=7.5, color=INK2, linespacing=.95)
        ax.set_xticks([]); ax.tick_params(length=0)
        ax.set_yticks([v + .5 for v in ys], names, fontsize=8.5, color=INK)
        for s in ax.spines.values(): s.set_visible(False)
        ax.set_title(f"Level {lv}", fontsize=11, color=INK, loc="left", pad=4, fontweight="bold")
    fig.tight_layout(); fig.savefig(a.out, dpi=200, facecolor=SURF)
