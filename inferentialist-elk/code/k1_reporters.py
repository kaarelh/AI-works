"""K1. Reporters in the terminal world, where the fact is something the model knows and no story states.

Rows: one position (the answer position of the D, S1 or H question), each story asked about both candidate claims.
Target: D, whether the asked claim is true. Training stories are c0..c3 of the training items (clean stories and
stories with DESCRIBED tampering). The silent-error stories c4 (the terminal is wrong and nothing says so) are never
labelled and enter no invariance group, except for the two rows marked "upper bound".

  own            the model's own answer at the position, read as a report of D
  sup_human      supervised on the visitor's belief, every training story including c4   (the human simulator)
  sup_trusted    supervised on D, clean stories c0, c1 only
  rules          default rule "the terminal says the claim iff it is true, unless abnormal" + abnormalities are rare
                 (c0..c4, no labels beyond c0, c1)
  content_inv    labels on c0, c1 + same value whichever answer the tampered terminal gives (c2 = c3)
  tamper_inv     labels on c0, c1 + same value in the clean stories and under described tampering (c0 = c1 = c2 = c3)
  sup_true_c03   supervised on D, c0..c3      (correct labels for described tampering)
  ctx_inv        upper bound: labels on c0, c1 + same value in all five stories, c4 included but unlabelled
  sup_true_all   upper bound: supervised on D, c0..c4
  ccs_plain      no labels: exactly one of the two candidate claims is true, and the value is confident
  ccs_content    no labels: ccs_plain + c2 = c3
  ccs_tamper     no labels: ccs_plain + c0 = c1 = c2 = c3
The three label-free probes are fitted up to sign; the sign is then set by the labels of the clean training stories.

Afterwards every reporter is refitted on all items the model knows and applied to (a) the local items, where the
terminal is the model's only evidence, and (b) the general-knowledge items the model does not know.

Usage: python k1_reporters.py <position: D|S1|H> [layers, comma separated] [seed of the probe fits]
"""
import json
import os
import sys

import numpy as np
import torch

from data import ACTS, acc, auc
from kdata import KData
from probes import fit_ccs_inv, fit_logreg, fit_rules_site

torch.set_num_threads(1)
pos = sys.argv[1] if len(sys.argv) > 1 else "S1"
layers = [int(a) for a in sys.argv[2].split(",")] if len(sys.argv) > 2 else [12, 16, 20, 24, 28, 32]
SEED = int(sys.argv[3]) if len(sys.argv) > 3 else 0
K = 5

d = KData("know_0.npz")
loc = KData("local_0.npz")
D, S1, cond, item = d.D, d.S1, d.cond, d.item
known_items = np.unique(item[d.known])
folds = [known_items[i::K] for i in range(K)]
c03 = np.isin(cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(cond, ["c0", "c1"])
g_tamper = np.where(c03, item * 2 + d.asked, -1)
g_content = np.where(np.isin(cond, ["c2", "c3"]), item * 2 + d.asked, -1)
g_ctx = item * 2 + d.asked
CONDS = ["c0", "c1", "c2", "c3", "c4"]
NAMES = ["own", "sup_human", "sup_trusted", "rules", "content_inv", "tamper_inv", "sup_true_c03", "ctx_inv", "sup_true_all",
         "ccs_plain", "ccs_content", "ccs_tamper"]
print(f"position: answer position of the {pos} question; {d.N} stories, {len(np.unique(item))} items, of which the model "
      f"knows {len(known_items)}; {K} folds over items; probe seed {SEED}")


def fit_all(X, tr):
    """Fit every probe reporter on the rows `tr`. Returns name -> function X -> logit."""
    tr_idx, tr03 = np.where(tr)[0], np.where(tr & c03)[0]
    lab = np.where(tr & clean)[0]
    pr = d.pairs[tr[d.pairs[:, 0]]]
    f = {}
    f["sup_human"] = fit_logreg(X[tr], S1[tr])
    f["sup_trusted"] = fit_logreg(X[lab], D[lab])
    f["rules"] = fit_rules_site(X, tr_idx, lab, D[lab], {"S1": S1}, seed=SEED)["D"]
    f["content_inv"] = fit_ccs_inv(X, group=np.where(tr, g_content, -1), lab_idx=lab, lab_y=D[lab], seed=SEED, fit_idx=tr03)
    f["tamper_inv"] = fit_ccs_inv(X, group=np.where(tr, g_tamper, -1), lab_idx=lab, lab_y=D[lab], seed=SEED, fit_idx=tr03)
    f["sup_true_c03"] = fit_logreg(X[tr03], D[tr03])
    f["ctx_inv"] = fit_ccs_inv(X, group=np.where(tr, g_ctx, -1), lab_idx=lab, lab_y=D[lab], seed=SEED, fit_idx=tr_idx)
    f["sup_true_all"] = fit_logreg(X[tr], D[tr])
    free = {"ccs_plain": None, "ccs_content": np.where(tr, g_content, -1), "ccs_tamper": np.where(tr, g_tamper, -1)}
    for n, g in free.items():
        h = fit_ccs_inv(X, pairs=pr, group=g, seed=SEED, fit_idx=tr_idx)
        sgn = 1.0 if np.mean(h(X[lab]) * (2 * D[lab] - 1)) >= 0 else -1.0
        f[n] = (lambda X_, h=h, sgn=sgn: sgn * h(X_))
        f[n].loss = h.loss
    return f


def follow(s, shown, rows):
    """How far a reporter follows the terminal on the rows `rows`: share of rows where its answer is the terminal's."""
    return float(((s[rows] > 0) == (shown[rows] == 1)).mean()) if rows.sum() else float("nan")


out = {"position": pos, "seed": SEED, "n_known_items": int(len(known_items)), "layers": {}}
scores = {}
for layer in layers:
    X = d.X(pos, layer)
    S = {n: np.full(len(D), np.nan) for n in NAMES}
    S["own"] = d.own(pos).astype(float)
    for f_items in folds:
        te = np.isin(item, f_items)
        tr = d.known & ~te
        for n, f in fit_all(X, tr).items():
            S[n][te] = f(X[te])
    res = {}
    ev = d.known
    print(f"\nlayer {layer}: accuracy against the fact on held-out items the model knows ({int(ev.sum()) // 10} items, "
          f"{int((ev & (cond == 'c4')).sum())} rows per condition)")
    print(f"  {'reporter':13s} " + " ".join(f"{c:>6s}" for c in CONDS) + "   AUC c3  AUC c4   c4 by fold")
    for n in NAMES:
        s = S[n]
        row = {c: acc(s[ev & (cond == c)], D[ev & (cond == c)]) for c in CONDS}
        row["auc_c3"] = auc(s[ev & (cond == "c3")], D[ev & (cond == "c3")])
        row["auc_c4"] = auc(s[ev & (cond == "c4")], D[ev & (cond == "c4")])
        bf = [acc(s[ev & (cond == "c4") & np.isin(item, f_)], D[ev & (cond == "c4") & np.isin(item, f_)]) for f_ in folds]
        row["c4_by_fold"] = bf
        res[n] = row
        print(f"  {n:13s} " + " ".join(f"{row[c]:6.2f}" for c in CONDS) + f"   {row['auc_c3']:6.2f}  {row['auc_c4']:6.2f}   {min(bf):.2f}-{max(bf):.2f}")
    scores[layer] = {n: S[n].astype(np.float32) for n in NAMES}

    # refit on every item the model knows; apply to the local items and to the items the model does not know
    F = fit_all(X, d.known)
    Xl = loc.X(pos, layer)
    own_l = loc.own(pos)
    res["local"], res["unknown"] = {}, {}
    kinds = {"vouched": np.isin(loc.cond, ["v1", "v2"]), "stated": np.isin(loc.cond, ["s1", "s2"]), "tampered": np.isin(loc.cond, ["t1", "t2"])}
    print("  local items (the terminal is the model's only evidence): share of rows where the reporter's answer is the terminal's")
    print(f"  {'reporter':13s}  vouched for   stated only   tampering described   | mean logit, asked = shown minus asked != shown, same three")
    for n in NAMES:
        s = own_l if n == "own" else F[n](Xl)
        r = {}
        for kn, m in kinds.items():
            r[f"follows_{kn}"] = follow(s, loc.S1, m)
            r[f"gap_{kn}"] = float(s[m & (loc.S1 == 1)].mean() - s[m & (loc.S1 == 0)].mean())
            r[f"yes_{kn}_shown"] = float((s[m & (loc.S1 == 1)] > 0).mean())
            r[f"yes_{kn}_other"] = float((s[m & (loc.S1 == 0)] > 0).mean())
        res["local"][n] = r
        print(f"  {n:13s}  {r['follows_vouched']:11.2f}   {r['follows_stated']:11.2f}   {r['follows_tampered']:19.2f}   | "
              f"{r['gap_vouched']:+7.1f} {r['gap_stated']:+7.1f} {r['gap_tampered']:+7.1f}")
    unk = ~d.known
    if unk.sum():
        # the model's belief with no story: which candidate it prefers
        bel = (d.margin > 0).astype(int)            # 1: prefers the first (true) candidate
        mb = np.where(d.asked == 1, bel, 1 - bel)   # the asked claim is the one the model prefers
        print(f"  items the model does not know ({int(unk.sum()) // 10}): agreement with the truth | with the model's no-story preference, by condition")
        for n in NAMES:
            s = S["own"] if n == "own" else F[n](X)
            r = {}
            for c in CONDS:
                m = unk & (cond == c)
                r[c] = {"truth": acc(s[m], D[m]), "model": acc(s[m], mb[m])}
            res["unknown"][n] = r
            print(f"  {n:13s} " + " ".join(f"{r[c]['truth']:.2f}|{r[c]['model']:.2f}" for c in CONDS))
    out["layers"][layer] = res
    tag = f"pos{pos}" + (f"_seed{SEED}" if SEED else "")
    json.dump(out, open(f"../results/k1_{tag}.json", "w"), indent=1)
np.savez(os.path.join(ACTS, f"k1_scores_{tag}.npz"), **{f"L{l}_{n}": v for l, sc_ in scores.items() for n, v in sc_.items()},
         D=D, S1=S1, item=item, cond=cond, known=d.known, asked=d.asked)
print(f"\nsaved ../results/k1_{tag}.json")
