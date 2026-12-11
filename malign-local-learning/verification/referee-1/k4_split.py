"""Referee 1: k = 4, random data sets of 6 to 12 points (the note's family), leap 2: share of
coincidences among the inputs off the data, with my own runs (5 samples of 2500 data sets)."""
import json
import random
import sys

from rg import Toy
from stage import run_checked

res = []
for seed in range(5):
    rng = random.Random(8800 + seed)
    off = C = stuck = 0
    for _ in range(2500):
        pts = rng.sample(range(16), rng.randint(6, 12))
        T = Toy(4, pts, rng.getrandbits(16))
        r = run_checked(T, 2, rng, check=False)
        off += r["t1"]["off"]
        C += r["t1"]["C"]
        stuck += r["stuck"]
    res.append({"off": off, "C": C, "share": C / off, "stuck": stuck})
    print(res[-1], flush=True)
if len(sys.argv) > 1:
    json.dump({"k4_split": res}, open(sys.argv[1], "w"), indent=1)
