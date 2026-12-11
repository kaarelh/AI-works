"""Checks of the variants of Definition 1 (note, "Variants" after Lemma 1), of the
sequence form of Theorem 1, and a negative control for strict improvement.

(i)   Threshold: a block is improving only if it lowers the error by at least theta.
(ii)  Fresh data: stage t has its own data set I_t; a block is improving if on I_t its
      last gate has fewer errors than every constant and every wire so far and its
      negation.  The claim is that each admissible block passes the checks of Lemma 1
      and Lemma 2 relative to I_t, and that the final circuit is lean on the union.
(iii) Weighted data: err is a weighted count of disagreements.
(iv)  Sequence form: the data are the positions n < N of a random sequence (the input
      is the binary index of the position).  Lemma 1 and Lemma 2 are checked as usual;
      for N a power of two the hypothesis must have period N.
(v)   Negative control: Definition 1 with "at most as many errors" in place of
      "strictly fewer".  Lemma 1 must fail.

At every stage every admissible block is checked.  Writes results/variants.json.
"""
import json
import os
import random

from growth import (Circuit, Data, check_block, depends_on, full_mask, gate,
                    improving_blocks, popcount, trivial_hypotheses)

HERE = os.path.dirname(os.path.abspath(__file__))


def lean_on(circ, dmask):
    """Violations of leanness of the whole circuit on the data points in dmask."""
    k = circ.data.k
    bad = 0
    for i, _ in enumerate(circ.gates):
        t = circ.tabs[k + i]
        if (t & dmask) in (0, dmask):
            bad += 1
        for w in range(k + i):
            if ((t ^ circ.tabs[w]) & dmask) in (0, dmask):
                bad += 1
    return bad


def threshold_runs(k, datasets, theta, seed):
    rng = random.Random(seed)
    tot = {"theta": theta, "data_sets": 0, "stages": 0, "admissible_blocks_checked": 0,
           "violations": 0, "frozen_dependence": 0}
    for dmask, target in datasets:
        d = Data(k, dmask, target)
        cur = min(d.err(t) for _, t in trivial_hypotheses(d))
        circ = Circuit(d)
        hyp = None
        tot["data_sets"] += 1
        while cur > 0:
            # err < cur - theta + 1  is  err <= cur - theta
            length, blocks = improving_blocks(circ, cur - theta + 1, 2)
            if not blocks:
                break
            tot["stages"] += 1
            for blk, _ in blocks:
                tot["admissible_blocks_checked"] += 1
                tot["violations"] += bool(check_block(circ, blk, cur - theta + 1))
            blk, t = rng.choice(blocks)
            for g in blk:
                circ.append(g, 0)
            hyp, cur = t, d.err(t)
        if hyp is not None:
            tot["frozen_dependence"] += any(depends_on(hyp, k, i) for i in d.frozen)
    return tot


def fresh_runs(k, n_runs, batch, stages, seed):
    rng = random.Random(seed)
    full = full_mask(k)
    tot = {"runs": n_runs, "batch_size": batch, "stages": 0, "admissible_blocks_checked": 0,
           "violations": 0, "final_circuits_not_lean_on_union": 0, "gates": 0,
           "hypotheses_depending_on_an_input_frozen_on_the_union": 0}
    for _ in range(n_runs):
        target = rng.getrandbits(1 << k)
        gates, tabs = [], None
        union = 0
        hyp = None
        for _stage in range(stages):
            pts = rng.sample(range(1 << k), batch)
            dmask = sum(1 << u for u in pts)
            union |= dmask
            d = Data(k, dmask, target)
            circ = Circuit(d)
            for g in gates:
                circ.append(g, 0)
            cands = [0, full] + [t for w in circ.tabs for t in (w, w ^ full)]
            L = min(d.err(t) for t in cands)
            if L == 0:
                continue
            length, blocks = improving_blocks(circ, L, 2)
            if not blocks:
                continue
            tot["stages"] += 1
            for blk, _ in blocks:
                tot["admissible_blocks_checked"] += 1
                tot["violations"] += bool(check_block(circ, blk, L))
            blk, hyp = rng.choice(blocks)
            gates.extend(blk)
        d = Data(k, union, target)
        circ = Circuit(d)
        for g in gates:
            circ.append(g, 0)
        tot["gates"] += len(gates)
        tot["final_circuits_not_lean_on_union"] += bool(lean_on(circ, union))
        if hyp is not None:
            tot["hypotheses_depending_on_an_input_frozen_on_the_union"] += any(
                depends_on(hyp, k, i) for i in d.frozen)
    return tot


class WeightedData(Data):
    """Data with a positive integer weight on each data point."""

    def __init__(self, k, dmask, target, weights):
        super().__init__(k, dmask, target)
        self.weights = weights                # dict u -> weight

    def err(self, table):
        x = (table ^ self.target) & self.dmask
        return sum(w for u, w in self.weights.items() if (x >> u) & 1)


def weighted_runs(k, n_sets, seed):
    rng = random.Random(seed)
    tot = {"data_sets": n_sets, "stages": 0, "admissible_blocks_checked": 0, "violations": 0}
    for _ in range(n_sets):
        size = rng.randint(3, (1 << k) - 1)
        pts = rng.sample(range(1 << k), size)
        d = WeightedData(k, sum(1 << u for u in pts), rng.getrandbits(1 << k),
                         {u: rng.randint(1, 5) for u in pts})
        cur = min(d.err(t) for _, t in trivial_hypotheses(d))
        circ = Circuit(d)
        while cur > 0:
            length, blocks = improving_blocks(circ, cur, 2)
            if not blocks:
                break
            tot["stages"] += 1
            for blk, _ in blocks:
                tot["admissible_blocks_checked"] += 1
                tot["violations"] += bool(check_block(circ, blk, cur))
            blk, t = rng.choice(blocks)
            for g in blk:
                circ.append(g, 0)
            cur = d.err(t)
    return tot


def sequence_runs(k, per_cut, seed):
    """Data = the first N positions of a random sequence, for every cut 3 <= N < 2^k."""
    rng = random.Random(seed)
    tot = {"k": k, "runs": 0, "stages": 0, "admissible_blocks_checked": 0, "violations": 0,
           "gates": 0, "gates_constant_on_the_past": 0,
           "dyadic_cut_runs": 0, "dyadic_cut_runs_not_periodic": 0}
    for N in range(3, 1 << k):
        for _ in range(per_cut):
            d = Data(k, (1 << N) - 1, rng.getrandbits(1 << k))
            cands = [t for _, t in trivial_hypotheses(d)]
            cur = min(d.err(t) for t in cands)
            hyp = rng.choice([t for t in cands if d.err(t) == cur])
            circ = Circuit(d)
            tot["runs"] += 1
            while cur > 0:
                length, blocks = improving_blocks(circ, cur, 2)
                if not blocks:
                    break
                tot["stages"] += 1
                for blk, _ in blocks:
                    tot["admissible_blocks_checked"] += 1
                    tot["violations"] += bool(check_block(circ, blk, cur))
                blk, hyp = rng.choice(blocks)
                for g in blk:
                    circ.append(g, 0)
                cur = d.err(hyp)
            tot["gates"] += len(circ.gates)
            tot["gates_constant_on_the_past"] += sum(
                1 for t in circ.tabs[k:] if (t & d.dmask) in (0, d.dmask))
            if N & (N - 1) == 0:
                tot["dyadic_cut_runs"] += 1
                tot["dyadic_cut_runs_not_periodic"] += any(
                    ((hyp >> n) & 1) != ((hyp >> (n % N)) & 1) for n in range(1 << k))
    return tot


def control_nonstrict():
    """World x1 and x2, k = 3, x3 frozen at 0; one-gate blocks with error <= L0."""
    k = 3
    target = sum(1 << u for u in range(8) if (u & 1) and (u >> 1) & 1)
    d = Data(k, sum(1 << u for u in range(8) if not (u >> 2) & 1), target)
    circ = Circuit(d)
    L0 = min(d.err(t) for _, t in trivial_hypotheses(d))
    _, strict = improving_blocks(circ, L0, 1)
    _, blocks = improving_blocks(circ, L0 + 1, 1)
    tot = {"L0": L0, "one_gate_blocks_strictly_improving": len(strict),
           "one_gate_blocks_with_error_at_most_L0": len(blocks),
           "violating_lemma_1_or_2": 0, "reading_x3": 0, "function_depends_on_x3": 0}
    for blk, t in blocks:
        tot["violating_lemma_1_or_2"] += bool(check_block(circ, blk))
        tot["reading_x3"] += 2 in blk[0][1:]
        tot["function_depends_on_x3"] += depends_on(t, k, 2)
    return tot


def main():
    rng = random.Random(5)
    out = {}
    all3 = [(dm, tg) for dm in range(1, 255) for tg in range(256)]
    out["threshold_2_k3"] = threshold_runs(3, rng.sample(all3, 12000), 2, seed=21)
    sets4 = []
    for _ in range(1500):
        pts = rng.sample(range(16), rng.randint(8, 14))
        sets4.append((sum(1 << u for u in pts), rng.getrandbits(16)))
    out["threshold_2_k4"] = threshold_runs(4, sets4, 2, seed=22)
    out["threshold_3_k4"] = threshold_runs(4, sets4, 3, seed=23)
    out["fresh_data_k3"] = fresh_runs(3, 4000, batch=5, stages=6, seed=24)
    out["fresh_data_k4"] = fresh_runs(4, 1200, batch=9, stages=6, seed=25)
    out["weighted_k3"] = weighted_runs(3, 6000, seed=26)
    out["sequence_k4"] = sequence_runs(4, 150, seed=27)
    out["sequence_k5"] = sequence_runs(5, 12, seed=28)
    out["control_nonstrict"] = control_nonstrict()
    with open(os.path.join(HERE, "..", "results", "variants.json"), "w") as f:
        json.dump(out, f, indent=1)
    for name, v in out.items():
        print(name, v)


if __name__ == "__main__":
    main()
