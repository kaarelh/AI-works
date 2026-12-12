"""Referee 3: the remaining computed statements of Section 11 of note.md, with my own seeds.

Parts
  controls    the controls under "What the theorem needs" (the note's families are not fully
              specified; mine are described in the output):
                missing     product data with points removed at random;
                two_gates   all improving lists of exactly two gates where one gate improves;
                nonstrict   "at most as many errors" in place of "strictly fewer";
                label_z     the label depends on z.
  comparator  the comparator with two decoy bits: EVERY run (every reachable stage, every
              admissible block), leap 2 and leap 3.
  outputs     several outputs on a shared circuit, one of them constant on the data.

Usage: python3 misc.py <part> [out.json]
"""
import json
import random
import sys
import time

import numpy as np

from engine import ALL16, UNATE14, Data, stage, explore, gate_funcs, extend
from runs import uniform_run
from thm3 import build


def rand_product(rng, ny_bits, nz_bits, py=0.8, full_z=False):
    IY = [y for y in range(1 << ny_bits) if rng.random() < py] or [rng.randrange(1 << ny_bits)]
    if full_z:
        IZ = list(range(1 << nz_bits))
    else:
        IZ = [z for z in range(1 << nz_bits) if rng.random() < 0.7] or [rng.randrange(1 << nz_bits)]
    lab = {y: rng.randrange(2) for y in IY}
    return IY, IZ, lab


def data_from(k, yc, zc, IY, IZ, lab, drop=None):
    ny = {y: ((0, 1) if lab[y] else (1, 0)) for y in IY}
    n0, n1 = build(k, yc, zc, IY, IZ, ny, {z: 1 for z in IZ})
    if drop is not None:
        for u in range(1 << k):
            if drop(u):
                n0[u] = n1[u] = 0
        if sum(n0) + sum(n1) == 0:
            return None
    return Data(k, n0, n1)


def part_controls():
    out = {}
    # ---- missing points
    for k, leap, reps in ((4, 2, 2000), (3, 2, 2000), (5, 2, 300)):
        rng = random.Random(100 + k)
        yc = tuple(range(k - 1))
        zc = (k - 1,)
        r = {"family": "k=%d, y = the first %d inputs, z = x%d taking both values, I_Y each y with "
                       "probability 0.8, random labels, each point then removed with probability "
                       "0.3; one uniform run with leap %d" % (k, k - 1, k, leap),
             "data_sets": 0, "still_product": 0, "blocks": 0, "z_blocks": 0, "runs_with_z_gate": 0,
             "runs_whose_hypothesis_depends_on_z": 0, "runs_fit": 0}
        while r["data_sets"] < reps:
            IY, IZ, lab = rand_product(rng, k - 1, 1, full_z=True)
            D = data_from(k, yc, zc, IY, IZ, lab, drop=lambda u: rng.random() < 0.3)
            if D is None:
                continue
            r["data_sets"] += 1
            ys0 = {u & ((1 << (k - 1)) - 1) for u in D.I if not (u >> (k - 1)) & 1}
            ys1 = {u & ((1 << (k - 1)) - 1) for u in D.I if (u >> (k - 1)) & 1}
            r["still_product"] += (ys0 == ys1) or not ys0 or not ys1
            res = uniform_run(D, leap, 1, rng, ALL16, set(zc))
            r["blocks"] += res["blocks"]
            r["z_blocks"] += res["z_blocks"]
            r["runs_with_z_gate"] += res["reads_z"]
            r["runs_whose_hypothesis_depends_on_z"] += D.depends(res["h"], k - 1)
            r["runs_fit"] += res["L"] == 0
        out["missing_points_k%d" % k] = r
    # ---- improving lists of exactly two gates, where one gate improves
    for k in (3, 4):
        rng = random.Random(200 + k)
        yc = tuple(range(k - 1))
        zc = (k - 1,)
        r = {"family": "k=%d, z = x%d taking both values, product data on which some single gate "
                       "improves; all lists of exactly two gates with err < L0" % (k, k),
             "data_sets": 0, "improving_two_gate_lists": 0, "with_pointer_to_z": 0,
             "function_depends_on_z": 0}
        while r["data_sets"] < 20:
            IY, IZ, lab = rand_product(rng, k - 1, 1, full_z=True)
            D = data_from(k, yc, zc, IY, IZ, lab)
            L0, _ = D.best_trivial()
            if stage(D, list(D.X), L0 - 1, 1)["m"] != 1:
                continue
            r["data_sets"] += 1
            n = k
            F1 = gate_funcs(np.array(D.X, dtype=D.dt), D.FULL, ALL16, D.dt)       # (16, n, n)
            ptr1 = np.zeros((16, n, n), bool)
            ptr1[:, k - 1, :] = True
            ptr1[:, :, k - 1] = True
            for j in range(16):
                for a in range(n):
                    for b in range(n):
                        W1 = np.array(D.X + [int(F1[j, a, b])], dtype=D.dt)
                        F2 = gate_funcs(W1, D.FULL, ALL16, D.dt)
                        M = D.err_arr(F2) < L0
                        ptr2 = np.zeros((16, n + 1, n + 1), bool)
                        ptr2[:, k - 1, :] = True
                        ptr2[:, :, k - 1] = True
                        r["improving_two_gate_lists"] += int(M.sum())
                        if ptr1[j, a, b]:
                            r["with_pointer_to_z"] += int(M.sum())
                        else:
                            r["with_pointer_to_z"] += int((M & ptr2).sum())
                        for f in F2[M].tolist():
                            r["function_depends_on_z"] += D.depends(f, k - 1)
        out["two_gate_lists_k%d" % k] = r
    # ---- "at most as many errors"
    rng = random.Random(300)
    r = {"family": "k=4, y = (x1, x2), z = (x3, x4), random product data (I_Z each value with "
                   "probability 0.7); all one-gate blocks with err <= L0", "data_sets": 0,
         "one_gate_blocks": 0, "with_pointer_to_z": 0, "function_depends_on_z": 0,
         "for comparison, strict (err < L0): blocks": 0, "strict: with_pointer_to_z": 0}
    for _ in range(200):
        IY, IZ, lab = rand_product(rng, 2, 2)
        D = data_from(4, (0, 1), (2, 3), IY, IZ, lab)
        L0, _ = D.best_trivial()
        F1 = gate_funcs(np.array(D.X, dtype=D.dt), D.FULL, ALL16, D.dt)
        E1 = D.err_arr(F1)
        M = E1 <= L0
        ptr = np.zeros((16, 4, 4), bool)
        ptr[:, 2:, :] = True
        ptr[:, :, 2:] = True
        r["data_sets"] += 1
        r["one_gate_blocks"] += int(M.sum())
        r["with_pointer_to_z"] += int((M & ptr).sum())
        for f in F1[M].tolist():
            r["function_depends_on_z"] += D.depends(f, 2) or D.depends(f, 3)
        Ms = E1 < L0
        r["for comparison, strict (err < L0): blocks"] += int(Ms.sum())
        r["strict: with_pointer_to_z"] += int((Ms & ptr).sum())
    out["nonstrict_k4"] = r
    # ---- the label depends on z
    rng = random.Random(400)
    r = {"family": "k=4, inputs I_Y x I_Z with z = x4 taking both values, label a random function "
                   "of (y, z) that depends on z on the data; one uniform run, leap 2",
         "data_sets": 0, "blocks": 0, "z_blocks": 0, "runs_with_z_gate": 0}
    while r["data_sets"] < 1000:
        IY, IZ, lab = rand_product(rng, 3, 1, full_z=True)
        n0 = [0] * 16
        n1 = [0] * 16
        dep = False
        for y in IY:
            l0, l1 = rng.randrange(2), rng.randrange(2)
            dep |= l0 != l1
            for zv, l in ((0, l0), (1, l1)):
                u = y | (zv << 3)
                if l:
                    n1[u] = 1
                else:
                    n0[u] = 1
        if not dep:
            continue
        D = Data(4, n0, n1)
        res = uniform_run(D, 2, 1, rng, ALL16, {3})
        r["data_sets"] += 1
        r["blocks"] += res["blocks"]
        r["z_blocks"] += res["z_blocks"]
        r["runs_with_z_gate"] += res["reads_z"]
    out["label_depends_on_z_k4"] = r
    return out


def part_comparator():
    out = {}
    k = 6
    n0 = [0] * 64
    n1 = [0] * 64
    comp = 0
    for u in range(64):
        R1 = (u & 1) + 2 * ((u >> 1) & 1)
        R2 = ((u >> 2) & 1) + 2 * ((u >> 3) & 1)
        if R2 > R1:
            comp |= 1 << u
        if (u >> 4) & 3 == 3:
            continue
        if R2 > R1:
            n1[u] = 1
        else:
            n0[u] = 1
    D = Data(k, n0, n1)
    assert len(D.I) == 48
    zset = {4, 5}
    for leap in (2, 3):
        L0, best = D.best_trivial()
        # every path, with the admissible blocks seen along it
        paths = {}
        ends = {"fit": 0, "stuck": 0}
        totals = {"states": 0, "blocks_over_distinct_states": 0, "z_blocks": 0}
        seen_states = {}

        def rec(W, L, nstage, nblocks, lens):
            if L == 0:
                key = (nstage, len(W) - k, nblocks, tuple(lens), W[-1] == comp)
                paths[key] = paths.get(key, 0) + 1
                return
            skey = (frozenset(t & D.dmask for t in W[k:]), L)
            if skey not in seen_states:
                st = stage(D, W, L - 1, leap, ALL16, zset)
                seen_states[skey] = st
                totals["states"] += 1
                totals["blocks_over_distinct_states"] += st["nblocks"]
                totals["z_blocks"] += st["nz"]
            st = seen_states[skey]
            if st["m"] == 0:
                key = ("stuck", nstage, len(W) - k)
                paths[key] = paths.get(key, 0) + 1
                return
            for ts, e in st["succ"].items():
                rec(W + list(ts), e, nstage + 1, nblocks + st["nblocks"], lens + [st["m"]])

        rec(list(D.X), L0, 0, 0, [])
        out["leap%d" % leap] = {
            "L0": L0, "best_trivial": [nm for nm, _ in best],
            "distinct_states_with_L>0": totals["states"],
            "admissible_blocks_over_distinct_states": totals["blocks_over_distinct_states"],
            "of_them_with_pointer_to_a_decoy": totals["z_blocks"],
            "paths (stages, gates, admissible blocks seen, block lengths, returns [R2>R1] on all 64 inputs): number of function-paths":
                {repr(key): v for key, v in paths.items()}}
    # uniform runs, as in the note
    rng = random.Random(6)
    runs = []
    for _ in range(200):
        res = uniform_run(D, 2, 1, rng, ALL16, zset)
        runs.append((res["L"], len(res["gates"]), res["stages"], res["blocks"], res["z_blocks"], res["h"] == comp))
    out["200_uniform_runs_leap2 (L, gates, stages, blocks, z_blocks, equals [R2>R1]): count"] = {
        repr(key): runs.count(key) for key in sorted(set(runs))}
    return out


def part_outputs():
    out = {}
    for k, nz_bits, leap, reps, zdep in ((4, 1, 2, 700, False), (5, 2, 2, 300, False), (4, 1, 3, 60, False),
                                         (4, 1, 2, 700, True)):
        rng = random.Random(7000 + 10 * k + nz_bits + leap + (100 if zdep else 0))
        ny_bits = k - nz_bits
        yc = tuple(range(ny_bits))
        zc = tuple(range(ny_bits, k))
        zset = set(zc)
        r = {"data_sets": 0, "stages": 0, "blocks": 0, "z_blocks": 0, "lemma1a_violations": 0,
             "gates_for_the_constant_output": 0, "blocks_admissible_for_the_constant_output": 0,
             "constant_output_hypothesis_not_the_constant": 0, "final_hypotheses_depending_on_z": 0,
             "gates": 0, "outputs_that_fit": 0, "outputs": 0,
             "blocks_for_y_outputs": 0, "of_them_reading_z_directly": 0,
             "of_them_whose_function_depends_on_z": 0}
        while r["data_sets"] < reps:
            IY, IZ, lab = rand_product(rng, ny_bits, nz_bits)
            if len(IY) < 2:
                continue
            labs = [{y: rng.randrange(2) for y in IY}, {y: rng.randrange(2) for y in IY}]
            cval = rng.randrange(2)
            labs.append({y: cval for y in IY})
            Ds = [data_from(k, yc, zc, IY, IZ, l) for l in labs]
            if zdep:
                # a fourth output whose label depends on z (x_k XOR a function of y)
                n0 = [0] * (1 << k)
                n1 = [0] * (1 << k)
                for u in Ds[0].I:
                    l = ((u >> (k - 1)) & 1) ^ labs[0][u & ((1 << ny_bits) - 1)]
                    if l:
                        n1[u] = 1
                    else:
                        n0[u] = 1
                Ds.append(Data(k, n0, n1))
            D0 = Ds[0]
            r["data_sets"] += 1
            W = list(D0.X)
            hyp = [None] * len(Ds)
            stuck = [False] * len(Ds)
            guard = 0
            while not all(stuck) and guard < 200:
                guard += 1
                o = rng.choice([i for i in range(len(Ds)) if not stuck[i]])
                D = Ds[o]
                st = stage(D, W, D.fresh_bound(W), leap, ALL16, zset)
                if st["m"] == 0:
                    stuck[o] = True
                    continue
                r["stages"] += 1
                r["blocks"] += st["nblocks"]
                r["z_blocks"] += st["nz"]
                if o == 2:
                    r["blocks_admissible_for_the_constant_output"] += st["nblocks"]
                if zdep and o < 3:
                    r["blocks_for_y_outputs"] += st["nblocks"]
                    r["of_them_reading_z_directly"] += st["nz"]
                for ts in st["succ"]:
                    cur = list(W)
                    for t in ts:
                        td = t & D.dmask
                        if td in (0, D.dmask) or any(((t ^ w) & D.dmask) in (0, D.dmask) for w in cur):
                            r["lemma1a_violations"] += 1
                        cur.append(t)
                    if zdep and o < 3 and any(D.depends(ts[-1], i) for i in zset):
                        r["of_them_whose_function_depends_on_z"] += 1
                ts = rng.choice(sorted(st["succ"]))
                W = W + list(ts)
                hyp[o] = W[-1]
                if o == 2:
                    r["gates_for_the_constant_output"] += len(ts)
                stuck = [False] * len(Ds)          # a new gate may help another output
            r["gates"] += len(W) - k
            for o, D in enumerate(Ds):
                if hyp[o] is None:
                    L0, best = D.best_trivial()
                    hyp[o] = best[0][1]
                    if o == 2 and [nm for nm, _ in best] != [str(cval)]:
                        r["constant_output_hypothesis_not_the_constant"] += 1
                r["outputs"] += 1
                r["outputs_that_fit"] += D.err(hyp[o]) == 0
                if o < 3 and any(D.depends(hyp[o], i) for i in zset):
                    r["final_hypotheses_depending_on_z"] += 1
        name = "k=%d |z|=%d leap %d%s" % (k, nz_bits, leap, ", plus a fourth output that depends on z" if zdep else "")
        out[name] = r
    return out


PARTS = {"controls": part_controls, "comparator": part_comparator, "outputs": part_outputs}

if __name__ == "__main__":
    part = sys.argv[1]
    t0 = time.time()
    out = PARTS[part]()
    out["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w"), indent=1)
