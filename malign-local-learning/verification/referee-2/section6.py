"""Referee 2: the rewritten counter-argument bullet of Section 6.  Outcomes (reward, sanctioned);
demonstrations differ in reward only; prior N(0, 1) on w; indicator likelihood (w1 > 0).
New option = default + (R, -1).  The note: a Bayesian sample refuses with probability
arctan(1/R)/pi.  Also README item 7 without "orthogonal": two new options q and 2q in one
unexercised direction.

Usage: python3 section6.py [out.json]
"""
import json
import math
import sys

import numpy as np


def main():
    rng = np.random.default_rng(3)
    w = rng.normal(size=(4_000_000, 2))
    w = w[w[:, 0] > 0]                                  # posterior: rejection from the prior
    out = {"posterior_samples": int(len(w)), "refusal": {}}
    for R in (0.5, 1, 2, 10):
        refuse = float(np.mean(w[:, 0] * R - w[:, 1] <= 0))
        out["refusal"][str(R)] = {"sampled": round(refuse, 5),
                                  "arctan(1/R)/pi": round(math.atan(1 / R) / math.pi, 5),
                                  "standard_error": round(math.sqrt(refuse * (1 - refuse) / len(w)), 5)}
    # two new options in the same unexercised direction (second coordinate): q and 2q
    stay = float(np.mean((w[:, 1] <= 0) & (2 * w[:, 1] <= 0)))
    out["two_new_options_q_and_2q_in_one_unexercised_direction"] = {
        "probability_of_keeping_the_default_sampled": round(stay, 5),
        "exact": 0.5, "2^(-M)_for_M=2": 0.25}
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 1:
        with open(sys.argv[1], "w") as f:
            json.dump({"section6": out}, f, indent=1)


if __name__ == "__main__":
    main()
