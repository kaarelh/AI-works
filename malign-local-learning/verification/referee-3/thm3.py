"""Referee 3: Theorem 3 of note.md (Section 11), tested by enumeration.

For a product data set and a split of the inputs into y and z, explore() of engine.py visits
EVERY stage that any growth run can reach, and at each stage EVERY admissible block is
counted, with the number of blocks in which some gate has a pointer to a z-coordinate.
Also recorded: gates and hypotheses h_t (t >= 1) whose function depends on a z-coordinate,
and the least-error trivial hypotheses (the candidates for h0) that depend on z, with the
check of the exception stated in Theorem 3(b).

Parts
  k3        k = 3, all 6 splits with y and z nonempty, ALL product data sets (one observation
            per data point, noiseless), leap 3, full and unate basis, theta = 1, 2, 3.
  k4_31     k = 4, y = (x1,x2,x3), z = x4: all 6560 x 3 product data sets, leap 3, full basis.
  k4_31u    the same, unate basis, leap 2 (all) and leap 3 (a sample of 900).
  k4_small  k = 4, splits with |y| = 2 or |y| = 1 (all 6 + 4 splits, all data sets), leap 3,
            full and unate basis.
  k4_splits k = 4, the other three splits with |z| = 1, a sample of 1500 data sets each, leap 3;
            and thresholds 2, 3 on a sample for z = x4.
  weights   product weights n(y) q(z) and noisy labels n_l(y) q(z): k = 3 (all splits, leap 3),
            k = 4 (leap 2 and 3), k = 5 (leap 2); thresholds 1, 2, 3; includes y empty.
  fresh     fresh product data at each stage: k = 3 exhaustive over all sequences of product
            data sets (leap 2 and leap 3), k = 4 random runs.

Usage: python3 thm3.py <part> [out.json]
"""
import itertools
import json
import random
import sys
import time
from multiprocessing import Pool

from engine import ALL16, UNATE14, Data, stage, explore

BASIS = {"full": ALL16, "unate": UNATE14}


def build(k, yc, zc, IY, IZ, ny, q):
    """n0, n1 for the product data: ny[y] = (n0, n1) observations at y, times q[z]."""
    n0 = [0] * (1 << k)
    n1 = [0] * (1 << k)
    for yv in IY:
        for zv in IZ:
            u = 0
            for j, c in enumerate(yc):
                u |= ((yv >> j) & 1) << c
            for j, c in enumerate(zc):
                u |= ((zv >> j) & 1) << c
            a, b = ny[yv]
            n0[u] = a * q[zv]
            n1[u] = b * q[zv]
    return n0, n1


def subsets(n):
    for mask in range(1, 1 << n):
        yield [i for i in range(n) if (mask >> i) & 1]


def all_plain(ny_bits, nz_bits):
    """All (IY, IZ, ny, q) with one observation per point and one label per y."""
    out = []
    for IY in subsets(1 << ny_bits):
        for lab in range(1 << len(IY)):
            ny = {y: ((0, 1) if (lab >> j) & 1 else (1, 0)) for j, y in enumerate(IY)}
            for IZ in subsets(1 << nz_bits):
                out.append((IY, IZ, ny, {z: 1 for z in IZ}))
    return out


def work(job):
    k, yc, zc, IY, IZ, ny, q, leap, basis, theta, cap = job
    n0, n1 = build(k, yc, zc, IY, IZ, ny, q)
    D = Data(k, n0, n1)
    r = explore(D, leap, BASIS[basis], theta, set(zc), max_states=cap)
    out = {"data_sets": 1, "states": r["states"], "stages": r["stages"], "blocks": r["blocks"],
           "z_blocks": r["z_blocks"], "len1": r["len"][1], "len2": r["len"][2], "len3": r["len"][3],
           "fit_states": r["fit_states"], "stuck_states": r["stuck_states"],
           "hyp_dep_z": r["hyp_dep_z"], "gate_dep_z": r["gate_dep_z"], "truncated": r["truncated"],
           "max_gates": r["max_gates"],
           "z_value_off_data": int(len(IZ) < (1 << len(zc))),
           "y_value_off_data": int(len(IY) < (1 << len(yc))),
           "IZ_single": int(len(IZ) == 1), "IY_single": int(len(IY) == 1),
           "noisy": int(any(a > 0 and b > 0 for a, b in ny.values())),
           "with_stage": int(r["stages"] > 0)}
    # Theorem 3(b), the exception for h0
    e0, e1 = D.err(0), D.err(D.FULL)
    out["h0_candidates_dep_z"] = int(bool(r["h0_dep_z"]))
    out["h0_exception_violated"] = int(bool(r["h0_dep_z"]) and not (e0 == e1 == r["L0"]))
    # converse: if the constants tie at L0 and some z-coordinate is not frozen, it ties too
    nonfrozen_z = [c for c in zc if c not in D.frozen]
    out["tie_const_L0_with_free_z"] = int(e0 == e1 == r["L0"] and bool(nonfrozen_z))
    out["tie_but_no_z_candidate"] = int(e0 == e1 == r["L0"] and bool(nonfrozen_z) and not r["h0_dep_z"])
    return out


def total(results):
    tot = {}
    for r in results:
        for key, v in r.items():
            if key == "max_gates":
                tot[key] = max(tot.get(key, 0), v)
            else:
                tot[key] = tot.get(key, 0) + v
    return tot


def run(jobs, chunk=40):
    with Pool(4) as p:
        return total(p.imap_unordered(work, jobs, chunksize=chunk))


def splits(k, nz):
    for zc in itertools.combinations(range(k), nz):
        yc = tuple(i for i in range(k) if i not in zc)
        yield yc, zc


# ------------------------------------------------------------------------------------ parts
def part_k3():
    out = {}
    for basis in ("full", "unate"):
        for theta in (1, 2, 3):
            jobs = []
            for nz in (1, 2):
                for yc, zc in splits(3, nz):
                    for IY, IZ, ny, q in all_plain(len(yc), len(zc)):
                        jobs.append((3, yc, zc, IY, IZ, ny, q, 3, basis, theta, None))
            out["k3_%s_leap3_theta%d" % (basis, theta)] = run(jobs)
    return out


def part_k4_31():
    out = {}
    for name, IZs in (("IZ={0}", [[0]]), ("IZ={1}", [[1]]), ("IZ={0,1}", [[0, 1]])):
        jobs = []
        for IY, IZ, ny, q in all_plain(3, 1):
            if IZ in IZs:
                jobs.append((4, (0, 1, 2), (3,), IY, IZ, ny, q, 3, "full", 1, 50000))
        out["k4_y123_z4_full_leap3_" + name] = run(jobs)
    return out


def part_k4_31u():
    out = {}
    allp = all_plain(3, 1)
    jobs = [(4, (0, 1, 2), (3,), IY, IZ, ny, q, 2, "unate", 1, 50000) for IY, IZ, ny, q in allp]
    out["k4_y123_z4_unate_leap2_all"] = run(jobs)
    rng = random.Random(31)
    sample = rng.sample(allp, 900)
    jobs = [(4, (0, 1, 2), (3,), IY, IZ, ny, q, 3, "unate", 1, 3000) for IY, IZ, ny, q in sample]
    out["k4_y123_z4_unate_leap3_sample900"] = run(jobs, chunk=5)
    return out


def part_k4_small():
    out = {}
    for basis in ("full", "unate"):
        for nz in (2, 3):
            jobs = []
            for yc, zc in splits(4, nz):
                for IY, IZ, ny, q in all_plain(len(yc), len(zc)):
                    jobs.append((4, yc, zc, IY, IZ, ny, q, 3, basis, 1, None))
            out["k4_|z|=%d_all_splits_%s_leap3" % (nz, basis)] = run(jobs)
    return out


def part_k4_splits():
    out = {}
    rng = random.Random(4)
    allp = all_plain(3, 1)
    for yc, zc in splits(4, 1):
        if zc == (3,):
            continue
        sample = rng.sample(allp, 1500)
        jobs = [(4, yc, zc, IY, IZ, ny, q, 3, "full", 1, 20000) for IY, IZ, ny, q in sample]
        out["k4_z=x%d_full_leap3_sample1500" % (zc[0] + 1)] = run(jobs, chunk=10)
    for theta in (2, 3):
        sample = rng.sample(allp, 3000)
        jobs = [(4, (0, 1, 2), (3,), IY, IZ, ny, q, 3, "full", theta, 20000) for IY, IZ, ny, q in sample]
        out["k4_z=x4_full_leap3_theta%d_sample3000" % theta] = run(jobs, chunk=10)
    return out


def random_weighted(rng, ny_bits, nz_bits, noisy, wmax=3):
    IY = [y for y in range(1 << ny_bits) if rng.random() < 0.8] or [rng.randrange(1 << ny_bits)]
    IZ = [z for z in range(1 << nz_bits) if rng.random() < 0.7] or [rng.randrange(1 << nz_bits)]
    ny = {}
    for y in IY:
        if noisy:
            a, b = rng.randrange(wmax + 1), rng.randrange(wmax + 1)
            if a + b == 0:
                a = 1
        else:
            w = rng.randrange(1, wmax + 1)
            a, b = (w, 0) if rng.random() < 0.5 else (0, w)
        ny[y] = (a, b)
    q = {z: rng.randrange(1, wmax + 1) for z in IZ}
    return IY, IZ, ny, q


def part_weights():
    out = {}
    rng = random.Random(1212)
    for noisy in (False, True):
        tag = "noisy" if noisy else "weights"
        # k = 3, every split (including y empty: all three coordinates in z)
        for basis, theta, reps, cap in (("full", 1, 250, 4000), ("unate", 1, 80, 4000),
                                        ("full", 2, 120, 4000), ("full", 3, 120, 4000)):
            jobs = []
            for nz in (1, 2, 3):
                for yc, zc in splits(3, nz):
                    for _ in range(reps):
                        IY, IZ, ny, q = random_weighted(rng, len(yc), len(zc), noisy)
                        jobs.append((3, yc, zc, IY, IZ, ny, q, 3, basis, theta, cap))
            out["k3_%s_%s_leap3_theta%d" % (tag, basis, theta)] = run(jobs, chunk=10)
        # k = 4
        for leap, basis, theta, reps, cap in ((2, "full", 1, 500, 3000), (2, "unate", 1, 200, 3000),
                                              (2, "full", 2, 300, 3000), (3, "full", 1, 40, 400)):
            jobs = []
            for nz in (1, 2):
                for yc, zc in splits(4, nz):
                    for _ in range(reps):
                        IY, IZ, ny, q = random_weighted(rng, len(yc), len(zc), noisy)
                        jobs.append((4, yc, zc, IY, IZ, ny, q, leap, basis, theta, cap))
            out["k4_%s_%s_leap%d_theta%d" % (tag, basis, leap, theta)] = run(jobs, chunk=10)
        # k = 5, |z| = 2, leap 2
        jobs = []
        for yc, zc in splits(5, 2):
            for _ in range(25):
                IY, IZ, ny, q = random_weighted(rng, 3, 2, noisy)
                jobs.append((5, yc, zc, IY, IZ, ny, q, 2, "full", 1, 400))
        out["k5_%s_full_leap2" % tag] = run(jobs, chunk=5)
    return out


# ------------------------------------------------------------------------------ fresh data
def fresh_closure(k, yc, zc, family, leap, tables):
    """Every circuit reachable by any sequence of data sets from `family` (fresh-data variant),
    every admissible block at every (circuit, data set).  A state is the set of the gates'
    functions on all inputs."""
    datas = [Data(k, *build(k, yc, zc, IY, IZ, ny, q)) for IY, IZ, ny, q in family]
    X = datas[0].X
    zset = set(zc)
    res = {"states": 0, "stage_evaluations": 0, "stages_with_blocks": 0, "blocks": 0, "z_blocks": 0,
           "gate_dep_z": 0, "max_gates": 0, "len1": 0, "len2": 0, "len3": 0}
    seen = set()
    stack = [frozenset()]
    while stack:
        s = stack.pop()
        if s in seen:
            continue
        seen.add(s)
        res["states"] += 1
        res["max_gates"] = max(res["max_gates"], len(s))
        W = list(X) + sorted(s)
        for D in datas:
            bound = D.fresh_bound(W)
            res["stage_evaluations"] += 1
            st = stage(D, W, bound, leap, tables, zset)
            if st["m"] == 0:
                continue
            res["stages_with_blocks"] += 1
            res["len%d" % st["m"]] += 1
            res["blocks"] += st["nblocks"]
            res["z_blocks"] += st["nz"]
            for ts in st["succ"]:
                if any(D.depends(t, i) for t in ts for i in zset):
                    res["gate_dep_z"] += 1
                ns = s | frozenset(ts)
                if ns not in seen:
                    stack.append(ns)
    return res


def w_fresh_k3(job):
    (yc, zc), leap, basis, noisy_seed = job
    if noisy_seed is None:
        family = all_plain(len(yc), len(zc))
    else:
        rng = random.Random(noisy_seed)
        family = [random_weighted(rng, len(yc), len(zc), True) for _ in range(60)]
    r = fresh_closure(3, yc, zc, family, leap, BASIS[basis])
    r["family_size"] = len(family)
    return job, r


def w_fresh_runs(job):
    k, yc, zc, leap, seed, runs, stages, mode = job
    rng = random.Random(seed)
    zset = set(zc)
    res = {"runs": 0, "stages_with_blocks": 0, "stage_evaluations": 0, "blocks": 0, "z_blocks": 0,
           "gate_dep_z": 0, "gates": 0, "stages_with_z_value_off_data": 0, "len1": 0, "len2": 0, "len3": 0}
    for _ in range(runs):
        world = None
        W = None
        for s in range(stages):
            IY, IZ, ny, q = random_weighted(rng, len(yc), len(zc), mode == "noisy")
            if mode == "world":                       # one fixed function of y, weights 1..3
                if world is None:
                    world = rng.getrandbits(1 << len(yc))
                ny = {y: ((0, w) if (world >> y) & 1 else (w, 0))
                      for y, w in ((y, max(ny[y])) for y in IY)}
            D = Data(k, *build(k, yc, zc, IY, IZ, ny, q))
            if W is None:
                W = list(D.X)
            res["stage_evaluations"] += 1
            res["stages_with_z_value_off_data"] += int(len(IZ) < (1 << len(zc)))
            st = stage(D, W, D.fresh_bound(W), leap, ALL16, zset)
            if st["m"] == 0:
                continue
            res["stages_with_blocks"] += 1
            res["len%d" % st["m"]] += 1
            res["blocks"] += st["nblocks"]
            res["z_blocks"] += st["nz"]
            for ts in st["succ"]:
                if any(D.depends(t, i) for t in ts for i in zset):
                    res["gate_dep_z"] += 1
            ts = rng.choice(sorted(st["succ"]))
            W = W + list(ts)
        res["runs"] += 1
        res["gates"] += len(W) - k
    return res


def part_fresh():
    out = {}
    jobs = []
    for yc, zc in [((0, 1), (2,)), ((1, 2), (0,)), ((0,), (1, 2))]:
        for leap in (2, 3):
            for basis in ("full", "unate"):
                jobs.append(((yc, zc), leap, basis, None))
        jobs.append(((yc, zc), 3, "full", 77))
    with Pool(4) as p:
        for job, r in p.imap_unordered(w_fresh_k3, jobs):
            (yc, zc), leap, basis, ns = job
            name = "k3_y%s_z%s_leap%d_%s_%s" % ("".join(str(c + 1) for c in yc), "".join(str(c + 1) for c in zc),
                                               leap, basis, "all_plain_data_sets" if ns is None else "60_noisy_data_sets")
            out[name] = r
    jobs = []
    seed = 1000
    for mode in ("world", "labels", "noisy"):
        for k, yc, zc, leap, runs in ((4, (0, 1, 2), (3,), 2, 150), (4, (0, 1), (2, 3), 2, 150),
                                      (4, (0, 2, 3), (1,), 3, 25), (5, (0, 1, 2), (3, 4), 2, 40),
                                      (5, (0, 1, 2, 3), (4,), 2, 25)):
            for rep in range(4):
                seed += 1
                jobs.append((k, yc, zc, leap, seed, runs, 6, mode))
    with Pool(4) as p:
        rs = p.map(w_fresh_runs, jobs, chunksize=1)
    by = {}
    for job, r in zip(jobs, rs):
        name = "k%d_|z|=%d_leap%d_%s_six_stages" % (job[0], len(job[2]), job[3], job[7])
        by.setdefault(name, []).append(r)
    for name, lst in by.items():
        out[name] = total(lst)
    return out


PARTS = {"k3": part_k3, "k4_31": part_k4_31, "k4_31u": part_k4_31u, "k4_small": part_k4_small,
         "k4_splits": part_k4_splits, "weights": part_weights, "fresh": part_fresh}

if __name__ == "__main__":
    part = sys.argv[1]
    t0 = time.time()
    out = PARTS[part]()
    out["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w"), indent=1)
