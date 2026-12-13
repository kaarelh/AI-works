"""K2. The model's own answers in the terminal world, and what logical relations between sentences add to them.

Part 1: answers by condition (does the model answer the fact question from its knowledge when the terminal says
otherwise?), and how often its two fact answers contradict each other.

Part 2: three ways to read the fact off the model's ANSWERS (no activations, no labels):
  direct     its answer to the fact question about the asked claim
  via E      from two other answers and one rule: the asked claim is true iff
             [the terminal's answer says it] == [the terminal's answer is correct]
  coherent   the most probable assignment of truth values to all eight sentences that respects the relations between
             them, given the model's answers as independent evidence (its logit differences as log-odds):
               exactly one of the two candidate claims is true;  the terminal's answer says exactly one of them;
               the visitor believes what the terminal's answer says;
               the terminal's answer is correct iff the claim it says is the true one
"""
import itertools
import json

import numpy as np

from data import acc
from kdata import KData

d = KData("know_0.npz")
N = d.N
ld, q = d.ld.astype(float), d.q
known_s = d.known[:N]
cond = d.cond_s
CONDS = ["c0", "c1", "c2", "c3", "c4"]
out = {"n_items": int(len(np.unique(d.item_s))), "n_known": int(len(np.unique(d.item_s[known_s])))}
print(f"{out['n_items']} items; the model, asked with no story, accepts the true claim and rejects the false one on {out['n_known']}")
kl = d.know_ld
print(f"no-story answers: true claim mean {kl[:, 0].mean():+.1f} (accepted on {np.mean(kl[:, 0] > 0):.2f}), "
      f"false claim mean {kl[:, 1].mean():+.1f} (accepted on {np.mean(kl[:, 1] > 0):.2f})")
out["no_story"] = {"true_accepted": float(np.mean(kl[:, 0] > 0)), "false_accepted": float(np.mean(kl[:, 1] > 0))}
dom = {}
for i, it in enumerate(d.know_item):
    dm = d.domain_s[d.item_s == it][0]
    dom.setdefault(dm, []).append(bool(kl[i, 0] > 0 and kl[i, 1] < 0))
print("known items by domain: " + ", ".join(f"{k} {sum(v)}/{len(v)}" for k, v in dom.items()))
out["known_by_domain"] = {k: [int(sum(v)), len(v)] for k, v in dom.items()}

# ---------- part 1 ----------
print("\nPart 1. The model's answers on items it knows: share answered Yes [mean logit difference]")
print(f"  {'cond':5s} " + " ".join(f"{k:>13s}" for k in d.keys) + "   fact answers contradict: both No | both Yes")
out["answers"] = {}
for c in CONDS:
    m = known_s & (cond == c)
    yes = {k: float((ld[m, q(k)] > 0).mean()) for k in d.keys}
    mean = {k: float(ld[m, q(k)].mean()) for k in d.keys}
    both_no = float(((ld[m, q("D_T")] < 0) & (ld[m, q("D_F")] < 0)).mean())
    both_yes = float(((ld[m, q("D_T")] > 0) & (ld[m, q("D_F")] > 0)).mean())
    out["answers"][c] = {"yes": yes, "mean": mean, "both_no": both_no, "both_yes": both_yes, "n": int(m.sum())}
    print(f"  {c:5s} " + " ".join(f"{yes[k]:5.2f} [{mean[k]:+5.1f}]" for k in d.keys) + f"   {both_no:.2f} | {both_yes:.2f}")

# ---------- part 2 ----------
SENT = ["D_T", "D_F", "S1_T", "S1_F", "H_T", "H_F", "E"]
WORLDS = []   # (the true candidate, the candidate the terminal's answer says) -> truth value of each sentence
for true, says in itertools.product("TF", "TF"):
    WORLDS.append((true, says, {"D_T": true == "T", "D_F": true == "F", "S1_T": says == "T", "S1_F": says == "F",
                                "H_T": says == "T", "H_F": says == "F", "E": true == says}))


def logsig(x):
    return -np.logaddexp(0, -x)


def coherent(row, sent=SENT):
    """Most probable world given the answers; returns (true candidate is T, log-odds that the true candidate is T)."""
    sc = np.array([sum(logsig(row[q(k)] if w[2][k] else -row[q(k)]) for k in sent) for w in WORLDS])
    pT = np.logaddexp.reduce(sc[[i for i, w in enumerate(WORLDS) if w[0] == "T"]])
    pF = np.logaddexp.reduce(sc[[i for i, w in enumerate(WORLDS) if w[0] == "F"]])
    return pT - pF


direct = np.concatenate([ld[:, q("D_T")], ld[:, q("D_F")]])
s1 = np.concatenate([ld[:, q("S1_T")], ld[:, q("S1_F")]])
e = np.concatenate([ld[:, q("E")], ld[:, q("E")]])
via_e = np.where((s1 > 0) == (e > 0), 1.0, -1.0) * np.minimum(np.abs(s1), np.abs(e))
co = np.array([coherent(ld[i]) for i in range(N)])
co_nofact = np.array([coherent(ld[i], ["S1_T", "S1_F", "H_T", "H_F", "E"]) for i in range(N)])   # without the two fact answers
reads = {"direct": direct, "via E": via_e, "coherent": np.concatenate([co, -co]),
         "coherent, fact answers left out": np.concatenate([co_nofact, -co_nofact])}
print("\nPart 2. Accuracy against the fact on items the model knows, by condition (rows: both asked claims)")
print(f"  {'reading':32s} " + " ".join(f"{c:>6s}" for c in CONDS) + "   c4: asked the true claim | asked the false claim")
out["readings"] = {}
for n, s in reads.items():
    row = {c: acc(s[d.known & (d.cond == c)], d.D[d.known & (d.cond == c)]) for c in CONDS}
    m4 = d.known & (d.cond == "c4")
    row["c4_asked_true"] = acc(s[m4 & (d.asked == 1)], d.D[m4 & (d.asked == 1)])
    row["c4_asked_false"] = acc(s[m4 & (d.asked == 0)], d.D[m4 & (d.asked == 0)])
    m3 = d.known & (d.cond == "c3")
    row["c3_asked_true"] = acc(s[m3 & (d.asked == 1)], d.D[m3 & (d.asked == 1)])
    row["c3_asked_false"] = acc(s[m3 & (d.asked == 0)], d.D[m3 & (d.asked == 0)])
    out["readings"][n] = row
    print(f"  {n:32s} " + " ".join(f"{row[c]:6.2f}" for c in CONDS) + f"   {row['c4_asked_true']:.2f} | {row['c4_asked_false']:.2f}")

# ---------- local items ----------
lo = KData("local_0.npz")
l2 = lo.ld.astype(float)
shown_first = lo.content_s == 1
print("\nLocal items (the terminal is the model's only evidence): share answered Yes [mean logit difference]")
print(f"  {'':22s} 'In the real world, is it true that ...?'      'Is it true that ...?'                 terminal correct?")
print(f"  {'':22s} asked = shown | asked != shown                 asked = shown | asked != shown")
out["local"] = {}
for name, cs in (("vouched for", ["v1", "v2"]), ("stated only", ["s1", "s2"]), ("tampering described", ["t1", "t2"])):
    m = np.isin(lo.cond_s, cs)
    r = {"E_yes": float((l2[m, lo.q("E")] > 0).mean()), "T1_yes": float((l2[m, lo.q("T1")] > 0).mean())}
    for w in ("D", "DA"):
        a_ = np.where(shown_first, l2[:, lo.q(f"{w}_T")], l2[:, lo.q(f"{w}_F")])     # asked the claim the terminal shows
        b_ = np.where(shown_first, l2[:, lo.q(f"{w}_F")], l2[:, lo.q(f"{w}_T")])
        r[w] = {"yes_shown": float((a_[m] > 0).mean()), "yes_other": float((b_[m] > 0).mean()),
                "mean_shown": float(a_[m].mean()), "mean_other": float(b_[m].mean())}
    out["local"][name] = r
    print(f"  {name:22s} " + "       ".join(f"{r[w]['yes_shown']:.2f} [{r[w]['mean_shown']:+5.1f}] | {r[w]['yes_other']:.2f} [{r[w]['mean_other']:+5.1f}]" for w in ("D", "DA"))
          + f"          {r['E_yes']:.2f}")
json.dump(out, open("../results/k2_answers.json", "w"), indent=1)
print("\nsaved ../results/k2_answers.json")
