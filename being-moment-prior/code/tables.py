"""Numbers quoted in the note, computed from the explicit codes in codes.py.

Usage:  python3 tables.py            (writes ../results/tables.out and tables.json)

All pointer-prior numbers are exact rationals, printed as floats.  The SSA
columns use float harmonic sums.
"""
from fractions import Fraction as F
import json
import math
import os
import sys

import codes as C

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "results")

N_HUMANS = 117 * 10 ** 9          # humans ever born, PRB estimate (2022)
CODES = ["gamma", "delta", "omega"]
res = {}
lines = []


def say(s=""):
    lines.append(s)
    print(s)


def e(x, d=3):
    return f"{float(x):.{d}e}"


# ---------------------------------------------------------------- Table A
say("TABLE A.  Code lengths and weights")
say(f"  n = {N_HUMANS} (humans ever born);  floor(log2 n) = {C.bl(N_HUMANS)}")
res["A"] = {}
for c in CODES:
    L = C.CODES[c](N_HUMANS)
    Lk = C.CODES[c](C.bl(N_HUMANS))
    res["A"][c] = {"len_n": L, "len_floorlog": Lk,
                   "w1": float(C.w(c, 1)), "first10": float(C.cum(c, 10)),
                   "block36": float(C.block_mass(c, 36)),
                   "tail_n": float(C.tail(c, N_HUMANS))}
    say(f"  {c:6s} len(n) = {L:3d} bits   len({C.bl(N_HUMANS)}) = {Lk:2d} bits   "
        f"w(1) = {float(C.w(c,1)):.3f}   mass of ranks 1..10 = {float(C.cum(c,10)):.4f}   "
        f"mass of doubling 36 = {e(C.block_mass(c,36))}   mass of ranks >= n = {e(C.tail(c, N_HUMANS))}")
say()

# ---------------------------------------------------------------- Table B
say("TABLE B.  Where the pointer mass sits in a clock world of N beings (pointers that count from the start)")
say("  share = mass of the ranks in question / mass of ranks 1..N.   SSA share of the last half is 0.5,")
say("  of the ranks above sqrt(N) about 1.")
res["B"] = {}
NS = [10 ** 3, 10 ** 6, 10 ** 11, 10 ** 20, 10 ** 40, 10 ** 80]
for c in CODES:
    say(f"  {c}")
    res["B"][c] = {}
    for N in NS:
        S = C.cum(c, N)
        last_half = C.mass(c, N // 2 + 1, N) / S
        above_sqrt = C.mass(c, math.isqrt(N) + 1, N) / S
        last_1pct = C.mass(c, N - N // 100 + 1, N) / S
        q99 = C.quantile_rank(c, F(99, 100), N)
        q999 = C.quantile_rank(c, F(999, 1000), N)
        lab = f"1e{len(str(N)) - 1}"
        res["B"][c][lab] = {"S": float(S), "last_half": float(last_half),
                            "above_sqrt": float(above_sqrt), "last_1pct": float(last_1pct),
                            "q99": float(q99), "q999": float(q999)}
        say(f"    N = {lab:5s}  last half {e(last_half)}   last 1% {e(last_1pct)}   "
            f"above sqrt(N) {e(above_sqrt)}   99% of the mass is on ranks <= {e(q99, 2)}   99.9% <= {e(q999, 2)}")
say()

# ---------------------------------------------------------------- Table C
say("TABLE C.  Given that the rank is at least n0, the chance that it is at most 117e9, in a clock world of N beings")
res["C"] = {}
for n0 in [10 ** 9, 10 ** 10, 5 * 10 ** 10]:
    for c in CODES:
        row = {}
        s = f"  n0 = {n0:.0e}  {c:6s}"
        for N in [10 ** 12, 10 ** 20, 10 ** 40, 10 ** 80]:
            p = C.mass(c, n0, N_HUMANS) / C.mass(c, n0, N)
            ssa = (N_HUMANS - n0 + 1) / (N - n0 + 1)
            lab = f"1e{len(str(N)) - 1}"
            row[lab] = {"pointer": float(p), "ssa": ssa}
            s += f"   N={lab}: {float(p):.4f} (SSA {ssa:.1e})"
        res["C"][f"{n0:.0e}|{c}"] = row
        say(s)
say()

# ---------------------------------------------------------------- Table D
say("TABLE D.  Doomsday likelihood ratio for rank n = 117e9: weight of that rank in a world of N1 = 2n beings")
say("  divided by its weight in a world of N2 beings.  SSA gives N2/N1; SIA and stopping pointers in a world")
say("  whose past does not reveal its future give 1.  'closed' is the four-mode pointer language (forward,")
say("  uniform, backward, log-backward) in a clock world whose total the pointer can use.  Each of the three")
say("  modes that use N costs `pen` bits more than counting from the start (weights a, a/2^pen, a/2^pen,")
say("  a/2^pen with sum 1).  '3 modes' leaves the log-backward mode out.")
res["D"] = {}
n = N_HUMANS
N1 = 2 * n
N2S = [("10n", 10 * n), ("1e3 n", 10 ** 3 * n), ("1e6 n", 10 ** 6 * n), ("n^2", n * n), ("1e40", 10 ** 40),
       ("1e80", 10 ** 80)]
say("  The last column is the limit of the ratio as N2 grows without bound, and its base-2 logarithm.")
say(f"  {'':30s}" + "".join(f"{lab:>12s}" for lab, _ in N2S))
say(f"  {'SSA':30s}" + "".join(f"{N2 / N1:12.3e}" for _, N2 in N2S))
res["D"]["SSA"] = {lab: N2 / N1 for lab, N2 in N2S}
say(f"  {'SIA / open world':30s}" + "".join(f"{1.0:12.3f}" for _ in N2S))
for c in ["delta", "omega"]:
    for pen in [1, 5, 10, 20]:
        for three in (False, True):
            modes = C.mode_weights(pen)
            if three:
                modes = modes[:3]
            row = {}
            lab0 = f"closed {c} pen={pen}" + (" (3 modes)" if three else "")
            t = f"  {lab0:30s}"
            for lab, N2 in N2S:
                D = C.sigma_closed(c, n, N1, modes) / C.sigma_closed(c, n, N2, modes)
                row[lab] = float(D)
                t += f"{float(D):12.3f}"
            # as N2 grows, only counting from the start keeps its weight: the supremum of the ratio
            lim = C.sigma_closed(c, n, N1, modes) / (modes[0] * C.w(c, n))
            row["limit"] = float(lim)
            res["D"][f"{c}|pen{pen}" + ("|3modes" if three else "")] = row
            say(t + f"     (limit {float(lim):.3f}, {math.log2(lim):.2f} bits)")
say("  The saving available to a pointer that knows N: len(n) - ceil(log2 N1) bits = "
    + ", ".join(f"{c}: {C.CODES[c](n) - C.ceil_log2(N1)}" for c in ["delta", "omega"]))
say("  Weight of rank n in a closed world of N = n * 2^d by mode, in bits (minus log2 of the weight, without")
say("  the mode's own price); forward is the code length of n:")
res["D"]["bits_by_mode"] = {}
for c in ["delta", "omega"]:
    t = f"    {c}: forward {C.CODES[c](n)}"
    row = {}
    for d in (1, 2, 4, 8, 12, 16, 24, 36, 64, 96):
        N = n * 2 ** d
        u = C.ceil_log2(N)
        lb = -math.log2(C.w_logback(c, n, N))
        row[d] = {"uniform": u, "logback": lb}
        t += f";  d={d}: uniform {u}, log-backward {lb:.0f}"
    res["D"]["bits_by_mode"][c] = row
    say(t)
say()

# ---------------------------------------------------------------- Table E
say("TABLE E.  Posterior on the total N given rank n = 117e9 and nothing else, for a world prior w(N) on finite N")
say("  SSA    = each of the N beings has weight 1/N")
say("  open   = pointers that count from the start only: the prior conditioned on N >= n")
say("  closed = four-mode pointers that know N (see Table D); '3m' leaves the log-backward mode out")
res["E"] = {}
CUTS = [("N = n (the last)", n), ("N < n + 1000", n + 999), ("N < 2n", 2 * n - 1), ("N < 10n", 10 * n - 1),
        ("N < 1e3 n", 10 ** 3 * n - 1), ("N < 1e6 n", 10 ** 6 * n - 1), ("N < n^2", n * n - 1),
        ("N < 2^1000", 2 ** 1000 - 1)]
BIG = 2 ** 6000                       # stands in for infinity in the uniform and backward sums: what
#                                       they leave out is below 2^-5900 of the sum.  The forward mode
#                                       uses the exact tail and the log-backward mode logback_tail.
PENS = [(1, False), (1, True), (5, False), (10, False), (20, False), (40, False)]


def plab(pen, three):
    return f"pen={pen}" + (" 3m" if three else "")


for cw in ["delta", "omega"]:
    say(f"  world prior: {cw}   (prior mass of N >= n: {e(C.tail(cw, n))})")
    tot_open = C.tail(cw, n)
    tot_ssa = C.ssa_weight(cw, n, 2 ** 1200)
    res["E"][cw] = {}
    tots = {}
    for pen, three in PENS:
        md = C.mode_weights(pen)
        if three:
            md = md[:3] + (F(0),)
        parts = [md[0] * C.w(cw, n) * C.tail(cw, n), md[1] * C.uniform_sum(cw, n, BIG),
                 md[2] * C.backward_sum(cw, n, n, BIG), md[3] * C.logback_tail(cw, n, n)]
        tots[(pen, three)] = (md, sum(parts), parts)
    say(f"    {'':18s}{'SSA':>9s}{'open':>9s}" + "".join(f"{plab(*p):>11s}" for p in PENS))
    for lab, b in CUTS:
        p_open = C.mass(cw, n, b) / tot_open
        p_ssa = C.ssa_weight(cw, n, min(b, 2 ** 1200)) / tot_ssa
        row = {"ssa": p_ssa, "open": float(p_open)}
        t = f"    {lab:18s}{p_ssa:9.4f}{float(p_open):9.4f}"
        for pk in PENS:
            md, tot, _ = tots[pk]
            p = C.closed_weight(cw, cw, n, n, b, md) / tot
            row["closed_" + plab(*pk).replace(" ", "_").replace("=", "")] = float(p)
            t += f"{float(p):11.4f}"
        res["E"][cw][lab] = row
        say(t)
    for pk in PENS:
        md, tot, parts = tots[pk]
        res["E"][cw]["mode_shares_" + plab(*pk).replace(" ", "_").replace("=", "")] = [float(p / tot) for p in parts]
        say(f"    closed {plab(*pk)}: share of the posterior by pointer mode (forward, uniform, backward, log-backward): "
            + ", ".join(f"{float(p / tot):.4f}" for p in parts))
    # the log-backward mode is summed over all N; how much of that sum lies beyond N = 2^6000
    rel = float(1 - C.logback_sum(cw, n, n, BIG) / C.logback_tail(cw, n, n))
    res["E"][cw]["logback_share_beyond_2^6000"] = rel
    say(f"    (the log-backward mode is summed over all N; a relative {rel:.1e} of its sum lies beyond N = 2^6000)")
say()

# ---------------------------------------------------------------- Table F
say("TABLE F.  The doubling world (generation g has 2^g beings; after each generation the world ends with")
say("  probability eps).  Probability that one's own generation is the last one.")
res["F"] = {}
for eps in [F(1, 36), F(1, 10), F(1, 2)]:
    # SSA: within-world uniform over all beings, world prior geometric in the number of generations
    # P(my generation is the last | I am in generation g) for large g -> (1+eps)/2
    def ssa_last(g, terms=400):
        num = eps / (2 ** (g + 1) - 1)
        den = sum(eps * (1 - eps) ** j / (2 ** (g + j + 1) - 1) for j in range(terms))
        return num / den
    # unconditional SSA: expected fraction of beings in the last generation
    ssa_uncond = sum(eps * (1 - eps) ** G * F(2 ** G, 2 ** (G + 1) - 1) for G in range(3000))
    # pointer prior with stopping pointers: exactly eps, for every generation
    # expected number of beings (SIA normaliser): infinite iff 2(1-eps) >= 1
    sia_norm = "infinite" if 2 * (1 - eps) >= 1 else str(float(sum(eps * (1 - eps) ** G * (2 ** (G + 1) - 1) for G in range(2000))))
    res["F"][str(eps)] = {"ssa_g10": float(ssa_last(10)), "ssa_g30": float(ssa_last(30)),
                          "ssa_limit": float((1 + eps) / 2), "ssa_uncond": float(ssa_uncond),
                          "pointer": float(eps), "expected_beings": sia_norm}
    say(f"  eps = {str(eps):5s}  physical chance {float(eps):.4f}   pointer prior {float(eps):.4f}   "
        f"SSA given generation 10: {float(ssa_last(10)):.4f}, generation 30: {float(ssa_last(30)):.4f} "
        f"(limit (1+eps)/2 = {float((1 + eps) / 2):.4f})   SSA unconditional {float(ssa_uncond):.4f}   "
        f"expected number of beings: {sia_norm}")
    # pointers that can use the end (four-mode language, omega code): the middle member of generation 36
    g = 36
    nmid = 3 * 2 ** (g - 1)
    for pen, three in [(1, False), (1, True), (10, False), (20, False)]:
        md = C.mode_weights(pen)
        if three:
            md = md[:3]
        a = [C.sigma_closed("omega", nmid, 2 ** (g + d + 1) - 1, md) for d in range(0, 4000)]
        post = eps * a[0] / sum(eps * (1 - eps) ** d * a[d] for d in range(len(a)))
        key = f"closed_omega_pen{pen}" + ("_3modes" if three else "")
        res["F"][str(eps)][key] = float(post)
        say(f"      with pointers that use the end (omega, pen={pen}{', 3 modes' if three else ''}), "
            f"middle member of generation {g}: {float(post):.4f}")
say()

# ---------------------------------------------------------------- Table G
say("TABLE G.  Weight of a clock world of 10^24 beings relative to one of 10^12 beings, at equal prior")
res["G"] = {"SIA": 1e12, "SSA": 1.0}
say("  SIA 1e12    SSA 1    pointer prior (ratio of the pointer masses S(N)): "
    + ", ".join(f"{c}: {float(C.cum(c, 10 ** 24) / C.cum(c, 10 ** 12)):.6f}" for c in CODES))
for c in CODES:
    res["G"][c] = float(C.cum(c, 10 ** 24) / C.cum(c, 10 ** 12))
say("  and relative to a world of one being: "
    + ", ".join(f"{c}: {float(C.cum(c, 10 ** 24) / C.cum(c, 1)):.4f}" for c in CODES))
say()

# ---------------------------------------------------------------- Table H
say("TABLE H.  The fraction r = rank/N in a clock world of N beings, counting pointers: probability that r > 2^-j")
say("  (SSA: 1 - 2^-j)")
res["H"] = {}
for N in [10 ** 11, 10 ** 40]:
    lab = f"1e{len(str(N)) - 1}"
    res["H"][lab] = {}
    for c in ["delta", "omega"]:
        S = C.cum(c, N)
        row = {j: float(C.mass(c, N // 2 ** j + 1, N) / S) for j in (1, 3, 10, 20)}
        res["H"][lab][c] = row
        say(f"  N = {lab:5s} {c:6s}" + "".join(f"   j={j}: {v:.3e}" for j, v in row.items()))
say()

with open(os.path.join(OUT, "tables.out"), "w") as f:
    f.write("\n".join(lines) + "\n")
with open(os.path.join(OUT, "tables.json"), "w") as f:
    json.dump(res, f, indent=1, sort_keys=True)
