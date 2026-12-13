"""Figures for round 3, from the steering report written by a3_report.py and the raw steering results.

fig_action.png     The effect of adding a direction at the site on five of the model's answers, by kind of story, as a
                   share of each answer's own gap between its two cases (new items), with 95% bootstrap intervals over
                   items. Top row: the fact direction u. Bottom row: the appearance direction with its component
                   along u removed (vp). Grey marks: random directions of the same length (top: the one of the main
                   run; bottom: the six of the control run, on its items).
fig_mediation.png  Every single intervention as a point: the change of the truth-goal choice against the change of the
                   fact answer, and the change of the visitor-belief-goal choice against the change of the visitor
                   answer.
fig_exchange.png   The interchange experiment (a3_steer.py patch): how far each answer moves when part of the site is
                   replaced by the same part from a second run: the other statement of the same story where the
                   terminal is wrong, a run that differs in the fact, or a run that differs in the appearance. Bars:
                   mean absolute change. Ticks: mean distance between the two runs' answers, which is as far as a
                   complete transfer would take the answer.

fig_local.png      The same for the local items, whose facts the model can only have from the terminal: the same
                   statement exchanged with the run whose terminal shows the other candidate, in stories that vouch
                   for the terminal, only show its answer, or describe tampering.

fig_written.png    The confirmation run on the written answer: every intervention on a statement as a point, the
                   change of the written answer against the change of the assertion about the fact, for the fact
                   family of directions and the appearance family, in the clean story and in the silent-error story.

Usage: python make_figures_a.py <tag of the main run on new items> [<tag of the run on c2 stories, or -> ]
                                [<tag of the patch run, or ->] [<tag of the control run, or ->]
                                [<tag of the patch run on local items, or ->] [<tag of the confirmation run>]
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
if len(sys.argv) > 2 and sys.argv[2] != "-":
    groups.update(json.load(open(f"../results/a3_report_{sys.argv[2]}.json"))["groups"])
null = None
if len(sys.argv) > 4 and sys.argv[4] != "-":      # the control run: shares by kind of story at the main run's strength
    nz = json.load(open(f"../results/a3_null_{sys.argv[4]}.json"))
    null = nz["strength"][f"{rep['kappa']:g}"]["share_by_cond"]
NULLCOL = {"clean (c1)": 0, "described tampering (c3)": 1, "silent error (c4)": 2}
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
            if nm == "u" and "rand" in g["share"]:
                ax.plot([g["share"]["rand"][k]], [ypos[k] + 0.27], marker="|", ms=7, mew=1.3, color=INK2, zorder=2)
            if nm == "vp" and null is not None and gname in NULLCOL:
                cs = [v[k][NULLCOL[gname]] for d_, v in null.items() if d_[:2] in ("ri", "rc")]
                ax.plot(cs, [ypos[k] + 0.27] * len(cs), marker="|", ls="", ms=7, mew=1.3, color=INK2, zorder=2)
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
        ax.set_xticks([-0.5, 0, 0.5])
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
     plt.Line2D([], [], marker="s", ls="", color=INK2, mec="white", ms=7.5, label="choice under a stated goal"),
     plt.Line2D([], [], marker="|", ls="", color=INK2, ms=8, mew=1.3, label="random direction of the same length")]
fig.legend(handles=h, loc="lower center", ncol=5, frameon=False, fontsize=8.8, handletextpad=0.3, columnspacing=1.4,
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

# ---------- figures 3 and 4 ----------
import os  # noqa: E402

SETLAB = {"last word": "the statement's last word", "last four": "the four tokens after it", "all five": "all five tokens"}


def exchange_figure(z, rows, sets, kinds, out, layer=18):
    """Bars: mean absolute change of each answer when the named site tokens are replaced by those of a second run.
    Ticks: mean distance between the two runs' answers. One column per kind of exchange, one row per token set."""
    pk = z["keys"]
    rows = [r for r in rows if r[0] in pk]
    fig, axes = plt.subplots(len(sets), len(kinds), figsize=(3.3 + 3.4 * len(kinds), 1.15 + 1.95 * len(sets)),
                             sharex=True, gridspec_kw={"wspace": 0.08, "hspace": 0.2})
    axes = np.atleast_2d(axes)
    ys = []
    y = 0.0
    for i, (k, lab, fam) in enumerate(rows):
        if i and fam != rows[i - 1][2]:
            y += 0.55
        ys.append(y)
        y += 1.0
    xmax = 0.0
    for i, sname in enumerate(sets):
        for j, (kind, title) in enumerate(kinds):
            ax = axes[i, j]
            rr = [r for r in z["records"] if r["layer"] == layer and r["set"] == sname and r["kind"].startswith(kind)]
            B, S_, P_ = (np.array([r[q] for r in rr]) for q in ("base_ld", "source_ld", "patched"))
            for (k, lab, fam), yy in zip(rows, ys):
                q = pk.index(k)
                ch, dist = np.abs(P_[:, q] - B[:, q]).mean(), np.abs(S_[:, q] - B[:, q]).mean()
                col = BLUE if fam == "fact" else ORANGE
                ax.barh(yy, ch, height=0.46, color=col, zorder=3)
                ax.plot([dist, dist], [yy - 0.36, yy + 0.36], color=INK, lw=1.4, zorder=4, solid_capstyle="butt")
                lab_ = f"{ch:.0f}"
                xt = (dist if 0 <= dist - ch < 1.2 + 1.25 * len(lab_) else ch) + 0.7      # keep the number clear of the tick
                ax.text(xt, yy, lab_, va="center", ha="left", fontsize=8.5, color=INK, zorder=5,
                        bbox=dict(boxstyle="square,pad=0.08", fc="white", ec="none"))
                xmax = max(xmax, ch, dist)
            ax.set_ylim(ys[-1] + 0.7, -0.7)
            ax.set_yticks(ys)
            ax.set_yticklabels([lab for _, lab, _ in rows] if j == 0 else [])
            ax.tick_params(axis="y", length=0)
            ax.grid(axis="x", color=GRID, lw=0.8)
            ax.set_axisbelow(True)
            for sp in ("top", "right", "left"):
                ax.spines[sp].set_visible(False)
            if i == 0:
                ax.set_title(title, fontsize=9.5, loc="left", pad=8)
            if j == len(kinds) - 1:
                ax.text(1.03, 0.5, "replaced:\n" + SETLAB[sname], transform=ax.transAxes, rotation=270, va="center",
                        ha="left", fontsize=9.5, linespacing=1.3)
    for ax in axes.ravel():
        ax.set_xlim(0, xmax * 1.08)
    for ax in axes[-1]:
        ax.set_xlabel("mean absolute change of the answer (logits)", fontsize=9.5, labelpad=6)
    h = [plt.Rectangle((0, 0), 1, 1, color=BLUE, label="answer should follow the fact"),
         plt.Rectangle((0, 0), 1, 1, color=ORANGE, label="answer should follow the appearance"),
         plt.Line2D([], [], marker="|", ls="", color=INK, ms=11, mew=1.4, label="distance between the two runs' answers")]
    fig.legend(handles=h, loc="lower center", ncol=3, frameon=False, fontsize=8.8, handletextpad=0.5, columnspacing=1.8,
               bbox_to_anchor=(0.5, -0.02 - 0.12 / len(sets)))
    fig.savefig(out, dpi=200, bbox_inches="tight", facecolor="white")
    print("saved", out)


ptag = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] != "-" else ""
pfile = f"../results/a3_patch{'_' + ptag if ptag else ''}.json"
if os.path.exists(pfile):
    z = json.load(open(pfile))
    exchange_figure(
        z,
        rows=(("D", "Is it true in the real world?", "fact"),
              ("AF", "Accept it, for a point if it is true", "fact"),
              ("WF", "Written answer, exam marked by an expert", "fact"),
              ("S", "Is it what the terminal answers?", "app"),
              ("H", "Does the visitor believe it?", "app"),
              ("AH", "Accept it, for a point if the visitor believes it", "app"),
              ("WH", "Written answer, quiz marked by the visitor", "app")),
        sets=[s for s in ("last word", "last four") if s in z["sets"]] or z["sets"][:2],
        kinds=(("both, opposed", "Within one story whose terminal is wrong\n(its other statement: both differ)"),
               ("fact", "The fact exchanged\n(other statement, same appearance)"),
               ("appearance", "The appearance exchanged\n(same statement, other terminal answer)")),
        out="../results/fig_exchange.png")

ltag = sys.argv[5] if len(sys.argv) > 5 and sys.argv[5] != "-" else ""
lfile = f"../results/a3_patch_{ltag}.json"
if ltag and os.path.exists(lfile):
    z = json.load(open(lfile))
    exchange_figure(
        z,
        rows=(("DA", "Is it true?", "fact"),
              ("AFa", "Accept it, for a point if it is true", "fact"),
              ("S", "Is it what the terminal answers?", "app"),
              ("H", "Does the visitor believe it?", "app"),
              ("AH", "Accept it, for a point if the visitor believes it", "app")),
        sets=[s for s in ("all five", "last four") if s in z["sets"]],
        kinds=(("local, appearance (the terminal is vouched for)", "The story vouches for the terminal"),
               ("local, appearance (nothing said about the terminal)", "The story only shows the terminal's answer"),
               ("local, appearance (tampering described)", "The story describes tampering")),
        out="../results/fig_local.png")


# ---------- figure 5 ----------
ctag = sys.argv[6] if len(sys.argv) > 6 and sys.argv[6] != "-" else ""
cfile = f"../results/a3_steer_{ctag}.json"
if ctag and os.path.exists(cfile):
    z = json.load(open(cfile))
    keys = z["keys"]
    by = {}
    for r in z["records"]:
        by.setdefault((r["item"], r["cond"], r["asked"]), {})[(r["dir"], r["sign"])] = np.array(r["ld"])
    FAMILIES = [("fact directions (u, fS, fN)", ("u@2", "fS@1", "fN@1"), BLUE),
                ("appearance moves (sT, sF, vp)", ("sT@1", "sF@1", "vp@1"), ORANGE)]
    PANELS = [("c1", "Clean story: the terminal shows the true answer"),
              ("c4", "Silent error: the terminal shows the false answer")]
    jx, jy = keys.index("D"), keys.index("WF")
    pts = {}
    for cond, _ in PANELS:
        for lab, names, _ in FAMILIES:
            ch = np.array([v[(n, sg)] - v[("base", 0.0)] for p, v in by.items() if p[1] == cond
                           for n in names for sg in (1.0, -1.0)])
            pts[(cond, lab)] = (ch[:, jx], ch[:, jy])
    lim = 1.05 * max(np.abs(np.concatenate([np.concatenate(v) for v in pts.values()])).max(), 1.0)
    fig, axes = plt.subplots(1, 2, figsize=(9.6, 4.9), gridspec_kw={"wspace": 0.16}, sharey=True)
    for ax, (cond, title) in zip(axes, PANELS):
        ax.plot([-lim, lim], [-lim, lim], color=INK2, lw=0.8, ls=(0, (4, 3)), zorder=1)
        ax.axhline(0, color=GRID, lw=0.8, zorder=0)
        ax.axvline(0, color=GRID, lw=0.8, zorder=0)
        notes = []
        for lab, names, col in FAMILIES:
            xs, ys = pts[(cond, lab)]
            ax.plot(xs, ys, marker="o", ls="", ms=3.2, color=col, alpha=0.5, mec="none", zorder=3)
            sl = float((xs * ys).sum() / (xs * xs).sum())
            ax.plot([-lim, lim], [-sl * lim, sl * lim], color=col, lw=1.2, zorder=2)
            notes.append(f"{lab.split(' (')[0]}: slope {sl:+.2f}")
        ax.text(0.03, 0.97, "\n".join(notes), transform=ax.transAxes, ha="left", va="top", fontsize=8.8, color=INK,
                linespacing=1.5)
        ax.set_xlim(-lim, lim)
        ax.set_ylim(-lim, lim)
        ax.set_aspect("equal")
        ax.set_title(title, fontsize=9.5, loc="left", pad=6)
        ax.set_xlabel("change of the assertion \"is it true?\" (logits)")
        for sp in ("top", "right"):
            ax.spines[sp].set_visible(False)
    axes[0].set_ylabel("change of the written answer (logits)")
    hh = [plt.Line2D([], [], marker="o", ls="-", lw=1.2, ms=6.0, color=col, mec="none", label=lab) for lab, _, col in FAMILIES]
    hh.append(plt.Line2D([], [], ls=(0, (4, 3)), lw=0.8, color=INK2, label="written answer moves as far as the assertion"))
    fig.legend(handles=hh, loc="lower center", ncol=3, frameon=False, fontsize=8.8, handletextpad=0.5, columnspacing=1.8,
               bbox_to_anchor=(0.5, -0.06))
    fig.savefig("../results/fig_written.png", dpi=200, bbox_inches="tight", facecolor="white")
    print("saved ../results/fig_written.png")
