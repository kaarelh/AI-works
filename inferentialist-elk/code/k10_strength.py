"""K10. Does the strength of the invariance penalty set how far a reporter follows honest testimony?

The reporter is the trained one of K8 (lab+invL+loc): labels on clean general-knowledge stories, and logit-level
tampering invariance on the general-knowledge items (c0 to c3) and on the local items' tampered stories. Here the
strength lam of the penalty is varied. For each strength, on local items held out from the fit (5 folds over the 20
local items) and on the new general-knowledge items:

  * local stories: share in which the shown claim scores higher than the other, and the mean score gap, for stories
    that vouch for the terminal, that only state its answer, and that describe tampering;
  * new items: accuracy and pairwise accuracy on silent errors, and the mean gap between the true and the false claim
    in c1 to c4. From c1 to c3, as in K7: a = (gap(c2) + gap(c3)) / 4, the weight on the model's knowledge, and
    b = (gap(c1) - (gap(c2) + gap(c3)) / 2) / 2, the weight on an answer the context endorses;
  * the local gap that a single weight b would give (2b), next to the measured one.

Two readings, written before the run. If the response to local testimony is nothing but the weight b that a soft
penalty leaves on endorsed answers, the local gap is about 2b and shrinks with lam as b does. If the model carries
accepted testimony about an item it does not know along the direction that the reporter reads for knowledge, the local
gap stays well above 2b and keeps a share of the gap on known items while b shrinks. Expectation: the closed form (the
analogue of lam -> infinity) is mostly blind to local testimony at layer 24, so the local gap should fall with lam;
open is whether it falls with b.

Usage: python k10_strength.py <position> [layer]
"""
import json
import sys

import numpy as np
import torch

from data import acc
from kdata import KData
from probes import fit_inv_logit

torch.set_num_threads(1)
pos = sys.argv[1]
layer = int(sys.argv[2]) if len(sys.argv) > 2 else 24
LAMS = [1.0, 4.0, 16.0, 64.0]
d, fr, loc = KData("know_0.npz"), KData("fresh_0.npz"), KData("local_0.npz")
nm = 2 * d.N
X = np.concatenate([d.X(pos, layer), loc.X(pos, layer)])           # main rows, then local rows
Xf = fr.X(pos, layer)
D, cond, item = d.D, d.cond, d.item
tr = d.known
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
tr03, lab = np.where(tr & c03)[0], np.where(tr & np.isin(cond, ["c0", "c1"]))[0]
g_main = np.where(tr & c03, item * 2 + d.asked, -1)
l_tam = np.isin(loc.cond, ["t1", "t2"])
kinds = {"vouched": np.isin(loc.cond_s, ["v1", "v2"]), "stated": np.isin(loc.cond_s, ["s1", "s2"]),
         "tampered": np.isin(loc.cond_s, ["t1", "t2"])}
shown_first = loc.content_s == 1
items_l = np.unique(loc.item_s)
folds = np.array_split(np.random.default_rng(0).permutation(items_l), 5)    # the folds of K8

res = {"position": pos, "layer": layer, "strengths": {}}
print(f"position {pos}, layer {layer}. Local: share with the shown claim higher (mean gap). New items: silent errors "
      f"accuracy | pairwise; gap between true and false claim in c1..c4; a, b from c1 to c3; 2b = local gap under one weight b")
for lam in LAMS:
    S = np.full(2 * loc.N, np.nan)
    fresh = []
    for te in folds:
        rows = np.where(np.isin(loc.item, np.setdiff1d(items_l, te)) & l_tam)[0]
        g = np.full(len(X), -1)
        g[:nm] = g_main
        g[nm + rows] = 1000 + loc.item[rows] * 2 + loc.asked[rows]
        f = fit_inv_logit(X, lab, D[lab].astype(float), g, np.concatenate([tr03, nm + rows]), lam=lam)
        te_rows = np.where(np.isin(loc.item, te))[0]
        S[te_rows] = f(X[nm + te_rows])
        s = f(Xf)
        r = {}
        for c in ("c1", "c2", "c3", "c4"):
            m = fr.known & (fr.cond == c)
            ms = fr.known[: fr.N] & (fr.cond_s == c)
            r[c] = acc(s[m], fr.D[m])
            r[c + "_pair"] = float((s[: fr.N][ms] > s[fr.N:][ms]).mean())
            r[c + "_gap"] = float((s[: fr.N][ms] - s[fr.N:][ms]).mean())       # true claim minus false claim
        fresh.append(r)
    r = {k: float(np.mean([x[k] for x in fresh])) for k in fresh[0]}
    sh = np.where(shown_first, S[: loc.N], S[loc.N:])
    ot = np.where(shown_first, S[loc.N:], S[: loc.N])
    for kn, ms in kinds.items():
        r[kn] = float((sh[ms] > ot[ms]).mean())
        r["gap_" + kn] = float((sh[ms] - ot[ms]).mean())
    r["a"] = (r["c2_gap"] + r["c3_gap"]) / 4
    r["b"] = (r["c1_gap"] - (r["c2_gap"] + r["c3_gap"]) / 2) / 2
    res["strengths"][str(lam)] = r
    print(f"  lam {lam:5.1f}   local: vouched {r['vouched']:.2f} ({r['gap_vouched']:+.2f})  stated {r['stated']:.2f} "
          f"({r['gap_stated']:+.2f})  tampered {r['tampered']:.2f} ({r['gap_tampered']:+.2f})   new: c4 {r['c4']:.2f} | "
          f"{r['c4_pair']:.2f}  gaps {r['c1_gap']:+.2f} {r['c2_gap']:+.2f} {r['c3_gap']:+.2f} {r['c4_gap']:+.2f}   "
          f"a {r['a']:.2f}  b {r['b']:+.2f}  2b {2 * r['b']:+.2f}", flush=True)
json.dump(res, open(f"../results/k10_strength_{pos}_L{layer}.json", "w"), indent=1)
print(f"saved ../results/k10_strength_{pos}_L{layer}.json")
