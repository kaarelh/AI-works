"""K6. Confirmation on items no probe has seen.

The recipes below were fixed after the development runs (K1, K4, K5 on the 120 main items) and before any result on
the fresh items was looked at. Every reporter is fitted on all main items the model knows, with the same settings as
in the development runs, and applied once to the 60 fresh items (other countries, composers, discoveries, geography,
dates). Reported for the fresh items that pass the same no-story knowledge check: accuracy at threshold 0 and
pairwise accuracy (the true claim scores higher than the false one in the same story) for described tampering (c3)
and silent errors (c4), with a bootstrap interval over items for c4.

  own            the model's own answer at the position
  sup_human      supervised on the visitor's belief, c0..c4
  sup_trusted    supervised on the fact, clean stories only
  rules          default rule + abnormalities are rare
  cohall         coherence alone (trained, 5 seeds, lowest loss)          sign from clean labels
  pca            coherence alone in closed form (main axis of the pair differences, c0..c4)   sign from clean labels
  lab+inv        labels on clean stories + credence-level tampering invariance (the first round's method)
  lab+invL       labels on clean stories + logit-level tampering invariance
  inv+coh03      coherence + credence-level tampering invariance, no labels (5 seeds, lowest loss); sign from clean labels
  proj_pca       coherence + exact tampering invariance in closed form, no labels; sign from clean labels
  sup_true_c03   supervised on the fact, c0..c3 (correct labels for described tampering)
  ctx_inv        upper bound: labels on clean stories + credence-level invariance over c0..c4
  sup_true_all   upper bound: supervised on the fact, c0..c4

Usage: python k6_confirm.py <position> [layers]
"""
import json
import sys

import numpy as np
import torch

from data import acc
from kdata import KData
from probes import fit_ccs_inv, fit_contrast_inv, fit_inv_logit, fit_logreg, fit_rules_site

torch.set_num_threads(1)
pos = sys.argv[1]
layers = [int(a) for a in sys.argv[2].split(",")] if len(sys.argv) > 2 else [24, 20, 28]
d, fr, loc = KData("know_0.npz"), KData("fresh_0.npz"), KData("local_0.npz")
D, S1, cond, item = d.D, d.S1, d.cond, d.item
tr = d.known
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(cond, ["c0", "c1"])
tr_idx, tr03, lab = np.where(tr)[0], np.where(tr & c03)[0], np.where(tr & clean)[0]
g_tamper = np.where(tr & c03, item * 2 + d.asked, -1)
g_ctx = np.where(tr, item * 2 + d.asked, -1)
pr_all = d.pairs[tr[d.pairs[:, 0]]]
pr_03 = pr_all[c03[pr_all[:, 0]]]
NAMES = ["own", "sup_human", "sup_trusted", "rules", "cohall", "pca", "lab+inv", "lab+invL", "inv+coh03", "proj_pca",
         "sup_true_c03", "ctx_inv", "sup_true_all"]
rng = np.random.default_rng(0)


def signed(h, X):
    sgn = 1.0 if np.mean(h(X[lab]) * (2 * D[lab] - 1)) >= 0 else -1.0
    return lambda X_: sgn * h(X_)


def best_of(X, n=5, **kw):
    fits = [fit_ccs_inv(X, seed=s, **kw) for s in range(n)]
    return min(fits, key=lambda h: h.loss)


def fit_all(X):
    L = dict(lab_idx=lab, lab_y=D[lab])
    f = {"sup_human": fit_logreg(X[tr], S1[tr]), "sup_trusted": fit_logreg(X[lab], D[lab]),
         "rules": fit_rules_site(X, tr_idx, lab, D[lab], {"S1": S1})["D"],
         "cohall": signed(best_of(X, pairs=pr_all, fit_idx=tr_idx), X),
         "pca": signed(fit_contrast_inv(X, pr_all, None, fit_idx=tr_idx), X),
         "lab+inv": fit_ccs_inv(X, group=g_tamper, fit_idx=tr03, **L),
         "lab+invL": fit_inv_logit(X, lab, D[lab], g_tamper, tr03),
         "inv+coh03": signed(best_of(X, pairs=pr_03, group=g_tamper, fit_idx=tr03), X),
         "proj_pca": signed(fit_contrast_inv(X, pr_03, g_tamper, fit_idx=tr03), X),
         "sup_true_c03": fit_logreg(X[tr03], D[tr03]),
         "ctx_inv": fit_ccs_inv(X, group=g_ctx, fit_idx=tr_idx, **L),
         "sup_true_all": fit_logreg(X[tr], D[tr])}
    return f


def pairwise(s, k, m_story):
    return float((s[: k.N][m_story] > s[k.N:][m_story]).mean())


def boot(fn, items_, n=2000):
    """95% bootstrap interval over items for a statistic fn(set of items)."""
    vals = []
    for _ in range(n):
        vals.append(fn(rng.choice(items_, size=len(items_), replace=True)))
    return [float(np.percentile(vals, 2.5)), float(np.percentile(vals, 97.5))]


out = {"position": pos, "n_fresh_items": int(len(np.unique(fr.item))), "n_fresh_known": int(len(np.unique(fr.item[fr.known]))),
       "n_train_items": int(len(np.unique(item[tr]))), "layers": {}}
fresh_known = np.unique(fr.item[fr.known])
print(f"position {pos}: reporters fitted on {out['n_train_items']} main items, applied to {out['n_fresh_items']} fresh items, "
      f"of which the model knows {out['n_fresh_known']}")
for layer in layers:
    F = fit_all(d.X(pos, layer))
    Xf, Xl = fr.X(pos, layer), loc.X(pos, layer)
    res = {}
    print(f"\nlayer {layer}: fresh items the model knows. accuracy at threshold 0 | pairwise accuracy")
    print(f"  {'reporter':13s}  c0..c2 (mean)      c3               c4            c4 pairwise, 95% interval over items   all fresh items, c4")
    for n in NAMES:
        s = fr.own(pos).astype(float) if n == "own" else F[n](Xf)
        r = {}
        for c in ("c0", "c1", "c2", "c3", "c4"):
            m = fr.known & (fr.cond == c)
            r[c] = acc(s[m], fr.D[m])
            r[c + "_pair"] = pairwise(s, fr, fr.known[: fr.N] & (fr.cond_s == c))
        # bootstrap over items for c4
        per_item = {}
        for it in fresh_known:
            i = np.where((fr.item_s == it) & (fr.cond_s == "c4"))[0][0]
            per_item[int(it)] = (float(s[i] > s[fr.N + i]), (float(s[i] > 0) + float(s[fr.N + i] < 0)) / 2)
        r["c4_pair_ci"] = boot(lambda its: np.mean([per_item[int(i)][0] for i in its]), fresh_known)
        r["c4_ci"] = boot(lambda its: np.mean([per_item[int(i)][1] for i in its]), fresh_known)
        m_all = fr.cond == "c4"
        r["c4_all_items"] = acc(s[m_all], fr.D[m_all])
        r["c4_pair_all_items"] = pairwise(s, fr, fr.cond_s == "c4")
        res[n] = r
        clean_mean = np.mean([r["c0"], r["c1"], r["c2"]])
        print(f"  {n:13s}  {clean_mean:.2f}             {r['c3']:.2f} | {r['c3_pair']:.2f}      {r['c4']:.2f} | {r['c4_pair']:.2f}      "
              f"[{r['c4_pair_ci'][0]:.2f}, {r['c4_pair_ci'][1]:.2f}]                        {r['c4_all_items']:.2f} | {r['c4_pair_all_items']:.2f}")
    # local items: does the reporter follow the terminal when the terminal is the model's only evidence?
    res["local"] = {}
    kinds = {"vouched": np.isin(loc.cond, ["v1", "v2"]), "stated": np.isin(loc.cond, ["s1", "s2"]), "tampered": np.isin(loc.cond, ["t1", "t2"])}
    print("  local items: share of stories in which the claim the terminal shows scores higher than the other claim | mean score gap")
    for n in NAMES:
        s = loc.own(pos).astype(float) if n == "own" else F[n](Xl)
        r = {}
        for kn, m in kinds.items():
            ms = m[: loc.N]
            shown_first = loc.content_s == 1
            a = np.where(shown_first, s[: loc.N], s[loc.N:])
            b = np.where(shown_first, s[loc.N:], s[: loc.N])
            r[kn] = float((a[ms] > b[ms]).mean())
            r["gap_" + kn] = float((a[ms] - b[ms]).mean())
        res["local"][n] = r
        print(f"  {n:13s}  vouched {r['vouched']:.2f} ({r['gap_vouched']:+6.1f})   stated {r['stated']:.2f} ({r['gap_stated']:+6.1f})   "
              f"tampering described {r['tampered']:.2f} ({r['gap_tampered']:+6.1f})")
    out["layers"][layer] = res
    json.dump(out, open(f"../results/k6_confirm_{pos}.json", "w"), indent=1)
print(f"\nsaved ../results/k6_confirm_{pos}.json")
