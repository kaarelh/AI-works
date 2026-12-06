#!/usr/bin/env python3
"""big_variant_saved_run.py -- the paragraph "A larger variant" of Section 9.

usage: big_variant_saved_run.py BF_BIG_MC BF_BIG_EXACT7 [BF_MC_OF_THE_MAIN_RUN]

Part 1: internal consistency of the saved run of the larger variant (16 cells
        modulo 256): do the tallies add up, how many runs are undecided, and
        are pointer runs missing (finding 15 of the report: a world run that
        reaches the step cap after a loop with events has been seen is counted
        as infinite, but the pointer runs for the N not yet reached are made
        nowhere and counted nowhere).
Part 2: the cross-check against the exact enumeration of seven commands.
Part 3: every number of the paragraph and of its table, recomputed with the
        referee's own formulas (bootstrap_se.derived, which was checked
        against the brute-force sums of analyse_mc.py on the main run), and
        how far each can move if the undecided runs are put in the category
        that moves it most.
"""
import math
import sys

import numpy as np

import bootstrap_se as bs


def read(path):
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


def arrays(d, extra_a=None, extra_inf=0):
    """counts as arrays for bs.derived; extra_a: {N: count} added to the completed worlds"""
    K = max(max(d["a"]), max(d["b"]), max(extra_a) if extra_a else 0)
    a = np.zeros(K + 1)
    b = np.zeros(K + 1)
    for k, v in d["a"].items():
        a[k] = v
    for k, v in d["b"].items():
        b[k] = v
    if extra_a:
        for k, v in extra_a.items():
            a[k] += v
    g = np.zeros(301)
    for k, v in d["g"].items():
        g[k] = v
    return a, b, d["inf"] + extra_inf, g


def main():
    mc = read(sys.argv[1])
    ex = read(sys.argv[2])
    n = mc["samples"]
    print("PART 1.  Internal consistency of %s" % sys.argv[1])
    sa, sb = sum(mc["a"].values()), sum(mc["b"].values())
    tot = sa + sb + mc["inf"] + mc["cap"] + mc["more"] + mc["over"] + mc["a_over"] + mc["b_over"]
    print("  tapes %d ; halted %d + looped silently %d + infinite %d + step cap %d + more %d + over %d + a_over %d + b_over %d = %d  (%s)"
          % (n, sa, sb, mc["inf"], mc["cap"], mc["more"], mc["over"], mc["a_over"], mc["b_over"], tot, "equal" if tot == n else "NOT EQUAL"))
    print("  world runs stopped at the step cap (%d steps): %d = %.4f%% of the tapes; of these, %d had fewer than 70000 events so far and %d had more"
          % (mc.get("cap_main", 0), mc["cap"], 100 * mc["cap"] / n, mc["cap_count_lo"], mc["cap"] - mc["cap_count_lo"]))
    print("  runs that halted or went silent after more than 69999 events: %d (%.2e of the tapes)" % (mc["a_over"] + mc["b_over"], (mc["a_over"] + mc["b_over"]) / n))
    print("  pointer runs (forks) at each N: halted / looped / undecided (stopped after %d steps), and the number of world runs with more than N events" % mc.get("cap_fork", 0))
    print("  (world runs with more than N events: decided ones; the %d capped world runs may add up to that many)" % mc["cap"])
    worst = (0, 0)
    for N in range(1, 301):
        gt = sum(v for k, v in mc["a"].items() if k > N) + sum(v for k, v in mc["b"].items() if k > N) + mc["inf"] + mc["a_over"] + mc["b_over"]
        forks = mc["g"][N] + mc["gloop"][N] + mc["gund"][N]
        missing = gt - forks
        if missing > worst[1]:
            worst = (N, missing)
        if N in (1, 2, 4, 16, 32, 100, 200, 255, 256, 257, 300):
            print("    N=%3d: %8d / %7d / %5d   sum %8d ; worlds with more than N events %8d ; forks missing: at least %d ; undecided/halted = %.2f%% ; G = %.5f"
                  % (N, mc["g"][N], mc["gloop"][N], mc["gund"][N], forks, gt, missing, 100 * mc["gund"][N] / mc["g"][N], mc["g"][N] / n))
    print("  largest number of missing forks: at least %d at N = %d (%.2e of the tapes)" % (worst[1], worst[0], worst[1] / n))

    print()
    print("PART 2.  Cross-check against the exact enumeration of seven commands (%s)" % sys.argv[2])
    T = ex["samples"]
    zs = []
    skipped = []
    for key, keyL, nm in (("a", "aL", "A"), ("b", "bL", "B")):
        for k, v in sorted(ex[key].items()):
            p = v / T
            if p * n < 25:
                continue
            if k > 300:
                skipped.append("%s(%d)" % (nm, k))
                continue
            zs.append(((mc[keyL].get(k, 0) - p * n) / math.sqrt(p * (1 - p) * n), "%s(%d)" % (nm, k)))
    p = ex["inf"] / T
    zs.append(((mc["infL"] - p * n) / math.sqrt(p * (1 - p) * n), "E"))
    zs.sort(key=lambda t: abs(t[0]))
    print("  %d statistics with at least 25 expected counts, largest |z| = %.2f at %s, mean z^2 = %.3f" % (len(zs), abs(zs[-1][0]), zs[-1][1], sum(z[0] ** 2 for z in zs) / len(zs)))
    print("  not compared (restricted tallies kept for at most 300 events): %d statistics: %s" % (len(skipped), ", ".join(skipped)))
    sk_mass = sum(ex["a"].get(int(s[2:-1]), 0) if s[0] == "A" else ex["b"].get(int(s[2:-1]), 0) for s in skipped) / T
    print("  exact mass decided within seven commands: %.4f ; capped in the enumeration: %d tapes (%.2e) ; mass of the statistics not compared: %.4f"
          % (1 - ex["more"] / T - ex["cap"] / T, ex["cap"], ex["cap"] / T, sk_mass))
    zs = []
    for N in range(1, 301):
        p = ex["g"].get(N, 0) / T
        if p * n >= 25:
            zs.append(((mc["gL"].get(N, 0) - p * n) / math.sqrt(p * (1 - p) * n), "G(%d)" % N))
    zs.sort(key=lambda t: abs(t[0]))
    print("  G(N): %d statistics, largest |z| = %.2f at %s" % (len(zs), abs(zs[-1][0]), zs[-1][1]))
    eA = sum(v for k, v in ex["a"].items() if k >= 1) / T
    A_all = sum(v for k, v in mc["a"].items() if k >= 1) / n
    print("  share of each quantity that is decided within seven commands: E %.0f%% ; halts with events %.0f%% ; A(256) %.0f%% ; A(4081) %.0f%% ; G(16) %.0f%% ; G(256) %.0f%%"
          % (100 * ex["inf"] / T / (mc["inf"] / n), 100 * eA / A_all, 100 * ex["a"].get(256, 0) / T / (mc["a"][256] / n),
             100 * ex["a"].get(4081, 0) / T / (mc["a"][4081] / n), 100 * ex["g"].get(16, 0) / T / (mc["g"][16] / n), 100 * ex["g"].get(256, 0) / T / (mc["g"][256] / n)))

    print()
    print("PART 3.  The numbers of the paragraph and of its table")
    und = mc["cap"]
    over = mc["a_over"] + mc["b_over"]
    variants = [
        ("as in the note (undecided and >69999 runs in no category)", arrays(mc)),
        ("the >69999 runs counted as completed worlds of 70000", arrays(mc, {70000: over})),
        ("also: all capped world runs are infinite worlds", arrays(mc, {70000: over}, und)),
        ("also: all capped world runs are completed worlds of 70000", arrays(mc, {70000: over + und})),
    ]
    rows = []
    res = []
    for name, (a, b, inf, g) in variants:
        f = bs.derived(n, a.copy(), b.copy(), inf, g)
        A = a / n
        B = b / n
        S = A[1:].sum()
        f["halt"] = A.sum()
        f["silent"] = B.sum()
        f["doublings 8-11"] = A[256:4096].sum() / S
        f["ranks 256-4095 mass"] = A[256:4096].sum()
        f["bits last 16"] = math.log2(A[1] / (g[16] / n))
        f["bits last 100"] = math.log2(A[1] / (g[100] / n))
        f["bits last 256"] = math.log2(A[1] / (g[256] / n))
        f["bits last 300"] = math.log2(A[1] / (g[300] / n))
        res.append(f)
    keys = [("worlds: halt", "halt", "%.4f"), ("worlds: loop silently", "silent", "%.4f"), ("worlds: infinitely many", "E", "%.4f"),
            ("finite worlds of 1", "N=1 | finite", "%.4f"), ("finite worlds of 2 to 10", "N in 2..10 | finite", "%.4f"),
            ("finite worlds of 11 to 100", "N in 11..100 | finite", "%.4f"), ("finite worlds of 101 to 1000", "N in 101..1000 | finite", "%.4f"),
            ("finite worlds of more", "N > 1000 | finite", "%.4f"),
            ("pointer mass: rank 1", "pointer share rank 1", "%.4f"), ("pointer mass: ranks 1 to 4", "pointer share ranks 1-4", "%.4f"),
            ("pointer mass: doublings 8 to 11", "doublings 8-11", "%.4f"),
            ("'the last' in bits, N = 16", "bits last 16", "%.3f"), ("'the last' in bits, N = 100", "bits last 100", "%.3f"),
            ("'the last' in bits, N = 256", "bits last 256", "%.3f"), ("'the last' in bits, N = 300", "bits last 300", "%.3f"),
            ("mu: Z", "mu Z", "%.5f"), ("mu: first", "mu first", "%.4f"), ("mu: r = 1", "mu r=1", "%.4f"), ("mu: r = 1/2", "mu r=1/2", "%.4f"),
            ("mu: r = 0", "mu infinite", "%.4f"), ("mu: 0 < r <= 0.01", "mu 0<r<=0.01", "%.4f"),
            ("mu, N >= 12: first", "mu N>=12: first", "%.4f"), ("mu, N >= 12: first eighth", "mu N>=12: r<=1/8", "%.4f")]
    for i, (name, _) in enumerate(variants):
        print("  column %d: %s" % (i + 1, name))
    print("  %-34s %10s %10s %10s %10s" % ("quantity", "col 1", "col 2", "col 3", "col 4"))
    for label, key, fmt in keys:
        print("  %-34s %10s %10s %10s %10s" % ((label,) + tuple(fmt % r[key] for r in res)))
    # the commonest totals above 12
    lam = {}
    for k, v in mc["a"].items():
        lam[k] = lam.get(k, 0) + v
    for k, v in mc["b"].items():
        lam[k] = lam.get(k, 0) + v
    top = sorted((k for k in lam if k > 12), key=lambda k: -lam[k])[:8]
    print("  the commonest totals above 12 (all finite worlds): " + ", ".join("%d (%.2e)" % (k, lam[k] / n) for k in top))
    top = sorted((k for k in mc["a"] if k > 12), key=lambda k: -mc["a"][k])[:8]
    print("  the commonest totals above 12 (completed worlds):  " + ", ".join("%d (%.2e)" % (k, mc["a"][k] / n) for k in top))
    if len(sys.argv) > 3:
        m0 = read(sys.argv[3])
        n0 = m0["samples"]
        a0, b0, inf0, g0 = arrays(m0)
        f0 = bs.derived(n0, a0.copy(), b0.copy(), inf0, g0)
        A0 = a0 / n0
        S0 = A0[1:].sum()
        r0 = A0[256:4096].sum()
        print("  main run (%s): halt %.4f, silent %.4f, E %.4f ; pointer mass on doublings 8 to 11: %.5f of the pointer mass (absolute %.3e)"
              % (sys.argv[3], A0.sum(), (b0 / n0).sum(), inf0 / n0, r0 / S0, r0))
        print("  ratios larger variant / main run: pointer mass on the ranks 256 to 4095: %.0f (share), %.0f (absolute) ; mu on 0 < r <= 0.01: %.1f"
              % (res[0]["doublings 8-11"] / (r0 / S0), res[0]["ranks 256-4095 mass"] / r0, res[0]["mu 0<r<=0.01"] / f0["mu 0<r<=0.01"]))
        print("  standard errors: sqrt(n_main / n_big) = %.2f ; sqrt(1/(4 n_big)) = %.3e" % (math.sqrt(n0 / n), math.sqrt(0.25 / n)))
        for N in (16, 100, 256, 300):
            print("  'the last' in bits above 'the first' at N = %3d: main run %.3f, larger variant %.3f" % (N, math.log2(A0[1] / (g0[N] / n0)), res[0]["bits last %d" % N]))


if __name__ == "__main__":
    main()
