#!/usr/bin/env python3
"""g_beyond_300.py -- the sentence in parentheses under the mu / mu^c table.

The note: "mu^c has no pointer 'the last' in the completed worlds of more than
300 being-moments, which have world-prior mass 2.0e-4.  With it, the last row
would be about 0.01 percentage points higher ..."  The author's estimate takes
G(N) = G(300) for N > 300.  Here G(N) is measured for N up to NMAX (a referee
Monte Carlo run with nmax = NMAX) and the missing weight
    sum over N > 300 of A(N) * G(N)
is computed with the measured G(N) for 300 < N <= NMAX and, for N > NMAX,
with G(N) between 0 and the smallest/largest measured value beyond 300.
A(N) is taken from the author's saved run.

usage: g_beyond_300.py REFEREE_MC_WITH_LARGE_NMAX AUTHOR_MC
"""
import sys


def main():
    G = {}
    n1 = 0
    for line in open(sys.argv[1]):
        p = line.split()
        if p[0] != "all":
            continue
        if p[1] == "total":
            n1 = int(p[2])
        elif p[1] == "G":
            G[int(p[2])] = int(p[3])
    a, b, g = {}, {}, {}
    n = inf = 0
    for line in open(sys.argv[2]):
        p = line.split()
        if p[0] == "a":
            a[int(p[1])] = int(p[2])
        elif p[0] == "b":
            b[int(p[1])] = int(p[2])
        elif p[0] == "g":
            g[int(p[1])] = int(p[2])
        elif p[0] == "samples":
            n = int(p[1])
        elif p[0] == "inf":
            inf = int(p[1])
    nmax = max(G)
    print("referee run: %d tapes, G(N) measured for N up to %d; author's run: %d tapes" % (n1, nmax, n))
    for N in (100, 200, 300, 301, 400, 500, 600, 800, 1000, 1500, 2000, 3000, 4000):
        if N in G:
            se = (G[N] / n1 * (1 - G[N] / n1) / n1) ** 0.5
            extra = "   author G(%d) = %.5f" % (N, g[N] / n) if N in g else ""
            print("   G(%d) = %.5f +- %.5f%s" % (N, G[N] / n1, se, extra))
    beyond = [G[N] / n1 for N in range(301, nmax + 1)]
    print("   over N = 301..%d: G between %.5f and %.5f ; author's G(300) = %.5f" % (nmax, min(beyond), max(beyond), g[300] / n))
    A = lambda k: a.get(k, 0) / n
    mass_mid = sum(A(k) for k in a if 300 < k <= nmax)
    mass_far = sum(A(k) for k in a if k > nmax)
    miss_author = sum(A(k) for k in a if k > 300) * g[300] / n
    miss_mid = sum(A(k) * G[k] / n1 for k in a if 300 < k <= nmax)
    lo = miss_mid
    hi = miss_mid + mass_far * max(beyond)
    print("world-prior mass of completed worlds: 300 < N <= %d: %.4e ; N > %d: %.4e" % (nmax, mass_mid, nmax, mass_far))
    print("missing weight of 'the last': author's estimate (G = G(300)) %.4e ; measured part for N <= %d: %.4e ;" % (miss_author, nmax, miss_mid))
    print("   bounds with 0 <= G(N) <= %.5f for N > %d: %.4e to %.4e" % (max(beyond), nmax, lo, hi))
    # effect on the row "given a finite world of at least 12: the last" of mu^c
    ranks = sorted(k for k in a if k >= 1)
    cum = {}
    s = 0.0
    j = 0
    Ks = sorted(set(a) | set(b))
    for N in Ks:
        while j < len(ranks) and ranks[j] <= N:
            s += A(ranks[j])
            j += 1
        cum[N] = s
    large = last = 0.0
    for N in Ks:
        if N < 12:
            continue
        lam = (a.get(N, 0) + b.get(N, 0)) / n
        ex = A(N) * g.get(N, 0) / n if N <= 300 else 0.0
        large += lam * cum[N] + ex
        last += lam * A(N) + ex
    print("row 'given a finite world of at least 12: the last' of mu^c: as in the note %.4f%%" % (100 * last / large))
    for nm, m in (("author's estimate", miss_author), ("lower bound", lo), ("upper bound", hi)):
        print("   with the missing pointer, %-18s %.4f%%  (+%.4f points)" % (nm + ":", 100 * (last + m) / (large + m), 100 * ((last + m) / (large + m) - last / large)))


if __name__ == "__main__":
    main()
