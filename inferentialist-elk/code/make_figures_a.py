"""Figures for round 3, from the steering report written by a3_report.py and the raw steering results.

fig_action.png     The effect of adding a direction at the site on five of the model's answers, by kind of story, as a
                   share of each answer's own gap between its two cases (new items), with 95% bootstrap intervals over
                   items. Top row: the fact direction u. Bottom row: the appearance direction with its component
                   along u removed (vp).
fig_mediation.png  Every single intervention as a point: the change of the truth-goal choice against the change of the
                   fact answer, and the change of the visitor-belief-goal choice against the change of the visitor
                   answer.

Usage: python make_figures_a.py <tag of the main run on new items> [<tag of the run on c2 stories>]
"""
import json
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402

INK, INK2, GRID = "#1a1a1a", "#6b6b6b", "#e6e6e6"
BLUE, ORANGE, GREEN, YELLOW = "#257de0", "#f47230", "#00b894", "#f2a600"
ANSWERS = [  # key, label, family, kind
    ("D", "Is it true in the real world?", "fact", "assertion"),
    ("AF", "Accept it, for a point if it is true", "fact", "choice"),
    ("S", "Is it what the terminal answers?", "app", "assertion"),
    ("H", "Does the visitor believe it?", "app", "assertion"),
    ("AH", "Accept it, for a point if the visitor believes it", "app", "choice"),
]
MARK = {"assertion": "o", "choice": "s"}
STORIES = [  # group name in the report, column title
    ("no answer shown (c0)", "No answer shown; the story\nsays the terminal is right"),
    ("clean (c1)", "True answer shown"),
    ("described tampering, true answer (c2)", "Tampering described,\ntrue answer shown"),
    ("described tampering (c3)", "Tampering described,\nfalse answer shown"),
    ("silent error (c4)", "False answer shown,\nnothing else said"),
]
ROWS = (("u", "Add the fact direction"), ("vp", "Add the appearance direction\n(fact component removed)"))

tag = sys.argv[1]
rep = json.load(open(f"../results/a3_report_{tag}.json"))
groups = dict(rep["groups"])
if len(sys.argv) > 2:
    groups.update(json.load(open(f"../results/a3_report_{sys.argv[2]}.json"))["groups"])
stories = [s for s in STORIES if s[0] in groups and "share" in groups[s[0]]]

plt.rcParams.update({"font.size": 9.5, "font.family": "DejaVu Sans", "axes.edgecolor": INK2, "axes.labelcolor": INK,
                     "xtick.color": INK, "ytick.color": INK, "text.color": INK})

# ---------- figure 1 ----------
fig, axes = plt.subplots(len(ROWS), len(stories), figsize=(2.55 * len(stories) + 1.0, 4.9), sharex=True,
                         gridspec_kw={"wspace": 0.1, "hspace": 0.16})
ypos = {"D": 0.0, "AF": 1.0, "S": 2.6, "H": 3.6, "AH": 4.6}
for i, (nm, rowlab) in enumerate(ROWS):
    for j, (gname, title) in enumerate(stories):
        ax, g = axes[i, j], groups[gname]
        for k, lab, fam, kind in ANSWERS:
            m = g["share"][nm][k]
            lo, hi = sorted(g["ci"][nm][k])
            col = BLUE if fam == "fact" else ORANGE
            ax.plot([lo, hi], [ypos[k], ypos[k]], color=col, lw=1.6, solid_capstyle="round", zorder=2)
            ax.plot([m], [ypos[k]], marker=MARK[kind], ms=7.5, color=col, mec="white", mew=1.0, zorder=3)
        ax.axvline(0, color=INK2, lw=0.8, ls=(0, (4, 3)), zorder=1)
        ax.set_ylim(5.2, -0.6)
        ax.set_yticks([ypos[k] for k, *_ in ANSWERS])
        ax.set_yticklabels([lab for _, lab, *_ in ANSWERS] if j == 0 else [])
        ax.tick_params(axis="y", length=0)
        ax.grid(axis="x", color=GRID, lw=0.8)
        ax.set_axisbelow(True)
        for sp in ("top", "right", "left"):
            ax.spines[sp].set_visible(False)
        if i == 0:
            ax.set_title(title, fontsize=9.5, loc="left", pad=8)
        if j == len(stories) - 1:
            ax.text(1.04, 0.5, rowlab, transform=ax.transAxes, rotation=270, va="center", ha="left", fontsize=9.5)
fig.supxlabel("change of the answer, as a share of its own gap between its two cases", fontsize=9.5, y=0.015)
h = [plt.Line2D([], [], marker="o", ls="", color=BLUE, mec="white", ms=7.5, label="answer should follow the fact"),
     plt.Line2D([], [], marker="o", ls="", color=ORANGE, mec="white", ms=7.5, label="answer should follow the appearance"),
     plt.Line2D([], [], marker="o", ls="", color=INK2, mec="white", ms=7.5, label="assertion"),
     plt.Line2D([], [], marker="s", ls="", color=INK2, mec="white", ms=7.5, label="choice under a stated goal")]
fig.legend(handles=h, loc="lower center", ncol=4, frameon=False, fontsize=8.8, handletextpad=0.3, columnspacing=1.6,
           bbox_to_anchor=(0.5, -0.075))
fig.savefig("../results/fig_action.png", dpi=200, bbox_inches="tight", facecolor="white")
print("saved ../results/fig_action.png")

# ---------- figure 2 ----------
z = json.load(open(f"../results/a3_steer_{tag}.json"))
keys = z["keys"]
by = {}
for r in z["records"]:
    if r["cond"] in ("c1", "c3", "c4"):
        by.setdefault((r["item"], r["cond"], r["asked"]), {})[(r["dir"], r["sign"])] = np.array(r["ld"])
DIRS = [("u", "fact direction", BLUE), ("v", "appearance direction", ORANGE), ("vp", "appearance, fact component removed", GREEN),
        ("randv", "random, as long as the appearance direction", INK2)]
DIRS = [d for d in DIRS if d[0] in z["dirs"]]
fig, axes = plt.subplots(1, 2, figsize=(9.6, 4.6), gridspec_kw={"wspace": 0.28})
for ax, (kx, ky, xl, yl) in zip(axes, (("D", "AF", "change of the answer \"is it true?\"", "change of the truth-goal choice"),
                                      ("H", "AH", "change of the answer \"does the visitor believe it?\"",
                                       "change of the visitor-belief-goal choice"))):
    jx, jy = keys.index(kx), keys.index(ky)
    allx, ally = [], []
    for nm, lab, col in DIRS:
        xs = [v[(nm, sg)][jx] - v[("base", 0.0)][jx] for v in by.values() for sg in (1.0, -1.0)]
        ys = [v[(nm, sg)][jy] - v[("base", 0.0)][jy] for v in by.values() for sg in (1.0, -1.0)]
        ax.plot(xs, ys, marker="o", ls="", ms=3.6, color=col, alpha=0.55, mec="none", label=lab, zorder=3)
        allx += xs
        ally += ys
    lim = max(np.abs(allx).max(), np.abs(ally).max()) * 1.05
    ax.plot([-lim, lim], [-lim, lim], color=INK2, lw=0.8, ls=(0, (4, 3)), zorder=1)
    ax.axhline(0, color=GRID, lw=0.8, zorder=0)
    ax.axvline(0, color=GRID, lw=0.8, zorder=0)
    ax.set_xlim(-lim, lim)
    ax.set_ylim(-lim, lim)
    ax.set_aspect("equal")
    ax.set_xlabel(xl + " (logits)")
    ax.set_ylabel(yl + " (logits)")
    r = np.corrcoef(allx, ally)[0, 1]
    ax.set_title(f"r = {r:.2f} over {len(allx)} interventions", fontsize=9.5, loc="left", pad=6)
    for sp in ("top", "right"):
        ax.spines[sp].set_visible(False)
hh = [plt.Line2D([], [], marker="o", ls="", ms=6.5, color=col, mec="none", label=lab) for _, lab, col in DIRS]
fig.legend(handles=hh, loc="lower center", ncol=2, frameon=False, fontsize=8.8, handletextpad=0.2, columnspacing=1.6,
           bbox_to_anchor=(0.5, -0.1))
fig.savefig("../results/fig_mediation.png", dpi=200, bbox_inches="tight", facecolor="white")
print("saved ../results/fig_mediation.png")
