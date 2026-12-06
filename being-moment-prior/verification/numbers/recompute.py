"""Referee 2 (numbers): independent recomputation of Tables A to H of
results/tables.out, from the definitions in note.md (Sections 7 and 8).

Uses only elias.py (my own implementation) and the standard library.
Writes mine.json (floats) next to this script and prints a readable log.
Nothing from code/ is imported.
"""
import json
import math
import sys
import time
from decimal import Decimal, getcontext
from fractions import Fraction as Fr
from math import isqrt

from elias import CODES, LEN, WORD, S, blocks, cl2, fl2, mass, quantile, tail, w

getcontext().prec = 70
T0 = time.time()
n = 117 * 10**9
OUT = {}


def f(x):
    return float(x)


def say(*a):
    print(*a)
    sys.stdout.flush()


# ============================================================== TABLE A
say("TABLE A")
A = {}
for c in CODES:
    A[c] = dict(
        len_n=LEN[c](n), len_n_word=len(WORD[c](n)),
        len_36=LEN[c](36), len_36_word=len(WORD[c](36)),
        w1=f(w(c, 1)),
        first10=f(sum(Fr(1, 1 << len(WORD[c](i))) for i in range(1, 11))),
        block36=f(mass(c, 2**36, 2**37 - 1)),
        tail_n=f(tail(c, n)),
        tail_n_plus1=f(tail(c, n + 1)),
    )
    say(f"  {c:5s} len(n)={A[c]['len_n']} len(36)={A[c]['len_36']} w(1)={A[c]['w1']:.3f} "
        f"ranks1..10={A[c]['first10']:.6f} doubling36={A[c]['block36']:.6e} "
        f"ranks>=n={A[c]['tail_n']:.6e}")
say(f"  floor(log2 n) = {fl2(n)}")
OUT["A"] = A

# ============================================================== TABLE B
say("TABLE B")


def direct_table_B(c, N):
    """Term-by-term summation over all n = 1..N, lengths from the code words."""
    Lmax = len(WORD[c](N)) + 2
    D = 1 << Lmax
    half = N // 2          # last half: ranks n > N/2
    pct = N - N // 100     # last 1%: ranks n > 0.99 N
    r = isqrt(N)           # above sqrt(N): ranks n > sqrt(N)
    tot = lh = l1 = ab = ab_ge = 0
    cum = [0] * (N + 1)
    word = WORD[c]
    for i in range(1, N + 1):
        t = D >> len(word(i))
        tot += t
        if i > half:
            lh += t
        if i > pct:
            l1 += t
        if i > r:
            ab += t
        if i * i >= N:
            ab_ge += t
        cum[i] = tot
    q = {}
    for name, p in (("q99", Fr(99, 100)), ("q999", Fr(999, 1000))):
        target = p * tot
        lo, hi = 1, N
        while lo < hi:
            mid = (lo + hi) // 2
            if cum[mid] >= target:
                hi = mid
            else:
                lo = mid + 1
        q[name] = lo
    return dict(S=f(Fr(tot, D)), last_half=f(Fr(lh, tot)), last_1pct=f(Fr(l1, tot)),
                above_sqrt=f(Fr(ab, tot)), above_sqrt_incl=f(Fr(ab_ge, tot)), **q)


def block_table_B(c, N):
    s = S(c, N)
    r = isqrt(N)
    return dict(
        S=f(s),
        last_half=f(mass(c, N // 2 + 1, N) / s),
        last_1pct=f(mass(c, N - N // 100 + 1, N) / s),
        above_sqrt=f(mass(c, r + 1, N) / s),
        above_sqrt_incl=f(mass(c, r if r * r == N else r + 1, N) / s),
        q99=quantile(c, N, Fr(99, 100)),
        q999=quantile(c, N, Fr(999, 1000)),
    )


B = {}
for c in CODES:
    B[c] = {}
    for label, N, how in (("1e3", 10**3, "direct"), ("1e6", 10**6, "direct"),
                          ("1e11", 10**11, "block"), ("1e20", 10**20, "block"),
                          ("1e40", 10**40, "block"), ("1e80", 10**80, "block")):
        row = direct_table_B(c, N) if how == "direct" else block_table_B(c, N)
        if how == "direct":            # cross-check the block route against direct summation
            row2 = block_table_B(c, N)
            for key in row:
                assert row[key] == row2[key], (c, label, key, row[key], row2[key])
        row["how"] = how
        B[c][label] = row
        say(f"  {c:5s} N={label:5s} [{how:6s}] last half {row['last_half']:.4e}  last 1% {row['last_1pct']:.4e}  "
            f"above sqrt {row['above_sqrt']:.4e} (incl. sqrt: {row['above_sqrt_incl']:.4e})  "
            f"q99 {row['q99']:.4e}  q99.9 {row['q999']:.4e}  S={row['S']:.10f}")
OUT["B"] = B
say("  (direct rows also agree exactly with the block route)")

# ============================================================== TABLE C
say("TABLE C")
Cc = {}
for n0 in (10**9, 10**10, 5 * 10**10):
    for c in CODES:
        key = f"{n0:.0e}|{c}"
        Cc[key] = {}
        line = f"  n0={n0:.0e} {c:5s}"
        for label, N in (("1e12", 10**12), ("1e20", 10**20), ("1e40", 10**40), ("1e80", 10**80)):
            p = mass(c, n0, n) / mass(c, n0, N)
            ssa = Fr(n - n0 + 1, N - n0 + 1)
            Cc[key][label] = dict(pointer=f(p), ssa=f(ssa))
            line += f"  N={label}: {f(p):.5f} (SSA {f(ssa):.3e})"
        say(line)
OUT["C"] = Cc

# ============================================================== TABLE D
say("TABLE D")


def closed_weight(c, rank, N, pen):
    """three-mode pointer language of Section 8, weight of `rank` in a closed world of N."""
    assert 1 <= rank <= N
    fwd = Fr(1, 2) * w(c, rank)
    uni = Fr(1, 2 << pen) * Fr(1, 1 << cl2(N))
    bwd = Fr(1, 2 << pen) * w(c, N - rank + 1)
    return fwd, uni, bwd


D = {}
N1 = 2 * n
N2s = (("10n", 10 * n), ("1e3 n", 1000 * n), ("1e40", 10**40), ("1e80", 10**80))
D["SSA"] = {lab: f(Fr(N2, N1)) for lab, N2 in N2s}
say("  SSA  " + "  ".join(f"{lab}: {D['SSA'][lab]:.4e}" for lab, _ in N2s))
for c in ("delta", "omega"):
    for pen in (1, 5, 10, 20):
        num = sum(closed_weight(c, n, N1, pen))
        row = {lab: f(num / sum(closed_weight(c, n, N2, pen))) for lab, N2 in N2s}
        lim = num / (Fr(1, 2) * w(c, n))        # N2 -> infinity: only the counting mode is left
        row["limit"] = f(lim)
        row["bits"] = math.log2(lim)
        D[f"{c}|pen{pen}"] = row
        say(f"  closed {c} pen={pen:2d}  " + "  ".join(f"{lab}: {row[lab]:.4f}" for lab, _ in N2s)
            + f"   limit {row['limit']:.6f}  bits {row['bits']:.4f}")
D["saving"] = {c: LEN[c](n) - cl2(N1) for c in ("delta", "omega")}
say(f"  saving len(n) - ceil(log2 N1): {D['saving']}   (ceil(log2 N1) = {cl2(N1)})")
OUT["D"] = D

# ============================================================== TABLE E
say("TABLE E")
KINF = 3000      # sums 'to infinity' are cut at N < 2^KINF, with the exact tails or bounds below


def hsum(a, b):
    """sum_{N=a}^{b} 1/N as a Decimal (Euler-Maclaurin; exact Fractions for short ranges)."""
    if b < a:
        return Decimal(0)
    if b - a < 2000:
        s = sum(Fr(1, N) for N in range(a, b + 1))
        return Decimal(s.numerator) / Decimal(s.denominator)
    assert a >= 10**4
    A_, B_ = Decimal(a), Decimal(b)
    s = (B_ / A_).ln() + (1 / A_ + 1 / B_) / 2
    s += (1 / A_**2 - 1 / B_**2) / 12 - (1 / A_**4 - 1 / B_**4) / 120 + (1 / A_**6 - 1 / B_**6) / 252
    return s


# check of hsum against exact summation
_e = sum(Fr(1, N) for N in range(10**4, 3 * 10**4 + 1))
assert abs(hsum(10**4, 3 * 10**4) - Decimal(_e.numerator) / Decimal(_e.denominator)) < Decimal(10) ** -30


def dec(x):
    return Decimal(x.numerator) / Decimal(x.denominator)


def ssa_sum(c, a, b):
    """sum_{N=a}^{b} w(N)/N (Decimal)."""
    tot = Decimal(0)
    for lo, hi, k in blocks(a, b):
        tot += hsum(lo, hi) / Decimal(2) ** LEN[c](1 << k)
    return tot


def uni_sum(c, a, b):
    """sum_{N=a}^{b} w(N) 2^-ceil(log2 N), exact."""
    tot = Fr(0)
    for lo, hi, k in blocks(a, b):
        wt = Fr(1, 1 << LEN[c](1 << k))
        cnt = hi - lo + 1
        if lo == (1 << k):                      # N = 2^k has ceil(log2 N) = k
            tot += wt * Fr(1, 1 << k)
            cnt -= 1
        tot += wt * cnt * Fr(1, 1 << (k + 1))
    return tot


def bwd_sum(c, rank, a, b):
    """sum_{N=a}^{b} w(N) w(N - rank + 1), exact; both factors are constant on doublings."""
    tot = Fr(0)
    for lo, hi, k in blocks(a, b):
        wt = Fr(1, 1 << LEN[c](1 << k))
        for dlo, dhi, i in blocks(lo - rank + 1, hi - rank + 1):
            tot += wt * (dhi - dlo + 1) * Fr(1, 1 << LEN[c](1 << i))
    return tot


assert bwd_sum("omega", 37, 37, 5000) == sum(w("omega", N) * w("omega", N - 36) for N in range(37, 5001))
assert uni_sum("delta", 37, 5000) == sum(w("delta", N) * Fr(1, 1 << cl2(N)) for N in range(37, 5001))

ROWS = (("N = n (the last)", n + 1), ("N < n + 1000", n + 1000), ("N < 2n", 2 * n),
        ("N < 10n", 10 * n), ("N < 1e3 n", 1000 * n), ("N < n^2", n * n), ("N < 2^1000", 2**1000))
PENS = (1, 10, 20, 40)
E = {}
for c in ("delta", "omega"):
    E[c] = {"prior_mass_N_ge_n": f(tail(c, n))}
    say(f"  world prior {c}: prior mass of N >= n = {E[c]['prior_mass_N_ge_n']:.6e}")
    top = (1 << KINF) - 1
    Tn = tail(c, n)
    ssa_tot = ssa_sum(c, n, top)                 # tail beyond 2^KINF is < 2^-KINF
    uni_tot = uni_sum(c, n, top)                 # idem
    bwd_tot = bwd_sum(c, n, n, top)              # tail < 2^-(KINF-1)
    wn = w(c, n)
    tot = {pen: Fr(1, 2) * wn * Tn + Fr(1, 2 << pen) * (uni_tot + bwd_tot) for pen in PENS}
    for label, X in ROWS:
        r = {}
        r["ssa"] = float(ssa_sum(c, n, X - 1) / ssa_tot)
        r["open"] = f(mass(c, n, X - 1) / Tn)
        fw_, u_, b_ = mass(c, n, X - 1), uni_sum(c, n, X - 1), bwd_sum(c, n, n, X - 1)
        for pen in PENS:
            r[f"closed_pen{pen}"] = f((Fr(1, 2) * wn * fw_ + Fr(1, 2 << pen) * (u_ + b_)) / tot[pen])
        E[c][label] = r
        say(f"    {label:18s} SSA {r['ssa']:.6f}  open {r['open']:.6f}  " +
            "  ".join(f"pen{pen} {r[f'closed_pen{pen}']:.6f}" for pen in PENS))
    for pen in PENS:
        sh = [f(Fr(1, 2) * wn * Tn / tot[pen]), f(Fr(1, 2 << pen) * uni_tot / tot[pen]),
              f(Fr(1, 2 << pen) * bwd_tot / tot[pen])]
        E[c][f"mode_shares_pen{pen}"] = sh
        say(f"    pen={pen}: mode shares (forward, uniform, backward) = " + ", ".join(f"{x:.6f}" for x in sh))
    # how much the 'infinite' sums moved between cut 2^1500 and cut 2^3000 (truncation check)
    top2 = (1 << 1500) - 1
    E[c]["trunc_check"] = dict(
        ssa_rel=float((ssa_tot - ssa_sum(c, n, top2)) / ssa_tot),
        uni_rel=f((uni_tot - uni_sum(c, n, top2)) / uni_tot),
        bwd_rel=f((bwd_tot - bwd_sum(c, n, n, top2)) / bwd_tot))
    say(f"    relative change of the SSA / uniform / backward totals between cut 2^1500 and 2^3000: {E[c]['trunc_check']}")
OUT["E"] = E

# ============================================================== TABLE F
say("TABLE F")
Ft = {}
for lab, eps in (("1/36", Fr(1, 36)), ("1/10", Fr(1, 10)), ("1/2", Fr(1, 2))):
    # From the definition: the world has G+1 generations (G = 0,1,..) with probability eps (1-eps)^G,
    # and then 2^(G+1) - 1 beings.  SSA: the world keeps its prior weight, each being has 1/N.
    GMAX = 700

    def joint(g, G):          # P(world ends after generation G, the sampled being is in generation g)
        return eps * (1 - eps) ** G * Fr(2**g, 2 ** (G + 1) - 1)

    def ssa_given(g):
        den = sum(joint(g, G) for G in range(g, g + GMAX))
        return joint(g, g) / den

    def note_formula(g):
        return Fr(1, 2 ** (g + 1) - 1) / sum((1 - eps) ** j * Fr(1, 2 ** (g + j + 1) - 1) for j in range(GMAX))

    assert ssa_given(10) == note_formula(10)
    uncond = sum(joint(G, G) for G in range(GMAX))             # the being is in the last generation
    norm = sum(eps * (1 - eps) ** G for G in range(GMAX))
    expN = [f(sum(eps * (1 - eps) ** G * (2 ** (G + 1) - 1) for G in range(m))) for m in (50, 100, 200)]
    Ft[lab] = dict(physical=f(eps), pointer=f(eps), ssa_g0=f(ssa_given(0)), ssa_g10=f(ssa_given(10)),
                   ssa_g30=f(ssa_given(30)), ssa_g60=f(ssa_given(60)), ssa_limit=f((1 + eps) / 2),
                   ssa_uncond=f(uncond), prior_norm_missing=f(1 - norm), expN_partial=expN)
    say(f"  eps={lab:5s} physical {f(eps):.6f}  SSA g=0 {Ft[lab]['ssa_g0']:.6f}  g=10 {Ft[lab]['ssa_g10']:.8f}  "
        f"g=30 {Ft[lab]['ssa_g30']:.10f}  g=60 {Ft[lab]['ssa_g60']:.12f}  (1+eps)/2 {Ft[lab]['ssa_limit']:.10f}  "
        f"unconditional {Ft[lab]['ssa_uncond']:.8f}   E[N] partial sums to 50/100/200 generations: "
        + ", ".join(f"{x:.3e}" for x in expN))
OUT["F"] = Ft

# ============================================================== TABLE G
say("TABLE G")
G = {}
for c in CODES:
    G[c] = dict(ratio=f(S(c, 10**24) / S(c, 10**12)), vs_one=f(S(c, 10**24) / S(c, 1)),
                S12=f(S(c, 10**12)), S24=f(S(c, 10**24)))
    say(f"  {c:5s} S(1e24)/S(1e12) = {G[c]['ratio']:.9f}   S(1e24)/S(1) = {G[c]['vs_one']:.6f}")
G["gamma_ratio_minus_1"] = f(S("gamma", 10**24) / S("gamma", 10**12) - 1)
OUT["G"] = G

# ============================================================== TABLE H
say("TABLE H")
H = {}
for label, N in (("1e11", 10**11), ("1e40", 10**40)):
    H[label] = {}
    for c in CODES:
        H[label][c] = {}
        s = S(c, N)
        line = f"  N={label} {c:5s}"
        for j in (1, 3, 10, 20):
            # r = rank/N > 2^-j  <=>  rank > N / 2^j  <=>  rank >= floor(N / 2^j) + 1
            p = mass(c, N // 2**j + 1, N) / s
            H[label][c][str(j)] = f(p)
            line += f"  j={j}: {f(p):.5e}"
        say(line)
OUT["H"] = H

json.dump(OUT, open("mine.json", "w"), indent=1, sort_keys=True)
say(f"done in {time.time() - T0:.1f} s; wrote mine.json")
