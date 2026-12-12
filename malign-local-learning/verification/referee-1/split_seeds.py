"""Referee 1: the count of coincidences on the 65 024 pairs (I, target) with k = 3, one uniform
run with leap 2 each, for 40 further seeds of my own implementation (no block checks)."""
import json
import random
import sys
from multiprocessing import Pool

from rg import Toy
from stage import run_checked


def job(args):
    dm, seed = args
    pts = [u for u in range(8) if (dm >> u) & 1]
    rng = random.Random(seed * 7919 + dm + 17)
    C = stuck = 0
    for target in range(256):
        T = Toy(3, pts, target)
        r = run_checked(T, 2, rng, check=False)
        C += r["t1"]["C"]
        stuck += r["stuck"]
    return C, stuck


if __name__ == "__main__":
    res = []
    with Pool(4) as p:
        for seed in range(100, 140):
            out = p.map(job, [(dm, seed) for dm in range(1, 255)], chunksize=8)
            res.append((sum(o[0] for o in out), sum(o[1] for o in out)))
            print(res[-1], flush=True)
    if len(sys.argv) > 1:
        json.dump({"coincidences_and_stuck_runs_per_seed": res}, open(sys.argv[1], "w"))
