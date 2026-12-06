"""Referee 2 (numbers): the stand-alone numerical claims of note.md (version of
commit 9f766789), the completeness of the three codes, and the truncation
errors of the author's 'infinite' sums.  Uses elias.py only.
"""
import json
import math
import random
import sys
from fractions import Fraction as Fr

from elias import CODES, LEN, WORD, S, cl2, fl2, mass, tail, w

sys.set_int_max_str_digits(0)
n = 117 * 10**9
mine = json.load(open("mine.json"))


def f(x):
    return float(x)


def big_log2(x):
    """log2 of a positive Fraction that may be far below the float range."""
    return math.log2(x.numerator) - math.log2(x.denominator)


print("1. Code lengths")
for c in CODES:
    print(f"   {c:5s}: len(117e9) = {len(WORD[c](n))} (word) = {LEN[c](n)} (formula);   "
          f"len(36) = {len(WORD[c](36))} (word) = {LEN[c](36)} (formula);   len(1.17e11 exactly) = {LEN[c](117000000000)}")
print(f"   floor(log2 117e9) = {fl2(n)};  2^36 = {2**36}, 2^37 = {2**37}")

print("2. SSA bits")
print(f"   log2(1e40 / 2e11)        = {math.log2(10**40 / (2 * 10**11)):.3f}   (note: 95)")
print(f"   log2(1e40 / (2 * 117e9)) = {math.log2(10**40 / (2 * n)):.3f}")
print(f"   log2(1e29)               = {math.log2(10**29):.3f}   (note, Sec. 6.3: 96)")
print(f"   log2(1e40 / 117e9)       = {math.log2(10**40 / n):.3f};  floor(log2 1e40) - floor(log2 n) = {fl2(10**40) - fl2(n)}   (note, Sec. 10.4: 96 further doublings)")

print("3. Section 6.3: the rank at which the cap allows 96 bits")


def bisect(fun, lo, hi, target):
    for _ in range(200):
        mid = (lo + hi) / 2
        if fun(mid) < target:
            lo = mid
        else:
            hi = mid
    return lo


for target in (96.0, math.log2(10**29)):
    x1 = bisect(lambda x: x + 2 * math.log2(x), 2, 200, target)
    x2 = bisect(lambda x: x + 2 * math.log2(1 + x), 2, 200, target)
    print(f"   log k + 2 log log k = {target:.2f}  at  log k = {x1:.2f};   log k + 2 log(1 + log k) = {target:.2f}  at  log k = {x2:.2f}")
print(f"   at k = 2^80 (the first draft's figure): log k + 2 log log k = {80 + 2 * math.log2(80):.2f} bits; "
      f"len_delta = {LEN['delta'](2**80)}, len_omega = {LEN['omega'](2**80)}")
for c in CODES:
    j = 1
    while LEN[c](2**j) < 96:
        j += 1
    print(f"   {c:5s}: smallest k with len(k) >= 96 is 2^{j}  (len(2^{j}) = {LEN[c](2**j)}, len(2^{j} - 1) = {LEN[c](2**j - 1)})")

print("4. Section 10.4: share of the ranks above n = 117e9 in a clock world of 1e40 beings (counting pointers)")
for c in CODES:
    sh = mass(c, n + 1, 10**40) / S(c, 10**40)
    print(f"   {c:5s}: {f(sh):.6e}  = {100 * f(sh):.3f} %   (ranks >= n: {f(mass(c, n, 10**40) / S(c, 10**40)):.6e})")
print("   note: 0.8% (omega), 2.1% (delta)")

print("5. Section 8: 'first millionth of all beings', world of 1e11 beings")
for c in CODES:
    p6 = S(c, 10**5) / S(c, 10**11)                 # rank <= 1e-6 N
    p20 = 1 - mass(c, 10**11 // 2**20 + 1, 10**11) / S(c, 10**11)   # r <= 2^-20 (Table H)
    print(f"   {c:5s}: P(rank <= 1e5) = {f(p6):.6f};   P(r <= 2^-20) = 1 - Table H = {f(p20):.6f}")
print("   note: 97 to 99.5 per cent (delta, omega)")

print("6. Completeness (sum of all weights is exactly 1)")
ok = all(S("gamma", 2**K - 1) == 1 - Fr(1, 2**K) for K in range(1, 400))
print(f"   gamma: S(2^K - 1) = 1 - 2^-K for K = 1..399: {ok}     [doubling k has mass 2^k 2^-(2k+1) = 2^-(k+1)]")
ok = all(S("delta", 2**(2**J - 1) - 1) == 1 - Fr(1, 2**J) for J in range(1, 12))
print(f"   delta: S(2^(2^J - 1) - 1) = 1 - 2^-J for J = 1..11: {ok}     [doublings k with floor(log2(k+1)) = j: 2^j of them, 2^-(2j+1) each]")
ok = all(mass("omega", 2**k, 2**(k + 1) - 1) == w("omega", k) / 2 for k in range(1, 3000))
print(f"   omega: mass of doubling k = w(k)/2 for k = 1..2999: {ok}     [so A = 1/2 + A/2, and A <= 1 by Kraft, hence A = 1]")
KS = list(range(1, 201)) + [500, 1000, 1499]
ok = all(S("omega", 2**K - 1) == Fr(1, 2) + S("omega", K - 1) / 2 for K in KS)
print(f"   omega: S(2^K - 1) = 1/2 + S(K - 1)/2 for K = 1..200, 500, 1000, 1499: {ok}")
tower = [S("omega", 1), S("omega", 3), S("omega", 15), S("omega", 65535)]
print(f"   omega: S(1), S(3), S(15), S(65535) = {', '.join(str(t) for t in tower)}   (deficit halves along the tower 1, 2^2-1, 2^4-1, 2^16-1, ...)")
# S(2^65536 - 1) by integer arithmetic over 65536 doublings
D = 65536 + 1 + LEN["omega"](65535) + 8
num = 1 << (D - 1)
for k in range(1, 65536):
    num += 1 << (k + D - LEN["omega"](1 << k))
print(f"   omega: S(2^65536 - 1) = {Fr(num, 1 << D)}   (so 1/32 of the mass lies beyond 2^65536)")
print(f"   omega tail beyond 2^1200: {f(tail('omega', 2**1200)):.6f};  beyond 2^6000: {f(tail('omega', 2**6000)):.6f};  "
      f"mass of N >= n: {f(tail('omega', n)):.6f}")
print(f"   delta tail beyond 2^1200: {f(tail('delta', 2**1200)):.6e};  beyond 2^6000: {f(tail('delta', 2**6000)):.6e};  "
      f"mass of N >= n: {f(tail('delta', n)):.6f}")

print("7. 'weight of n' column of the first table of Section 8")
rg, rd, ro = [], [], []
for k in range(4, 267):
    for nn in (2**k, 2**(k + 1) - 1):
        lg = math.log2(nn)
        rg.append(f(w("gamma", nn) * 2 * nn * nn))
        rd.append(f(w("delta", nn) * nn) * lg * lg)
        prod, x = nn, lg
        while x > 1:
            prod *= x
            x = math.log2(x)
        ro.append(f(w("omega", nn)) * prod)
print(f"   gamma: w(n) * 2 n^2            ranges over [{min(rg):.3f}, {max(rg):.3f}]  for 16 <= n < 2^267  (so 1/(2n^2) <= w < 2/n^2)")
print(f"   delta: w(n) * n log2(n)^2      ranges over [{min(rd):.3f}, {max(rd):.3f}]")
print(f"   omega: w(n) * n log n loglog n.. ranges over [{min(ro):.4f}, {max(ro):.4f}]  (product over the iterated logs that exceed 1)")
lg = math.log2(n)
prod, x = n, lg
while x > 1:
    prod *= x
    x = math.log2(x)
print(f"   at n = 117e9: gamma w*2n^2 = {f(w('gamma', n) * 2 * n * n):.3f};  delta w*n*log^2 n = {f(w('delta', n) * n) * lg * lg:.3f};  "
      f"omega w*n*log n*loglog n*... = {f(w('omega', n)) * prod:.4f}")

print("8. Section 6.4: 'if pointers that use the total cost 11 bits more than counting, the shift is down to a factor of about 2'")
for c in ("delta", "omega"):
    line = f"   {c:5s} (saving {LEN[c](n) - cl2(2 * n)} bits): limit of the Table D ratio for"
    for pen in (9, 10, 11, 12, 13, 14):
        num = Fr(1, 2) * w(c, n) + Fr(1, 2 << pen) * (Fr(1, 1 << cl2(2 * n)) + w(c, n + 1))
        line += f"  pen={pen}: {f(num / (Fr(1, 2) * w(c, n))):.4f}"
    print(line)

print("9. Numbers quoted in the prose")
C_, E_, G_, B_ = mine["C"], mine["E"], mine["G"], mine["B"]
print(f"   brief 3: last half, N = 1e11: omega {B_['omega']['1e11']['last_half']:.4e}, delta {B_['delta']['1e11']['last_half']:.4e}, "
      f"gamma {B_['gamma']['1e11']['last_half']:.4e}   (note: 1.3e-4 to 5e-4, delta and omega)")
print(f"   brief 4: P(rank <= 117e9 | rank >= 1e10), N = 1e40: omega {100 * C_['1e+10|omega']['1e40']['pointer']:.2f} %, "
      f"delta {100 * C_['1e+10|delta']['1e40']['pointer']:.2f} %;  SSA {C_['1e+10|delta']['1e40']['ssa']:.3e}   (note: 5 to 8 per cent; SSA 1e-29)")
print(f"   brief 5: P(N < 2n): pen=1 omega {E_['omega']['N < 2n']['closed_pen1']:.4f}, delta {E_['delta']['N < 2n']['closed_pen1']:.4f}; "
      f"pen=10 omega {E_['omega']['N < 2n']['closed_pen10']:.4f}, delta {E_['delta']['N < 2n']['closed_pen10']:.4f}; "
      f"pen=20 omega {E_['omega']['N < 2n']['closed_pen20']:.5f} (open {E_['omega']['N < 2n']['open']:.5f}), "
      f"delta {E_['delta']['N < 2n']['closed_pen20']:.5f} (open {E_['delta']['N < 2n']['open']:.5f}); SSA {E_['omega']['N < 2n']['ssa']:.4f}")
print(f"   Sec. 3: S(1e24)/S(1e12): gamma {G_['gamma']['ratio']:.6f}, delta {G_['delta']['ratio']:.6f}, omega {G_['omega']['ratio']:.6f}; "
      f"S(1e24)/S(1): {G_['gamma']['vs_one']:.4f}, {G_['delta']['vs_one']:.4f}, {G_['omega']['vs_one']:.4f}   (note: 1.000 to 1.014; at most twice)")
print(f"   Sec. 8: last being, pen=1: omega {100 * E_['omega']['N = n (the last)']['closed_pen1']:.2f} %, delta {100 * E_['delta']['N = n (the last)']['closed_pen1']:.2f} %   (note: 29%)")
print(f"           N < n + 1000, pen=1: omega {100 * E_['omega']['N < n + 1000']['closed_pen1']:.2f} %, delta {100 * E_['delta']['N < n + 1000']['closed_pen1']:.2f} %   (note: 54%)")
print(f"           prior mass of N >= n: delta {E_['delta']['prior_mass_N_ge_n']:.5f}, omega {E_['omega']['prior_mass_N_ge_n']:.5f}   (note: 0.03 to 0.06)")
print(f"           P(N >= n^2 | N >= n): omega {100 * (1 - E_['omega']['N < n^2']['open']):.2f} %, delta {100 * (1 - E_['delta']['N < n^2']['open']):.2f} %   (note: 93%, 50%)")
print("   Sec. 8, 'more doom-laden than SSA's': closed pen = 1 against SSA, cumulative posterior")
for c in ("omega", "delta"):
    print(f"           {c} prior: " + ";  ".join(
        f"{lab}: {E_[c][lab]['closed_pen1']:.3f} vs {E_[c][lab]['ssa']:.3f}" for lab in ("N < 2n", "N < 10n", "N < 1e3 n", "N < n^2")))
print("   Sec. 8, 'With ten extra bits the shift is small': posterior odds of N < 2n, pen = 10 against open")
for c in ("omega", "delta"):
    a, b = E_[c]["N < 2n"]["closed_pen10"], E_[c]["N < 2n"]["open"]
    print(f"           {c}: {a:.4f} against {b:.4f}: probability x {a / b:.1f}, odds x {(a / (1 - a)) / (b / (1 - b)):.1f}")
print("   Sec. 8, gamma code: (last half of the pointer mass) x N  [SSA gives one being 1/N]")
print("           " + ", ".join(f"N={N}: {B_['gamma'][N]['last_half'] * float(N):.4f}" for N in ("1e3", "1e6", "1e11", "1e20", "1e40", "1e80")))
print(f"   Sec. 7 / 6.3 / brief 5: 2^len(36) = {2**LEN['delta'](36)} (delta), {2**LEN['gamma'](36)} (gamma), {2**LEN['omega'](36)} (omega)   (note: 'a few thousand')")
print(f"   Table D, closed pen = 1, N2 = 10n exceeds SSA's 5 because ceil(log2 N) is 38 for 2n and {cl2(10 * n)} for 10n: 2^3 = 8")

print("10. Section 7: SSA in the doubling world, small generations; and a Monte Carlo of the definition")
for lab, eps in (("1/36", Fr(1, 36)), ("1/10", Fr(1, 10)), ("1/2", Fr(1, 2))):
    e_ = f(eps)

    def p(g):          # floats are enough here: a sum of 500 positive terms
        return (1 / (2.0**(g + 1) - 1)) / sum((1 - e_) ** j / (2.0**(g + j + 1) - 1) for j in range(500))
    print(f"   eps = {lab}: " + ", ".join(f"g={g}: {p(g):.4f}" for g in (0, 1, 2, 3, 5, 10, 20)) + f"   limit {(1 + e_) / 2:.4f}")
rng = random.Random(20261206)
eps = 0.5
hits = tot = 0
by_g = {}
for _ in range(1000000):
    G = 0
    while rng.random() >= eps:
        G += 1
    Ntot = 2**(G + 1) - 1
    r = rng.randrange(1, Ntot + 1)          # SSA: a uniformly chosen being of the world
    g = r.bit_length() - 1                  # its generation: ranks 2^g .. 2^(g+1)-1
    tot += 1
    hits += (g == G)
    a = by_g.setdefault(g, [0, 0])
    a[0] += (g == G)
    a[1] += 1
print(f"   Monte Carlo, eps = 1/2, 1000000 worlds: P(own generation is the last) = {hits / tot:.4f} (exact {mine['F']['1/2']['ssa_uncond']:.4f}); "
      + ", ".join(f"given g={g}: {by_g[g][0] / by_g[g][1]:.3f} ({by_g[g][1]} samples)" for g in (0, 1, 2, 3, 4)))

print("11. Truncation errors in the author's Table E and Table F")
for c in ("delta", "omega"):
    wn = w(c, n)
    scale = wn / 8                       # every 'closed' total is at least w(n) * 2^-(pen+2) w(1) ... order w(n)
    print(f"   {c}: uniform-mode tail beyond BIG = 2^6000 is < 2^-6000, backward-mode tail < 2^-5999; "
          f"the totals are of order w(n) = 2^-{LEN[c](n)}: relative error < 2^-{6000 - LEN[c](n) - 45}")
    print(f"   {c}: SSA tail beyond 2^1200 is < 2^-1200 * (mass beyond) ; total SSA weight is about 0.43 * 2^-{LEN[c](n)} : relative error < 2^-{1200 - LEN[c](n) - 2}")
    print(f"   {c}: float(2^-len) underflows to 0 in the author's ssa_weight for doublings k with len(2^k) > 1074, "
          f"i.e. from k = {next(k for k in range(900, 1300) if LEN[c](2**k) > 1074)}; those terms are < 2^-1074")
print(f"   the forward mode would NOT tolerate a cut: omega mass beyond 2^6000 is {f(tail('omega', 2**6000)):.4f} "
      f"= {100 * f(tail('omega', 2**6000) / tail('omega', n)):.1f} % of the mass of N >= n; the author uses the exact tail there (1 - S(n-1))")
for lab, eps in (("1/36", Fr(1, 36)), ("1/10", Fr(1, 10)), ("1/2", Fr(1, 2))):
    # for G >= 600 the factor 2^G / (2^(G+1) - 1) is 1/2 to 180 digits, so the rest is (1 - eps)^600 / 2
    lg = 600 * math.log2(f(1 - eps)) - 1
    print(f"   Table F, eps = {lab}: 'SSA unconditional' is summed over 600 generations; the rest is (1-eps)^600 / 2 = 2^{lg:.1f}"
          f" = {2.0**lg if lg > -1000 else 0.0:.2e};  the conditional sums use 400 terms, rest < ((1-eps)/2)^400 = 2^{400 * math.log2(f((1 - eps) / 2)):.0f}")
