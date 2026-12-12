"""Referee 3: Proposition 9 of note.md (Section 11) and what follows it.

Parts
  example  the leap-2 example after Proposition 9, exactly.
  search   a search for a counterexample to Proposition 9 at leap 1: weighted data sets close to
           a product, d computed exactly (rational) for the product of the marginals and for a
           second product distribution found by local search (any product distribution gives a
           valid d); theta = the least integer above 2Nd; every reachable stage of every
           leap-1 run is visited and every one-gate block with a pointer to z is compared with
           the bound of the proof.  The same data sets are then run at leap 2, to see how often
           the statement fails there.  Also the remark on h0.
  table    the table after Proposition 9, with my own seeds (samples as in Table 3).

Usage: python3 prop9.py <part> [out.json]
"""
import json
import random
import sys
import time
from fractions import Fraction
from multiprocessing import Pool

import numpy as np

from engine import ALL16, Data, stage, explore, gate_funcs
from runs import uniform_run
from table3 import draw_sample


# -------------------------------------------------------------------------------- example
def part_example():
    k = 4
    n0 = [0] * 16
    n1 = [0] * 16
    for y in range(8):                    # y = x1 + 2 x2 + 4 x3; x4 is bit 3
        if y == 7:
            c0, c1 = 14, 2
        elif y == 3:                      # y = 110: x1 = 1, x2 = 1, x3 = 0
            c0, c1 = 4, 4
        else:
            c0, c1 = 6, 2
        for zv, c in ((0, c0), (1, c1)):
            u = y | (zv << 3)
            if y == 7:
                n1[u] = c
            else:
                n0[u] = c
    D = Data(k, n0, n1)
    N = D.N
    cnt = [[n0[y | (zv << 3)] + n1[y | (zv << 3)] for zv in (0, 1)] for y in range(8)]
    S = 0
    for y in range(8):
        for zv in (0, 1):
            S += abs(N * cnt[y][zv] - sum(cnt[y]) * sum(c[zv] for c in cnt))
    d = Fraction(S, 2 * N * N)
    L0, best = D.best_trivial()
    theta = 9
    out = {"N": N, "d": str(d), "2Nd": str(2 * N * d), "theta": theta, "L0": L0,
           "best_trivial": [nm for nm, _ in best]}
    # one-gate blocks
    F1 = gate_funcs(np.array(D.X, dtype=D.dt), D.FULL, ALL16, D.dt)
    E1 = D.err_arr(F1)
    out["least_error_of_a_one_gate_block"] = int(E1.min())
    st1 = stage(D, list(D.X), L0 - theta, 1, ALL16, {3})
    out["leap1_admissible_blocks"] = st1["nblocks"]
    st2 = stage(D, list(D.X), L0 - theta, 2, ALL16, {3}, want_blocks=True)
    out["leap2_block_length"] = st2["m"]
    out["leap2_admissible_blocks"] = st2["nblocks"]
    out["leap2_blocks_with_pointer_to_x4"] = st2["nz"]
    by = {}
    X = D.X
    names = {X[0] & X[1] & X[2]: "x1&x2&x3", X[0] & X[1] & (D.FULL ^ X[3]): "x1&x2&~x4"}
    from engine import extend
    for blk in st2["blocks"]:
        W = extend(D, list(D.X), blk)
        key = "%s, err %d" % (names.get(W[-1], hex(W[-1])), D.err(W[-1]))
        by[key] = by.get(key, 0) + 1
    out["leap2_blocks_by_function_and_error"] = by
    # all runs at leap 2 with theta = 9, and at leap 1
    r1 = explore(D, 1, ALL16, theta, {3})
    r2 = explore(D, 2, ALL16, theta, {3})
    out["leap1_all_runs"] = {key: r1[key] for key in ("states", "stages", "blocks", "z_blocks", "stuck_states", "fit_states")}
    out["leap2_all_runs"] = {key: r2[key] for key in ("states", "stages", "blocks", "z_blocks", "stuck_states", "fit_states", "hyp_dep_z")}
    # with theta = 1 and with theta = 8 for comparison
    for th in (1, 8):
        r = explore(D, 2, ALL16, th, {3})
        out["leap2_theta%d_all_runs" % th] = {key: r[key] for key in ("states", "stages", "blocks", "z_blocks", "stuck_states", "fit_states")}
    return out


# --------------------------------------------------------------------------------- search
def tv_exact(cnt, p, q):
    """Total variation distance between the empirical distribution cnt / N (cnt[y][z]) and the
    product p x q (lists of Fractions summing to 1).  Exact."""
    N = sum(sum(r) for r in cnt)
    s = Fraction(0)
    for y in range(len(p)):
        for z in range(len(q)):
            s += abs(Fraction(cnt[y][z], N) - p[y] * q[z])
    return s / 2


def improve_product(cnt, rng, steps=1500):
    """Local search (floats) for a product distribution closer to the sample than the product
    of the marginals; the result is rounded to rationals and re-evaluated exactly."""
    N = sum(sum(r) for r in cnt)
    P = np.array(cnt, dtype=float) / N
    p = P.sum(1)
    q = P.sum(0)

    def tv(p, q):
        return 0.5 * np.abs(P - np.outer(p, q)).sum()

    best = tv(p, q)
    delta = 0.05
    for it in range(steps):
        if it % 300 == 299:
            delta /= 3
        v = p.copy() if rng.random() < 0.5 else q.copy()
        which = "p" if len(v) == len(p) and (v == p).all() and rng.random() < 2 else "q"
        i, j = rng.randrange(len(v)), rng.randrange(len(v))
        if i == j:
            continue
        step = min(delta * rng.random(), v[i])
        v[i] -= step
        v[j] += step
        if len(v) == len(p) and which == "p":
            cand = tv(v, q)
            if cand < best - 1e-15:
                best, p = cand, v
        else:
            if len(v) != len(q):
                continue
            cand = tv(p, v)
            if cand < best - 1e-15:
                best, q = cand, v
    den = 10 ** 6
    pf = [Fraction(int(round(x * den)), den) for x in p]
    qf = [Fraction(int(round(x * den)), den) for x in q]
    pf = [max(x, Fraction(0)) for x in pf]
    qf = [max(x, Fraction(0)) for x in qf]
    sp, sq = sum(pf), sum(qf)
    pf = [x / sp for x in pf]
    qf = [x / sq for x in qf]
    return pf, qf


def near_product(rng, ny_bits, nz_bits):
    """Counts cnt[y][z] = a(y) b(z) + small noise, and a random label per y."""
    NY, NZ = 1 << ny_bits, 1 << nz_bits
    mode = rng.randrange(3)
    a = [rng.randrange(1, 7) for _ in range(NY)]
    b = [rng.randrange(1, 5) if rng.random() < 0.85 else 0 for _ in range(NZ)]
    if sum(b) == 0:
        b[0] = 1
    cnt = [[a[y] * b[z] for z in range(NZ)] for y in range(NY)]
    for y in range(NY):
        for z in range(NZ):
            if mode == 0:
                continue
            if rng.random() < (0.15 if mode == 1 else 0.5):
                cnt[y][z] = max(0, cnt[y][z] + rng.choice((-2, -1, 1, 2)))
    if sum(sum(r) for r in cnt) == 0:
        cnt[0][0] = 1
    lab = rng.getrandbits(NY)
    return cnt, lab


CAP = 400


def w_search(job):
    k, ny_bits, seed, reps = job
    nz_bits = k - ny_bits
    rng = random.Random(seed)
    zset = set(range(ny_bits, k))
    r = {"data_sets": 0, "exact_products": 0, "with_a_stage_at_leap1": 0, "leap1_truncated": 0,
         "leap1_states": 0, "leap1_blocks": 0, "leap1_z_blocks": 0,
         "leap1_blocks_marg": 0, "leap1_z_blocks_marg": 0,
         "max_z_gate_improvement_over_2Nd": 0.0, "z_gate_improvement_exceeds_2Nd": 0,
         "local_search_improved_d": 0,
         "h0_gain_exceeds_2Nd": 0, "h0_z_strictly_better_than_constants": 0,
         "leap2_data_sets_with_z_block": 0, "leap2_blocks": 0, "leap2_z_blocks": 0,
         "leap2_hyp_dep_z": 0}
    worst = None
    for _ in range(reps):
        cnt, lab = near_product(rng, ny_bits, nz_bits)
        n0 = [0] * (1 << k)
        n1 = [0] * (1 << k)
        for y in range(1 << ny_bits):
            for z in range(1 << nz_bits):
                u = y | (z << ny_bits)
                if (lab >> y) & 1:
                    n1[u] = cnt[y][z]
                else:
                    n0[u] = cnt[y][z]
        D = Data(k, n0, n1)
        N = D.N
        pm = [Fraction(sum(row), N) for row in cnt]
        qm = [Fraction(sum(cnt[y][z] for y in range(len(cnt))), N) for z in range(len(cnt[0]))]
        d_m = tv_exact(cnt, pm, qm)
        pf, qf = improve_product(cnt, rng)
        d_s = tv_exact(cnt, pf, qf)
        d = min(d_m, d_s)
        r["local_search_improved_d"] += d_s < d_m
        r["data_sets"] += 1
        r["exact_products"] += d_m == 0
        twoNd = 2 * N * d
        theta = int(twoNd) + 1                     # the least integer above 2Nd
        theta_m = int(2 * N * d_m) + 1
        # remark on h0
        e0, e1 = D.err(0), D.err(D.FULL)
        for i in zset:
            if i in D.frozen:
                continue
            for t in (D.X[i], D.X[i] ^ D.FULL):
                gain = min(e0, e1) - D.err(t)
                if gain > 0:
                    r["h0_z_strictly_better_than_constants"] += 1
                if gain > twoNd:
                    r["h0_gain_exceeds_2Nd"] += 1
        # leap 1, every reachable stage, with the bound of the proof
        L0, _ = D.best_trivial()
        seen = set()
        stack = [((frozenset(), L0), list(D.X))]
        had_stage = False
        ok = np.array([w not in zset for w in range(64)])
        while stack:
            key, W = stack.pop()
            if key in seen:
                continue
            if len(seen) >= CAP:                   # cap on the states visited per data set
                r["leap1_truncated"] += 1
                break
            seen.add(key)
            gt, L = key
            r["leap1_states"] += 1
            if L == 0:
                continue
            Wn = np.array(W, dtype=D.dt)
            F1 = gate_funcs(Wn, D.FULL, ALL16, D.dt)
            E1 = D.err_arr(F1)
            n = len(W)
            noz = ok[:n, None] & ok[None, :n]
            zmask = np.broadcast_to(~noz[None], E1.shape)
            if zmask.any():
                best_z = int(E1[zmask].min())
                imp = L - best_z
                if twoNd > 0:
                    ratio = float(Fraction(imp) / twoNd)
                    if ratio > r["max_z_gate_improvement_over_2Nd"]:
                        r["max_z_gate_improvement_over_2Nd"] = ratio
                        worst = (cnt, lab, L, best_z, str(twoNd))
                if imp > twoNd:
                    r["z_gate_improvement_exceeds_2Nd"] += 1
            M1 = E1 <= L - theta
            if M1.any():
                had_stage = True
                r["leap1_blocks"] += int(M1.sum())
                r["leap1_z_blocks"] += int((M1 & zmask).sum())
                for f, e in set(zip(F1[M1].tolist(), E1[M1].tolist())):
                    nk = (gt | frozenset([f & D.dmask]), e)
                    if nk not in seen:
                        stack.append((nk, W + [f]))
        r["with_a_stage_at_leap1"] += had_stage
        # the same with theta from the product of the marginals (what the note's learner uses)
        rm = explore(D, 1, ALL16, theta_m, zset, max_states=CAP)
        r["leap1_blocks_marg"] += rm["blocks"]
        r["leap1_z_blocks_marg"] += rm["z_blocks"]
        # leap 2 with the same theta
        r2 = explore(D, 2, ALL16, theta_m, zset, max_states=300)
        r["leap2_blocks"] += r2["blocks"]
        r["leap2_z_blocks"] += r2["z_blocks"]
        r["leap2_data_sets_with_z_block"] += r2["z_blocks"] > 0
        r["leap2_hyp_dep_z"] += r2["hyp_dep_z"]
    r["worst"] = worst
    return r


def part_search():
    jobs = []
    seed = 900
    for k, ny_bits, reps in ((3, 2, 500), (4, 3, 400), (4, 2, 400), (5, 3, 60), (5, 4, 20)):
        for rep in range(8):
            seed += 1
            jobs.append((k, ny_bits, seed, reps))
    out = {}
    with Pool(4) as p:
        rs = p.map(w_search, jobs, chunksize=1)
    for job, r in zip(jobs, rs):
        name = "k=%d |y|=%d |z|=%d" % (job[0], job[1], job[0] - job[1])
        t = out.setdefault(name, {})
        for a, b in r.items():
            if a == "worst":
                continue
            if a == "max_z_gate_improvement_over_2Nd":
                if b >= t.get(a, 0.0):
                    t[a] = b
                    t["worst_case (counts[y][z], labels, L, best z-gate error, 2Nd)"] = repr(r["worst"])
            else:
                t[a] = t.get(a, 0) + b
    return out


# ---------------------------------------------------------------------------------- table
def w_table(job):
    N, seed, reps = job
    rng = random.Random(seed)
    zset = {3, 4}
    r = {"samples": 0, "sum_d": 0.0, "sum_theta": 0}
    for name in ("leap1_theta", "leap1_one", "leap2_theta", "leap2_one"):
        r[name] = {"z_blocks": 0, "blocks": 0, "fit": 0, "runs_with_z_gate": 0, "hyp_dep_z": 0,
                   "samples_with_z_block": 0}
    for _ in range(reps):
        lab, n0, n1 = draw_sample(rng, N)
        D = Data(5, n0, n1)
        cy = [0] * 8
        cz = [0] * 4
        for u in range(32):
            c = n0[u] + n1[u]
            cy[u & 7] += c
            cz[u >> 3] += c
        S = 0
        for u in range(32):
            S += abs(N * (n0[u] + n1[u]) - cy[u & 7] * cz[u >> 3])
        theta = S // N + 1                        # the least integer above 2Nd = S / N
        r["samples"] += 1
        r["sum_d"] += S / (2 * N * N)
        r["sum_theta"] += theta
        for name, leap, th in (("leap1_theta", 1, theta), ("leap1_one", 1, 1),
                               ("leap2_theta", 2, theta), ("leap2_one", 2, 1)):
            res = uniform_run(D, leap, th, rng, ALL16, zset, h0_ties_to_constant=True)
            c = r[name]
            c["z_blocks"] += res["z_blocks"]
            c["blocks"] += res["blocks"]
            c["fit"] += res["L"] == 0
            c["runs_with_z_gate"] += res["reads_z"]
            c["samples_with_z_block"] += res["z_blocks"] > 0
            c["hyp_dep_z"] += D.depends(res["h"], 3) or D.depends(res["h"], 4)
    return N, r


def part_table():
    jobs = []
    seed = 5000
    for N in (1000, 4000, 16000):
        for rep in range(12):
            seed += 1
            jobs.append((N, seed, 50))
    out = {}
    with Pool(4) as p:
        for N, r in p.imap_unordered(w_table, jobs, chunksize=1):
            t = out.setdefault("N=%d" % N, {})
            for a, b in r.items():
                if isinstance(b, dict):
                    d = t.setdefault(a, {})
                    for x, yv in b.items():
                        d[x] = d.get(x, 0) + yv
                else:
                    t[a] = t.get(a, 0) + b
    for name, t in out.items():
        t["mean_d"] = round(t["sum_d"] / t["samples"], 4)
        t["mean_theta"] = round(t["sum_theta"] / t["samples"], 1)
        N = int(name[2:])
        t["mean_d_times_sqrt(N/M), M=24"] = round(t["mean_d"] * (N / 24) ** 0.5, 3)
    return out


PARTS = {"example": part_example, "search": part_search, "table": part_table}

if __name__ == "__main__":
    part = sys.argv[1]
    t0 = time.time()
    out = PARTS[part]()
    out["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w"), indent=1)
