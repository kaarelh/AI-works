"""Referee 1: three further tests.

  states   k = 3, every distinct data set, leap 3 (and leap 2), full and unate basis: EVERY
           stage that ANY growth run can reach, and every admissible block there, is checked
           for Lemma 1 (a), (b), (c) and Lemma 2.  Reachable circuits are deduplicated by
           the multiset of their gates' functions on I: the admissible blocks of a stage and
           the outcome of the checks depend on the circuit only through the functions of its
           wires on I, up to renaming the gate wires.
  prop3a   Proposition 3(a): for k = 2 (all data sets) and k = 3 (all distinct data sets whose
           run tree has at most 200000 runs and at most 200000 admissible blocks at a stage),
           all runs are enumerated with their exact probability under
           the uniform learner; given pointers and exercised entries of the returned circuit
           the unexercised entries must be uniform on {0,1}^r.
  lean     Lemma 2 and Theorem 1 for random circuits that are lean on I but do not come
           from a growth run.

Usage: python3 run_exhaustive.py states|prop3a|lean [out.json]
"""
import json
import random
import sys
import time
from fractions import Fraction
from multiprocessing import Pool

from rg import ALL16, UNATE14, Toy, tau_val
from stage import (check_stage, check_theorem1, count_blocks, expand, grouped_admissible)
from run_lemmas import distinct_datasets


# ------------------------------------------------------------------------------- states
def explore_states(job):
    (k, pts, target), leap, basis = job
    tables = ALL16 if basis == "full" else UNATE14
    T = Toy(k, pts, target)
    L0, _ = T.best_trivial()
    seen = set()
    stack = [((), L0)]
    res = {"states": 0, "stages": 0, "blocks": 0, "len": {1: 0, 2: 0, 3: 0}, "stuck_states": 0,
           "fit_states": 0, "viol": [], "max_gates": 0}
    while stack:
        key = stack.pop()
        if key in seen:
            continue
        seen.add(key)
        gt, L = key
        res["states"] += 1
        res["max_gates"] = max(res["max_gates"], len(gt))
        if L == 0:
            res["fit_states"] += 1
            continue
        W = list(T.X) + list(gt)
        m, groups = grouped_admissible(T, W, L, leap, tables)
        if m == 0:
            res["stuck_states"] += 1
            continue
        res["stages"] += 1
        res["len"][m] += 1
        viol = []
        res["blocks"] += check_stage(T, W, L, m, groups, tables, viol)
        if viol:
            res["viol"].append((job[0], gt, repr(viol[:2])))
        for Rs, ts, C in groups:
            lasts = set()
            cur = W + list(ts)
            for (tt, a, b) in C:
                lasts.add(T.g(tt, cur[a], cur[b]) & T.dmask)
            for tl in lasts:
                new = tuple(sorted(gt + tuple(t & T.dmask for t in ts) + (tl,)))
                stack.append((new, T.err(tl)))
    return res


def do_states():
    out = {}
    for name, leap, basis in (("k3_full_leap3", 3, "full"), ("k3_full_leap2", 2, "full"),
                              ("k3_unate_leap3", 3, "unate")):
        t0 = time.time()
        jobs = [(d, leap, basis) for d in distinct_datasets(3)]
        tot = {"len": {}, "viol": []}
        with Pool(4) as p:
            for r in p.imap_unordered(explore_states, jobs, chunksize=16):
                for key, v in r.items():
                    if key == "len":
                        for m, c in v.items():
                            tot["len"][str(m)] = tot["len"].get(str(m), 0) + c
                    elif key == "viol":
                        tot["viol"] += v
                    elif key == "max_gates":
                        tot[key] = max(tot.get(key, 0), v)
                    else:
                        tot[key] = tot.get(key, 0) + v
        tot["data_sets"] = len(jobs)
        tot["violations"] = len(tot["viol"])
        tot["viol"] = [repr(v) for v in tot["viol"][:5]]
        tot["seconds"] = round(time.time() - t0, 1)
        out[name] = tot
        print(name, json.dumps(tot), flush=True)
    return out


# ------------------------------------------------------------------------------- prop3a
class TooMany(Exception):
    pass


def all_runs(T, leap, tables, cap):
    """List of (gates, probability) over all runs of the uniform learner (h0 is not part of
    the circuit; its choice does not change Gamma_0)."""
    out = []

    def rec(W, gates, L, p):
        if L == 0:
            out.append((tuple(gates), p))
            if len(out) > cap:
                raise TooMany
            return
        m, groups = grouped_admissible(T, W, L, leap, tables)
        if m == 0:
            out.append((tuple(gates), p))
            return
        nb = count_blocks(groups)
        if nb > cap:
            raise TooMany
        q = p / nb
        for blk in expand(groups):
            W2 = T.extend(W, blk)
            rec(W2, gates + list(blk), T.err(W2[-1]), q)

    L0, _ = T.best_trivial()
    rec(list(T.X), [], L0, Fraction(1))
    return out


def prop3a_one(job):
    (k, pts, target), leap, cap = job
    T = Toy(k, pts, target)
    try:
        runs = all_runs(T, leap, ALL16, cap)
    except TooMany:
        return None
    assert sum(p for _, p in runs) == 1
    classes = {}
    for gates, p in runs:
        W = T.rebuild(gates)
        sig, free = [], []
        for (tt, a, b) in gates:
            sp = T.seen_pairs(W[a], W[b])
            sig.append((a, b, tuple(sorted((pr, tau_val(tt, *pr)) for pr in sp))))
            for va in (0, 1):
                for vb in (0, 1):
                    if (va, vb) not in sp:
                        free.append(tau_val(tt, va, vb))
        d = classes.setdefault(tuple(sig), {})
        d[tuple(free)] = d.get(tuple(free), 0) + p
    bad = 0
    with_free = 0
    maxr = 0
    for sig, d in classes.items():
        r = len(next(iter(d)))
        maxr = max(maxr, r)
        if r:
            with_free += 1
        if len(d) != 2 ** r or len(set(d.values())) != 1:
            bad += 1
    return {"runs": len(runs), "classes": len(classes), "classes_with_free_entries": with_free,
            "max_free_entries": maxr, "bad": bad}


def do_prop3a():
    out = {}
    for name, k, leap, cap, sets in (
            ("k2_all_leap3", 2, 3, 10 ** 6, distinct_datasets(2)),
            ("k3_all_leap2", 3, 2, 200000, None),
            ("k3_all_leap3", 3, 3, 200000, None)):
        if sets is None:
            sets = distinct_datasets(3)
        tot = {"data_sets_tried": len(sets), "data_sets_enumerated": 0, "runs": 0, "classes": 0,
               "classes_with_free_entries": 0, "max_free_entries": 0, "bad_classes": 0}
        t0 = time.time()
        with Pool(4) as p:
            for r in p.imap_unordered(prop3a_one, [(d, leap, cap) for d in sets], chunksize=4):
                if r is None:
                    continue
                tot["data_sets_enumerated"] += 1
                tot["runs"] += r["runs"]
                tot["classes"] += r["classes"]
                tot["classes_with_free_entries"] += r["classes_with_free_entries"]
                tot["max_free_entries"] = max(tot["max_free_entries"], r["max_free_entries"])
                tot["bad_classes"] += r["bad"]
        tot["seconds"] = round(time.time() - t0, 1)
        out[name] = tot
        print(name, json.dumps(tot), flush=True)
    return out


# ------------------------------------------------------------------------------- lean
def random_lean(T, size, rng, tries=400):
    W = list(T.X)
    gates = []
    for _ in range(size):
        for _ in range(tries):
            tt, a, b = rng.randrange(16), rng.randrange(len(W)), rng.randrange(len(W))
            t = T.g(tt, W[a], W[b])
            if T.silent(t) or any(T.repeats(t, w) for w in W):
                continue
            gates.append((tt, a, b))
            W.append(t)
            break
        else:
            break
    return gates


def do_lean():
    rng = random.Random(99)
    tot = {"circuits": 0, "gates": 0, "violations": 0, "off": 0, "P": 0, "C": 0,
           "three_pair_gates": 0, "examples": []}
    for k, n in ((3, 6000), (4, 3000), (5, 600)):
        N = 1 << k
        for _ in range(n):
            pts = rng.sample(range(N), rng.randint(3, N))
            T = Toy(k, pts, 0)
            gates = random_lean(T, rng.randint(1, 8), rng)
            if not gates:
                continue
            viol = []
            W = list(T.X)
            for g in gates:
                v = T.check_gate(W, g)
                if v:
                    viol.append((g, v))
                W.append(T.g(g[0], W[g[1]], W[g[2]]))
                tot["three_pair_gates"] += len(T.seen_pairs(W[g[1]], W[g[2]])) == 3
            t1 = check_theorem1(T, gates, viol, rng)
            tot["circuits"] += 1
            tot["gates"] += len(gates)
            for key in ("off", "P", "C"):
                tot[key] += t1[key]
            if viol:
                tot["violations"] += 1
                if len(tot["examples"]) < 3:
                    tot["examples"].append(repr((k, pts, gates, viol[:2])))
    return tot


def main():
    what = sys.argv[1]
    res = {"states": do_states, "prop3a": do_prop3a, "lean": do_lean}[what]()
    print(json.dumps(res, indent=1))
    if len(sys.argv) > 2:
        with open(sys.argv[2], "w") as f:
            json.dump({what: res}, f, indent=1)


if __name__ == "__main__":
    main()
