#!/usr/bin/env python3
"""compare_derived.py -- every derived number of Section 9 (shares, ratios,
the mu and mu^c table) computed from the referee's own Monte Carlo and from the
author's saved run, with the difference in units of its standard error.

usage: compare_derived.py REFEREE_RUN_IN_AUTHOR_FORMAT AUTHOR_RUN BOOTSTRAP_OUT

The standard error of the author's value is read from bootstrap_se.out; the
referee's run has n_ref tapes, so the difference has standard error
s.e. * sqrt(1 + n_author / n_ref).
"""
import math
import sys

import numpy as np

import bootstrap_se as bs


def values(path):
    d = bs.load(path)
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
    return n, bs.derived(n, a, b, d["inf"], g)


def main():
    n1, r = values(sys.argv[1])
    n2, au = values(sys.argv[2])
    se = {}
    for line in open(sys.argv[3]):
        p = line.rstrip("\n")
        if len(p) < 64 or p.startswith("quantity") or "bootstrap" in p:
            continue
        name = p[:34].strip()
        f = p[34:].split()
        se[name] = float(f[1])
    f = math.sqrt(1 + n2 / n1)
    print("referee run %d tapes, author's run %d tapes; s.e. of a difference = %.2f x the author's s.e." % (n1, n2, f))
    print("%-34s %14s %14s %8s" % ("quantity", "referee", "author", "z"))
    zs = []
    for k in au:
        s = se[k] * f
        z = (r[k] - au[k]) / s if s > 0 else float("nan")
        zs.append((abs(z), k))
        print("%-34s %14.7g %14.7g %+8.2f" % (k, r[k], au[k], z))
    zs = [z for z in zs if z[0] == z[0]]
    zs.sort()
    print("%d derived quantities (strongly correlated); largest |z| = %.2f at '%s'; mean z^2 = %.2f; number with |z| > 3: %d"
          % (len(zs), zs[-1][0], zs[-1][1], sum(z[0] ** 2 for z in zs) / len(zs), sum(1 for z in zs if z[0] > 3)))


if __name__ == "__main__":
    main()
