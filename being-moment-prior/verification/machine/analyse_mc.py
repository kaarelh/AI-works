#!/usr/bin/env python3
"""analyse_mc.py -- the referee's own analysis of a saved run of the small machine.

usage: analyse_mc.py RUN_FILE [EXACT_FILE]

RUN_FILE is a file in the output format of the author's C program
(results/bf_mc.txt).  It does not import any of the author's Python.
Everything is computed with exact rational arithmetic (fractions) from the
integer tallies, and printed with more digits than the note quotes, so that
the rounding of every quoted number can be checked.

Definitions used (Section 1 and Section 9 of the note; n = number of tapes):
  A(k) = a[k]/n   the machine halts after exactly k events
  B(k) = b[k]/n   it loops for ever, silently, after exactly k events
  E    = inf/n    it loops for ever with events
  G(N) = g[N]/n   as a pointer on a completed world of N: advances past the
                  end and later halts
  World: total N, completed with probability A(N), not completed with B(N);
         infinite with probability E.  The history is a string of N diamonds,
         so M(n-th being-moment) = P(total >= n).
  Stopping pointer: sigma(n) = A(n), n >= 1.
  Completed-history pointer in a completed world of N: A(n) for n < N,
         A(N) + G(N) for n = N.
  mu:   weight of (world of total N, rank n) = P(world) * A(n), n <= N.
  mu^c: the same, plus A(N) * G(N) on (completed world of N, rank N).
"""
import math
import sys
from fractions import Fraction as F


def load(path):
    d = {"a": {}, "b": {}, "g": {}, "gloop": {}, "gund": {}, "aL": {}, "bL": {}, "gL": {}}
    for line in open(path):
        p = line.split()
        if not p:
            continue
        k = p[0]
        if k == "mode":
            d["mode"] = p[1]
        elif k in ("a", "b", "aL", "bL", "gL"):
            d[k][int(p[1])] = int(p[2])
        elif k == "g":
            N = int(p[1])
            d["g"][N], d["gloop"][N], d["gund"][N] = int(p[2]), int(p[3]), int(p[4])
        else:
            d[k] = int(p[1])
    return d


def fl(x):
    return float(x)


def main():
    mc = load(sys.argv[1])
    n = mc["samples"]
    a, b, g = mc["a"], mc["b"], mc["g"]
    NG = mc["NG"]
    print("=" * 100)
    print("A. Internal consistency of", sys.argv[1])
    print("=" * 100)
    sa, sb = sum(a.values()), sum(b.values())
    tot = sa + sb + mc["inf"] + mc["cap"] + mc["more"] + mc["over"] + mc["a_over"] + mc["b_over"]
    print("samples %d ; sum a %d + a_over %d + sum b %d + b_over %d + inf %d + cap %d + more %d + over %d = %d ; difference %d"
          % (n, sa, mc["a_over"], sb, mc["b_over"], mc["inf"], mc["cap"], mc["more"], mc["over"], tot, tot - n))
    print("largest event count: halt %d, silent %d ; distinct counts: halt %d, silent %d" % (max(a), max(b), len(a), len(b)))
    # every run with more than N events must have forked at N (N = 1..NG)
    bad = 0
    worst = 0
    und_tot = 0
    und_min, und_max = 10 ** 18, 0
    for N in range(1, NG + 1):
        reach = mc["inf"] + mc["a_over"] + mc["b_over"] + sum(v for k, v in a.items() if k > N) + sum(v for k, v in b.items() if k > N)
        forks = g.get(N, 0) + mc["gloop"].get(N, 0) + mc["gund"].get(N, 0)
        if reach != forks:
            bad += 1
            worst = max(worst, abs(reach - forks))
            if bad <= 5:
                print("   N=%d: runs with more than N events %d, forks tallied %d, difference %d" % (N, reach, forks, reach - forks))
        u = mc["gund"].get(N, 0)
        und_tot += u
        und_min, und_max = min(und_min, u), max(und_max, u)
    print("forks: for N = 1..%d, (runs with more than N events) == g + g_loop + g_und fails for %d values of N (largest difference %d)"
          % (NG, bad, worst))
    print("undecided forks (third number of the g lines): between %d and %d per N, %d in all; as a probability at most %.2e"
          % (und_min, und_max, und_tot, und_max / n))
    r_ok = all(mc["aL"].get(k, 0) <= a.get(k, 0) for k in mc["aL"]) and all(mc["bL"].get(k, 0) <= b.get(k, 0) for k in mc["bL"]) \
        and all(mc["gL"].get(k, 0) <= g.get(k, 0) for k in mc["gL"]) and mc["infL"] <= mc["inf"]
    print("restricted tallies never exceed the full ones:", r_ok)
    print("sum of restricted world tallies / samples = %.6f (events < 301 only)" % ((sum(mc["aL"].values()) + sum(mc["bL"].values()) + mc["infL"]) / n))

    A = lambda k: F(a.get(k, 0), n)
    B = lambda k: F(b.get(k, 0), n)
    E = F(mc["inf"], n)
    G = lambda N: F(g.get(N, 0), n)

    # ------------------------------------------------------------------ exact cross-check
    if len(sys.argv) > 2:
        ex = load(sys.argv[2])
        tot = ex["samples"]
        print()
        print("=" * 100)
        print("B. Monte Carlo restricted tallies against exact enumeration", sys.argv[2])
        print("=" * 100)
        print("exact: resolved fraction 1 - more/samples = %.6f" % (1 - ex["more"] / tot))
        cells = []  # (name, k, observed, expected probability)
        for k, v in sorted(ex["a"].items()):
            cells.append(("A", k, mc["aL"].get(k, 0), F(v, tot)))
        for k, v in sorted(ex["b"].items()):
            cells.append(("B", k, mc["bL"].get(k, 0), F(v, tot)))
        cells.append(("E", 0, mc["infL"], F(ex["inf"], tot)))
        NLr = 301
        for thr in (25, 5, 0):
            zs = []
            skipped = []
            for nm, k, obs, p in cells:
                if nm in ("A", "B") and k >= NLr:
                    if p * n >= thr:
                        skipped.append((nm, k, fl(p * n)))
                    continue
                if p * n < thr or p == 0:
                    continue
                z = (obs - fl(p * n)) / math.sqrt(fl(p * (1 - p) * n))
                zs.append((abs(z), z, nm, k, obs, fl(p * n)))
            zs.sort()
            m2 = sum(z[0] ** 2 for z in zs) / len(zs)
            print("world statistics with expected count >= %d: %d ; largest |z| = %.3f at %s(%d) (observed %d, expected %.1f) ; mean z^2 = %.4f"
                  % (thr, len(zs), zs[-1][0], zs[-1][2], zs[-1][3], zs[-1][4], zs[-1][5], m2))
            if thr == 25:
                print("   five largest |z|: " + "; ".join("%s(%d) z=%+.2f exp %.0f" % (z[2], z[3], z[1], z[5]) for z in zs[-5:][::-1]))
                print("   skipped because the restricted tally is kept only for fewer than 301 events: "
                      + ", ".join("%s(%d) expected %.0f" % s for s in skipped))
                pmax = 1 - (1 - math.erfc(zs[-1][0] / math.sqrt(2))) ** len(zs)
                print("   chance that the largest of %d independent |z| exceeds %.2f: %.2f" % (len(zs), zs[-1][0], pmax))
        # a proper multinomial test: Pearson chi-square over the mutually exclusive cells, pooling
        # the cells with expected count < 25 and all other tapes into one remainder cell
        obs_rest, p_rest = n, F(1)
        chi2, df = 0.0, 0
        for nm, k, obs, p in cells:
            if (nm in ("A", "B") and k >= NLr) or p * n < 25:
                continue
            chi2 += (obs - fl(p * n)) ** 2 / fl(p * n)
            df += 1
            obs_rest -= obs
            p_rest -= p
        chi2 += (obs_rest - fl(p_rest * n)) ** 2 / fl(p_rest * n)
        # Wilson-Hilferty approximation for the upper tail
        wh = ((chi2 / df) ** (1 / 3) - (1 - 2 / (9 * df))) / math.sqrt(2 / (9 * df))
        print("Pearson chi-square over these mutually exclusive cells plus one remainder cell: %.1f on %d degrees of freedom"
              " (normal score %.2f, upper tail %.2f)" % (chi2, df, wh, 0.5 * math.erfc(wh / math.sqrt(2))))
        print("   remainder cell: observed %d, expected %.1f, z = %.2f" % (obs_rest, fl(p_rest * n), (obs_rest - fl(p_rest * n)) / math.sqrt(fl(p_rest * (1 - p_rest) * n))))
        zs = []
        for N, v in sorted(ex["g"].items()):
            p = F(v, tot)
            if p * n < 25:
                continue
            z = (mc["gL"].get(N, 0) - fl(p * n)) / math.sqrt(fl(p * (1 - p) * n))
            zs.append((abs(z), z, N))
        zs.sort()
        print("G(N) statistics: %d ; largest |z| = %.3f at N=%d ; mean z^2 = %.4f ; z at N=1: %+.2f, N=16: %+.2f, N=300: %+.2f"
              % (len(zs), zs[-1][0], zs[-1][2], sum(z[0] ** 2 for z in zs) / len(zs),
                 [z[1] for z in zs if z[2] == 1][0], [z[1] for z in zs if z[2] == 16][0], [z[1] for z in zs if z[2] == 300][0]))
        # correlation structure of the world cells: the two largest cells
        big = sorted(cells, key=lambda c: -c[3])[:3]
        p1, p2 = big[0][3], big[1][3]
        print("   the two largest cells are %s(%d) p=%.4f and %s(%d) p=%.4f ; multinomial correlation of their counts %.3f"
              % (big[0][0], big[0][1], fl(p1), big[1][0], big[1][1], fl(p2), -math.sqrt(fl(p1 * p2 / ((1 - p1) * (1 - p2))))))

    # ------------------------------------------------------------------ the world
    print()
    print("=" * 100)
    print("C. As a world")
    print("=" * 100)
    haltpos = F(sa - a.get(0, 0) + mc["a_over"], n)
    silpos = F(sb - b.get(0, 0) + mc["b_over"], n)
    print("halts with no being-moment            %.6f" % A(0))
    print("halts after N >= 1                    %.6f   (the %d runs above 69999 events included)" % (haltpos, mc["a_over"]))
    print("loops silently with no being-moment   %.6f" % B(0))
    print("loops silently after N >= 1           %.6f" % silpos)
    print("infinitely many                       %.6f" % E)
    print("sum of the five                       %.9f" % (A(0) + haltpos + B(0) + silpos + E))
    se = lambda p: math.sqrt(fl(p) * (1 - fl(p)) / n)
    print("binomial standard errors of the five: %.3e %.3e %.3e %.3e %.3e ; the largest possible, sqrt(1/4n) = %.4e"
          % (se(A(0)), se(haltpos), se(B(0)), se(silpos), se(E), math.sqrt(0.25 / n)))
    nonempty = haltpos + silpos + E
    print("worlds with at least one being-moment %.6f ; of these infinite %.5f" % (nonempty, E / nonempty))
    Lam = {}
    for k in set(a) | set(b):
        if k >= 1:
            Lam[k] = A(k) + B(k)
    fin = sum(Lam.values())
    fin_all = haltpos + silpos
    for lo, hi in ((1, 1), (2, 10), (11, 100), (101, 1000), (1001, 10 ** 12)):
        s = sum(v for k, v in Lam.items() if lo <= k <= hi)
        s2 = s + (F(mc["a_over"] + mc["b_over"], n) if hi > 70000 else 0)
        print("finite total in [%d, %d]: %.7f = %.4f%% of the finite non-empty worlds (%.5f%% with the over-cap runs counted)"
              % (lo, hi, s, 100 * s / fin, 100 * s2 / fin_all))
    top = sorted(((k, v) for k, v in Lam.items() if k > 12), key=lambda kv: -kv[1])[:10]
    print("commonest finite totals above 12 (A+B): " + "  ".join("%d: %.3e" % (k, v) for k, v in top))
    top = sorted(((k, A(k)) for k in a if k > 12), key=lambda kv: -kv[1])[:10]
    print("commonest completed totals above 12 (A): " + "  ".join("%d: %.3e" % (k, v) for k, v in top))
    top = sorted(Lam.items(), key=lambda kv: -kv[1])[:16]
    print("commonest finite totals of all (A+B): " + "  ".join("%d: %.3e" % (k, v) for k, v in top))

    # ------------------------------------------------------------------ stopping pointer
    print()
    print("=" * 100)
    print("D. As a stopping pointer")
    print("=" * 100)
    S = sum(A(k) for k in a if k >= 1)
    print("sum over n >= 1 of A(n) = %.6f  (with the %d over-cap runs: %.6f)" % (S, mc["a_over"], S + F(mc["a_over"], n)))
    print("share of rank 1 %.5f ; ranks 1-2 %.5f ; ranks 1-4 %.5f ; ranks above 10 %.5f"
          % (A(1) / S, (A(1) + A(2)) / S, sum(A(k) for k in range(1, 5)) / S, sum(A(k) for k in a if k > 10) / S))
    print("A(1..12): " + " ".join("%.4e" % A(k) for k in range(1, 13)))
    sh = []
    for k in range(0, 17):
        s = sum(A(j) for j in a if (1 << k) <= j < (1 << (k + 1)))
        sh.append(s / S)
    print("doubling shares k=0..16: " + "  ".join("k=%d %.4e" % (k, v) for k, v in enumerate(sh)))
    print("   standard errors of the shares (binomial within the %.3e n halting runs with events): " % fl(S)
          + "  ".join("k=%d %.1e" % (k, math.sqrt(fl(v) * (1 - fl(v)) / (fl(S) * n))) for k, v in enumerate(sh[:10])))
    print("   sum of the shares k=0..16 = %.9f" % sum(sh))
    print("   ratios of successive shares k -> k+1: " + "  ".join("%d->%d %.3f" % (k, k + 1, sh[k + 1] / sh[k]) for k in range(0, 13)))

    # ------------------------------------------------------------------ the last being
    print()
    print("=" * 100)
    print("E. The last being")
    print("=" * 100)
    for N in (1, 2, 4, 16, 32, 100, 256, 300):
        print("N=%3d  G = %.6f (count %d, s.e. %.1e)   log2(A(1)/G) = %.4f" % (N, G(N), g[N], se(G(N)), math.log2(A(1) / G(N))))
    print("A(4) = %.6f  A(5) = %.6f  A(1) = %.6f" % (A(4), A(5), A(1)))
    gl = [(fl(G(N)), N) for N in range(1, NG + 1)]
    print("G(N): minimum %.6f at N=%d ; over N = 200..300: min %.6f max %.6f ; over 250..300: min %.6f max %.6f"
          % (min(gl)[0], min(gl)[1], min(x for x, N in gl if N >= 200), max(x for x, N in gl if N >= 200),
             min(x for x, N in gl if N >= 250), max(x for x, N in gl if N >= 250)))
    print("   number of N in 2..300 with G(N) > G(N-1): %d" % sum(1 for N in range(2, NG + 1) if G(N) > G(N - 1)))
    print("   log2(A(1)/G(N)) over N = 200..300: %.3f to %.3f" % (min(math.log2(A(1) / G(N)) for N in range(200, 301)),
                                                                max(math.log2(A(1) / G(N)) for N in range(200, 301))))
    amax5 = max((A(k), k) for k in a if k >= 5)
    print("largest A(n) for n >= 5: %.6f at n=%d ; smallest G(N), N <= 300: %.6f ; ranks n>=5 with A(n) >= G(300): %s"
          % (amax5[0], amax5[1], min(gl)[0], [k for k in a if k >= 5 and A(k) >= G(300)]))
    print("rank table:")
    for k in (16, 32, 61, 64, 100, 128, 200, 256, 300):
        ratio = (A(k) + G(k)) / A(k)
        rel = 1 / math.sqrt(a[k])
        print("  n=%3d  A = %.4e (count %d, rel. s.e. %.4f)  log2(A(1)/A(n)) = %.3f   (A+G)/A = %.2f +- %.1f   in bits %.3f"
              % (k, A(k), a[k], rel, math.log2(A(1) / A(k)), ratio, fl(ratio) * rel, math.log2(ratio)))
    print("doubling ratios:")
    for k in range(1, 9):
        N = 2 ** (k + 1) - 1
        if N > NG:
            break
        Dk = sum(A(j) for j in range(2 ** k, N + 1))
        print("  k=%d N=%3d  D_k = %.4e  G(N) = %.4e  (D_k+G)/D_k = %.3f" % (k, N, Dk, G(N), (Dk + G(N)) / Dk))
    print("inside one world:")
    for N in (16, 32, 61, 256):
        Sn = sum(A(k) for k in range(1, N + 1))
        mid = sum(A(k) for k in range(2, N))
        Sc = Sn + G(N)
        print("  N=%3d stopping %.5f / %.5f / %.4e   completed %.5f / %.5f / %.5f   SSA %.5f / %.5f / %.5f   last/SSA %.3f first/SSA %.2f"
              % (N, A(1) / Sn, mid / Sn, A(N) / Sn, A(1) / Sc, mid / Sc, (A(N) + G(N)) / Sc, 1 / N, (N - 2) / N, 1 / N,
                 (A(N) + G(N)) / Sc * N, A(1) / Sc * N))

    # ------------------------------------------------------------------ the prior on being-moments
    print()
    print("=" * 100)
    print("F. The prior on being-moments (brute force over all pairs (N, n) with A(n) > 0)")
    print("=" * 100)
    # all weights below are integers in units of 1/n^2: (count of worlds) * (count of pointers)
    ranks = sorted(k for k in a if k >= 1)
    lamc = {N: a.get(N, 0) + b.get(N, 0) for N in set(a) | set(b) if N >= 1}
    import bisect
    for completed in (False, True):
        acc = {}

        def add(key, w):
            acc[key] = acc.get(key, 0) + w

        # infinite worlds: every rank, r = 0
        for k in ranks:
            w = mc["inf"] * a[k]
            add("Z", w)
            add("inf", w)
            add("r=0", w)
            if k == 1:
                add("first", w)
        # finite worlds: brute force over the ranks n <= N with positive pointer weight
        for N, lam in lamc.items():
            hi = bisect.bisect_right(ranks, N)
            for k in ranks[:hi]:
                classify(add, N, k, lam * a[k])
            if completed and N <= NG and a.get(N, 0) > 0:
                # the extra pointer "the last" in the completed worlds of total N
                classify(add, N, N, a[N] * g.get(N, 0))
        Z = acc["Z"]
        nn = n * n
        name = "mu^c (completed-history pointers in the worlds that halt)" if completed else "mu (stopping pointers)"
        print(name)
        print("  Z = %.7f" % (Z / nn))
        rows = [("infinite world (r = 0)", "inf"), ("world of at most 10", "N<=10"), ("first of its world", "first"),
                ("0 < r <= 0.01", "r1"), ("0.01 < r <= 0.1", "r2"), ("0.1 < r < 1/2", "r3"), ("r = 1/2", "r4"),
                ("1/2 < r < 1", "r5"), ("r = 1", "r6")]
        for lab, key in rows:
            print("  %-28s %.5f%%" % (lab, 100 * acc.get(key, 0) / Z))
        tot_r = sum(acc.get(k, 0) for k in ("r=0", "r1", "r2", "r3", "r4", "r5", "r6"))
        print("  the seven r-classes sum to Z exactly: %s" % (tot_r == Z))
        L = acc["N>=12"]
        print("  finite world of at least 12: %.6f of the prior ; given it: first %.5f%%  r <= 1/8 %.5f%%  last %.5f%%"
              % (L / Z, 100 * acc["N>=12 first"] / L, 100 * acc["N>=12 r<=1/8"] / L, 100 * acc["N>=12 last"] / L))
        print("  SSA in a world of exactly 12: first %.4f, r <= 1/8 %.4f" % (1 / 12, 1 / 12))
        print("  r = 1 split: only being-moment (N = 1) %.5f%% ; last of N >= 2 %.5f%%" % (100 * acc.get("only", 0) / Z, 100 * acc.get("last>=2", 0) / Z))
        print("  r = 1/2 split: in a world of two %.5f%% ; of four %.5f%% ; larger %.5f%%"
              % (100 * acc.get("half2", 0) / Z, 100 * acc.get("half4", 0) / Z, 100 * (acc.get("r4", 0) - acc.get("half2", 0) - acc.get("half4", 0)) / Z))
        print("  first of its world split: N = 1 %.5f%% ; finite N >= 2 %.5f%% ; infinite %.5f%%"
              % (100 * acc.get("only1", 0) / Z, 100 * (acc["first"] - acc.get("only1", 0) - mc["inf"] * a[1]) / Z, 100 * mc["inf"] * a[1] / Z))
        if completed:
            bigc = sum(v for k, v in a.items() if k > NG)
            miss = bigc * g[NG]
            print("  completed worlds of more than %d: world-prior mass %.4e (with the over-cap runs %.4e)" % (NG, bigc / n, (bigc + mc["a_over"]) / n))
            lastrow = (acc["N>=12 last"] + miss) / (L + miss)
            print("  with G(N) = G(%d) for N > %d: Z^c + %.3e (relative %.2e) ; last-given-at-least-12 becomes %.5f%% (from %.5f%%, +%.4f points)"
                  % (NG, NG, miss / nn, miss / Z, 100 * lastrow, 100 * acc["N>=12 last"] / L, 100 * (lastrow - acc["N>=12 last"] / L)))
            Z2 = Z + miss
            for lab, key in rows:
                v = acc.get(key, 0) + (miss if key == "r6" else 0)
                print("     %-28s %.5f%% -> %.5f%%" % (lab, 100 * acc.get(key, 0) / Z, 100 * v / Z2))
            print("     %-28s %.5f%% -> %.5f%%" % ("first, given at least 12", 100 * acc["N>=12 first"] / L, 100 * acc["N>=12 first"] / (L + miss)))
            print("     %-28s %.5f%% -> %.5f%%" % ("r <= 1/8, given at least 12", 100 * acc["N>=12 r<=1/8"] / L, 100 * acc["N>=12 r<=1/8"] / (L + miss)))
        print()


def classify(add, N, k, w):
    """(finite world of total N, rank k) with weight w"""
    add("Z", w)
    if N <= 10:
        add("N<=10", w)
    if k == 1:
        add("first", w)
    # r = k/N, compared in integers
    if 100 * k <= N:
        add("r1", w)
    elif 10 * k <= N:
        add("r2", w)
    elif 2 * k < N:
        add("r3", w)
    elif 2 * k == N:
        add("r4", w)
        if N == 2:
            add("half2", w)
        if N == 4:
            add("half4", w)
    elif k < N:
        add("r5", w)
    else:
        add("r6", w)
        if N == 1:
            add("only", w)
            add("only1", w)
        else:
            add("last>=2", w)
    if N >= 12:
        add("N>=12", w)
        if k == 1:
            add("N>=12 first", w)
        if 8 * k <= N:
            add("N>=12 r<=1/8", w)
        if k == N:
            add("N>=12 last", w)


if __name__ == "__main__":
    main()
