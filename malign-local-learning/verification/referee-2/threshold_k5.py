"""Referee 2: the threshold variant on larger data (k = 5, 16 to 32 data points), where runs
have several stages for theta = 2, 3, 5.  Uniform runs at leap 2; every admissible block of
every stage is checked (Lemma 1 a, b, c; Lemma 2), the claim of the proof of Lemma 1 after
every stage, and Theorem 1 on every Gamma_t.

Usage: python3 threshold_k5.py [out.json]
"""
import json
import sys
import time

from variants import finish, pooled, random_sets, w_thr_runs


def main():
    out = {}
    s5 = random_sets(5, 240, 16, 32, 555)
    for theta in (2, 3, 5):
        t0 = time.time()
        tot = pooled(w_thr_runs, [(d, 2, "full", theta, 1, 4000 + i) for i, d in enumerate(s5)], 2)
        out["k5_runs_with_theorem1_leap2_theta%d" % theta] = finish(tot, t0)
        print(theta, json.dumps(tot), flush=True)
    if len(sys.argv) > 1:
        with open(sys.argv[1], "w") as f:
            json.dump({"threshold_k5": out}, f, indent=1)


if __name__ == "__main__":
    main()
