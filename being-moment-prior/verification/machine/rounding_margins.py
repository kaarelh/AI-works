#!/usr/bin/env python3
"""rounding_margins.py -- for every number printed in Section 9, how far the
value computed from results/bf_mc.txt is from the nearest rounding boundary of
the precision at which the note prints it, in units of its standard error
(bootstrap_se.out).  A margin below about 2 means that the last printed digit
is not determined by the run.

usage: rounding_margins.py BOOTSTRAP_OUT
Kinds of print: ("dec", d) d decimals; ("pct", d) per cent with d decimals;
("sig", k) k significant digits.
"""
import math
import sys

val = {}
for line in open(sys.argv[1]):
    p = line.rstrip("\n")
    if len(p) < 64 or p.startswith("quantity") or "bootstrap" in p:
        continue
    f = p[34:].split()
    val[p[:34].strip()] = (float(f[0]), float(f[1]))

P = [("A(0)", ("dec", 4)), ("halt N>=1", ("dec", 4)), ("B(0)", ("dec", 4)), ("silent N>=1", ("dec", 4)), ("E", ("dec", 4)),
     ("infinite | nonempty", ("pct", 1)), ("N=1 | finite", ("pct", 1)), ("N in 2..10 | finite", ("pct", 1)),
     ("N in 11..100 | finite", ("pct", 1)), ("N in 101..1000 | finite", ("pct", 2)), ("N > 1000 | finite", ("pct", 3)),
     ("pointer share rank 1", ("pct", 1)), ("pointer share ranks 1-2", ("pct", 1)), ("pointer share ranks 1-4", ("pct", 1)),
     ("pointer share ranks > 10", ("pct", 1))]
P += [("doubling share k=%d" % k, ("dec", 3)) for k in range(7)] + [("doubling share k=7", ("dec", 4)),
     ("doubling share k=8", ("sig", 2)), ("doubling share k=9", ("sig", 2))]
for N in (1, 2, 4, 16, 32, 100, 256, 300):
    P += [("G(%d)" % N, ("dec", 4)), ("log2 A(1)/G(%d)" % N, ("dec", 2))]
P += [("A(4)", ("dec", 4)), ("A(5)", ("dec", 4))]
for k in (16, 32, 61, 64, 100, 128, 256, 300):
    P += [("A(%d)" % k, ("sig", 2)), ("log2 A(1)/A(%d)" % k, ("dec", 1)),
          ("(A+G)/A at %d" % k, ("dec", 1) if k <= 64 else ("dec", 0)), ("log2 (A+G)/A at %d" % k, ("dec", 1))]
P += [("doubling ratio k=%d" % k, ("dec", 1)) for k in range(1, 8)]
for N in (16, 32, 61, 256):
    P += [("world %d stopping first" % N, ("dec", 3)), ("world %d stopping middle" % N, ("dec", 3)),
          ("world %d stopping last" % N, ("dec", 4) if N < 256 else ("sig", 2)),
          ("world %d completed first" % N, ("dec", 3)), ("world %d completed middle" % N, ("dec", 3)),
          ("world %d completed last" % N, ("dec", 3))]
for t in ("mu ", "mu^c "):
    P += [(t + "Z", ("dec", 4)), (t + "infinite", ("pct", 1)), (t + "N<=10", ("pct", 1)), (t + "first", ("pct", 1)),
          (t + "0<r<=0.01", ("pct", 2)), (t + "0.01<r<=0.1", ("pct", 1)), (t + "0.1<r<1/2", ("pct", 1)), (t + "r=1/2", ("pct", 1)),
          (t + "1/2<r<1", ("pct", 1)), (t + "r=1", ("pct", 1)), (t + "N>=12: first", ("pct", 1)), (t + "N>=12: r<=1/8", ("pct", 1)),
          (t + "N>=12: last", ("pct", 2) if t == "mu " else ("pct", 1))]

rows = []
for name, (kind, d) in P:
    v, se = val[name]
    if kind == "dec":
        step = 10.0 ** (-d)
    elif kind == "pct":
        step = 10.0 ** (-d - 2)
    else:
        step = 10.0 ** (math.floor(math.log10(abs(v))) - d + 1)
    x = v / step
    margin = abs((x - math.floor(x)) - 0.5) * step
    printed = round(x) * step
    rows.append((margin / se if se > 0 else float("inf"), name, v, se, printed, kind, d))
rows.sort()
print("%d printed numbers of Section 9; margin = distance to the nearest rounding boundary / standard error" % len(rows))
print("%-34s %14s %10s %12s %8s" % ("quantity", "value", "s.e.", "prints as", "margin"))
for m, name, v, se, printed, kind, d in rows:
    if m < 3:
        print("%-34s %14.7g %10.2g %12.6g %8.2f" % (name, v, se, printed * (100 if kind == "pct" else 1), m))
print("numbers with margin below 1: %d ; between 1 and 2: %d ; between 2 and 3: %d ; above 3: %d"
      % (sum(1 for r in rows if r[0] < 1), sum(1 for r in rows if 1 <= r[0] < 2), sum(1 for r in rows if 2 <= r[0] < 3),
         sum(1 for r in rows if r[0] >= 3)))
