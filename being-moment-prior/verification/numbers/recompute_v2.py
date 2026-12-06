"""Referee 2 (numbers), addendum: the author changed code/ and results/ while I
was refereeing (uncommitted, 10:26 to 10:28 UTC on 6 December 2026): the closed
worlds now use a FOUR-mode pointer language, and Tables D, E and F have new rows
and columns.  This script recomputes the new parts of that tables.out, a copy of
which is saved here as tables.out.workingcopy (sha256 37b8fc16...).

The four-mode language, as described in the header of the new Table D and in the
comment block of the new codes.py (note.md does not describe it yet):
  forward       the code word of n                                  weight a
  uniform       ceil(log2 N) raw bits                               weight a / 2^pen
  backward      the code word of N - n + 1                          weight a / 2^pen
  log-backward  the code word of d + 1, d = floor(log2 N) - floor(log2 n),
                then floor(log2 n) raw bits                         weight a / 2^pen
  a = 1 / (1 + 3 / 2^pen), so the four weights sum to 1.   '3 modes' drops the last mode.

Uses elias.py and recompute_helpers.py only.  Writes mine_v2.json.
"""
import json
import math
import sys
import time
from decimal import Decimal
from fractions import Fraction as Fr

from elias import LEN, S, blocks, cl2, fl2, mass, tail, w
from recompute_helpers import hsum

T0 = time.time()
n = 117 * 10**9
K0 = fl2(n)                       # 36
OUT = {}


def f(x):
    return float(x)


def say(*a):
    print(*a)
    sys.stdout.flush()


def modes(pen, three=False):
    a = 1 / (1 + 3 * Fr(1, 2**pen))
    o = a / 2**pen
    return (a, o, o, Fr(0) if three else o)


def w_logback(c, rank, N):
    return w(c, fl2(N) - fl2(rank) + 1) * Fr(1, 2 ** fl2(rank))


def sigma4(c, rank, N, md):
    assert 1 <= rank <= N
    return (md[0] * w(c, rank) + md[1] * Fr(1, 2 ** cl2(N)) + md[2] * w(c, N - rank + 1)
            + md[3] * w_logback(c, rank, N))


# the four-mode weights are a semimeasure on the ranks of a world: brute-force check on small worlds
for c in ("delta", "omega", "gamma"):
    for N in (1, 2, 3, 7, 8, 9, 100, 257, 1000):
        for pen in (1, 5):
            tot = sum(sigma4(c, r, N, modes(pen)) for r in range(1, N + 1))
            assert tot <= 1, (c, N, pen, tot)

# ============================================================== TABLE D
say("TABLE D (four-mode language)")
D = {}
N1 = 2 * n
N2s = (("10n", 10 * n), ("1e3 n", 1000 * n), ("1e6 n", 10**6 * n), ("n^2", n * n), ("1e40", 10**40), ("1e80", 10**80))
D["SSA"] = {lab: f(Fr(N2, N1)) for lab, N2 in N2s}
for c in ("delta", "omega"):
    for pen in (1, 5, 10, 20):
        for three in (False, True):
            md = modes(pen, three)
            num = sigma4(c, n, N1, md)
            row = {lab: f(num / sigma4(c, n, N2, md)) for lab, N2 in N2s}
            # supremum over N2: as N2 -> infinity the uniform, backward and log-backward weights all tend to 0
            sup = num / (md[0] * w(c, n))
            row["bits_at_1e80"] = math.log2(row["1e80"])
            row["sup"] = f(sup)
            row["bits_sup"] = math.log2(sup)
            # is the ratio increasing in N2 along N2 = n * 2^d ?  (so that the last column is not the maximum)
            seq = [f(num / sigma4(c, n, n * 2**d, md)) for d in (1, 10, 100, 266, 1000, 5000)]
            row["ratio_at_n_2^d"] = dict(zip(("1", "10", "100", "266", "1000", "5000"), seq))
            key = f"{c}|pen{pen}" + ("|3modes" if three else "")
            D[key] = row
            say(f"  closed {c} pen={pen:2d} {'(3 modes)' if three else '         '} "
                + "  ".join(f"{row[lab]:.3f}" for lab, _ in N2s)
                + f"   log2(col 1e80) = {row['bits_at_1e80']:.3f}   supremum over N2 = {row['sup']:.3f} = {row['bits_sup']:.3f} bits"
                + f"   [N2 = n*2^1000: {seq[4]:.3f}]")
D["bits_by_mode"] = {}
for c in ("delta", "omega"):
    D["bits_by_mode"][c] = {}
    line = f"  {c}: forward {LEN[c](n)}"
    for d in (1, 2, 4, 8, 12, 16, 24, 36, 64, 96):
        N = n * 2**d
        lb = w_logback(c, n, N)
        assert lb.numerator == 1
        bits = lb.denominator.bit_length() - 1
        D["bits_by_mode"][c][str(d)] = dict(uniform=cl2(N), logback=bits)
        line += f";  d={d}: uniform {cl2(N)}, log-backward {bits}"
    say(line)
OUT["D"] = D

# ============================================================== TABLE E
say("TABLE E (four-mode language)")


def block_mass_formula(c, m):
    """mass of the doubling m, as a function of m only (so that m can be astronomically large)."""
    if c == "gamma":
        return Fr(1, 2 ** (m + 1))
    if c == "delta":
        return Fr(1, 2 ** (2 * fl2(m + 1) + 1))
    return w("omega", m) / 2 if m >= 1 else Fr(1, 2)


for c in ("gamma", "delta", "omega"):
    for m in range(0, 200):
        assert block_mass_formula(c, m) == mass(c, 2**m, 2 ** (m + 1) - 1)


def logback_sum(c, a, b):
    """sum_{N=a}^{b} w(N) w_logback(n, N), exact, for n <= a <= b < 2^2000 (blocks of N)."""
    tot = Fr(0)
    for lo, hi, m in blocks(a, b):
        tot += Fr(hi - lo + 1, 1 << LEN[c](1 << m)) * w(c, m - K0 + 1)
    return tot * Fr(1, 2**K0)


assert logback_sum("omega", n, n + 10**4) == sum(w("omega", N) * w_logback("omega", n, N) for N in range(n, n + 10**4 + 1))


def logback_total(c, m_top):
    """sum over all N >= n with floor(log2 N) <= m_top, exact.  The doublings m >= 37 are summed in
    runs of m on which both the mass of the doubling and w(m - 35) are constant, so m_top may be huge."""
    tot = Fr(mass(c, n, 2 ** (K0 + 1) - 1)) * w(c, 1)
    pts = {K0 + 1, m_top + 1}
    j = 0
    while 2**j <= m_top + 1:
        for p in (2**j, 2**j - 1, 2**j + K0 - 1):
            if K0 + 1 < p <= m_top:
                pts.add(p)
        j += 1
    pts = sorted(pts)
    for lo, nxt in zip(pts, pts[1:]):
        hi = nxt - 1
        bm, wt = block_mass_formula(c, lo), w(c, lo - K0 + 1)
        assert bm == block_mass_formula(c, hi) and wt == w(c, hi - K0 + 1), (c, lo, hi)
        tot += (hi - lo + 1) * bm * wt
    return tot * Fr(1, 2**K0)


for c in ("delta", "omega"):
    assert logback_total(c, 300) == logback_sum(c, n, 2**301 - 1)

ROWS = (("N = n (the last)", n + 1), ("N < n + 1000", n + 1000), ("N < 2n", 2 * n), ("N < 10n", 10 * n),
        ("N < 1e3 n", 1000 * n), ("N < 1e6 n", 10**6 * n), ("N < n^2", n * n), ("N < 2^1000", 2**1000))
PENS = ((1, False), (1, True), (5, False), (10, False), (20, False), (40, False))


def plab(pen, three):
    return f"pen{pen}" + ("_3m" if three else "")


def uni_sum(c, a, b):
    tot = Fr(0)
    for lo, hi, k in blocks(a, b):
        wt = Fr(1, 1 << LEN[c](1 << k))
        cnt = hi - lo + 1
        if lo == (1 << k):
            tot += wt * Fr(1, 1 << k)
            cnt -= 1
        tot += wt * cnt * Fr(1, 1 << (k + 1))
    return tot


def bwd_sum(c, rank, a, b):
    tot = Fr(0)
    for lo, hi, k in blocks(a, b):
        wt = Fr(1, 1 << LEN[c](1 << k))
        for dlo, dhi, i in blocks(lo - rank + 1, hi - rank + 1):
            tot += wt * (dhi - dlo + 1) * Fr(1, 1 << LEN[c](1 << i))
    return tot


def ssa_sum(c, a, b):
    tot = Decimal(0)
    for lo, hi, k in blocks(a, b):
        tot += hsum(lo, hi) / Decimal(2) ** LEN[c](1 << k)
    return tot


E = {}
KINF = 3000
for c in ("delta", "omega"):
    E[c] = {}
    top = (1 << KINF) - 1
    Tn, wn = tail(c, n), w(c, n)
    uni_tot, bwd_tot = uni_sum(c, n, top), bwd_sum(c, n, n, top)
    ssa_tot = ssa_sum(c, n, (1 << 600) - 1)
    # log-backward total: (i) as the author cuts it, N <= 2^6000; (ii) N <= 2^20000; (iii) m up to 2^4000 ('all N')
    lb_6000 = logback_total(c, 5999) + w(c, 2**6000) * w_logback(c, n, 2**6000)
    lb_20000 = logback_total(c, 19999) + w(c, 2**20000) * w_logback(c, n, 2**20000)
    lb_all = logback_total(c, 2**4000)
    E[c]["logback"] = dict(rel_20000_vs_6000=f((lb_20000 - lb_6000) / lb_6000), rel_all_vs_6000=f((lb_all - lb_6000) / lb_6000),
                           rel_all_vs_20000=f((lb_all - lb_20000) / lb_20000), total=f(lb_all))
    say(f"  world prior {c}: log-backward sum: (N<=2^20000)/(N<=2^6000) - 1 = {E[c]['logback']['rel_20000_vs_6000']:.3e};  "
        f"(all N)/(N<=2^6000) - 1 = {E[c]['logback']['rel_all_vs_6000']:.3e};  (all N)/(N<=2^20000) - 1 = {E[c]['logback']['rel_all_vs_20000']:.3e}")
    for variant, lb_tot in (("cut6000", lb_6000), ("full", lb_all)):
        E[c][variant] = {}
        tots = {}
        for pen, three in PENS:
            md = modes(pen, three)
            parts = [md[0] * wn * Tn, md[1] * uni_tot, md[2] * bwd_tot, md[3] * lb_tot]
            tots[(pen, three)] = (md, sum(parts), parts)
            E[c][variant]["mode_shares_" + plab(pen, three)] = [f(p / sum(parts)) for p in parts]
        for label, X in ROWS:
            r = {"ssa": float(ssa_sum(c, n, X - 1) / ssa_tot), "open": f(mass(c, n, X - 1) / Tn)}
            fw_, u_, b_, l_ = mass(c, n, X - 1), uni_sum(c, n, X - 1), bwd_sum(c, n, n, X - 1), logback_sum(c, n, X - 1)
            for pen, three in PENS:
                md, tot, _ = tots[(pen, three)]
                r["closed_" + plab(pen, three)] = f((md[0] * wn * fw_ + md[1] * u_ + md[2] * b_ + md[3] * l_) / tot)
            E[c][variant][label] = r
        say(f"    [{variant}]")
        for label, _ in ROWS:
            r = E[c][variant][label]
            say(f"    {label:18s} SSA {r['ssa']:.5f}  open {r['open']:.5f}  " +
                "  ".join(f"{plab(*p)} {r['closed_' + plab(*p)]:.5f}" for p in PENS))
        for p in PENS:
            say(f"    {plab(*p)}: mode shares " + ", ".join(f"{x:.5f}" for x in E[c][variant]["mode_shares_" + plab(*p)]))
    # largest effect of the cut at 2^6000 on any number of the table
    worst = max(abs(E[c]["cut6000"][lab][k] - E[c]["full"][lab][k]) for lab, _ in ROWS for k in E[c]["full"][lab])
    E[c]["max_abs_effect_of_cut"] = worst
    say(f"    largest change of any posterior probability when the log-backward sum is taken over all N instead of N <= 2^6000: {worst:.2e}")
OUT["E"] = E

# ============================================================== TABLE F (new lines)
say("TABLE F (new lines): the doubling world with pointers that use the end, middle member of generation 36")
Ft = {}
g = 36
nmid = 3 * 2 ** (g - 1)
assert 2**g <= nmid < 2 ** (g + 1) and fl2(nmid) == g
for lab, eps in (("1/36", Fr(1, 36)), ("1/10", Fr(1, 10)), ("1/2", Fr(1, 2))):
    Ft[lab] = {}
    for pen, three in ((1, False), (1, True), (10, False), (20, False)):
        md = modes(pen, three)
        # world that ends after generation g + d has N = 2^(g+d+1) - 1 beings and prior eps (1-eps)^(g+d)
        e_ = f(eps)
        terms = []
        for d in range(0, 4000):
            a_d = sigma4("omega", nmid, 2 ** (g + d + 1) - 1, md)
            terms.append((1 - e_) ** d * (a_d.numerator / a_d.denominator))
        post = terms[0] / math.fsum(terms)
        # exact check of the first 60 terms against the float route
        ex = [(1 - eps) ** d * sigma4("omega", nmid, 2 ** (g + d + 1) - 1, md) for d in range(60)]
        assert abs(f(ex[0] / sum(ex)) - terms[0] / math.fsum(terms[:60])) < 1e-12
        key = f"pen{pen}" + ("_3modes" if three else "")
        Ft[lab][key] = post
        say(f"  eps = {lab:5s} omega pen={pen:2d}{' (3 modes)' if three else '          '}: {post:.6f}   "
            f"(stopping pointers: {e_:.4f};  SSA limit {(1 + e_) / 2:.4f})")
OUT["F"] = Ft

json.dump(OUT, open("mine_v2.json", "w"), indent=1, sort_keys=True)
say(f"done in {time.time() - T0:.1f} s; wrote mine_v2.json")
