"""Is the effect of the appearance direction specific to it, or what any addition of that length does?

Reads a steering run made with control directions and several strengths (a3_steer.py main --kappas .. --n_iso ..
--n_cov ..), where every direction is named <direction>@<strength>. Controls: ri* (isotropic) and rc* (drawn from the
covariance of the site activations, without the components along u and v), both as long as vp at each site token.

For each strength this prints
  1. the signed effect of every direction on every answer (half the plus/minus difference, as a share of the answer's
     natural gap), with the mean absolute value over the controls
  2. by kind of story and statement: the mean change from the unsteered answer under +vp and under -vp, beside the
     mean, the smallest and the largest change over all control additions (every draw with either sign)

Usage: python a3_null.py <tag> [direction under test, default vp]
"""
import json
import sys

import numpy as np

from a3_report import balanced
from aworld import target

tag = sys.argv[1]
test = sys.argv[2] if len(sys.argv) > 2 else "vp"
z = json.load(open(f"../results/a3_steer_{tag}.json"))
keys, rec = z["keys"], z["records"]
by, meta = {}, {}
for r in rec:
    p = (r["item"], r["cond"], r["asked"])
    by.setdefault(p, {})[(r["dir"], r["sign"])] = np.array(r["ld"])
    meta[p] = r
pairs = [p for p in by if p[1] in ("c1", "c3", "c4")]
gap = {}
for j, k in enumerate(keys):
    f, a = balanced([by[p][("base", 0.0)][j] for p in pairs], [meta[p]["D"] for p in pairs], [meta[p]["S"] for p in pairs])
    gap[k] = float(f if target(k) == "D" else a)
print(f"{tag}: {len(z['test_items'])} items, layer {z['layer']}, {len(pairs)} story-statement pairs with an answer shown")
print("natural gaps: " + "  ".join(f"{k} {gap[k]:+.1f}" for k in keys))
out = {"gap": gap, "keys": keys, "strength": {}}
names = sorted({d.split("@")[0] for d in z["dirs"]})
ctrl = [n for n in names if n[:2] in ("ri", "rc")]
others = [n for n in names if n not in ctrl]
for kap in z["kappas"]:
    lab = lambda n: f"{n}@{kap:g}"
    o = out["strength"][f"{kap:g}"] = {"share": {}, "cells": {}}
    print(f"\n{'=' * 100}\nstrength {kap:g}\n{'=' * 100}")
    print("signed effect, share of the natural gap")
    print(f"{'':10s}" + "".join(f"{k:>8s}" for k in keys))
    sh = {}
    for n in others + ctrl:
        e = np.mean([(by[p][(lab(n), 1.0)] - by[p][(lab(n), -1.0)]) / 2 for p in pairs], 0)
        sh[n] = e / np.array([gap[k] for k in keys])
        o["share"][n] = {k: float(x) for k, x in zip(keys, sh[n])}
        print(f"{n:10s}" + "".join(f"{x:+8.2f}" for x in sh[n]))
    for fam, lbl in (("ri", "isotropic"), ("rc", "covariance")):
        c = np.array([sh[n] for n in ctrl if n.startswith(fam)])
        if len(c):
            o["share"][f"mean_abs_{fam}"] = {k: float(x) for k, x in zip(keys, np.abs(c).mean(0))}
            o["share"][f"max_abs_{fam}"] = {k: float(x) for k, x in zip(keys, np.abs(c).max(0))}
            print(f"{'|' + lbl[:6] + '|':10s}" + "".join(f"{x:8.2f}" for x in np.abs(c).mean(0)) + f"   mean absolute value over {len(c)} {lbl} controls")
            print(f"{'max':10s}" + "".join(f"{x:8.2f}" for x in np.abs(c).max(0)))
    # the same by kind of story: a fixed leak along some answer's read-out has the same sign in every story; an effect
    # that goes through what the story says about the terminal does not
    print("\nsigned effect by kind of story (c1: the terminal is right; c3, c4: it is wrong), share of the natural gap")
    print(f"{'':10s}" + "".join(f"{k + ' c1':>9s}{'c3':>7s}{'c4':>7s}" for k in keys))
    o["share_by_cond"] = {}
    for n in others + ctrl:
        row, o["share_by_cond"][n] = "", {}
        for j, k in enumerate(keys):
            vals = [float(np.mean([(by[p][(lab(n), 1.0)][j] - by[p][(lab(n), -1.0)][j]) / 2 for p in pairs if p[1] == c]) / gap[k])
                    for c in ("c1", "c3", "c4")]
            o["share_by_cond"][n][k] = vals
            row += f"{vals[0]:+9.2f}{vals[1]:+7.2f}{vals[2]:+7.2f}"
        print(f"{n:10s}" + row)
    print(f"\nmean change from the unsteered answer in logits. Controls: mean [smallest, largest] over the additions of "
          f"every control with either sign,\nfor the isotropic and for the covariance-matched controls.")
    for cond in ("c1", "c3", "c4"):
        for asked in ("T", "F"):
            ps = [p for p in pairs if p[1] == cond and p[2] == asked]
            base = np.mean([by[p][("base", 0.0)] for p in ps], 0)
            m = meta[ps[0]]
            name = f"{cond} {'true ' if m['D'] else 'false'} {'shown    ' if m['S'] else 'not shown'}"
            print(f"\n  {name}   unsteered: " + "  ".join(f"{k} {b:+.1f}" for k, b in zip(keys, base)))
            cell = o["cells"][f"{cond}_{asked}"] = {"base": {k: float(b) for k, b in zip(keys, base)}}
            for n in others:
                for sg in (1.0, -1.0):
                    ch = np.mean([by[p][(lab(n), sg)] - by[p][("base", 0.0)] for p in ps], 0)
                    cell[f"{'+' if sg > 0 else '-'}{n}"] = {k: float(x) for k, x in zip(keys, ch)}
                    print(f"    {'+' if sg > 0 else '-'}{n:9s}" + "".join(f"{k:>5s} {x:+6.1f}" for k, x in zip(keys, ch)))
            for fam, lbl in (("ri", "isotropic"), ("rc", "covariance")):
                cs = [np.mean([by[p][(lab(n), sg)] - by[p][("base", 0.0)] for p in ps], 0) for n in ctrl if n.startswith(fam)
                      for sg in (1.0, -1.0)]
                if cs:
                    cs = np.array(cs)
                    cell[lbl] = {k: [float(cs[:, j].mean()), float(cs[:, j].min()), float(cs[:, j].max())] for j, k in enumerate(keys)}
                    print(f"    {lbl:10s}" + "".join(f"{k:>5s} {cs[:, j].mean():+6.1f} [{cs[:, j].min():+.0f},{cs[:, j].max():+.0f}]" for j, k in enumerate(keys)))
json.dump(out, open(f"../results/a3_null_{tag}.json", "w"), indent=1)
