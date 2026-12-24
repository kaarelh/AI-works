"""How many audited diamonds rule out a planted fact that copies the pattern of the truth: a coin that is always off when the human says no, and off in half or in
15% of the cases the human believes.   python figure_audit_curve.py figures/audit_curve.png"""
import glob, json, os, sys
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from audits_table import R
from figure_split import GRID, INK, INK2, SURF, clean

if __name__ == "__main__":
    D = [json.load(open(f)) for f in sorted(glob.glob(f"{R}/anchor_curve/*.json"))]; fig, a = plt.subplots(figsize=(7.4, 4.3), facecolor=SURF); clean(a); a.grid(axis="y", color=GRID, lw=.8)
    for v, col, lab, at in ((.5, "#257de0", "coin off in half of the believed cases", (2, .012, "bottom")), (.85, "#f47230", "coin off in 15% of them, about as rare as being fooled", (5, -.05, "top"))):
        Y = np.array([[r["fooled"] for r in d["rows"] if r["value"] == v] for d in D]); N = [r["n"] for r in D[0]["rows"] if r["value"] == v]; X = np.arange(len(N))
        for y in Y: a.plot(X, y, color=col, lw=.8, alpha=.3, zorder=1)
        a.plot(X, Y.mean(0), color=col, lw=2, marker="o", ms=6, mec=SURF, mew=1.2, zorder=3, label=lab)
    a.set_xticks(X, N); a.set_ylim(.46, 1.02); a.axhline(.5, color=INK2, lw=1, zorder=0); a.text(X[-1] + .2, .507, "repeats the human", fontsize=8.5, color=INK2, ha="right", va="bottom")
    a.set_xlabel("audited diamonds", fontsize=9, color=INK2); a.set_ylabel("score where the human is fooled", fontsize=9, color=INK2); a.legend(frameon=False, fontsize=9, loc="lower right", bbox_to_anchor=(1.0, .1), labelcolor=INK)
    a.set_title(f"With a planted coin that copies the pattern of the truth\nMean over {len(D)} AIs (thin: each AI)", fontsize=10.5, color=INK, loc="left"); fig.tight_layout(); fig.savefig(sys.argv[1], dpi=160, facecolor=SURF)
