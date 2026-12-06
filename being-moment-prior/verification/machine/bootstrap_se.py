#!/usr/bin/env python3
"""bootstrap_se.py -- standard errors of the derived numbers of Section 9.

usage: bootstrap_se.py RUN_FILE [REPLICATES]

The note says "One standard error of every probability below is at most
1.1e-5".  That is the binomial bound sqrt(1/4n) for one tallied outcome.  The
shares, conditional probabilities and ratios quoted in the section are
functions of many tallies.  This script estimates their standard errors by a
parametric bootstrap:
  * the world tallies (a[k], b[k], inf, the over-cap runs) are redrawn from a
    multinomial with the observed frequencies;
  * each G(N) is redrawn as an independent binomial.  (In the real run the
    G(N) are tallied from the same tapes as the world outcomes and are
    correlated with them and with each other; this is an approximation, good
    for the size of the error and not for its last digit.)
The point values are recomputed with prefix sums and must agree with the
brute-force values of analyse_mc.py (printed side by side by the referee).
"""
import math
import sys

import numpy as np


def load(path):
    d = {"a": {}, "b": {}, "g": {}}
    for line in open(path):
        p = line.split()
        if p[0] in ("a", "b"):
            d[p[0]][int(p[1])] = int(p[2])
        elif p[0] == "g":
            d["g"][int(p[1])] = int(p[2])
        elif p[0] != "mode" and len(p) == 2:
            d[p[0]] = int(p[1])
    return d


def derived(n, a, b, inf, g):
    """a, b: arrays of counts indexed by event count 0..K; g: counts indexed 0..300"""
    K = len(a) - 1
    A = a / n
    B = b / n
    E = inf / n
    G = np.zeros(K + 1)
    G[1:len(g)] = g[1:] / n
    cum = np.cumsum(A) - A[0]            # cum[k] = A(1) + ... + A(k)
    Nn = np.arange(K + 1)
    Lam = A + B
    Lam[0] = 0.0
    S = cum[K]
    out = {}
    out["A(0)"] = A[0]
    out["halt N>=1"] = S
    out["B(0)"] = B[0]
    out["silent N>=1"] = B[1:].sum()
    out["E"] = E
    out["A(1)"] = A[1]
    out["A(4)"] = A[4]
    out["A(5)"] = A[5]
    nonempty = Lam.sum() + E
    out["infinite | nonempty"] = E / nonempty
    fin = Lam.sum()
    out["N=1 | finite"] = Lam[1] / fin
    out["N in 2..10 | finite"] = Lam[2:11].sum() / fin
    out["N in 11..100 | finite"] = Lam[11:101].sum() / fin
    out["N in 101..1000 | finite"] = Lam[101:1001].sum() / fin
    out["N > 1000 | finite"] = Lam[1001:].sum() / fin
    out["pointer share rank 1"] = A[1] / S
    out["pointer share ranks 1-2"] = (A[1] + A[2]) / S
    out["pointer share ranks 1-4"] = A[1:5].sum() / S
    out["pointer share ranks > 10"] = A[11:].sum() / S
    for k in range(10):
        out["doubling share k=%d" % k] = A[2 ** k:2 ** (k + 1)].sum() / S
    for N in (1, 2, 4, 16, 32, 100, 256, 300):
        out["G(%d)" % N] = G[N]
        out["log2 A(1)/G(%d)" % N] = math.log2(A[1] / G[N])
    for k in (16, 32, 61, 64, 100, 128, 200, 256, 300):
        out["A(%d)" % k] = A[k]
        out["log2 A(1)/A(%d)" % k] = math.log2(A[1] / A[k]) if A[k] > 0 else float("nan")
        out["(A+G)/A at %d" % k] = (A[k] + G[k]) / A[k] if A[k] > 0 else float("nan")
        out["log2 (A+G)/A at %d" % k] = math.log2((A[k] + G[k]) / A[k]) if A[k] > 0 else float("nan")
    for k in range(1, 8):
        N = 2 ** (k + 1) - 1
        Dk = A[2 ** k:N + 1].sum()
        out["doubling ratio k=%d" % k] = (Dk + G[N]) / Dk
    for N in (16, 32, 61, 256):
        Sn = cum[N]
        Sc = Sn + G[N]
        out["world %d stopping first" % N] = A[1] / Sn
        out["world %d stopping middle" % N] = (cum[N - 1] - A[1]) / Sn
        out["world %d stopping last" % N] = A[N] / Sn
        out["world %d completed first" % N] = A[1] / Sc
        out["world %d completed middle" % N] = (cum[N - 1] - A[1]) / Sc
        out["world %d completed last" % N] = (A[N] + G[N]) / Sc
    # the prior on being-moments
    for comp in (False, True):
        extra = A * G if comp else np.zeros(K + 1)   # completed worlds of N: extra weight on rank N
        extra[0] = 0.0
        w = Lam * cum + extra                         # weight of the finite worlds of total N
        Z = E * S + w.sum()
        c001 = cum[Nn // 100]
        c01 = cum[Nn // 10]
        below = cum[(np.maximum(Nn, 1) - 1) // 2]
        half = np.where(Nn % 2 == 0, A[Nn // 2], 0.0)
        half[0] = 0.0
        upper = np.where(Nn >= 2, cum[np.maximum(Nn, 1) - 1] - cum[Nn // 2], 0.0)
        last = Lam * A + extra
        t = "mu^c " if comp else "mu "
        out[t + "Z"] = Z
        out[t + "infinite"] = E * S / Z
        out[t + "N<=10"] = w[1:11].sum() / Z
        out[t + "first"] = ((Lam.sum() + E) * A[1] + extra[1]) / Z
        out[t + "0<r<=0.01"] = (Lam * c001).sum() / Z
        out[t + "0.01<r<=0.1"] = (Lam * (c01 - c001)).sum() / Z
        out[t + "0.1<r<1/2"] = (Lam * (below - c01)).sum() / Z
        out[t + "r=1/2"] = (Lam * half).sum() / Z
        out[t + "1/2<r<1"] = (Lam * upper).sum() / Z
        out[t + "r=1"] = last.sum() / Z
        Lg = w[12:].sum()
        out[t + "N>=12: first"] = (Lam[12:].sum() * A[1]) / Lg
        out[t + "N>=12: r<=1/8"] = (Lam[12:] * cum[Nn[12:] // 8]).sum() / Lg
        out[t + "N>=12: last"] = last[12:].sum() / Lg
    return out


def main():
    d = load(sys.argv[1])
    reps = int(sys.argv[2]) if len(sys.argv) > 2 else 400
    n = d["samples"]
    K = max(max(d["a"]), max(d["b"]))
    a = np.zeros(K + 1)
    b = np.zeros(K + 1)
    for k, v in d["a"].items():
        a[k] = v
    for k, v in d["b"].items():
        b[k] = v
    g = np.zeros(301)
    for k, v in d["g"].items():
        g[k] = v
    over = d.get("a_over", 0) + d.get("b_over", 0)
    point = derived(n, a.copy(), b.copy(), d["inf"], g)
    rng = np.random.default_rng(20261206)
    pv = np.concatenate([a, b, [d["inf"], over]]) / n
    pv = pv / pv.sum()
    samples = {k: [] for k in point}
    for _ in range(reps):
        c = rng.multinomial(n, pv)
        a2 = c[:K + 1].astype(float)
        b2 = c[K + 1:2 * K + 2].astype(float)
        inf2 = float(c[2 * K + 2])
        g2 = rng.binomial(n, g / n).astype(float)
        r = derived(n, a2, b2, inf2, g2)
        for k in point:
            samples[k].append(r[k])
    print("%s: %d tapes; %d bootstrap replicates" % (sys.argv[1], n, reps))
    print("%-34s %16s %12s %12s" % ("quantity", "value", "s.e.", "s.e./1.1e-5"))
    for k, v in point.items():
        s = float(np.nanstd(np.array(samples[k]), ddof=1))
        print("%-34s %16.8g %12.3g %12.1f" % (k, v, s, s / 1.1e-5))


if __name__ == "__main__":
    main()
