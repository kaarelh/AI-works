"""Referee 2: does the proof of Lemma 1 use only the two properties of err that the
"Weights and noisy labels" variant names?

  (P1) err(h) depends on h only through its values on I;
  (P2) err(h) + err(not h) = N for every h.

Test: draw an ARBITRARY err with (P1) and (P2).  For every pair {h, not h} of functions on I
an integer e in [0, N] is drawn and err(h) = e, err(not h) = N - e (N = 1000).  Such an err
is not a count of observations in general.  Uniform growth runs under Definition 1 with this
err; every admissible block of every stage is checked for Lemma 1 (a), (b), (c) and
Lemma 2, the claim of the proof after every stage, and Theorem 1 on every Gamma_t.

Control: the same with (P2) dropped (err(h) and err(not h) drawn independently).  Lemma 1
should then fail.

Usage: python3 abstract_err.py [out.json]
"""
import json
import random
import sys
import time

from variants import ALL16, Toy, add, finish, pooled, run_theta


class AToy(Toy):
    def __init__(self, k, pts, seed, antisymmetric=True, N=1000):
        super().__init__(k, pts, 0)
        self._rng = random.Random(seed)
        self._e = {}
        self.Ntot = N
        self.anti = antisymmetric

    def err(self, t):
        key = t & self.dmask
        e = self._e.get(key)
        if e is None:
            e = self._rng.randint(0, self.Ntot)
            self._e[key] = e
            if self.anti:
                self._e[key ^ self.dmask] = self.Ntot - e
        return e


def work(job):
    k, pts, seed, leap, anti = job
    T = AToy(k, pts, seed, anti)
    rng = random.Random(seed + 1)
    viol = []
    r = run_theta(T, leap, rng, ALL16, 1, viol)
    r["runs_with_a_violation"] = int(bool(viol))
    if viol and anti:
        r["viol"] = [(k, pts, seed, repr(viol[:2]))]
    return r


def main():
    out = {}
    rng = random.Random(2026)
    fams = [("k3_leap2", 3, 2, 4000, 3, 8), ("k3_leap3", 3, 3, 600, 3, 8),
            ("k4_leap2", 4, 2, 400, 5, 16)]
    for anti in (True, False):
        for name, k, leap, n, lo, hi in fams:
            if not anti and name != "k3_leap2":
                continue
            t0 = time.time()
            jobs = []
            for i in range(n):
                pts = tuple(sorted(rng.sample(range(1 << k), rng.randint(lo, hi))))
                jobs.append((k, pts, rng.getrandbits(40), leap, anti))
            tot = pooled(work, jobs, 4)
            key = name + ("_P1_and_P2" if anti else "_control_P1_only")
            out[key] = finish(tot, t0)
            print(key, json.dumps(tot), flush=True)
    if len(sys.argv) > 1:
        with open(sys.argv[1], "w") as f:
            json.dump({"abstract_err": out}, f, indent=1)


if __name__ == "__main__":
    main()
