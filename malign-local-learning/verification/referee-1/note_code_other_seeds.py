"""Referee 1: the NOTE'S OWN code (code/growth.py), run with other seeds.

This is not part of my independent implementation.  It only answers one question: how much
does the note's count of coincidences (26 260 of 260 096, seed 11) vary with the seed?  The
loop below is the loop of run_family in code/run_checks.py without the block checks.
"""
import json
import os
import random
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "code"))
from growth import ALL_TABLES, Data, classify_input, full_mask, grow      # noqa: E402


def one(seed):
    rng = random.Random(seed)
    C = stuck = 0
    for dm in range(1, 255):
        for tg in range(256):
            d = Data(3, dm, tg)
            r = grow(d, leap=2, rng=rng, rule="uniform", tables=ALL_TABLES, check=False)
            stuck += r["stuck"]
            for u in range(8):
                if (d.dmask >> u) & 1:
                    continue
                C += classify_input(r["circuit"], u, only_active=False)[0] == "C"
    return seed, C, stuck


if __name__ == "__main__":
    seeds = [11] + list(range(200, 223))
    with Pool(4) as p:
        res = p.map(one, seeds, chunksize=1)
    print(json.dumps(res))
    if len(sys.argv) > 1:
        json.dump(res, open(sys.argv[1], "w"))
