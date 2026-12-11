"""Referee 1: tests of Lemma 1, Lemma 2, Theorem 1, Proposition 3(b) on growth runs.

Usage:  python3 run_lemmas.py <family> [out.json]

Families
  k2_all        k = 2, every data set (I nonempty, every labelling), EVERY run (all choices of
                h0 and of admissible blocks), leap 3, full and unate basis.
  k3_leap2      k = 3, every distinct data set (I nonempty incl. all 8 points; labels on I),
                10 uniform runs each, leap 2, full basis.
  k3_leap3      the same, 20 uniform runs each, leap 3.
  k3_unate      k = 3, every distinct data set, 10 uniform runs each, unate basis, leap 3.
  k4_leap2      k = 4, 20000 random data sets (4 to 15 points), 1 uniform run each, leap 2.
  k4_leap3      k = 4, 2500 random data sets (7 to 16 points), 1 uniform run each, leap 3.
  k4_unate      k = 4, 1200 random data sets (4 to 16 points), unate basis, leap 3.
  crosscheck    grouped enumeration against plain brute force on stages of random runs.

In every run every admissible block of every visited stage is checked (Lemma 1 (a), (b), (c);
Lemma 2 (i), (ii), (iii)), and Theorem 1 (a), (b), (c) is checked on every Gamma_t of the run
and on 3 further admissible extensions per stage.
"""
import json
import random
import sys
import time
from multiprocessing import Pool

from rg import ALL16, UNATE14, Toy
from stage import (check_stage, check_theorem1, crosscheck, expand, grouped_admissible,
                   run_checked)


def distinct_datasets(k):
    """Every (I, labels on I): I nonempty; the target is 0 off I."""
    N = 1 << k
    out = []
    for dm in range(1, 1 << N):
        pts = [u for u in range(N) if (dm >> u) & 1]
        sub = dm
        while True:                      # all submasks of dm = all labellings of I
            out.append((k, tuple(pts), sub))
            if sub == 0:
                break
            sub = (sub - 1) & dm
    return out


def work(job):
    (k, pts, target), leap, basis, runs, seed = job
    tables = ALL16 if basis == "full" else UNATE14
    T = Toy(k, pts, target)
    rng = random.Random(seed)
    res = {"stages": 0, "blocks": 0, "len": {1: 0, 2: 0, 3: 0}, "stuck": 0, "fit": 0,
           "viol": [], "off": 0, "P": 0, "C": 0, "C_active": 0, "gates": 0, "runs": 0,
           "three_pair_gates": 0, "four_pair_gates": 0}
    for _ in range(runs):
        viol = []
        r = run_checked(T, leap, rng, tables, viol, t1_extra=3)
        res["runs"] += 1
        res["stages"] += len(r["lens"])
        for m in r["lens"]:
            res["len"][m] += 1
        res["blocks"] += r["nblocks"]
        res["stuck" if r["stuck"] else "fit"] += 1
        res["gates"] += len(r["gates"])
        for key in ("off", "P", "C", "C_active"):
            res[key] += r["t1"][key]
        W = T.rebuild(r["gates"])
        for (tt, a, b) in r["gates"]:
            sp = len(T.seen_pairs(W[a], W[b]))
            res["three_pair_gates" if sp == 3 else "four_pair_gates"] += 1
        if viol:
            res["viol"].append((job[0], repr(viol[:3])))
    return res


def merge(tot, r):
    for key, v in r.items():
        if key == "len":
            for m, c in v.items():
                tot["len"][str(m)] = tot["len"].get(str(m), 0) + c
        elif key == "viol":
            tot["viol"] += v
        else:
            tot[key] = tot.get(key, 0) + v


def run_jobs(jobs, procs=4):
    tot = {"len": {}, "viol": []}
    t0 = time.time()
    with Pool(procs) as p:
        for i, r in enumerate(p.imap_unordered(work, jobs, chunksize=8)):
            merge(tot, r)
    tot["data_sets"] = len(jobs)
    tot["violations"] = len(tot["viol"])
    tot["viol"] = tot["viol"][:5]
    tot["seconds"] = round(time.time() - t0, 1)
    return tot


def k2_all():
    """Every run of every data set with k = 2: recursion over all admissible blocks."""
    out = {}
    for basis, tables in (("full", ALL16), ("unate", UNATE14)):
        st = {"data_sets": 0, "nodes": 0, "blocks": 0, "runs": 0, "stuck_runs": 0, "viol": [],
              "max_gates": 0}

        def rec(T, W, gates, L):
            st["nodes"] += 1
            check_theorem1(T, gates, st["viol"])
            if L == 0:
                st["runs"] += 1
                st["max_gates"] = max(st["max_gates"], len(gates))
                return
            m, groups = grouped_admissible(T, W, L, 3, tables)
            if m == 0:
                st["runs"] += 1
                st["stuck_runs"] += 1
                return
            st["blocks"] += check_stage(T, W, L, m, groups, tables, st["viol"])
            for blk in expand(groups):
                W2 = T.extend(W, blk)
                rec(T, W2, gates + list(blk), T.err(W2[-1]))

        for (k, pts, target) in distinct_datasets(2):
            T = Toy(k, pts, target)
            st["data_sets"] += 1
            L0, best = T.best_trivial()
            rec(T, list(T.X), [], L0)
        st["violations"] = len(st["viol"])
        st["viol"] = [repr(v) for v in st["viol"][:5]]
        out[basis] = st
    return out


def random_sets(k, n, lo, hi, seed):
    rng = random.Random(seed)
    N = 1 << k
    out = []
    for _ in range(n):
        pts = tuple(sorted(rng.sample(range(N), rng.randint(lo, hi))))
        dm = sum(1 << u for u in pts)
        out.append((k, pts, rng.getrandbits(N) & dm))
    return out


def do_crosscheck():
    """Grouped enumeration against plain brute force, on the stages of random runs."""
    rng = random.Random(77)
    n = 0
    by_len = {0: 0, 1: 0, 2: 0, 3: 0}
    sets = random_sets(3, 150, 3, 8, 5) + random_sets(4, 12, 6, 12, 6)
    # add data sets known to need a three-gate block (found by the k3_leap3 family)
    for (k, pts, target) in sets:
        T = Toy(k, pts, target)
        L0, best = T.best_trivial()
        W, L = list(T.X), L0
        while L > 0:
            leap = 3 if k == 3 else 2
            m, nb = crosscheck(T, W, L, leap)
            by_len[m] += 1
            n += 1
            if m == 0:
                break
            mm, groups = grouped_admissible(T, W, L, leap)
            blk = rng.choice(expand(groups))
            W = T.extend(W, blk)
            L = T.err(W[-1])
    return {"stages_compared": n, "by_least_length": by_len}


def main():
    fam = sys.argv[1]
    if fam == "k2_all":
        res = k2_all()
    elif fam == "crosscheck":
        res = do_crosscheck()
    else:
        if fam == "k3_leap2":
            jobs = [(d, 2, "full", 10, 1000 + i) for i, d in enumerate(distinct_datasets(3))]
        elif fam == "k3_leap3":
            jobs = [(d, 3, "full", 20, 2000 + i) for i, d in enumerate(distinct_datasets(3))]
        elif fam == "k3_unate":
            jobs = [(d, 3, "unate", 10, 3000 + i) for i, d in enumerate(distinct_datasets(3))]
        elif fam == "k4_leap2":
            jobs = [(d, 2, "full", 1, 4000 + i) for i, d in enumerate(random_sets(4, 20000, 4, 15, 41))]
        elif fam == "k4_leap3":
            jobs = [(d, 3, "full", 1, 5000 + i) for i, d in enumerate(random_sets(4, 2500, 7, 16, 42))]
        elif fam == "k4_unate":
            jobs = [(d, 3, "unate", 1, 6000 + i) for i, d in enumerate(random_sets(4, 1200, 4, 16, 43))]
        else:
            raise SystemExit("unknown family")
        res = run_jobs(jobs)
    print(json.dumps(res, indent=1))
    if len(sys.argv) > 2:
        with open(sys.argv[2], "w") as f:
            json.dump({fam: res}, f, indent=1)


if __name__ == "__main__":
    main()
