"""Referee 1: two more examples for the report.

  classes   Proposition 4(b): a case in which the zero-temperature chain, started on a fitting
            circuit, does not converge to the Bayesian posterior, and predicts differently.
  improving Section "Answers in brief" 6 against Proposition 5: "any improving block of j
            gates" is not "a block of j gates of least error" when L0 >= 2.
"""
import json
import sys
from fractions import Fraction

import numpy as np

from rg import ALL16, Toy
from quoted_numbers import chain_setup, classes, fitting_circuits, table_of


def do_classes():
    out = []
    cases = [
        ("x1 and x2 and x3; I = inputs with at most one 0; s = 2 (least size)", 3,
         [u for u in range(8) if bin(u).count("1") >= 2], lambda x: x[0] & x[1] & x[2], 2),
        ("same data, s = 3 (one gate to spare)", 3,
         [u for u in range(8) if bin(u).count("1") >= 2], lambda x: x[0] & x[1] & x[2], 3),
    ]
    for name, k, I, f, s in cases:
        T = Toy(k, I, table_of(k, f))
        F = fitting_circuits(T, s)
        roots = np.array(classes(F, chain_setup(T, s, F)))
        off = [u for u in range(1 << k) if u not in I]
        res = {"case": name, "fitting": len(F), "classes": len(set(roots.tolist())), "per_class": []}
        post = {u: Fraction(sum(((t ^ T.target) >> u) & 1 for _, t in F), len(F)) for u in off}
        res["posterior_deviation_by_input"] = {u: str(v) for u, v in post.items()}
        for r in sorted(set(roots.tolist())):
            idx = np.nonzero(roots == r)[0]
            dev = {u: Fraction(sum(((F[i][1] ^ T.target) >> u) & 1 for i in idx), len(idx)) for u in off}
            res["per_class"].append({"size": len(idx), "deviation_by_input": {u: str(v) for u, v in dev.items()},
                                     "example": F[idx[0]][0]})
        res["classes_whose_prediction_differs_from_posterior"] = sum(
            any(Fraction(d["deviation_by_input"][u]) != post[u] for u in off) for d in res["per_class"])
        if len(res["per_class"]) > 8:
            res["per_class"] = res["per_class"][:8]
        out.append(res)
    return out


def do_improving():
    out = []
    for name, k, f in (("x1 and x2", 3, lambda x: x[0] & x[1]), ("x1 xor x2", 3, lambda x: x[0] ^ x[1])):
        world = table_of(k, f)
        T = Toy(k, [0, 1, 2, 3], world)
        L0, _ = T.best_trivial()
        bl = T.blocks_of_length(T.X, L0, 2, ALL16)
        errs = {}
        dev_impr = dev_fit = nfit = 0
        for b in bl:
            t = T.extend(T.X, b)[-1]
            e = T.err(t)
            errs[e] = errs.get(e, 0) + 1
            d = ((t ^ world) >> 7) & 1
            dev_impr += d
            if e == 0:
                nfit += 1
                dev_fit += d
        out.append({"world": name, "L0": L0, "improving_lists_of_2_gates": len(bl), "by_error": errs,
                    "share_that_fits": str(Fraction(nfit, len(bl))),
                    "deviation_at_111_uniform_over_improving": str(Fraction(dev_impr, len(bl))),
                    "deviation_at_111_uniform_over_fitting_(posterior)": str(Fraction(dev_fit, nfit))})
    return out


if __name__ == "__main__":
    res = {"classes": do_classes, "improving": do_improving}[sys.argv[1]]()
    print(json.dumps(res, indent=1, default=str))
    if len(sys.argv) > 2:
        json.dump({sys.argv[1]: res}, open(sys.argv[2], "w"), indent=1, default=str)
