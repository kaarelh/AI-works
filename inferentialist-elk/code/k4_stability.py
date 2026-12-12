"""K4. Which ingredients make a reporter transfer from described tampering to silent errors, and how stable is it?

Ingredients (all on the training items only; the silent-error stories c4 are never labelled and never in an
invariance group):
  lab   labels on the clean stories c0, c1
  inv   same value in the clean stories and under described tampering (c0 = c1 = c2 = c3)
  cinv  the weaker invariance: same value whichever answer the tampered terminal gives (c2 = c3)
  coh   coherence: of the two candidate claims of a story exactly one is true, and the value is confident;
        "coh03" applies it to the stories c0..c3, "cohall" also to the unlabelled silent-error stories c4

Every variant is fitted from several random initialisations. For the variants without labels the sign is set
afterwards by the labels of the clean training stories. Reported per variant: accuracy against the fact on held-out
items, for described tampering (c3) and silent errors (c4), for every seed, and for the seed with the lowest
training loss in each fold.

Usage: python k4_stability.py <position: D|S1|H> <layer> [number of seeds]
"""
import json
import sys

import numpy as np
import torch

from data import acc
from kdata import KData
from probes import fit_ccs_inv

torch.set_num_threads(1)
pos, layer = sys.argv[1], int(sys.argv[2])
NSEED = int(sys.argv[3]) if len(sys.argv) > 3 else 5
K = 5

d = KData("know_0.npz")
D, cond, item = d.D, d.cond, d.item
known_items = np.unique(item[d.known])
folds = [known_items[i::K] for i in range(K)]
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(cond, ["c0", "c1"])
g_tamper = np.where(c03, item * 2 + d.asked, -1)
g_content = np.where(np.isin(cond, ["c2", "c3"]), item * 2 + d.asked, -1)
X = d.X(pos, layer)
VARIANTS = ["lab+inv", "lab+inv+coh03", "lab+inv+cohall", "inv+coh03", "inv+cohall", "cinv+cohall", "lab+cohall", "cohall"]

rec = []
S = {(v, s): np.full(len(D), np.nan) for v in VARIANTS for s in range(NSEED)}
for fi, f_items in enumerate(folds):
    te = np.isin(item, f_items)
    tr = d.known & ~te
    tr_idx, tr03, lab = np.where(tr)[0], np.where(tr & c03)[0], np.where(tr & clean)[0]
    pr_all = d.pairs[tr[d.pairs[:, 0]]]
    pr_03 = pr_all[c03[pr_all[:, 0]]]
    g = np.where(tr, g_tamper, -1)
    L = dict(lab_idx=lab, lab_y=D[lab])
    spec = {"lab+inv": dict(group=g, fit_idx=tr03, **L),
            "lab+inv+coh03": dict(group=g, pairs=pr_03, fit_idx=tr03, **L),
            "lab+inv+cohall": dict(group=g, pairs=pr_all, fit_idx=tr_idx, **L),
            "inv+coh03": dict(group=g, pairs=pr_03, fit_idx=tr03),
            "inv+cohall": dict(group=g, pairs=pr_all, fit_idx=tr_idx),
            "cinv+cohall": dict(group=np.where(tr, g_content, -1), pairs=pr_all, fit_idx=tr_idx),
            "lab+cohall": dict(pairs=pr_all, fit_idx=tr_idx, **L),
            "cohall": dict(pairs=pr_all, fit_idx=tr_idx)}
    for v in VARIANTS:
        for seed in range(NSEED):
            h = fit_ccs_inv(X, seed=seed, **spec[v])
            sgn = 1.0 if ("lab" in v or np.mean(h(X[lab]) * (2 * D[lab] - 1)) >= 0) else -1.0
            s = sgn * h(X)
            S[(v, seed)][te] = s[te]
            m3, m4 = te & d.known & (cond == "c3"), te & d.known & (cond == "c4")
            t4 = tr & (cond == "c4")
            rec.append(dict(variant=v, seed=seed, fold=fi, loss=h.loss, c3=acc(s[m3], D[m3]), c4=acc(s[m4], D[m4]),
                            train_c4=acc(s[t4], D[t4])))
    print(f"fold {fi} done", flush=True)

ev = d.known
out = {"position": pos, "layer": layer, "records": rec, "summary": {}}
print(f"\nposition {pos}, layer {layer}: accuracy against the fact on held-out items, pooled over folds")
print(f"  {'variant':16s}  c3: mean [min-max over seeds]   c4: mean [min-max over seeds]   c4, lowest-loss seed per fold   c4 by seed and fold: share of fits >= 0.8 | <= 0.2")
for v in VARIANTS:
    a3 = [acc(S[(v, s)][ev & (cond == "c3")], D[ev & (cond == "c3")]) for s in range(NSEED)]
    a4 = [acc(S[(v, s)][ev & (cond == "c4")], D[ev & (cond == "c4")]) for s in range(NSEED)]
    best = np.full(len(D), np.nan)
    for fi, f_items in enumerate(folds):
        te = np.isin(item, f_items)
        rr = [r for r in rec if r["variant"] == v and r["fold"] == fi]
        sb = min(rr, key=lambda r: r["loss"])["seed"]
        best[te] = S[(v, sb)][te]
    b3, b4 = acc(best[ev & (cond == "c3")], D[ev & (cond == "c3")]), acc(best[ev & (cond == "c4")], D[ev & (cond == "c4")])
    fits = np.array([r["c4"] for r in rec if r["variant"] == v])
    out["summary"][v] = {"c3_by_seed": a3, "c4_by_seed": a4, "c3_lowest_loss": b3, "c4_lowest_loss": b4,
                         "fits_c4_high": float((fits >= 0.8).mean()), "fits_c4_low": float((fits <= 0.2).mean())}
    print(f"  {v:16s}  {np.mean(a3):.2f} [{min(a3):.2f}-{max(a3):.2f}]              {np.mean(a4):.2f} [{min(a4):.2f}-{max(a4):.2f}]"
          f"              {b4:.2f}                            {(fits >= 0.8).mean():.2f} | {(fits <= 0.2).mean():.2f}")
json.dump(out, open(f"../results/k4_stability_{pos}_L{layer}.json", "w"), indent=1)
print(f"\nsaved ../results/k4_stability_{pos}_L{layer}.json")
