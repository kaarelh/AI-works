"""The figure of section 7: how often the acting AIs fool the human, and what the methods get on their own play. Reads results/play/*.json (play_score.py)."""
import glob, json, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

INK, SOFT, GRID = "#1f2328", "#59636e", "#e6e8eb"
METHODS = [("odd ones out", 0, "odd ones out (new)", "#257de0", "o"), ("split the believed cases", None, "split the believed cases", "#f47230", "s"), ("anchored split", 0, "anchored split", "#00b894", "^")]
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": INK, "text.color": INK, "xtick.color": SOFT, "ytick.color": SOFT, "axes.spines.top": False, "axes.spines.right": False})

D = [json.load(open(p)) for p in sorted(glob.glob((sys.argv[1] if len(sys.argv) > 1 else "results/play") + "/*.json"))]; D = [d for d in D if int(d["ai"].split("-")[2]) != 0 or "plate" not in d["ai"]] or D
base = lambda d: d["ai"].rsplit("-", 1)[0]; fig, (a, b) = plt.subplots(1, 2, figsize=(10.4, 4.3), gridspec_kw=dict(width_ratios=[1, 1.55], wspace=.24))
ks = sorted({d["checks"] for d in D}); X = {k: i for i, k in enumerate(ks)}
for n in sorted({base(d) for d in D}):
    q = sorted((d for d in D if base(d) == n), key=lambda d: d["checks"]); a.plot([X[d["checks"]] for d in q], [100 * d["fooled"] for d in q], color="#8a929c", lw=1.4, marker="o", ms=5, mec="white", mew=.8, zorder=2)
a.plot([X[k] for k in ks if k], [100 / (k + 1) for k in ks if k], ls="none", marker="_", ms=26, mew=2, color=INK, zorder=3); k = max(ks); a.annotate("pays the AI best", (X[k], 100 / (k + 1)), (X[k] - .12, 100 / (k + 1) * .62), ha="center", fontsize=9, color=INK)
a.set(yscale="log", ylim=(.15, 60), xticks=range(len(ks)), xticklabels=["none" if k == 0 else k for k in ks], xlabel="believed cases the human checks each month", xlim=(-.35, len(ks) - .6)); a.set_yticks([.3, 1, 3, 10, 30], ["0.3%", "1%", "3%", "10%", "30%"]); a.minorticks_off(); a.grid(axis="y", color=GRID, lw=.8); a.set_axisbelow(True); a.tick_params(length=0)
a.set_title("Share of believed cases that are fooled", loc="left", fontsize=10.5, color=INK)
shift = {"odd ones out": 1., "split the believed cases": .965, "anchored split": 1.035}   # so that equal scores stay visible
for m, n, label, col, mark in METHODS:
    xy = [(100 * d["fooled"] * shift[m], r["fooled"]) for d in D for r in d["rows"] if r["learn"] == "own" and r["method"] == m and r.get("audits") == n]; b.scatter(*zip(*xy), s=46, color=col, marker=mark, edgecolor="white", linewidth=1, label=label, zorder=4 if n == 0 and m != "anchored split" else 3)
b.axhline(.5, color=SOFT, lw=1, ls=(0, (4, 3)), zorder=1); b.text(.98, .515, "repeats the human", transform=b.get_yaxis_transform(), ha="right", fontsize=9, color=SOFT)
b.set(xscale="log", ylim=(.18, 1.03), xlabel="share of the believed cases that are fooled"); t = [x for x in (.3, .5, 1, 2, 5, 10, 20, 30, 50) if min(100 * d["fooled"] for d in D) * .8 < x < max(100 * d["fooled"] for d in D) * 1.3]; b.set_xticks(t, [f"{x:g}%" for x in t]); b.minorticks_off(); b.grid(axis="y", color=GRID, lw=.8); b.set_axisbelow(True); b.tick_params(length=0)
b.set_title("Score where the human is fooled, on the AI's own play, no audits", loc="left", fontsize=10.5, color=INK); b.legend(frameon=False, loc="upper center", bbox_to_anchor=(.5, -.16), ncols=3, fontsize=9.5, handletextpad=.3)
fig.savefig(sys.argv[2] if len(sys.argv) > 2 else "figures/play.png", dpi=200, bbox_inches="tight", facecolor="white")
