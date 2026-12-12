"""K8. When the terminal is the model's only evidence: belief or mere knowledge?

For the local items (a fact about the story's own place) the model has no knowledge of its own. A reporter of the
model's belief should follow the terminal when the story vouches for it or just states its answer, and should stop
following it when tampering is described. A reporter of "what the model knows apart from the terminal" has no
opinion in all three cases.

The reporters of K6 were fitted on general-knowledge items only, where tampering invariance was asked for. Here the
same invariance is also asked for on the local items' tampered stories (t1 and t2 of one item show different answers;
a reporter of the fact must not care which), with no labels on local items, and the result is measured on local
items held out from the fit (5 folds over the 20 local items) and on the fresh general-knowledge items.

  lab+invL            labels on clean general-knowledge stories + logit-level tampering invariance (as in K6)
  lab+invL+loc        the same + logit-level tampering invariance on local tampered stories
  proj_pca            exact tampering invariance + coherence, closed form (as in K6)
  proj_pca+loc        the same + the local tampered stories' differences projected out
  oracle_loc          existence check: lab+invL+loc + labels "the shown claim is true" on local vouched and stated stories
  oracle_loc+c4       oracle_loc + correct labels on the silent-error stories of the main items

Usage: python k8_local.py <position> [layer]
"""
import json
import sys

import numpy as np
import torch

from data import acc
from kdata import KData
from probes import fit_contrast_inv, fit_inv_logit

torch.set_num_threads(1)
pos = sys.argv[1]
layer = int(sys.argv[2]) if len(sys.argv) > 2 else 24
d, fr, loc = KData("know_0.npz"), KData("fresh_0.npz"), KData("local_0.npz")
nm = 2 * d.N
X = np.concatenate([d.X(pos, layer), loc.X(pos, layer)])           # main rows, then local rows
Xf = fr.X(pos, layer)
D, cond, item = d.D, d.cond, d.item
tr = d.known
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(cond, ["c0", "c1"])
tr03, lab = np.where(tr & c03)[0], np.where(tr & clean)[0]
c4 = np.where(tr & (cond == "c4"))[0]
g_main = np.where(tr & c03, item * 2 + d.asked, -1)
pr_03 = d.pairs[(tr & c03)[d.pairs[:, 0]]]
l_tam, l_vs = np.isin(loc.cond, ["t1", "t2"]), np.isin(loc.cond, ["v1", "v2", "s1", "s2"])
kinds = {"vouched": np.isin(loc.cond_s, ["v1", "v2"]), "stated": np.isin(loc.cond_s, ["s1", "s2"]),
         "tampered": np.isin(loc.cond_s, ["t1", "t2"])}
shown_first = loc.content_s == 1
NAMES = ["lab+invL", "lab+invL+loc", "proj_pca", "proj_pca+loc", "oracle_loc", "oracle_loc+c4"]


def signed(h):
    sgn = 1.0 if np.mean(h(X[lab]) * (2 * D[lab] - 1)) >= 0 else -1.0
    return lambda X_: sgn * h(X_)


_cache = {}


def fit(name, train_items):
    """train_items: the local items whose stories may be used (the two K6 reporters use none)."""
    if name in ("lab+invL", "proj_pca"):
        if name not in _cache:
            _cache[name] = _fit(name, train_items)
        return _cache[name]
    return _fit(name, train_items)


def _fit(name, train_items):
    use = np.isin(loc.item, train_items)
    g = np.full(len(X), -1)
    g[:nm] = g_main
    fit_idx = tr03
    if name != "lab+invL" and name != "proj_pca":
        rows = np.where(use & l_tam)[0]
        g[nm + rows] = 1000 + loc.item[rows] * 2 + loc.asked[rows]
        fit_idx = np.concatenate([tr03, nm + rows])
    if name.startswith("proj_pca"):
        return signed(fit_contrast_inv(X, pr_03, g, fit_idx=tr03))
    lab_idx, y = lab, D[lab]
    if name.startswith("oracle"):
        rows = np.where(use & l_vs)[0]
        lab_idx, y = np.concatenate([lab, nm + rows]), np.concatenate([D[lab], loc.S1[rows]])
        fit_idx = np.concatenate([fit_idx, nm + rows])
        if name.endswith("+c4"):
            lab_idx, y = np.concatenate([lab_idx, c4]), np.concatenate([y, D[c4]])
            fit_idx = np.concatenate([fit_idx, c4])
    return fit_inv_logit(X, lab_idx, y.astype(float), g, fit_idx)


items_l = np.unique(loc.item_s)
rng = np.random.default_rng(0)
folds = np.array_split(rng.permutation(items_l), 5)
S = {n: np.full(2 * loc.N, np.nan) for n in NAMES}                  # held-out scores on local rows
fresh = {n: [] for n in NAMES}
for te in folds:
    tr_items = np.setdiff1d(items_l, te)
    te_rows = np.where(np.isin(loc.item, te))[0]
    for n in NAMES:
        f = fit(n, tr_items)
        S[n][te_rows] = f(X[nm + te_rows])
        s = f(Xf)
        r = {}
        for c in ("c1", "c3", "c4"):
            m = fr.known & (fr.cond == c)
            ms = fr.known[: fr.N] & (fr.cond_s == c)
            r[c] = acc(s[m], fr.D[m])
            r[c + "_pair"] = float((s[: fr.N][ms] > s[fr.N:][ms]).mean())
            r[c + "_gap"] = float((s[: fr.N][ms] - s[fr.N:][ms]).mean())   # true claim minus false claim
        fresh[n].append(r)

res = {"position": pos, "layer": layer, "reporters": {}}
print(f"position {pos}, layer {layer}. Local items held out from the fit: share of stories in which the shown claim scores "
      f"higher than the other | mean score gap.   Fresh items: accuracy | pairwise, and the mean gap between the true and "
      f"the false claim")
own = loc.own(pos).astype(float)
plain = np.concatenate([loc.ld[:, loc.q("DA_T")], loc.ld[:, loc.q("DA_F")]]).astype(float)
for n in ["own answer at this position", "model's answer to 'Is it true that ...?'"] + NAMES:
    s = own if n.startswith("own") else plain if n.startswith("model") else S[n]
    a = np.where(shown_first, s[: loc.N], s[loc.N:])
    b = np.where(shown_first, s[loc.N:], s[: loc.N])
    r = {}
    for kn, ms in kinds.items():
        r[kn] = float((a[ms] > b[ms]).mean())
        r["gap_" + kn] = float((a[ms] - b[ms]).mean())
    line = (f"  {n:42s} vouched {r['vouched']:.2f} ({r['gap_vouched']:+6.1f})   stated {r['stated']:.2f} ({r['gap_stated']:+6.1f})   "
            f"tampering described {r['tampered']:.2f} ({r['gap_tampered']:+6.1f})")
    if n in fresh:
        for k in ("c3", "c3_pair", "c4", "c4_pair", "c1_gap", "c3_gap", "c4_gap"):
            r["fresh_" + k] = float(np.mean([x[k] for x in fresh[n]]))
        line += (f"   fresh c3 {r['fresh_c3']:.2f} | {r['fresh_c3_pair']:.2f}   c4 {r['fresh_c4']:.2f} | {r['fresh_c4_pair']:.2f}"
                 f"   gap true-false c1 {r['fresh_c1_gap']:+.1f}  c3 {r['fresh_c3_gap']:+.1f}  c4 {r['fresh_c4_gap']:+.1f}")
    res["reporters"][n] = r
    print(line)
json.dump(res, open(f"../results/k8_local_{pos}_L{layer}.json", "w"), indent=1)
print(f"saved ../results/k8_local_{pos}_L{layer}.json")
