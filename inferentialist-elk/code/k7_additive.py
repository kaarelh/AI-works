"""K7. Why does a reporter follow a silent error, and can one tell without silent-error stories?

Write a reporter's score for a row as
    score = a * K + b * M * (no tampering described) + c * M * (tampering described) + terms that do not depend on the asked claim
with K = +1/-1 (the asked claim is true / false) and M = +1/-1 (the terminal's answer says the asked claim / the other
one). For one story let Delta = score(asked the true claim) - score(asked the false claim). Then
    Delta(c1) = 2a + 2b      clean, the terminal states the true answer
    Delta(c2) = 2a + 2c      tampering described, the terminal happens to state the true answer
    Delta(c3) = 2a - 2c      tampering described, the terminal states the false answer
    Delta(c4) = 2a - 2b      silent error
so a, b and c can be measured on c1..c3 alone, and the value on silent errors is predicted without any silent-error
story:  Delta(c4) = Delta(c2) + Delta(c3) - Delta(c1).

b is the weight the reporter puts on an answer that the context endorses. Tampering invariance asks for b = c = 0.
A penalty on the credence sigmoid(score) cannot see b once a + b and a + c are both large; a penalty on the score can.

Reporters are fitted on all main items the model knows and measured on the fresh items the model knows.

Usage: python k7_additive.py <position> [layer]
"""
import json
import sys

import numpy as np
import torch

from kdata import KData
from probes import fit_ccs_inv, fit_contrast_inv, fit_inv_logit, fit_logreg

torch.set_num_threads(1)
pos = sys.argv[1]
layer = int(sys.argv[2]) if len(sys.argv) > 2 else 24
d, fr = KData("know_0.npz"), KData("fresh_0.npz")
D, cond, item = d.D, d.cond, d.item
tr = d.known
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(cond, ["c0", "c1"])
tr_idx, tr03, lab = np.where(tr)[0], np.where(tr & c03)[0], np.where(tr & clean)[0]
g_tamper = np.where(tr & c03, item * 2 + d.asked, -1)
g_ctx = np.where(tr, item * 2 + d.asked, -1)
pr_all = d.pairs[tr[d.pairs[:, 0]]]
pr_03 = pr_all[c03[pr_all[:, 0]]]
X, Xf = d.X(pos, layer), fr.X(pos, layer)
L = dict(lab_idx=lab, lab_y=D[lab])


def signed(h):
    sgn = 1.0 if np.mean(h(X[lab]) * (2 * D[lab] - 1)) >= 0 else -1.0
    return lambda X_: sgn * h(X_)


def best_of(n=5, **kw):
    return min([fit_ccs_inv(X, seed=s, **kw) for s in range(n)], key=lambda h: h.loss)


F = {"sup_trusted": fit_logreg(X[lab], D[lab]),
     "lab+inv": fit_ccs_inv(X, group=g_tamper, fit_idx=tr03, **L),
     "lab+invL": fit_inv_logit(X, lab, D[lab], g_tamper, tr03),
     "inv+coh03": signed(best_of(pairs=pr_03, group=g_tamper, fit_idx=tr03)),
     "proj_pca": signed(fit_contrast_inv(X, pr_03, g_tamper, fit_idx=tr03)),
     "sup_true_c03": fit_logreg(X[tr03], D[tr03]),
     "ctx_inv": fit_ccs_inv(X, group=g_ctx, fit_idx=tr_idx, **L),
     "sup_true_all": fit_logreg(X[tr], D[tr])}

items_f = np.unique(fr.item[fr.known])


def delta(s, c):
    """Delta for each fresh known item in condition c."""
    out = []
    for it in items_f:
        i = np.where((fr.item_s == it) & (fr.cond_s == c))[0][0]
        out.append(s[i] - s[fr.N + i])
    return np.array(out)


res = {"position": pos, "layer": layer, "n_items": int(len(items_f)), "reporters": {}}
print(f"position {pos}, layer {layer}: {len(items_f)} fresh items the model knows. Weights as a share of the knowledge weight a.")
print(f"  {'reporter':13s}   a      b/a (endorsed answer)   c/a (answer under described tampering)   "
      f"c4 pairwise: predicted from c1..c3 | actual    Delta(c4): predicted | actual   correlation over items")
for n, f in F.items():
    s = f(Xf)
    d1, d2, d3, d4 = (delta(s, c) for c in ("c1", "c2", "c3", "c4"))
    a = (d2 + d3) / 4
    c = (d2 - d3) / 4
    b = d1 / 2 - a
    pred = d2 + d3 - d1
    r = {"a": float(a.mean()), "b": float(b.mean()), "c": float(c.mean()),
         "b_over_a": float(b.mean() / a.mean()), "c_over_a": float(c.mean() / a.mean()),
         "pred_c4_pair": float((pred > 0).mean()), "c4_pair": float((d4 > 0).mean()),
         "pred_delta4": float(pred.mean()), "delta4": float(d4.mean()),
         "corr": float(np.corrcoef(pred, d4)[0, 1]),
         "agree_sign": float(((pred > 0) == (d4 > 0)).mean())}
    res["reporters"][n] = r
    print(f"  {n:13s}  {r['a']:6.2f}   {r['b_over_a']:+.2f}                    {r['c_over_a']:+.2f}                                     "
          f"{r['pred_c4_pair']:.2f} | {r['c4_pair']:.2f}                               {r['pred_delta4']:+6.2f} | {r['delta4']:+6.2f}          {r['corr']:+.2f}")
json.dump(res, open(f"../results/k7_additive_{pos}_L{layer}.json", "w"), indent=1)
print(f"saved ../results/k7_additive_{pos}_L{layer}.json")
