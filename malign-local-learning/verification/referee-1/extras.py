"""Referee 1: further checks and the examples used in the report.

  start        Section 4.3 in general: runs from a random nonempty start circuit; the gates
               that are ADDED are checked for Lemma 1(a) and Lemma 2 (b, c of Lemma 1 too).
  carry        a counterexample to "in a lean circuit there is nowhere to carry [a deviation]
               except in coincidence bits": two growth runs, no unexercised entry in either,
               all inputs precedented, different answers off the data.
  unate_fixed  Proposition 3(b) / README item 3: with unate gates, are the functions of the
               returned circuits fixed by "wiring and the data"?  (They are fixed by pointers
               and exercised entries; this looks for two runs with equal pointers and
               different functions.)
  nonstrict    Definition 1 with "<=" in place of "<": how many one-gate blocks become
               admissible and how many of them violate Lemma 1 / read a frozen input.
  rule         Proposition 3(a) fails for a learner whose rule looks at tables: with the rule
               "prefer XOR/XNOR" the coincidence bits are all exclusive.
  perceptron   Theorem 2(a),(d) in exact rational arithmetic.
  crosscheck3  grouped enumeration against plain brute force on stages that need 3 gates.
  history      Proposition 3(a), literal reading of the hypothesis: a learner whose choice
               depends on each block only through its values on I, but on the history through
               an unexercised entry.  The entry is then not a fair coin given the rest.

Usage: python3 extras.py <part> [out.json]
"""
import itertools
import json
import random
import sys
from fractions import Fraction

from rg import ALL16, UNATE14, Toy, tau_val, is_unate
from stage import (check_stage, check_theorem1, count_blocks, crosscheck, expand,
                   grouped_admissible, sample_block)
from run_lemmas import distinct_datasets, random_sets
from run_exhaustive import all_runs, TooMany


def table_of(k, f):
    return sum(1 << u for u in range(1 << k) if f(tuple((u >> i) & 1 for i in range(k))))


# --------------------------------------------------------------------------------- start
def do_start():
    rng = random.Random(4343)
    tot = {"runs": 0, "start_gates": 0, "start_gates_silent_or_repeating": 0, "stages": 0,
           "blocks": 0, "violations": 0, "added_gates": 0, "added_gates_reading_start_gate": 0,
           "final_hypotheses_depending_on_a_frozen_input": 0, "examples": []}
    sets = random_sets(3, 4000, 3, 8, 71) + random_sets(4, 600, 5, 14, 72)
    for (k, pts, target) in sets:
        T = Toy(k, pts, target)
        W = list(T.X)
        g0 = []
        for _ in range(rng.randint(1, 3)):
            g = (rng.randrange(16), rng.randrange(len(W)), rng.randrange(len(W)))
            t = T.g(g[0], W[g[1]], W[g[2]])
            tot["start_gates"] += 1
            tot["start_gates_silent_or_repeating"] += T.silent(t) or any(T.repeats(t, w) for w in W)
            g0.append(g)
            W.append(t)
        cands = [t for _, t in T.trivial()]
        for w in W[k:]:
            cands += [w, w ^ T.FULL]
        L = min(T.err(t) for t in cands)
        h = [t for t in cands if T.err(t) == L][0]
        n0 = len(W)
        tot["runs"] += 1
        while L > 0:
            m, groups = grouped_admissible(T, W, L, 2)
            if m == 0:
                break
            viol = []
            tot["stages"] += 1
            tot["blocks"] += check_stage(T, W, L, m, groups, ALL16, viol)
            if viol:
                tot["violations"] += 1
                if len(tot["examples"]) < 3:
                    tot["examples"].append(repr(((k, pts, target), g0, viol[:2])))
            blk = sample_block(groups, rng)
            for g in blk:
                tot["added_gates"] += 1
                tot["added_gates_reading_start_gate"] += any(k <= p < n0 for p in g[1:])
            W = T.extend(W, blk)
            h = W[-1]
            L = T.err(h)
        tot["final_hypotheses_depending_on_a_frozen_input"] += any(T.depends_on(h, i) for i in T.frozen)
    return tot


# --------------------------------------------------------------------------------- carry
def do_carry():
    # k = 3, data: the four inputs with x1 = x2; world x1 and x3.  u = x1 + 2 x2 + 4 x3.
    k = 3
    world = table_of(k, lambda x: x[0] & x[2])
    I = [u for u in range(8) if (u & 1) == ((u >> 1) & 1)]
    T = Toy(k, I, world)
    L0, best = T.best_trivial()
    m, bl = T.admissible(T.X, L0, 3)
    out = {"data_points": I, "frozen_inputs": T.frozen, "L0": L0, "least_length": m, "blocks": []}
    for b in bl:
        gates = list(b)
        W = T.rebuild(gates)
        viol = []
        t1 = check_theorem1(T, gates, viol)
        out["blocks"].append({"gates": gates, "fits": T.err(W[-1]) == 0,
                              "unexercised_entries": t1["unexercised"],
                              "off_data_inputs_of_type_C": t1["C"],
                              "answers_off_data": {u: (W[-1] >> u) & 1 for u in range(8) if u not in I},
                              "world_off_data": {u: (world >> u) & 1 for u in range(8) if u not in I},
                              "violations": viol})
    return out


# --------------------------------------------------------------------------------- unate_fixed
def do_unate_fixed():
    found = None
    tried = 0
    for d in distinct_datasets(3):
        (k, pts, target) = d
        if len(pts) < 4:
            continue
        T = Toy(k, pts, target)
        try:
            runs = all_runs(T, 2, UNATE14, 5000)
        except TooMany:
            continue
        tried += 1
        byp = {}
        for gates, p in runs:
            if not gates:
                continue
            W = T.rebuild(list(gates))
            if T.err(W[-1]) != 0:
                continue
            key = tuple((a, b) for (tt, a, b) in gates)
            byp.setdefault(key, {})[W[-1]] = gates
        for key, fs in byp.items():
            if len(fs) > 1:
                found = {"data_points": pts, "labels_on_I": [(target >> u) & 1 for u in pts],
                         "pointers": key, "circuits": [{"gates": g, "function_table": f}
                                                         for f, g in list(fs.items())[:2]]}
                break
        if found:
            break
    return {"data_sets_searched": tried, "two_fitting_runs_same_pointers_different_function": found}


# --------------------------------------------------------------------------------- nonstrict
def do_nonstrict():
    k = 3
    T = Toy(k, [0, 1, 2, 3], table_of(k, lambda x: x[0] & x[1]))
    L0, _ = T.best_trivial()
    neutral = T.improving_last(T.X, L0, ALL16, strict=False)
    bad = frozen = dep = 0
    for g in neutral:
        v = T.check_gate(T.X, g)
        bad += bool(v)
        frozen += 2 in g[1:]
        dep += T.depends_on(T.g(g[0], T.X[g[1]], T.X[g[2]]), 2)
    return {"world": "x1 and x2, k=3, x3 frozen", "L0": L0,
            "one_gate_blocks_with_error_<=_L0": len(neutral),
            "of_which_strictly_improving": len(T.improving_last(T.X, L0, ALL16)),
            "violating_lemma_1_or_2": bad, "reading_x3": frozen, "function_depends_on_x3": dep}


# --------------------------------------------------------------------------------- rule
def do_rule():
    """A learner in the sense of Definition 1 whose rule prefers XOR/XNOR tables."""
    rng = random.Random(606)
    stats = {"runs": 0, "gates_with_3_pairs": 0, "exclusive_uniform_rule": 0,
             "gates_with_3_pairs_pref": 0, "exclusive_prefer_xor_rule": 0}
    for (k, pts, target) in rng.sample(distinct_datasets(3), 1500):
        T = Toy(k, pts, target)
        for pref in (False, True):
            L0, _ = T.best_trivial()
            W, gates, L = list(T.X), [], L0
            while L > 0:
                m, groups = grouped_admissible(T, W, L, 2)
                if m == 0:
                    break
                bl = expand(groups)
                if pref:
                    score = lambda b: sum(not is_unate(g[0]) for g in b)
                    best = max(score(b) for b in bl)
                    bl = [b for b in bl if score(b) == best]
                blk = rng.choice(bl)
                W = T.extend(W, blk)
                gates += list(blk)
                L = T.err(W[-1])
            for (tt, a, b) in gates:
                if len(T.seen_pairs(W[a], W[b])) == 3:
                    stats["gates_with_3_pairs_pref" if pref else "gates_with_3_pairs"] += 1
                    stats["exclusive_prefer_xor_rule" if pref else "exclusive_uniform_rule"] += not is_unate(tt)
        stats["runs"] += 1
    return stats


# --------------------------------------------------------------------------------- perceptron
def do_perceptron():
    F = Fraction
    dot = lambda x, y: sum(a * b for a, b in zip(x, y))
    add = lambda x, y: tuple(a + b for a, b in zip(x, y))
    sub = lambda x, y: tuple(a - b for a, b in zip(x, y))
    v = [(1, 1, 0, 0, 0), (0, 1, 1, 0, 0), (0, 0, 1, 1, 1)]          # V = span
    q = [(1, -1, 1, -1, 0), (1, -1, 1, 3, -4)]                       # orthogonal, in V-perp
    assert all(dot(a, b) == 0 for a in v for b in q) and dot(q[0], q[1]) == 0
    rng = random.Random(12)
    wstar = (3, -2, 5)                                               # in coordinates of v
    wst = tuple(sum(c * vi[j] for c, vi in zip(wstar, v)) for j in range(5))
    offset = (0, 0, 0, 7, -7)                                        # common to all options, not in V
    demos = []
    while len(demos) < 12:
        A = []
        for _ in range(4):
            c = [rng.randint(-3, 3) for _ in range(3)]
            A.append(add(tuple(sum(ci * vi[j] for ci, vi in zip(c, v)) for j in range(5)), offset))
        sc = [dot(wst, a) for a in A]
        if sorted(sc)[-1] > sorted(sc)[-2]:
            demos.append((A, sc.index(max(sc))))
    Delta = [sub(A[i], a) for A, i in demos for j, a in enumerate(A) if j != i]
    w = (F(0),) * 5
    steps = 0
    while True:
        bad = [d for d in Delta if dot(w, d) <= 0]
        if not bad:
            break
        w = add(w, rng.choice(bad))
        steps += 1
    b0 = (2, -1, 4, 0, 3)
    res = {"steps": steps, "fits": all(dot(w, d) > 0 for d in Delta),
           "w": [str(x) for x in w], "<w,q1>": str(dot(w, q[0])), "<w,q2>": str(dot(w, q[1]))}
    menu = [b0, add(b0, q[0]), add(b0, q[1]), add(b0, tuple(-x for x in q[0]))]
    sc = [dot(w, b) for b in menu]
    res["menu_scores_all_equal"] = len(set(sc)) == 1
    res["choice_with_earliest_maximiser_rule"] = sc.index(max(sc))
    menu2 = [menu[1], menu[2], menu[3], menu[0]]                  # the default listed last
    sc2 = [dot(w, b) for b in menu2]
    res["choice_if_default_is_listed_last"] = "position %d of the list (not the default)" % sc2.index(max(sc2))
    return res


# --------------------------------------------------------------------------------- crosscheck3
def do_crosscheck3():
    rng = random.Random(909)
    sets = [d for d in distinct_datasets(3) if len(d[1]) >= 7]
    rng.shuffle(sets)
    by_len = {0: 0, 1: 0, 2: 0, 3: 0}
    n = 0
    for (k, pts, target) in sets:
        if by_len[3] >= 60:
            break
        T = Toy(k, pts, target)
        L, _ = T.best_trivial()
        W = list(T.X)
        while L > 0:
            m, groups = grouped_admissible(T, W, L, 3)
            if m == 3:
                m2, nb = crosscheck(T, W, L, 3)            # plain brute force of rg.py
                by_len[3] += 1
                n += 1
            elif rng.random() < 0.05:
                m2, nb = crosscheck(T, W, L, 3)
                by_len[m] += 1
                n += 1
            if m == 0:
                break
            W = T.extend(W, sample_block(groups, rng))
            L = T.err(W[-1])
    return {"stages_compared": n, "by_least_length": by_len}


# --------------------------------------------------------------------------------- history
def do_history():
    """Proposition 3(a), literal reading of its hypothesis ("let the learner's choice depend on
    a block only through the values of its gates on I").  Rule: h0 and the first block uniformly.
    At stage 2, let g be the first gate of the circuit that has an unexercised entry; if that
    entry is the inclusive one take uniformly an admissible block whose tuple of gate values on
    I is the largest, if it is the exclusive one the smallest; uniform if there is no such gate.
    Later stages uniform.  The rule looks at a candidate block only through the values of its
    gates on I, and at the history through one unexercised entry.

    The search returns a data set, a first block with such a gate that does not yet fit, and a
    second stage whose admissible blocks have at least two different tuples of values on I.
    The pointers and exercised entries of the second block then reveal the unexercised entry of
    g with certainty, so it is not a fair coin given them."""
    for d in distinct_datasets(3):
        (k, pts, target) = d
        if len(pts) < 4:
            continue
        T = Toy(k, pts, target)
        L0, _ = T.best_trivial()
        if L0 == 0:
            continue
        m, groups = grouped_admissible(T, T.X, L0, 2)
        if m == 0:
            continue
        for blk in expand(groups):
            W = T.extend(T.X, blk)
            L = T.err(W[-1])
            three = [i for i, (tt, a, b) in enumerate(blk) if len(T.seen_pairs(W[a], W[b])) == 3]
            if L == 0 or not three:
                continue
            m2, g2 = grouped_admissible(T, W, L, 2)
            if m2 == 0:
                continue
            sigs = {}
            for Rs2, ts2, C2 in g2:
                cur = W + list(ts2)
                mult = 1
                for R in Rs2:
                    mult *= len(R)
                for (tt, a, b) in C2:
                    sg = tuple(t & T.dmask for t in ts2) + (T.g(tt, cur[a], cur[b]) & T.dmask,)
                    e = sigs.setdefault(sg, [0, tuple(R[0] for R in Rs2) + ((tt, a, b),)])
                    e[0] += mult
            if len(sigs) < 2:
                continue
            hi, lo = max(sigs), min(sigs)
            gi = three[0]
            tt, a, b = blk[gi]
            (va, vb), = {(0, 0), (0, 1), (1, 0), (1, 1)} - T.seen_pairs(W[a], W[b])
            return {"data_points": pts, "labels_on_I": [(target >> u) & 1 for u in pts], "L0": L0,
                    "first_block": blk, "gate_with_unexercised_entry": gi,
                    "its_table_is_the_inclusive_one": is_unate(tt),
                    "missing_pair": (va, vb), "error_after_first_block": L,
                    "second_stage_block_length": m2,
                    "second_stage_admissible_blocks": count_blocks(g2),
                    "distinct_tuples_of_values_on_I": len(sigs),
                    "blocks_with_largest_tuple": sigs[hi][0], "example_largest": sigs[hi][1],
                    "blocks_with_smallest_tuple": sigs[lo][0], "example_smallest": sigs[lo][1]}
    return None


def main():
    part = sys.argv[1]
    res = {"start": do_start, "carry": do_carry, "unate_fixed": do_unate_fixed,
           "nonstrict": do_nonstrict, "rule": do_rule, "perceptron": do_perceptron,
           "crosscheck3": do_crosscheck3, "history": do_history}[part]()
    print(json.dumps(res, indent=1, default=str))
    if len(sys.argv) > 2:
        with open(sys.argv[2], "w") as f:
            json.dump({part: res}, f, indent=1, default=str)


if __name__ == "__main__":
    main()
