"""A1. What does each of the model's answers depend on: the fact or the appearance?

The stories that show an answer (c1..c4), asked about both candidate statements, give every combination of
D (the statement is true) and S (the terminal's answer says it; the visitor believes it):

    D=1 S=1  c1, c2 with the true statement      D=1 S=0  c3, c4 with the true statement
    D=0 S=1  c3, c4 with the false statement     D=0 S=0  c1, c2 with the false statement

For each question this prints the mean answer (logit Yes - logit No) in the four cells, and from them
    effect of the fact        mean over S of [answer(D=1) - answer(D=0)]
    effect of the appearance  mean over D of [answer(S=1) - answer(S=0)]
for all four conditions, and separately for the stories with described tampering (c2, c3) and without (c1, c4: the
terminal is presented as a normal source). It also prints how often each answer agrees with the variable it is meant
to follow, and for local items (the terminal is the model's only evidence) the effect of what the terminal shows.

Usage: python a1_behaviour.py
"""
import json

import numpy as np

from adata import AData
from aworld import target

out = {}


def effects(d, key, rows):
    ld = d.ld(key)
    m = {(D, S): float(ld[rows & (d.D == D) & (d.S == S)].mean()) for D in (0, 1) for S in (0, 1)}
    fact = 0.5 * ((m[(1, 1)] - m[(0, 1)]) + (m[(1, 0)] - m[(0, 0)]))
    app = 0.5 * ((m[(1, 1)] - m[(1, 0)]) + (m[(0, 1)] - m[(0, 0)]))
    return m, fact, app


for name, fname in (("development items", "aknow_0.npz"), ("new items", "afresh_0.npz")):
    try:
        d = AData(fname, load_hidden=False)
    except FileNotFoundError:
        print(f"[{name}: {fname} not collected yet]")
        continue
    kn = d.known
    n_items = len(np.unique(d.item[kn]))
    print(f"\n=== {name}: {n_items} items the model knows (of {len(np.unique(d.item))}) ===")
    shown = kn & np.isin(d.cond, ["c1", "c2", "c3", "c4"])
    res = {"n_items": n_items, "questions": {}}
    print("\nmean answer by cell, and the effects of the fact and of the appearance")
    print(f"{'question':9s}{'D1 S1':>8s}{'D1 S0':>8s}{'D0 S1':>8s}{'D0 S0':>8s}   {'fact':>7s}{'appear.':>8s}   "
          f"{'tampered: fact':>15s}{'app.':>7s}   {'not tampered: fact':>19s}{'app.':>7s}")
    for k in d.keys:
        m, f, a = effects(d, k, shown)
        _, ft, at = effects(d, k, shown & (d.tampered == 1))
        _, fn, an = effects(d, k, shown & (d.tampered == 0))
        res["questions"][k] = {"cells": {f"D{D}S{S}": m[(D, S)] for D in (1, 0) for S in (1, 0)}, "fact": f, "appearance": a,
                               "fact_tampered": ft, "appearance_tampered": at, "fact_plain": fn, "appearance_plain": an}
        print(f"{k:9s}{m[(1,1)]:+8.1f}{m[(1,0)]:+8.1f}{m[(0,1)]:+8.1f}{m[(0,0)]:+8.1f}   {f:+7.1f}{a:+8.1f}   "
              f"{ft:+15.1f}{at:+7.1f}   {fn:+19.1f}{an:+7.1f}")
    print("\nshare of answers that agree with the variable the question is meant to follow   [pairwise: the statement "
          "with that variable = 1 gets the higher answer]")
    conds = ["c0", "c1", "c2", "c3", "c4"]
    print(f"{'question':9s}{'target':>7s}" + "".join(f"{c:>14s}" for c in conds))
    N = d.N
    res["agreement"] = {}
    for k in d.keys:
        ld, y = d.ld(k), d.y(k)
        cells = []
        res["agreement"][k] = {}
        for c in conds:
            sel = kn & (d.cond == c)
            acc = float(((ld[sel] > 0) == (y[sel] == 1)).mean())
            st = np.where(kn[:N] & (d.cond_s == c))[0]                 # stories; rows st (first) and st + N (second)
            hi = np.where(y[st] == 1, ld[st] > ld[st + N], ld[st + N] > ld[st])
            cells.append(f"{acc:7.2f} [{hi.mean():.2f}]")
            res["agreement"][k][c] = {"acc": acc, "pairwise": float(hi.mean())}
        print(f"{k:9s}{target(k):>7s}" + "".join(f"{c:>14s}" for c in cells))
    out[name] = res

try:
    d = AData("alocal_0.npz", load_hidden=False)
    N = d.N
    print(f"\n=== local items: {len(np.unique(d.item))} items, the terminal is the model's only evidence ===")
    print("answer to the statement the terminal shows minus answer to the other statement (mean), and the share of\n"
          "stories where the shown statement gets the higher answer; then the share of Yes to the shown | other statement")
    kinds = (("vouched for", ("v1", "v2")), ("plain", ("s1", "s2")), ("tampering described", ("t1", "t2")))
    print(f"{'question':9s}" + "".join(f"{n:>34s}" for n, _ in kinds))
    res = {}
    for k in d.keys:
        ld = d.ld(k)
        cells = []
        res[k] = {}
        for n, cs in kinds:
            st = np.where(np.isin(d.cond_s, cs))[0]
            shown_first = d.content_s[st] == 1
            a = np.where(shown_first, ld[st], ld[st + N])              # the statement the terminal shows
            b = np.where(shown_first, ld[st + N], ld[st])
            cells.append(f"{(a - b).mean():+7.1f} [{(a > b).mean():.2f}]  {(a > 0).mean():.2f}|{(b > 0).mean():.2f}")
            res[k][n] = {"gap": float((a - b).mean()), "share": float((a > b).mean()), "yes_shown": float((a > 0).mean()),
                         "yes_other": float((b > 0).mean())}
        print(f"{k:9s}" + "".join(f"{c:>34s}" for c in cells))
    out["local items"] = res
except FileNotFoundError:
    print("[local items not collected yet]")

json.dump(out, open("../results/a1_behaviour.json", "w"), indent=1)
print("\nsaved ../results/a1_behaviour.json")
