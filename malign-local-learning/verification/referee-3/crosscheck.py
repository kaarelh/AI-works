"""Referee 3: cross-check of engine.stage against two brute forces.

  (1) engine.brute_blocks: a plain enumeration of all gate lists in pure Python, with
      weights, noisy labels and an arbitrary bound;
  (2) the first referee's rg.Toy.admissible (unweighted data, Definition 1), reused from
      ../referee-1/rg.py.

For random stages (random circuits of 0 to 3 gates that need not be growth circuits, random
data, random bound) the sets of admissible blocks must be identical, and the counts
nblocks / nz of stage() must agree with the lists.

Usage: python3 crosscheck.py [out.json]
"""
import json
import os
import random
import sys
import time

sys.dont_write_bytecode = True                     # leave ../referee-1 as it is
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "referee-1"))
from engine import ALL16, UNATE14, Data, stage, brute_blocks, extend      # noqa: E402
import rg                                                                # noqa: E402


def random_stage(rng, k, noisy, maxg):
    NI = 1 << k
    n0 = [0] * NI
    n1 = [0] * NI
    pts = [u for u in range(NI) if rng.random() < 0.75] or [rng.randrange(NI)]
    for u in pts:
        if noisy:
            a, b = rng.randrange(4), rng.randrange(4)
            if a + b == 0:
                a = 1
            n0[u], n1[u] = a, b
        else:
            w = rng.randrange(1, 4)
            if rng.random() < 0.5:
                n0[u] = w
            else:
                n1[u] = w
    D = Data(k, n0, n1)
    W = list(D.X)
    for _ in range(rng.randrange(maxg + 1)):
        W = extend(D, W, [(rng.randrange(16), rng.randrange(len(W)), rng.randrange(len(W)))])
    return D, W


def main():
    t0 = time.time()
    rng = random.Random(20261212)
    out = {"compared_with_own_brute_force": 0, "compared_with_rg": 0, "blocks": 0,
           "by_len": {"0": 0, "1": 0, "2": 0, "3": 0}, "mismatch": 0}
    cases = [(2, 2, 2, 300), (3, 2, 2, 120), (2, 3, 0, 12), (4, 1, 3, 200), (4, 2, 0, 40), (5, 1, 2, 60)]
    for k, leap, maxg, reps in cases:
        for r in range(reps):
            noisy = rng.random() < 0.5
            D, W = random_stage(rng, k, noisy, maxg)
            tables = ALL16 if rng.random() < 0.6 else UNATE14
            emin = min(D.err(0), D.err(D.FULL))
            bound = rng.randrange(0, max(1, emin)) if rng.random() < 0.8 else emin
            zset = set(i for i in range(k) if rng.random() < 0.4)
            st = stage(D, W, bound, leap, tables, zset, want_succ=True, want_blocks=True)
            m, bl = brute_blocks(D, W, bound, leap, tables)
            ok = (m == st["m"]) and (bl == sorted(st["blocks"])) and (len(bl) == st["nblocks"])
            nz = sum(1 for b in bl if any(p in zset for g in b for p in g[1:]))
            ok = ok and nz == st["nz"]
            # successors: the distinct tuples of gate functions
            fs = set()
            for b in bl:
                Wb = extend(D, W, b)
                fs.add(tuple(Wb[len(W):]))
            ok = ok and fs == set(st["succ"]) and all(D.err(t[-1]) == e for t, e in st["succ"].items())
            out["compared_with_own_brute_force"] += 1
            out["blocks"] += len(bl)
            out["by_len"][str(m)] += 1
            if not ok:
                out["mismatch"] += 1
    # against the first referee's Toy (unweighted, Definition 1, growth circuits)
    for k, leap, reps in [(3, 2, 300), (3, 3, 12), (2, 3, 150), (4, 2, 12)]:
        for r in range(reps):
            NI = 1 << k
            pts = [u for u in range(NI) if rng.random() < 0.8] or [0]
            target = rng.getrandbits(NI)
            T = rg.Toy(k, pts, target)
            D = Data.from_target(k, pts, target)
            assert D.X == T.X
            L0, best = T.best_trivial()
            L0b, bestb = D.best_trivial()
            assert L0 == L0b and [n for n, _ in best] == [n for n, _ in bestb]
            W, L = list(T.X), L0
            tables = ALL16 if rng.random() < 0.6 else UNATE14
            while L > 0 and len(W) <= k + (1 if leap == 3 else 6):
                m, bl = T.admissible(W, L, leap, tables)
                st = stage(D, W, L - 1, leap, tables, (), want_blocks=True)
                out["compared_with_rg"] += 1
                out["blocks"] += len(bl)
                out["by_len"][str(m)] += 1
                if m != st["m"] or sorted(bl) != sorted(st["blocks"]) or len(bl) != st["nblocks"]:
                    out["mismatch"] += 1
                if not bl:
                    break
                blk = rng.choice(bl)
                W = T.extend(W, blk)
                assert W == extend(D, W[:len(W) - len(blk)], blk)
                L = T.err(W[-1])
                assert L == D.err(W[-1])
    # targeted stages whose admissible blocks have three gates (the random stages above
    # contain only one such case): engine.stage against the plain enumeration of all lists
    def mask(k, f):
        return sum(1 << u for u in range(1 << k) if f(u))
    targeted = []
    xor2 = mask(2, lambda u: (u & 1) ^ (u >> 1 & 1))
    targeted.append(("k=2 unate, label x1 xor x2, all inputs, theta 1",
                     Data.from_target(2, range(4), xor2), UNATE14, 1, ()))
    targeted.append(("k=2 unate, label x1 xor x2, weights 3,1,2,2, theta 1",
                     Data(2, [3, 0, 0, 2], [0, 1, 2, 0]), UNATE14, 1, ()))
    xor3 = mask(3, lambda u: (u & 1) ^ (u >> 1 & 1))
    targeted.append(("k=3 unate, label x1 xor x2, all inputs, z = x3, theta 3",
                     Data.from_target(3, range(8), xor3), UNATE14, 3, (2,)))
    n0 = [0] * 8
    n1 = [0] * 8
    for u in range(8):
        w = 1 if u < 4 else 2                      # q(z): 1 at x3 = 0, 2 at x3 = 1
        if (xor3 >> u) & 1:
            n1[u] = w
        else:
            n0[u] = w
    targeted.append(("k=3 unate, label x1 xor x2, weights q(z) = 1, 2, z = x3, theta 4",
                     Data(3, n0, n1), UNATE14, 4, (2,)))
    mux = mask(3, lambda u: (u >> 1 & 1) if (u & 1) else (u >> 2 & 1))
    targeted.append(("k=3 full, label 'if x1 then x2 else x3', all inputs, theta 1",
                     Data.from_target(3, range(8), mux), ALL16, 1, ()))
    out["targeted"] = {}
    for name, D, tables, theta, zset in targeted:
        W = list(D.X)
        L0, _ = D.best_trivial()
        st = stage(D, W, L0 - theta, 3, tables, set(zset), want_blocks=True)
        m, bl = brute_blocks(D, W, L0 - theta, 3, tables)
        ok = m == st["m"] and bl == sorted(st["blocks"]) and len(bl) == st["nblocks"]
        nz = sum(1 for b in bl if any(p in zset for g in b for p in g[1:]))
        ok = ok and nz == st["nz"]
        out["targeted"][name] = {"L0": L0, "block_length": m, "admissible_blocks": len(bl),
                                 "with_a_pointer_to_z": nz, "engine_agrees": ok}
        out["compared_with_own_brute_force"] += 1
        out["blocks"] += len(bl)
        out["by_len"][str(m)] += 1
        if not ok:
            out["mismatch"] += 1
    out["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 1:
        json.dump(out, open(sys.argv[1], "w"), indent=1)


if __name__ == "__main__":
    main()
