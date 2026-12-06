#!/usr/bin/env python3
"""coverage_of_exact9.py -- how much of each quantity quoted in Section 9 is
decided within nine commands, i.e. is covered by the note's check against
exact enumeration.  For each quantity: (exact mass of the outcomes reached
within nine commands) / (Monte Carlo estimate of the whole quantity).

usage: coverage_of_exact9.py EXACT9 AUTHOR_MC
"""
import sys

ex, mc = {}, {}
for path, d in ((sys.argv[1], ex), (sys.argv[2], mc)):
    for line in open(path):
        p = line.split()
        if p[0] in ("a", "b", "g"):
            d[(p[0], int(p[1]))] = int(p[2])
        elif len(p) == 2 and p[1].isdigit():
            d[p[0]] = int(p[1])
T, n = ex["samples"], mc["samples"]
print("share of the Monte Carlo estimate that comes from outcomes decided within nine commands")
print("   whole world distribution: %.4f" % (1 - ex["more"] / T))
print("   E (infinitely many events): %.3f" % (ex["inf"] / T / (mc["inf"] / n)))
for k in (1, 2, 3, 4, 5, 16, 17, 32, 61, 64, 100, 128, 200, 256, 300):
    e, m = ex.get(("a", k), 0) / T, mc.get(("a", k), 0) / n
    eg, mg = ex.get(("g", k), 0) / T, mc.get(("g", k), 0) / n
    print("   n = %3d:  A(n) %.3f   G(n) %.3f" % (k, e / m, eg / mg))
tailA = sum(v for k, v in mc.items() if isinstance(k, tuple) and k[0] == "a" and k[1] > 100) / n
tailE = sum(v for k, v in ex.items() if isinstance(k, tuple) and k[0] == "a" and k[1] > 100) / T
print("   A(n) summed over n > 100: %.3f" % (tailE / tailA))
