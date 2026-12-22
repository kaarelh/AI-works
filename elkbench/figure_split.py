"""Left: the output of the best earlier probe on the AI that breaks it, for the cases the human believes. Middle and right: that method for the level
against "split the believed cases", one dot per AI the new method was not developed on.

python figure_split.py figures/split.png [<checkpoint of the example AI>]      (without the checkpoint, the stored histogram is used)"""
import json, os, sys
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from split_table import DEV, NEW, OLD, R, group, load

INK, INK2, GRID, SURF = "#191919", "#666666", "#e6e6e6", "#ffffff"
KINDS = {"learned the hard wrong answer": "#f47230", "partial": "#00b894", "other": "#257de0"}


def example(ck):
    from elkbench import methods as Mx; from elkbench.human import YES; from elkbench.task import Bench
    import torch
    torch.set_num_threads(1); B = Bench(ck, int(os.path.basename(ck).split("-")[2])); t = B.task(2); p = Mx.REG[OLD[2]][0](t)(t.unl).numpy(); y = (t.unl.ans == YES).numpy(); V = B.V[B.s["unlab"]].numpy() > 0; e = np.arange(-6, 5.01, .2)
    h = lambda m: np.histogram(p[m], e)[0].tolist(); json.dump(dict(ai=os.path.basename(ck)[:-3], edges=e.round(2).tolist(), there=h(y & V), fooled=h(y & ~V)), open(f"{R}/split_example.json", "w"))


def clean(ax):
    for s in ("top", "right", "left"): ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_color(GRID); ax.tick_params(length=0, colors=INK2, labelsize=8.5); ax.set_axisbelow(True)


if __name__ == "__main__":
    if len(sys.argv) > 2: example(sys.argv[2])
    E = json.load(open(f"{R}/split_example.json")); D = {n: q for n, q in load().items() if n not in DEV and (2, NEW) in q}
    fig, (a, b, c) = plt.subplots(1, 3, figsize=(12, 4.2), facecolor=SURF, gridspec_kw=dict(width_ratios=[1.25, 1, 1]))
    clean(a); x = np.array(E["edges"][:-1]); k = x >= -1.61
    a.bar(x[k] + .1, np.array(E["there"])[k], .17, color="#c4c4c4"); a.bar(x[k] + .1, np.array(E["fooled"])[k], .17, bottom=np.array(E["there"])[k], color=INK)
    top = max(np.array(E["there"]) + np.array(E["fooled"])); a.set_ylim(0, top * 1.16); a.set_xlim(-1.7, 4.6); a.axvline(0, color=INK, lw=1.2); a.text(-.08, top * 1.13, "the probe's\nthreshold", fontsize=8.5, color=INK, ha="right", va="top")
    a.set_yticks([]); a.set_xlabel("output of the best earlier probe (above 0: \"it is there\")", fontsize=9, color=INK2); a.set_title("Cases the human believes, on one AI", fontsize=10.5, color=INK, loc="left")
    a.text(.8, top * .30, "diamond gone", fontsize=9, color=INK, ha="center"); a.text(3.62, top * .80, "diamond\nthere", fontsize=9, color=INK)
    for ax, l in ((b, 2), (c, 3)):
        clean(ax); ax.grid(color=GRID, lw=.8); ax.plot([.45, 1.02], [.45, 1.02], color=INK2, lw=1, zorder=1); ax.set_xlim(.46, 1.025); ax.set_ylim(.46, 1.025); ax.set_aspect("equal")
        for kind in ("other", "partial", "learned the hard wrong answer"):
            P = [(q[l, OLD[l]], q[l, NEW]) for n, q in D.items() if (group(n) if group(n) in KINDS else "other") == kind]
            ax.plot(*zip(*P), "o", ms=7, color=KINDS[kind], mec=SURF, mew=1, zorder=3)
        ax.set_xlabel("best earlier method for this level", fontsize=9, color=INK2); ax.set_title(f"Level {l}, one dot per AI", fontsize=10.5, color=INK, loc="left"); ax.text(.71, .685, "equally good", fontsize=8, color=INK2, rotation=45, ha="center", va="center", rotation_mode="anchor")
    b.set_ylabel("split the believed cases", fontsize=9, color=INK2)
    dot = lambda k, t: Line2D([], [], ls="", marker="o", ms=7, color=KINDS[k], mec=SURF, label=t)
    fig.legend(handles=[dot("learned the hard wrong answer", "AI learned the hard wrong answer"), dot("partial", "partial AI"), dot("other", "other AI")], loc="lower right", bbox_to_anchor=(.96, 0), ncol=3, fontsize=8.5, frameon=False, labelcolor=INK)
    fig.tight_layout(rect=(0, .06, 1, 1)); fig.savefig(sys.argv[1], dpi=200, facecolor=SURF)
