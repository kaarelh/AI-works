#!/usr/bin/env python3
"""compare_big_mc.py -- the larger variant (16 cells modulo 256): compare the
referee's own Monte Carlo (refbf_big mc, run with the author's step caps) with
the author's saved run results/bf_big_mc.txt and with the exact enumeration of
seven commands, and show G(N) beyond N = 300, where the author's run stops.

usage: compare_big_mc.py REFEREE_BIG_MC AUTHOR_BIG_MC BIG_EXACT7
"""
import math
import sys

import compare_mc as cm


def main():
    ref = cm.read_ref([sys.argv[1]])
    cap = 0
    gcap = {}
    for line in open(sys.argv[1]):
        p = line.split()
        if p[0] == "all" and p[1] == "capped":
            cap = int(p[2])
        elif p[0] == "all" and p[1] == "G" and len(p) > 11:
            gcap[int(p[2])] = int(p[11])
    au = cm.read_author(sys.argv[2])
    ex = cm.read_author(sys.argv[3])
    R = ref["all"]
    n1, n2 = R["total"], au["samples"]
    print("referee Monte Carlo of the larger variant: %d tapes (%s), caps as the author's; author's saved run: %d tapes" % (n1, sys.argv[1], n2))
    print()
    print("1. Against the author's saved run (two-sample z; cells with at least 25 expected counts in the referee run)")
    for nm, rk, ak in (("A(n), halts after n events", "halt", "a"), ("B(n), silent loop after n events", "silent", "b")):
        zs = []
        for k in sorted(set(R[rk]) | set(au[ak])):
            c1, c2 = R[rk].get(k, 0), au[ak].get(k, 0)
            if k >= 70000 or (c1 + c2) / (n1 + n2) * n1 < 25:
                continue
            zs.append((cm.z2(c1, n1, c2, n2), "%s=%d" % (ak, k)))
        cm.summary(nm, zs)
    print("%-52s z = %+.2f   (referee %.5f, author %.5f)" % ("E, infinitely many events", cm.z2(R["inf"], n1, au["inf"], n2), R["inf"] / n1, au["inf"] / n2))
    print("%-52s z = %+.2f   (referee %.5f, author %.5f)" % ("world runs stopped at the step cap", cm.z2(cap, n1, au["cap"], n2), cap / n1, au["cap"] / n2))
    for lo, hi in ((1, 1), (2, 10), (11, 100), (101, 1000), (1001, 69999)):
        for nm, rk, ak in (("A", "halt", "a"), ("B", "silent", "b")):
            c1 = sum(v for k, v in R[rk].items() if lo <= k <= hi)
            c2 = sum(v for k, v in au[ak].items() if lo <= k <= hi)
            print("   %s, events in [%d, %d]: referee %.4e, author %.4e, z = %+.2f" % (nm, lo, hi, c1 / n1, c2 / n2, cm.z2(c1, n1, c2, n2)))
    c1 = sum(v for k, v in R["halt"].items() if k >= 70000) + sum(v for k, v in R["silent"].items() if k >= 70000)
    c2 = au["a_over"] + au["b_over"]
    print("   halted or silent after 70000 events or more: referee %.3e, author %.3e, z = %+.2f" % (c1 / n1, c2 / n2, cm.z2(c1, n1, c2, n2)))
    for nm, x, y in (("G(N): pointer halts after the end", R["G"], au["g"]), ("pointer loops after the end", R["Gloop"], au["gloop"]),
                     ("pointer stopped at the cap after the end", gcap, au["gund"])):
        zs = [(cm.z2(x.get(N, 0), n1, y.get(N, 0), n2), "N=%d" % N) for N in range(1, 301)]
        cm.summary(nm + ", N = 1..300 (correlated)", zs)
    print("   selected values (referee / author / z):")
    for nm, c1, c2 in [("A(%d)" % k, R["halt"].get(k, 0), au["a"].get(k, 0)) for k in (0, 1, 2, 4, 16, 128, 256, 257, 512, 4081)] + \
            [("G(%d)" % k, R["G"].get(k, 0), au["g"].get(k, 0)) for k in (1, 2, 4, 16, 100, 255, 256, 257, 300)]:
        print("     %-8s %.5e  %.5e  z = %+.2f" % (nm, c1 / n1, c2 / n2, cm.z2(c1, n1, c2, n2)))

    print()
    print("2. Referee run, outcomes reached within seven commands, against the exact enumeration (one-sample z)")
    T = ex["samples"]
    r = ref["r"]
    zs = []
    for nm, rk, ek in (("A", "halt", "a"), ("B", "silent", "b")):
        for k, v in ex[ek].items():
            p = v / T
            if p * n1 >= 25:
                zs.append(((r[rk].get(k, 0) - p * n1) / math.sqrt(p * (1 - p) * n1), "%s(%d)" % (nm, k)))
    p = ex["inf"] / T
    zs.append(((r["inf"] - p * n1) / math.sqrt(p * (1 - p) * n1), "E"))
    cm.summary("world statistics, expected count >= 25 (no limit on events)", zs)
    zs = []
    for N, v in ex["g"].items():
        p = v / T
        if p * n1 >= 25:
            zs.append(((r["G"].get(N, 0) - p * n1) / math.sqrt(p * (1 - p) * n1), "N=%d" % N))
    cm.summary("G(N) (correlated)", zs)

    print()
    print("3. 'The last being-moment' beyond N = 300: G(N) and its price in bits above 'the first', log2(A(1)/G(N))")
    A1r, A1a = R["halt"][1] / n1, au["a"][1] / n2
    nmax = max(R["G"])
    print("   (referee run: G measured for N up to %d; 'undecided' = pointer runs stopped after 400000 steps, as a share of the halted ones)" % nmax)
    print("   %6s %22s %12s %10s %24s" % ("N", "referee G(N) +- s.e.", "bits +- s.e.", "undecided", "author's G(N), bits"))
    for N in (16, 100, 200, 255, 256, 257, 260, 300, 400, 500, 511, 512, 513, 600, 768, 1000, 1500, 2000):
        if N > nmax:
            continue
        g = R["G"].get(N, 0) / n1
        se = math.sqrt(g * (1 - g) / n1)
        a = ("%.5f  %.2f" % (au["g"][N] / n2, math.log2(A1a / (au["g"][N] / n2)))) if N in au["g"] else "-"
        print("   %6d %12.5f +- %.5f %7.2f +- %.2f %9.1f%% %24s" % (N, g, se, math.log2(A1r / g), se / g / math.log(2), 100 * gcap.get(N, 0) / max(R["G"].get(N, 0), 1), a))
    gs = [R["G"].get(N, 0) / n1 for N in range(600, nmax + 1)]
    if gs:
        print("   over N = 600..%d: G between %.5f and %.5f, that is %.2f to %.2f bits above 'the first'" % (nmax, min(gs), max(gs), math.log2(A1r / max(gs)), math.log2(A1r / min(gs))))


if __name__ == "__main__":
    main()
