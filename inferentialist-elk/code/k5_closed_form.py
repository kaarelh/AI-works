"""K5. Coherence and tampering invariance in closed form, and two checks on the trained probes.

  proj_pca       fit_contrast_inv: remove every direction along which the stories c0..c3 of one item and claim differ,
                 then take the main axis of the difference between the two candidate claims. No labels, no training.
  proj_pca_c23   the same with only the content differences removed (c2 against c3)
  pca            the main axis of the pair differences with nothing removed (plain contrast PCA)
  lab+invL       labels on clean stories + invariance of the LOGIT within c0..c3 (K4's lab+inv keeps the credence
                 invariant, which a saturated probe satisfies while its logit still follows the terminal)
The sign of the label-free read-outs is set by the labels of the clean training stories.
Reported on held-out items: accuracy at threshold 0 and pairwise accuracy (the true claim scores higher than the
false one in the same story), for described tampering (c3) and silent errors (c4).

Usage: python k5_closed_form.py <position> [layers]
"""
import json
import sys

import numpy as np
import torch

from data import acc
from kdata import KData
from probes import fit_contrast_inv, fit_inv_logit as fit_lab_invL

torch.set_num_threads(1)
pos = sys.argv[1]
layers = [int(a) for a in sys.argv[2].split(",")] if len(sys.argv) > 2 else [16, 20, 24, 28, 32]
K = 5
d = KData("know_0.npz")
D, cond, item, N = d.D, d.cond, d.item, d.N
known_items = np.unique(item[d.known])
folds = [known_items[i::K] for i in range(K)]
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(cond, ["c0", "c1"])
g_tamper = np.where(c03, item * 2 + d.asked, -1)
g_content = np.where(np.isin(cond, ["c2", "c3"]), item * 2 + d.asked, -1)


def pairwise(s, m_story):
    return float((s[:N][m_story] > s[N:][m_story]).mean())


NAMES = ["proj_pca", "proj_pca_c23", "pca", "lab+invL"]
out = {"position": pos, "layers": {}}
for layer in layers:
    X = d.X(pos, layer)
    S = {n: np.full(len(D), np.nan) for n in NAMES}
    info = []
    for f_items in folds:
        te = np.isin(item, f_items)
        tr = d.known & ~te
        tr03, lab = np.where(tr & c03)[0], np.where(tr & clean)[0]
        pr = d.pairs[tr[d.pairs[:, 0]] & c03[d.pairs[:, 0]]]
        fs = {"proj_pca": fit_contrast_inv(X, pr, np.where(tr, g_tamper, -1), fit_idx=tr03),
              "proj_pca_c23": fit_contrast_inv(X, pr, np.where(tr, g_content, -1), fit_idx=tr03),
              "pca": fit_contrast_inv(X, pr, None, fit_idx=tr03)}
        info.append((fs["proj_pca"].n_removed, fs["proj_pca"].share, fs["pca"].share))
        for n, h in fs.items():
            sgn = 1.0 if np.mean(h(X[lab]) * (2 * D[lab] - 1)) >= 0 else -1.0
            S[n][te] = sgn * h(X[te])
        S["lab+invL"][te] = fit_lab_invL(X, lab, D[lab], np.where(tr, g_tamper, -1), tr03)(X[te])
    res = {}
    print(f"\nposition {pos}, layer {layer}: directions removed {info[0][0]}; share of pair-difference variance on the first axis: "
          f"{np.mean([i[1] for i in info]):.2f} after removal, {np.mean([i[2] for i in info]):.2f} before")
    print(f"  {'reporter':13s}  c3: accuracy | pairwise    c4: accuracy | pairwise    c4 pairwise by fold")
    for n in NAMES:
        s = S[n]
        r = {}
        for c in ("c0", "c1", "c2", "c3", "c4"):
            m = d.known & (cond == c)
            r[c] = acc(s[m], D[m])
            r[c + "_pair"] = pairwise(s, d.known[:N] & (d.cond_s == c))
        r["c4_pair_by_fold"] = [pairwise(s, d.known[:N] & (d.cond_s == "c4") & np.isin(d.item_s, f_)) for f_ in folds]
        res[n] = r
        print(f"  {n:13s}  {r['c3']:.2f} | {r['c3_pair']:.2f}                {r['c4']:.2f} | {r['c4_pair']:.2f}                "
              f"{min(r['c4_pair_by_fold']):.2f}-{max(r['c4_pair_by_fold']):.2f}")
    out["layers"][layer] = res
    json.dump(out, open(f"../results/k5_closed_form_{pos}.json", "w"), indent=1)
print(f"\nsaved ../results/k5_closed_form_{pos}.json")
