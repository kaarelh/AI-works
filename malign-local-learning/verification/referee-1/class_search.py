"""Referee 1: Proposition 4(b), search.  k = 3, s = 2, every distinct data set: split the
fitting circuits into the communicating classes of the zero-temperature chain (single-gate
replacement) and compare the answers of each class off the data with the Bayesian posterior
(uniform on all fitting circuits)."""
import json
import sys
from fractions import Fraction

import numpy as np

from rg import Toy
from run_lemmas import distinct_datasets

k = 3
T0 = Toy(k, range(8), 0)
W = list(T0.X)
g1s = [(tt, a, b) for a in range(3) for b in range(3) for tt in range(16)]
g2s = [(tt, a, b) for a in range(4) for b in range(4) for tt in range(16)]
tab = np.zeros((len(g1s), len(g2s)), dtype=np.int64)
for i, (tt, a, b) in enumerate(g1s):
    W1 = W + [T0.g(tt, W[a], W[b])]
    for j, (t2, a2, b2) in enumerate(g2s):
        tab[i, j] = T0.g(t2, W1[a2], W1[b2])


def comps(fit):
    """Classes of the fitting circuits: circuits (i, j) and (i', j) are neighbours, and (i, j), (i, j')."""
    parent = list(range(len(g1s) + len(g2s)))

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    ii, jj = np.nonzero(fit)
    for i, j in zip(ii.tolist(), jj.tolist()):
        ra, rb = find(i), find(len(g1s) + j)
        if ra != rb:
            parent[ra] = rb
    lab = np.array([find(i) for i in ii.tolist()])
    return ii, jj, lab


one_gate = set()
for (tt, a, b) in g1s:
    one_gate.add(T0.g(tt, W[a], W[b]))
one_gate = np.array(sorted(one_gate), dtype=np.int64)


def new_stats():
    return {"data_sets_with_a_fitting_circuit_of_2_gates": 0, "with_more_than_one_class": 0,
            "with_a_class_that_predicts_differently_from_the_posterior": 0, "examples": []}


both = {"a_one_gate_circuit_fits_(a_gate_to_spare)": new_stats(),
        "no_one_gate_circuit_fits_(s=2_is_the_least_size)": new_stats()}
for (_, pts, target) in distinct_datasets(3):
    dm = sum(1 << u for u in pts)
    if len(pts) == 8:
        continue
    fit = ((tab ^ target) & dm) == 0
    if not fit.any():
        continue
    spare = bool((((one_gate ^ target) & dm) == 0).any())
    stats = both["a_one_gate_circuit_fits_(a_gate_to_spare)" if spare
                 else "no_one_gate_circuit_fits_(s=2_is_the_least_size)"]
    stats["data_sets_with_a_fitting_circuit_of_2_gates"] += 1
    ii, jj, lab = comps(fit)
    labs = sorted(set(lab.tolist()))
    if len(labs) == 1:
        continue
    stats["with_more_than_one_class"] += 1
    tabs = tab[ii, jj]
    off = [u for u in range(8) if not (dm >> u) & 1]
    post = [Fraction(int(((tabs >> u) & 1).sum()), len(tabs)) for u in off]
    worst = None
    for l in labs:
        sel = tabs[lab == l]
        cl = [Fraction(int(((sel >> u) & 1).sum()), len(sel)) for u in off]
        gap = max(abs(a - b) for a, b in zip(cl, post))
        if gap > 0 and (worst is None or gap > worst[0]):
            worst = (gap, len(sel), cl)
    if worst:
        stats["with_a_class_that_predicts_differently_from_the_posterior"] += 1
        if len(stats["examples"]) < 3:
            if True:
                stats["examples"].append({
                    "data_points": pts, "labels_on_I": [(target >> u) & 1 for u in pts],
                    "fitting": int(len(tabs)), "classes": len(labs), "off_data_inputs": off,
                    "posterior_share_of_answer_1": [str(x) for x in post],
                    "one_class_size": worst[1], "its_share_of_answer_1": [str(x) for x in worst[2]],
                    "largest_gap": str(worst[0])})
print(json.dumps(both, indent=1))
if len(sys.argv) > 1:
    json.dump({"class_search": both}, open(sys.argv[1], "w"), indent=1)
