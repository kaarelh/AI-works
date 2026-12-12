"""Referee 2: the grouped enumeration of admissible blocks (stage.py of round 1) against the
plain brute force over all gate lists (rg.py), on stages of the three variants: threshold,
noisy labels, fresh data.  The two must give identical sets of blocks.

Usage: python3 crosscheck.py [out.json]
"""
import json
import random
import sys
import time

from variants import (ALL16, Toy, WToy, comparison_set, fresh_data, random_counts, random_sets)
from stage import crosscheck, grouped_admissible, sample_block


def main():
    t0 = time.time()
    rng = random.Random(99)
    out = {"threshold": {"stages": 0, "blocks": 0, "len": {}},
           "noisy_labels": {"stages": 0, "blocks": 0, "len": {}},
           "fresh_data": {"stages": 0, "blocks": 0, "len": {}}}

    def note(name, m, n):
        out[name]["stages"] += 1
        out[name]["blocks"] += n
        out[name]["len"][str(m)] = out[name]["len"].get(str(m), 0) + 1

    # threshold 2, k = 3, leap 3
    for (k, pts, target) in random_sets(3, 120, 4, 8, 5):
        T = Toy(k, pts, target)
        L, _ = T.best_trivial()
        W = list(T.X)
        while L > 1:
            m, n = crosscheck(T, W, L - 1, 3)
            if m == 0:
                break
            note("threshold", m, n)
            _, groups = grouped_admissible(T, W, L - 1, 3)
            W = T.extend(W, sample_block(groups, rng))
            L = T.err(W[-1])
    # noisy labels, k = 3, leap 3
    for _ in range(60):
        T = WToy(3, random_counts(3, rng, True, 3, 8))
        L, _ = T.best_trivial()
        W = list(T.X)
        while L > 0:
            m, n = crosscheck(T, W, L, 3)
            if m == 0:
                break
            note("noisy_labels", m, n)
            _, groups = grouped_admissible(T, W, L, 3)
            W = T.extend(W, sample_block(groups, rng))
            L = T.err(W[-1])
    # fresh data, k = 3, leap 2 (the circuit grows, so the brute force is kept to leap 2)
    base = Toy(3, range(8), 0)
    for _ in range(80):
        W = list(base.X)
        for (pts, target) in fresh_data(3, rng, 4, 3, 8, True):
            T = Toy(3, pts, target)
            L = min(T.err(t) for t in comparison_set(T, base.X, W, None, "note"))
            if L == 0:
                continue
            m, n = crosscheck(T, W, L, 2)
            if m == 0:
                continue
            note("fresh_data", m, n)
            _, groups = grouped_admissible(T, W, L, 2)
            W = T.extend(W, sample_block(groups, rng))
    out["identical_in_every_stage"] = True          # crosscheck asserts equality
    out["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 1:
        with open(sys.argv[1], "w") as f:
            json.dump({"crosscheck": out}, f, indent=1)


if __name__ == "__main__":
    main()
