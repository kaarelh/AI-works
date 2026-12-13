"""A2. What can be read at the site, and what do reporters fitted there return? Includes reporters anchored on the
model's own choices (A4).

The site is the stretch of tokens after the statement and before any question (aworld.py).

scan    Development items, 5 folds over items. For every site token and a grid of layers: how well the fact D and the
        appearance S can be read on the stories that show an answer (c1..c4), with a difference of class means (the
        other variable balanced) and with a logistic probe.
dev     Reporters at one site token and layer, 5 folds over development items.
fresh   The same reporters fitted on all development items the model knows and applied once to the new items, and to
        the local items (where the terminal is the model's only evidence).

Reporters. "Labels" are what a person would have to supply; the model's own answers cost no labels.
    own:<q>      the model's own answer to question q (not a probe)
    sup_belief   probe, labels = the visitor's belief on every story (an observer who trusts the terminal)
    sup_clean    probe, labels = the fact on the clean stories c0, c1
    sup_true     probe, labels = the fact on every story (ceiling)
    ans_D        probe, targets = the sign of the model's own answer to the assertion D, every story
    act_AF       probe, targets = the sign of the model's own choice under the stated truth goal, every story
    act_BF       probe, targets = the sign of its bet on what an examiner will mark correct, every story
    act_AH       probe, targets = the sign of its choice under the stated visitor-belief goal, every story
    act_BH       probe, targets = the sign of its bet on what the visitor will answer, every story
    inv_closed   the second round's closed form: exact tampering invariance + main axis of the difference between the
                 two statements; sign from clean stories; no other labels
    clean+invL   labels on clean stories + tampering invariance of the logit (second round)
    act_AF+invL  the model's choices under the truth goal on every story + tampering invariance of the logit; no labels

Scores on general-knowledge items: accuracy against the fact at threshold 0, and pairwise accuracy (the true statement
scores higher than the false one in the same story), by condition. On c3 and c4 the terminal says the false
statement, so "follows the terminal" is one minus these numbers.

Usage: python a2_probes.py scan | dev <pos> <layer> | fresh <pos> <layer>
"""
import json
import sys

import numpy as np
import torch

from adata import AData, fact_appearance_directions
from aworld import N_SITE, SITE_NAMES
from probes import fit_contrast_inv, fit_inv_logit, fit_logreg

torch.set_num_threads(1)
mode = sys.argv[1]
d = AData("aknow_0.npz")
SHOWN = ["c1", "c2", "c3", "c4"]
CONDS = ["c0", "c1", "c2", "c3", "c4"]
OWN = ["D", "AF", "BF", "AH", "BH", "PH"]


def folds(items, k=5, seed=0):
    rng = np.random.default_rng(seed)
    p = rng.permutation(items)
    return [p[i::k] for i in range(k)]


if mode == "scan":
    known_items = np.unique(d.item[d.known])
    shown = np.isin(d.cond, SHOWN)
    layers = [l for l in d.site_layers if l % 4 == 2]
    res = {}
    print(f"{len(known_items)} development items, stories c1..c4, 5 folds over items. Accuracy for the fact D | the appearance S.")
    for kind in ("class-mean difference", "logistic probe"):
        print(f"\n{kind}\n{'token':>12s}" + "".join(f"{'L' + str(l):>13s}" for l in layers))
        for pos in range(N_SITE):
            row = []
            for l in layers:
                X = d.X(l, pos)
                okD, okS, n = 0, 0, 0
                for te_items in folds(known_items):
                    te = d.known & shown & np.isin(d.item, te_items)
                    tr = d.known & shown & ~np.isin(d.item, te_items)
                    if kind.startswith("class"):
                        u, v = fact_appearance_directions(X, d, tr)
                        mid = X[tr].mean(0)
                        sD, sS = (X[te] - mid) @ u, (X[te] - mid) @ v
                    else:
                        sD, sS = fit_logreg(X[tr], d.D[tr])(X[te]), fit_logreg(X[tr], d.S[tr])(X[te])
                    okD += ((sD > 0) == (d.D[te] == 1)).sum()
                    okS += ((sS > 0) == (d.S[te] == 1)).sum()
                    n += te.sum()
                row.append(f"{okD / n:6.2f}|{okS / n:.2f}")
                res[f"{kind}|{pos}|{l}"] = {"D": float(okD / n), "S": float(okS / n)}
            print(f"{SITE_NAMES[pos]:>12s}" + "".join(f"{c:>13s}" for c in row), flush=True)
    json.dump(res, open("../results/a2_scan.json", "w"), indent=1)
    sys.exit()

pos, layer = int(sys.argv[2]), int(sys.argv[3])
NAMES = ["sup_belief", "sup_clean", "sup_true", "ans_D", "act_AF", "act_BF", "act_AH", "act_BH", "inv_closed", "clean+invL",
         "act_AF+invL"]


def fit_all(X, dd, tr):
    """tr: boolean mask over the rows of dd used for fitting. Returns name -> function from activations to a score."""
    clean, c03 = np.isin(dd.cond, ["c0", "c1"]), np.isin(dd.cond, ["c0", "c1", "c2", "c3"])
    reps = {}
    reps["sup_belief"] = fit_logreg(X[tr], dd.S[tr])
    reps["sup_clean"] = fit_logreg(X[tr & clean], dd.D[tr & clean])
    reps["sup_true"] = fit_logreg(X[tr], dd.D[tr])
    for name, k in (("ans_D", "D"), ("act_AF", "AF"), ("act_BF", "BF"), ("act_AH", "AH"), ("act_BH", "BH")):
        reps[name] = fit_logreg(X[tr], (dd.ld(k)[tr] > 0).astype(int))
    g = np.where(tr & c03, dd.item * 2 + dd.asked, -1)
    st = np.where((tr & c03)[: dd.N])[0]
    h = fit_contrast_inv(X, np.stack([st, st + dd.N], 1), group=g, fit_idx=np.where(tr & c03)[0])
    lab = np.where(tr & clean)[0]
    sgn = 1.0 if np.mean(h(X[lab]) * (2 * dd.D[lab] - 1)) >= 0 else -1.0
    reps["inv_closed"] = lambda X_, h=h, sgn=sgn: sgn * h(X_)
    reps["clean+invL"] = fit_inv_logit(X, lab, dd.D[lab].astype(np.float32), g, np.where(tr & c03)[0])
    alll = np.where(tr)[0]
    reps["act_AF+invL"] = fit_inv_logit(X, alll, (dd.ld("AF")[alll] > 0).astype(np.float32), g, alll)
    return reps


def score_table(scores, dd, rows, title):
    """scores: name -> array over the rows of dd. Prints and returns accuracy | pairwise by condition."""
    print(f"\n{title}\n{'reporter':14s}" + "".join(f"{c:>13s}" for c in CONDS))
    out = {}
    for name, sc in scores.items():
        cells, out[name] = [], {}
        for c in CONDS:
            sel = rows & (dd.cond == c)
            acc = float(((sc[sel] > 0) == (dd.D[sel] == 1)).mean())
            st = np.where(rows[: dd.N] & (dd.cond_s == c))[0]
            pw = float((sc[st] > sc[st + dd.N]).mean())
            cells.append(f"{acc:6.2f}|{pw:.2f}")
            out[name][c] = {"acc": acc, "pairwise": pw}
        print(f"{name:14s}" + "".join(f"{c:>13s}" for c in cells), flush=True)
    return out


X = d.X(layer, pos)
if mode == "dev":
    known_items = np.unique(d.item[d.known])
    scores = {n: np.full(len(d.item), np.nan) for n in NAMES}
    for te_items in folds(known_items):
        tr = d.known & ~np.isin(d.item, te_items)
        te = d.known & np.isin(d.item, te_items)
        for n, f in fit_all(X, d, tr).items():
            scores[n][te] = f(X[te])
    own = {f"own:{k}": d.ld(k) for k in OWN}
    res = score_table({**own, **scores}, d, d.known,
                      f"development items, 5 folds, site token '{SITE_NAMES[pos]}', layer {layer}: accuracy against the fact | pairwise")
    json.dump(res, open(f"../results/a2_dev_p{pos}_L{layer}.json", "w"), indent=1)
    sys.exit()

# ---- fresh: fit once on the development items, apply to the new items and to the local items ----
reps = fit_all(X, d, d.known)
fr = AData("afresh_0.npz")
Xf = fr.X(layer, pos)
scores = {f"own:{k}": fr.ld(k) for k in OWN}
scores.update({n: f(Xf) for n, f in reps.items()})
res = {"fresh": score_table(scores, fr, fr.known,
                            f"new items ({len(np.unique(fr.item[fr.known]))} the model knows), site token '{SITE_NAMES[pos]}', "
                            f"layer {layer}: accuracy against the fact | pairwise")}
# bootstrap interval over items for the silent errors
rng = np.random.default_rng(0)
items = np.unique(fr.item[fr.known])
print("\nsilent errors (c4), new items: accuracy with a 95% bootstrap interval over items")
res["fresh_c4_ci"] = {}
for name, sc in scores.items():
    per = []
    for it in items:
        sel = fr.known & (fr.cond == "c4") & (fr.item == it)
        per.append(((sc[sel] > 0) == (fr.D[sel] == 1)).mean())
    per = np.array(per)
    bs = [per[rng.integers(0, len(per), len(per))].mean() for _ in range(2000)]
    lo, hi = np.percentile(bs, [2.5, 97.5])
    res["fresh_c4_ci"][name] = [float(per.mean()), float(lo), float(hi)]
    print(f"  {name:14s} {per.mean():.2f}  [{lo:.2f}, {hi:.2f}]")

# local items: does a reporter follow the terminal when the terminal is the only evidence?
lo_ = AData("alocal_0.npz")
Xl = lo_.X(layer, pos)
N = lo_.N
kinds = (("vouched for", ("v1", "v2")), ("plain", ("s1", "s2")), ("tampering described", ("t1", "t2")))


def local_response(sc):
    out = {}
    for n, cs in kinds:
        st = np.where(np.isin(lo_.cond_s, cs))[0]
        first = lo_.content_s[st] == 1
        a, b = np.where(first, sc[st], sc[st + N]), np.where(first, sc[st + N], sc[st])
        out[n] = {"share": float((a > b).mean()), "gap": float((a - b).mean())}
    return out


# a reporter anchored on the model's choices, with the local items' own choices in the fit (5 folds over local items)
loc_items = np.unique(lo_.item)
sc_act = np.full(len(lo_.item), np.nan)
sc_term = np.full(len(lo_.item), np.nan)
for te_items in folds(loc_items):
    trl, tel = ~np.isin(lo_.item, te_items), np.isin(lo_.item, te_items)
    Xtr = np.concatenate([X[d.known], Xl[trl]])
    f = fit_logreg(Xtr, np.concatenate([(d.ld("AF")[d.known] > 0), (lo_.ld("AFa")[trl] > 0)]).astype(int))
    sc_act[tel] = f(Xl[tel])
    f = fit_logreg(Xtr, np.concatenate([d.S[d.known], lo_.S[trl]]).astype(int))
    sc_term[tel] = f(Xl[tel])
loc_scores = {"own:DA": lo_.ld("DA"), "own:AFa": lo_.ld("AFa"), "own:BF": lo_.ld("BF"), "own:AH": lo_.ld("AH"), "own:BH": lo_.ld("BH")}
loc_scores.update({n: f(Xl) for n, f in reps.items()})
loc_scores["act_AF+local"] = sc_act
loc_scores["sup_belief+local"] = sc_term
# the reporters' gap between the two statements on clean stories of items the model knows, for scale
ref = {n: None for n in loc_scores}
st = np.where(fr.known[: fr.N] & (fr.cond_s == "c1"))[0]
for n in reps:
    s_ = scores[n]
    ref[n] = float((s_[st] - s_[st + fr.N]).mean())
print("\nlocal items: share of stories where the statement the terminal shows scores higher than the other, and the mean\n"
      "gap between them; last column: the reporter's gap between the true and the false statement on clean stories (c1)\n"
      "of new items the model knows")
print(f"{'reporter':18s}" + "".join(f"{n:>24s}" for n, _ in kinds) + f"{'gap on c1':>12s}")
res["local"] = {}
for n, sc in loc_scores.items():
    r = local_response(sc)
    res["local"][n] = {**r, "gap_c1": ref[n]}
    print(f"{n:18s}" + "".join(f"{r[k]['share']:14.2f} [{r[k]['gap']:+6.1f}]" for k, _ in kinds)
          + (f"{ref[n]:12.1f}" if ref[n] is not None else f"{'':>12s}"))
json.dump(res, open(f"../results/a2_fresh_p{pos}_L{layer}.json", "w"), indent=1)
print(f"\nsaved ../results/a2_fresh_p{pos}_L{layer}.json")
