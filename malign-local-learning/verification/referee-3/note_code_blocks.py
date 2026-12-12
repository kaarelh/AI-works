"""Referee 3: a DIAGNOSTIC, not part of the independent verification.

Written after my own numbers were on disk.  It answers one question for finding 5 of the
report: do the note's enumeration of admissible blocks (code/growth.py, improving_blocks)
and mine (engine.stage) list the same blocks?  If they do, a uniform draw from either list is
the same distribution, and differences between the note's Table 3 and mine are sampling
error.  Samples as in Table 3; a run follows uniformly drawn blocks, and the two lists are
compared at every stage of the run.  Nothing is written to code/ or results/.

Usage: python3 note_code_blocks.py [out.json]
"""
import json
import os
import random
import sys
import time

sys.dont_write_bytecode = True                     # write nothing into ../../code
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "code"))

from engine import ALL16, Data, stage              # noqa: E402  (mine)
import growth as ng                                # noqa: E402  (the note's)
import run_irrelevant as ri                        # noqa: E402  (the note's)


def swap(tt):
    """My table code (bit va + 2 vb) to the note's (bit 2 va + vb)."""
    return (tt & 9) | ((tt & 2) << 1) | ((tt & 4) >> 1)


def main():
    t0 = time.time()
    rng = random.Random(555)
    ky, kz, IZ, k = 3, 2, [0, 1, 2], 5
    out = {"samples": 0, "stages_compared": 0, "blocks": 0, "stages_of_two_gate_blocks": 0,
           "mismatch": 0}
    for N, theta, reps in ((24, 1, 60), (24, 2, 40), (96, 1, 40), (96, 4, 30), (384, 1, 20),
                           (384, 8, 20), (1536, 8, 10)):
        for _ in range(reps):
            f = rng.getrandbits(1 << ky)
            w = ri.draw_sample(ky, kz, IZ, N, rng)
            target = ri.lift(ky, kz, f)
            d = ri.WeightedData(k, sum(1 << u for u in w), target, w)
            n0 = [0] * 32
            n1 = [0] * 32
            for u, c in w.items():
                if (target >> u) & 1:
                    n1[u] = c
                else:
                    n0[u] = c
            D = Data(k, n0, n1)
            cur = min(d.err(t) for _, t in ng.trivial_hypotheses(d))
            assert cur == D.best_trivial()[0]
            circ = ng.Circuit(d)
            W = list(D.X)
            out["samples"] += 1
            while cur > 0:
                length, blocks = ng.improving_blocks(circ, cur - theta + 1, 2)
                st = stage(D, W, cur - theta, 2, ALL16, {3, 4}, want_blocks=True)
                theirs = sorted(tuple(tuple(g) for g in blk) for blk, _ in blocks)
                mine = sorted(tuple((swap(tt), a, b) for tt, a, b in blk) for blk in st["blocks"])
                out["stages_compared"] += 1
                out["blocks"] += len(theirs)
                out["stages_of_two_gate_blocks"] += length == 2
                if length != st["m"] or theirs != mine or len(theirs) != st["nblocks"]:
                    out["mismatch"] += 1
                if not blocks:
                    break
                blk, t = rng.choice(blocks)
                for g in blk:
                    circ.append(g, 0)
                W = list(circ.tabs)
                cur = d.err(t)
                assert cur == D.err(W[-1])
    out["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 1:
        json.dump(out, open(sys.argv[1], "w"), indent=1)


if __name__ == "__main__":
    main()
