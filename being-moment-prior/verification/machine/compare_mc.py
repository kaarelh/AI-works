#!/usr/bin/env python3
"""compare_mc.py -- compare the referee's own Monte Carlo (refbf mc, own
interpreter, own random numbers) with the author's saved run and with the
exact enumeration of nine commands.

usage: compare_mc.py REFEREE_MC [REFEREE_MC ...] -- AUTHOR_MC EXACT9 OUT_PREFIX

Several referee files (independent seeds) are pooled.
Writes OUT_PREFIX.authorformat.txt (the pooled referee run in the author's file
format, so that analyse_mc.py can be run on it) and prints the comparison.
"""
import math
import sys


def read_ref(paths):
    d = {"all": {"halt": {}, "silent": {}, "G": {}, "Gloop": {}, "inf": 0, "total": 0},
         "r": {"halt": {}, "silent": {}, "G": {}, "Gloop": {}, "inf": 0, "total": 0, "more": 0}}
    for path in paths:
        for line in open(path):
            if line.startswith("#"):
                continue
            p = line.split()
            t = d["all"] if p[0] == "all" else d["r"]
            k = p[1]
            if k == "total":
                t["total"] += int(p[2])
            elif k == "infinite":
                t["inf"] += int(p[2])
            elif k == "needmore":
                if p[0] != "all":
                    t["more"] += int(p[2])
            elif k in ("halt", "silent"):
                t[k][int(p[2])] = t[k].get(int(p[2]), 0) + int(p[3])
            elif k == "G":
                N = int(p[2])
                t["G"][N] = t["G"].get(N, 0) + int(p[3])
                t["Gloop"][N] = t["Gloop"].get(N, 0) + int(p[7])
    return d


def read_author(path):
    d = {"a": {}, "b": {}, "g": {}, "gloop": {}, "gund": {}, "aL": {}, "bL": {}, "gL": {}}
    for line in open(path):
        p = line.split()
        k = p[0]
        if k == "mode":
            continue
        if k in ("a", "b", "aL", "bL", "gL"):
            d[k][int(p[1])] = int(p[2])
        elif k == "g":
            d["g"][int(p[1])], d["gloop"][int(p[1])], d["gund"][int(p[1])] = int(p[2]), int(p[3]), int(p[4])
        else:
            d[k] = int(p[1])
    return d


def z2(c1, n1, c2, n2):
    """two-sample z for equal proportions"""
    p = (c1 + c2) / (n1 + n2)
    if p <= 0 or p >= 1:
        return 0.0
    return (c1 / n1 - c2 / n2) / math.sqrt(p * (1 - p) * (1 / n1 + 1 / n2))


def summary(name, zs):
    zs = sorted(zs, key=lambda t: abs(t[0]))
    m2 = sum(z[0] ** 2 for z in zs) / len(zs)
    print("%-52s %4d statistics, largest |z| = %.2f at %s, mean z^2 = %.3f, number with |z| > 3: %d"
          % (name, len(zs), abs(zs[-1][0]), zs[-1][1], m2, sum(1 for z in zs if abs(z[0]) > 3)))


def main():
    i = sys.argv.index("--")
    ref = read_ref(sys.argv[1:i])
    au = read_author(sys.argv[i + 1])
    ex = read_author(sys.argv[i + 2])
    prefix = sys.argv[i + 3]
    n1, n2 = ref["all"]["total"], au["samples"]
    R = ref["all"]
    print("referee Monte Carlo: %d tapes (files: %s); author's saved run: %d tapes" % (n1, ", ".join(sys.argv[1:i]), n2))
    print()
    print("1. Referee run against the author's saved run (two-sample z, cells with at least 25 expected counts in the referee run)")
    for nm, rk, ak in (("A(n), halts after n events", "halt", "a"), ("B(n), silent loop after n events", "silent", "b")):
        zs = []
        for k in sorted(set(R[rk]) | set(au[ak])):
            c1, c2 = R[rk].get(k, 0), au[ak].get(k, 0)
            if (c1 + c2) / (n1 + n2) * n1 < 25:
                continue
            zs.append((z2(c1, n1, c2, n2), "%s=%d" % (ak, k)))
        summary(nm, zs)
    z = z2(R["inf"], n1, au["inf"], n2)
    print("%-52s z = %+.2f   (referee %.6f, author %.6f)" % ("E, infinitely many events", z, R["inf"] / n1, au["inf"] / n2))
    # pooled tails, which the cell-by-cell test does not cover
    for lo, hi in ((1, 1), (2, 10), (11, 100), (101, 300), (301, 1000), (1001, 10 ** 9)):
        for nm, rk, ak in (("A", "halt", "a"), ("B", "silent", "b")):
            c1 = sum(v for k, v in R[rk].items() if lo <= k <= hi)
            c2 = sum(v for k, v in au[ak].items() if lo <= k <= hi) + (au[ak + "_over"] if hi > 70000 else 0)
            print("   %s, events in [%d, %d]: referee %.4e, author %.4e, z = %+.2f" % (nm, lo, hi, c1 / n1, c2 / n2, z2(c1, n1, c2, n2)))
    zs = []
    for N in range(1, 301):
        zs.append((z2(R["G"].get(N, 0), n1, au["g"].get(N, 0), n2), "N=%d" % N))
    summary("G(N), N = 1..300 (correlated)", zs)
    zs = []
    for N in range(1, 301):
        zs.append((z2(R["Gloop"].get(N, 0), n1, au["gloop"].get(N, 0) + au["gund"].get(N, 0), n2), "N=%d" % N))
    summary("pointer loops after the end, N = 1..300 (corr.)", zs)
    print("   selected values (referee / author / z):")
    for nm, c1, c2 in [("A(%d)" % k, R["halt"].get(k, 0), au["a"].get(k, 0)) for k in (0, 1, 2, 4, 5, 16, 17, 32, 61, 64, 100, 128, 200, 256, 300)] + \
            [("B(%d)" % k, R["silent"].get(k, 0), au["b"].get(k, 0)) for k in (0, 1, 16)] + \
            [("G(%d)" % k, R["G"].get(k, 0), au["g"].get(k, 0)) for k in (1, 2, 4, 16, 32, 100, 256, 300)]:
        print("     %-7s %.6e  %.6e  z = %+.2f" % (nm, c1 / n1, c2 / n2, z2(c1, n1, c2, n2)))

    print()
    print("2. Referee run, outcomes reached within nine commands, against the exact enumeration (one-sample z)")
    T = ex["samples"]
    r = ref["r"]
    for thr in (25, 5):
        zs = []
        for nm, rk, ek in (("A", "halt", "a"), ("B", "silent", "b")):
            for k, v in ex[ek].items():
                p = v / T
                if p * n1 < thr:
                    continue
                zs.append(((r[rk].get(k, 0) - p * n1) / math.sqrt(p * (1 - p) * n1), "%s(%d)" % (nm, k)))
        p = ex["inf"] / T
        zs.append(((r["inf"] - p * n1) / math.sqrt(p * (1 - p) * n1), "E"))
        p = ex["more"] / T
        zs.append(((r["more"] - p * n1) / math.sqrt(p * (1 - p) * n1), "unresolved"))
        summary("world statistics, expected count >= %d" % thr, zs)
    for k in (305, 496, 1006):
        p = ex["a"][k] / T
        print("   A(%d), not compared by the author: exact mass %.3e, expected %.1f, referee run %d, z = %+.2f"
              % (k, p, p * n1, r["halt"].get(k, 0), (r["halt"].get(k, 0) - p * n1) / math.sqrt(p * (1 - p) * n1)))
    # cells of the referee's restricted tallies that the exact enumeration says are impossible
    imp = [k for k in r["halt"] if k not in ex["a"]] + [k for k in r["silent"] if k not in ex["b"]]
    print("   restricted referee tallies at event counts with exact mass zero: %d" % len(imp))
    zs = []
    for N, v in ex["g"].items():
        p = v / T
        zs.append(((r["G"].get(N, 0) - p * n1) / math.sqrt(p * (1 - p) * n1), "N=%d" % N))
    summary("G(N) (correlated)", zs)

    # the pooled referee run in the author's format
    with open(prefix + ".authorformat.txt", "w") as f:
        f.write("mode mc\nsamples %d\nseed 0\nlchk 9\nthreads 2\nTS 4\ncellmod 16\nNG 300\n" % n1)
        f.write("inf %d\ncap 0\ncap_count_lo 0\nmore 0\nover 0\na_over 0\nb_over 0\ninfL %d\n" % (R["inf"], r["inf"]))
        for k in sorted(R["halt"]):
            f.write("a %d %d\n" % (k, R["halt"][k]))
        for k in sorted(R["silent"]):
            f.write("b %d %d\n" % (k, R["silent"][k]))
        for N in range(1, 301):
            f.write("g %d %d %d 0\n" % (N, R["G"].get(N, 0), R["Gloop"].get(N, 0)))
        for k in sorted(r["halt"]):
            if k < 301:
                f.write("aL %d %d\n" % (k, r["halt"][k]))
        for k in sorted(r["silent"]):
            if k < 301:
                f.write("bL %d %d\n" % (k, r["silent"][k]))
        for N in range(1, 301):
            if r["G"].get(N, 0):
                f.write("gL %d %d\n" % (N, r["G"][N]))
    print()
    print("wrote", prefix + ".authorformat.txt")


if __name__ == "__main__":
    main()
