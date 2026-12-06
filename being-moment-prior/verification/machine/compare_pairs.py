#!/usr/bin/env python3
"""compare_pairs.py -- compare the referee's direct sampling of the prior on
being-moments (refbf pairs: independent world tape and pointer tape, pointer
run on the world; no formula) with the values that the formulas of Section 9
give from the author's saved run.

usage: compare_pairs.py PAIRS_FILE AUTHOR_MC

The formula values are computed by bootstrap_se.derived (prefix sums; checked
against the brute-force sums of analyse_mc.py).
"""
import math
import sys

import numpy as np

import bootstrap_se as bs


def main():
    cnt = {"mu": {}, "muc": {}}
    npairs = 0
    for line in open(sys.argv[1]):
        if line.startswith("#"):
            continue
        if line.startswith("pairs"):
            npairs = int(line.split()[1])
            continue
        t, k, v = [x.strip() for x in line.split("|")]
        cnt[t][k] = int(v)
    d = bs.load(sys.argv[2])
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
    f = bs.derived(n, a, b, d["inf"], g)
    print("direct sampling: %d independent (world, pointer) pairs; formulas: %s" % (npairs, sys.argv[2]))
    rows = [("infinite world", "infinite"), ("world of at most 10", "N<=10"), ("first", "first"), ("0<r<=0.01", "0<r<=0.01"),
            ("0.01<r<=0.1", "0.01<r<=0.1"), ("0.1<r<1/2", "0.1<r<1/2"), ("r=1/2", "r=1/2"), ("1/2<r<1", "1/2<r<1"), ("r=1", "r=1")]
    cond = [(">=12: first", "N>=12: first"), (">=12: r<=1/8", "N>=12: r<=1/8"), (">=12: last", "N>=12: last")]
    for t, tag, label in (("mu", "mu ", "mu (stopping pointers everywhere)"),
                          ("muc", "mu^c ", "mu^c (completed-history pointers in the worlds that halt)")):
        c = dict(cnt[t])
        extra = c["last via end, N>300"]
        print()
        print(label)
        if t == "muc":
            print("  outcomes in which the pointer stops at the last being-moment of a completed world of MORE than 300,")
            print("  through an advance past the end: %d of %d outcomes (%.2e of the pairs)." % (extra, c["outcomes"], extra / npairs))
            print("  The note's formulas have no such pointer for N > 300, so these are removed for the comparison below.")
            c["outcomes"] -= extra
            c["r=1"] -= extra
            c["finite world >=12"] -= extra
            c[">=12: last"] -= extra
        Z = c["outcomes"] / npairs
        se = math.sqrt(Z * (1 - Z) / npairs)
        print("  %-26s sampled %.6f +- %.6f   formula %.6f   z = %+.2f" % ("Z", Z, se, f[tag + "Z"], (Z - f[tag + "Z"]) / se))
        zs = []
        for k, fk in rows:
            p = c[k] / c["outcomes"]
            q = f[tag + fk]
            se = math.sqrt(q * (1 - q) / c["outcomes"])
            zs.append((p - q) / se)
            print("  %-26s sampled %8.4f%% +- %.4f   formula %8.4f%%   z = %+.2f" % (k, 100 * p, 100 * se, 100 * q, zs[-1]))
        L = c["finite world >=12"]
        for k, fk in cond:
            p = c[k] / L
            q = f[tag + fk]
            se = math.sqrt(q * (1 - q) / L)
            zs.append((p - q) / se)
            print("  %-26s sampled %8.4f%% +- %.4f   formula %8.4f%%   z = %+.2f" % (k, 100 * p, 100 * se, 100 * q, zs[-1]))
        print("  largest |z| over these %d shares: %.2f" % (len(zs), max(abs(z) for z in zs)))
        if t == "muc":
            L2 = L + extra
            p2 = (c[">=12: last"] + extra) / L2
            print("  with the pointer 'the last' also in the completed worlds of more than 300 (as sampled):")
            print("    Z^c %.6f -> %.6f ; last, given a finite world of at least 12: %.4f%% -> %.4f%% (+%.4f points, +- %.4f)"
                  % (Z, cnt[t]["outcomes"] / npairs, 100 * c[">=12: last"] / L, 100 * p2, 100 * (p2 - c[">=12: last"] / L),
                     100 * math.sqrt(max(extra, 1)) / L2))


if __name__ == "__main__":
    main()
