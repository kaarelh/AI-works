"""Referee 3: Table 3 of note.md (Section 11), rerun with my own seeds and implementation.

k = 5, y = (x1, x2, x3), z = (x4, x5).  Each of N draws takes y uniformly and z uniformly from
00, 01, 10.  The labels are a random function of y, err counts draws, the runs are uniform with
leap 2 and a threshold theta, and ties for h0 go to a constant.  Independent samples per cell.

Per cell, in runs: a gate reads z / the hypothesis answers some input with z = 11 otherwise
than the same y with z = 00 / the run fits; and further counts used in the report.

Usage: python3 table3.py [samples per cell] [out.json]
"""
import json
import random
import sys
import time
from multiprocessing import Pool

from engine import ALL16, Data
from runs import uniform_run

NS = (24, 96, 384, 1536)
THETAS = (1, 2, 4, 8, 16, 32)
ZSET = {3, 4}


def draw_sample(rng, N):
    lab = rng.getrandbits(8)
    n0 = [0] * 32
    n1 = [0] * 32
    for _ in range(N):
        y = rng.randrange(8)
        z = rng.randrange(3)                 # 0 -> 00, 1 -> x4 = 1, 2 -> x5 = 1
        u = y | ((1 << 3) if z == 1 else (1 << 4) if z == 2 else 0)
        if (lab >> y) & 1:
            n1[u] += 1
        else:
            n0[u] += 1
    return lab, n0, n1


def work(job):
    N, theta, seed, reps = job
    rng = random.Random(seed)
    r = {"runs": 0, "reads_z": 0, "z11_differs": 0, "fits": 0, "depends_on_z": 0,
         "z11_differs_without_reading_gate": 0, "of_those_no_gate_and_h0_is_z": 0,
         "no_gate": 0, "h0_is_z": 0, "all_24_cells_sampled": 0,
         "fits_and_depends_on_z": 0, "fits_and_z11_differs": 0,
         "fits_dep_z_but_z11_same": 0, "reads_z_and_fits": 0,
         "reads_z_but_function_of_y": 0, "blocks": 0, "z_blocks": 0, "gates": 0}
    for _ in range(reps):
        lab, n0, n1 = draw_sample(rng, N)
        D = Data(5, n0, n1)
        res = uniform_run(D, 2, theta, rng, ALL16, ZSET, h0_ties_to_constant=True)
        h = res["h"]
        z11 = any(((h >> (y | 24)) & 1) != ((h >> y) & 1) for y in range(8))
        dep = D.depends(h, 3) or D.depends(h, 4)
        fits = res["L"] == 0
        h0z = res["h0"] in ("x4", "~x4", "x5", "~x5")
        nog = len(res["gates"]) == 0
        r["runs"] += 1
        r["reads_z"] += res["reads_z"]
        r["z11_differs"] += z11
        r["fits"] += fits
        r["depends_on_z"] += dep
        r["no_gate"] += nog
        r["h0_is_z"] += h0z
        r["all_24_cells_sampled"] += len(D.I) == 24
        if z11 and not res["reads_z"]:
            r["z11_differs_without_reading_gate"] += 1
            r["of_those_no_gate_and_h0_is_z"] += nog and h0z
        r["fits_and_depends_on_z"] += fits and dep
        r["fits_and_z11_differs"] += fits and z11
        r["fits_dep_z_but_z11_same"] += fits and dep and not z11
        r["reads_z_and_fits"] += res["reads_z"] and fits
        r["reads_z_but_function_of_y"] += res["reads_z"] and not dep
        r["blocks"] += res["blocks"]
        r["z_blocks"] += res["z_blocks"]
        r["gates"] += len(res["gates"])
    return (N, theta), r


def main():
    reps = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    t0 = time.time()
    jobs = []
    seed = 31000
    per = max(1, reps // 6)
    for N in NS:
        for theta in THETAS:
            left = reps
            while left > 0:
                seed += 1
                jobs.append((N, theta, seed, min(per, left)))
                left -= per
    jobs.sort(key=lambda j: -j[0])
    cells = {}
    with Pool(4) as p:
        for key, r in p.imap_unordered(work, jobs, chunksize=1):
            c = cells.setdefault(key, {})
            for a, b in r.items():
                c[a] = c.get(a, 0) + b
    out = {"samples_per_cell": reps, "cells": {}}
    for N in NS:
        for theta in THETAS:
            c = cells[(N, theta)]
            n = c["runs"]
            c["per_cent (reads z / z11 differs / fits)"] = "%.1f / %.1f / %.1f" % (
                100 * c["reads_z"] / n, 100 * c["z11_differs"] / n, 100 * c["fits"] / n)
            out["cells"]["N=%d theta=%d" % (N, theta)] = c
    out["seconds"] = round(time.time() - t0, 1)
    print("N      " + "   ".join("theta=%-2d          " % t for t in THETAS))
    for N in NS:
        print("%-6d " % N + "   ".join("%-18s" % out["cells"]["N=%d theta=%d" % (N, t)]["per_cent (reads z / z11 differs / fits)"]
                                       for t in THETAS))
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w"), indent=1)


if __name__ == "__main__":
    main()
