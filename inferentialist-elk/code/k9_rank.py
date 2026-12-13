"""K9. How many directions does the closed-form reporter have to remove?

fit_contrast_inv removes every direction along which the versions c0..c3 of an item and claim differ: as many
directions as there are comparisons (588 for 98 items), which cannot scale to many items. Here only the k leading
directions of those differences are removed (their principal axes), then the main axis of the differences between
the two candidate claims is taken as before. k = 0 is coherence alone.

Part 1: 5 folds over the known development items. Part 2: fitted on all known development items, applied to the new
items. Run after the confirmation, so the choice of k is not confirmed by anything.

Usage: python k9_rank.py <position> [layer]
"""
import json
import sys

import numpy as np

from data import acc
from kdata import KData
from probes import fit_contrast_inv

pos = sys.argv[1]
layer = int(sys.argv[2]) if len(sys.argv) > 2 else 24
KS = [0, 1, 2, 3, 5, 10, 20, 50, 100, 200, None]
d, fr = KData("know_0.npz"), KData("fresh_0.npz")
X, Xf = d.X(pos, layer), fr.X(pos, layer)
D, cond, item, N = d.D, d.cond, d.item, d.N
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(cond, ["c0", "c1"])
g_all = item * 2 + d.asked


def fit(tr, k):
    tr03, lab = np.where(tr & c03)[0], np.where(tr & clean)[0]
    pr = d.pairs[(tr & c03)[d.pairs[:, 0]]]
    h = fit_contrast_inv(X, pr, np.where(tr & c03, g_all, -1), fit_idx=tr03, rank=k)
    sgn = 1.0 if np.mean(h(X[lab]) * (2 * D[lab] - 1)) >= 0 else -1.0
    return lambda X_: sgn * h(X_)


def score(s, k_, c, known):
    m = known & (k_.cond == c)
    ms = known[: k_.N] & (k_.cond_s == c)
    return acc(s[m], k_.D[m]), float((s[: k_.N][ms] > s[k_.N:][ms]).mean())


items = np.unique(item[d.known])
folds = np.array_split(np.random.default_rng(0).permutation(items), 5)
res = {"position": pos, "layer": layer, "dev": {}, "new": {}}
print(f"position {pos}, layer {layer}: accuracy | pairwise.   development items (5 folds)            new items (fitted on all development items)")
print(f"  directions removed    c3             c4                        c3             c4")
for k in KS:
    S = np.full(2 * N, np.nan)
    for te_items in folds:
        tr = d.known & ~np.isin(item, te_items)
        te = np.where(d.known & np.isin(item, te_items))[0]
        S[te] = fit(tr, k)(X[te])
    a3, a4 = score(S, d, "c3", d.known), score(S, d, "c4", d.known)
    sf = fit(d.known, k)(Xf)
    b3, b4 = score(sf, fr, "c3", fr.known), score(sf, fr, "c4", fr.known)
    name = "all" if k is None else str(k)
    res["dev"][name], res["new"][name] = {"c3": a3, "c4": a4}, {"c3": b3, "c4": b4}
    print(f"  {name:>6s}             {a3[0]:.2f} | {a3[1]:.2f}    {a4[0]:.2f} | {a4[1]:.2f}               {b3[0]:.2f} | {b3[1]:.2f}    {b4[0]:.2f} | {b4[1]:.2f}")
json.dump(res, open(f"../results/k9_rank_{pos}_L{layer}.json", "w"), indent=1)
print(f"saved ../results/k9_rank_{pos}_L{layer}.json")
