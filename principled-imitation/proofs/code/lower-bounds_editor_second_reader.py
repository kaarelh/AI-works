"""Part lower-bounds: checks of the editor who decided the findings of the second reader of the referee round
(verification/lower-bounds-referee-round.md).  Record: proofs/lower-bounds.md, Section 12.5, "Second reader".

Standard library only.  Exact arithmetic (fractions) wherever the quantities are rational; where a logarithm
or a square root enters, floating point with the tolerance that is stated in the part.  The random generator
(fixed seed) only draws the instances of E3.  The script shares no code with the earlier scripts.
Run time: under one second.  Run with  python3 -I lower-bounds_editor_second_reader.py

E1 (finding F1)  What a factor B on a bound does to the number of rounds.
     (i)  A bound c/n (R1 for a deterministic human, c = L K ln 2): the bound B c/n reaches a given value
          at exactly B times the n at which c/n reaches it.
     (ii) The bound of R2(b), min{1, s + sqrt(s^2 + 2s)} with s = c/(2n): with the factor B it is at most
          eps exactly from n = (1 + eps/B) B^2 c/eps^2 on, which is B (B + eps)/(1 + eps) times the number
          for B = 1; this lies between B^2/(1 + eps) and B^2.  So "the factor multiplies the number of
          rounds by the same amount" holds for bounds proportional to 1/n and not for the distance of R2.
E2 (finding F2)  N6: the biases 4 eps (a) and 16 eps/sqrt(L) (b) differ by the factor sqrt(L)/4; the bias
     of (b) is the smaller one exactly when L > 16.  The total variation tau_L(b) between L answers with
     bias +b and L answers with bias -b, computed exactly for L a square, lies between b sqrt(L)(1 - 2 L b^2)
     (Lemma 6.2) and 2 sqrt(2) b sqrt(L): it is of the order of b sqrt(L).
E3 (finding F3)  A law D' of the top-level input that is not in the family: for every B >= 0 and every
     0 <= Phi <= Phi_max,  E_{D'} Phi <= B E_xi Phi + Phi_max D'{z : D'(z) > B xi(z)}  (the sum over z split
     in two).  Random instances in which the mixture xi gives no mass to some tasks; exact.
E4 (nit N1)  Remark 4.4a in the form in which it is stated: (l+1)(l+2)(l+3)/4 < (l+2)^3/4, because
     (l+1)(l+3) = (l+2)^2 - 1; and 2^l (l+1)(l+2)(l+3)/4 < 2^(2l+1) exactly for l = 0 and l >= 6.
E5 (nit N2, on length)
     (i)  N2b: the sufficient number ceil(d/2)(L/(4 delta) + 1/2) divided by the necessary number
          (1 - 10 delta) d L/(8 delta), exactly: both are proportional to d up to a bounded factor, which
          is what the sentence that was cut said in words.
     (ii) N2c: n_B + K ln 2/eta <= 1 + 2.7 K L/(delta log2(L/delta)) for L/delta >= 16, where
          eta = delta log2(L/delta)/L and n_B = max{1, ceil(L K/(delta log2(1/eta)))}.  Exact, with a
          rational number above ln 2, where log2(L/delta) is a power of two; floating point on a grid
          otherwise.  Below the hypothesis: for 4 < L/delta < 16 the threshold eta is still below 1/2, and
          the leading coefficient u/(u - log2 u) + ln 2, u = log2(L/delta), of n_B + K ln 2/eta exceeds 2.7
          on an interval of u that ends just below 4; so the hypothesis L/delta >= 16 is used for the constant
          (the bound of the proof is then above the count; nothing is said about what the protocol asks).
"""
import math
import random
import sys
import time
from fractions import Fraction as Fr

T0 = time.time()
fails = 0


def check(cond, msg):
    global fails
    if not cond:
        fails += 1
        print("   FAILED:", msg)


# ---------------------------------------------------------------------------------------------- E1
print("E1. A factor B on a bound, and the number of rounds (finding F1)")
n_i = 0
for B in (Fr(2), Fr(7), Fr(1024), Fr(2 ** 21), Fr(4389, 10)):
    for c in (Fr(3), Fr(693, 10), Fr(10 ** 9)):
        for val in (Fr(1, 10), Fr(1, 100), Fr(1, 3)):
            n1 = c / val                      # c/n = val
            nB = B * c / val                  # B c/n = val
            check(B * c / nB == val and c / n1 == val and nB == B * n1, ("E1(i)", B, c, val))
            n_i += 1
print(f"   (i) bound c/n: with the factor B the bound reaches a given value at exactly B times the n without it ({n_i} cases, exact)")
n_ii = 0
lo_ratio, hi_ratio = None, None
for B in (Fr(1), Fr(2), Fr(7), Fr(1024), Fr(4389, 10)):
    for eps in (Fr(1, 2), Fr(1, 10), Fr(1, 64), Fr(1, 1000)):
        e = eps / B
        s = e * e / (2 * (1 + e))             # s + sqrt(s^2 + 2s) = eps/B  <=>  (eps/B - s)^2 = s^2 + 2s, eps/B >= s
        check(e - s >= 0 and (e - s) ** 2 == s * s + 2 * s, ("E1(ii) root", B, eps))
        # n = c/(2s) = (1 + eps/B) B^2 c/eps^2; with c = 1:
        nB = 1 / (2 * s)
        check(nB == (1 + eps / B) * B * B / eps ** 2, ("E1(ii) n", B, eps))
        n1 = (1 + eps) / eps ** 2
        ratio = nB / n1
        check(ratio == B * (B + eps) / (1 + eps), ("E1(ii) ratio", B, eps))
        check(B * B / (1 + eps) <= ratio <= B * B, ("E1(ii) range", B, eps))
        if B > 1:
            r = ratio / (B * B)
            lo_ratio = r if lo_ratio is None else min(lo_ratio, r)
            hi_ratio = r if hi_ratio is None else max(hi_ratio, r)
        n_ii += 1
print(f"   (ii) bound of R2(b): with the factor B it is at most eps from n = (1 + eps/B) B^2 c/eps^2 on; this is")
print(f"        B (B + eps)/(1 + eps) times the number for B = 1, between B^2/(1 + eps) and B^2 ({n_ii} cases, exact;")
print(f"        for B > 1 the ratio to B^2 was between {float(lo_ratio):.4f} and {float(hi_ratio):.4f})")

# ---------------------------------------------------------------------------------------------- E2
print("E2. N6: the two biases (finding F2)")
n_b = 0
for L in range(1, 4001):
    for eps in (Fr(1, 64), Fr(1, 100), Fr(1, 1000)):
        ba2 = (4 * eps) ** 2
        bb2 = (16 * eps) ** 2 / L             # squares, to stay rational
        check(ba2 / bb2 == Fr(L, 16), ("E2 ratio", L, eps))
        check((bb2 < ba2) == (L > 16) and (bb2 == ba2) == (L == 16), ("E2 order", L, eps))
        n_b += 1
print(f"   (4 eps)/(16 eps/sqrt(L)) = sqrt(L)/4: the squares of the two biases are in the ratio L/16 ({n_b} cases, exact);")
print("   the bias of (b) is smaller than that of (a) exactly when L > 16, and equal to it at L = 16")


def tau_exact(L, th):
    """Total variation between Bin(L, 1/2 + th) and Bin(L, 1/2 - th) (the number of ones is sufficient)."""
    p, q = Fr(1, 2) + th, Fr(1, 2) - th
    tot = Fr(0)
    for k in range(L + 1):
        a = math.comb(L, k) * p ** k * (1 - p) ** (L - k)
        b = math.comb(L, k) * q ** k * (1 - q) ** (L - k)
        tot += abs(a - b)
    return tot / 2


lo, hi = None, None
n_t = 0
for root in range(1, 11):                     # L = 1, 4, 9, ..., 100, so that b = 16 eps/sqrt(L) is rational
    L = root * root
    for eps in (Fr(1, 64), Fr(1, 100), Fr(1, 500)):
        b = 16 * eps / root
        t = tau_exact(L, b)
        check(t >= b * root * (1 - 2 * L * b * b), ("E2 Lemma 6.2", L, eps))
        # upper side: t <= 2 sqrt(2) b sqrt(L), tested as t^2 <= 8 b^2 L
        check(t * t <= 8 * b * b * L, ("E2 upper", L, eps))
        r = t / (b * root)
        lo = r if lo is None else min(lo, r)
        hi = r if hi is None else max(hi, r)
        n_t += 1
print(f"   tau_L(b) at b = 16 eps/sqrt(L), L = 1, 4, ..., 100, eps = 1/64, 1/100, 1/500 ({n_t} cases, exact):")
print(f"   b sqrt(L)(1 - 2 L b^2) <= tau_L(b) <= 2 sqrt(2) b sqrt(L); tau_L(b)/(b sqrt(L)) between {float(lo):.3f} and {float(hi):.3f}")

# ---------------------------------------------------------------------------------------------- E3
print("E3. A law that is not in the family (finding F3)")
random.seed(20261128)
n_cases = n_eq = n_nomass = 0
for trial in range(3000):
    nz = random.randint(1, 7)
    raw = [random.randint(0, 4) for _ in range(nz)]
    if sum(raw) == 0:
        raw[random.randrange(nz)] = 1
    xi = [Fr(x, sum(raw)) for x in raw]       # the mixture; it may give no mass to some tasks
    raw2 = [random.randint(0, 4) for _ in range(nz)]
    if sum(raw2) == 0:
        raw2[random.randrange(nz)] = 1
    Dp = [Fr(x, sum(raw2)) for x in raw2]     # another law of the top-level input
    phimax = Fr(random.randint(1, 9), random.randint(1, 3))
    phi = [phimax * Fr(random.randint(0, 4), 4) for _ in range(nz)]
    no_mass = sum(Dp[z] for z in range(nz) if xi[z] == 0)
    if no_mass > 0:
        n_nomass += 1
    for B in (Fr(0), Fr(1, 2), Fr(1), Fr(3, 2), Fr(2), Fr(5), Fr(50)):
        outside = sum(Dp[z] for z in range(nz) if Dp[z] > B * xi[z])
        lhs = sum(Dp[z] * phi[z] for z in range(nz))
        rhs = B * sum(xi[z] * phi[z] for z in range(nz)) + phimax * outside
        check(lhs <= rhs, ("E3 inequality", trial, B))
        check(outside >= no_mass, ("E3 no mass", trial, B))
        n_cases += 1
        if lhs == rhs:
            n_eq += 1
print(f"   E_D' Phi <= B E_xi Phi + Phi_max D'{{D' > B xi}} in {n_cases} cases (3000 random pairs of laws, seven values of B, exact),")
print(f"   with equality in {n_eq}; in {n_nomass} of the pairs D' gives mass to tasks without mass under xi, and that mass is")
print("   part of the added term for every B")

# ---------------------------------------------------------------------------------------------- E4
print("E4. Remark 4.4a in the form in which it is stated (nit N1)")
M = 2000
for ell in range(M):
    check((ell + 1) * (ell + 3) == (ell + 2) ** 2 - 1, ("E4 identity", ell))
    check(Fr((ell + 1) * (ell + 2) * (ell + 3), 4) < Fr((ell + 2) ** 3, 4), ("E4 sharp", ell))
smaller = [Fr(2 ** ell * (ell + 1) * (ell + 2) * (ell + 3), 4) < 2 ** (2 * ell + 1) for ell in range(M)]
check(smaller[0] and not any(smaller[1:6]) and all(smaller[6:]), "E4 comparison with 2^(2l+1)")
print(f"   (l+1)(l+3) = (l+2)^2 - 1, so 2^l (l+1)(l+2)(l+3)/4 < 2^l (l+2)^3/4, for l < {M} (exact);")
print(f"   2^l (l+1)(l+2)(l+3)/4 < 2^(2l+1) exactly for l = 0 and l >= 6 (l < {M}, exact)")
print("   values at l = 5, 6, 7: " + ", ".join(
    f"{2 ** ell * (ell + 1) * (ell + 2) * (ell + 3) // 4} against {2 ** (2 * ell + 1)}" for ell in (5, 6, 7)))

# ---------------------------------------------------------------------------------------------- E5
print("E5. The two passages of the nit on length (nit N2)")
lo, hi = None, None
arg_hi = None
n_c = 0
for L in (1, 2, 3, 5, 10, 100, 1000):
    for N in (10 * L, 10 * L + 1, 12 * L, 20 * L, 50 * L, 1000 * L):   # N = L/(2 delta) an integer, delta <= 1/20
        delta = Fr(L, 2 * N)
        check(delta <= Fr(1, 20), ("E5(i) range", L, N))
        for d in range(1, 61):
            need = (1 - 10 * delta) * d * L / (8 * delta)
            suff = ((d + 1) // 2) * (Fr(L) / (4 * delta) + Fr(1, 2))
            check(need > 0 and suff >= need, ("E5(i) order", L, N, d))
            r = suff / need
            if hi is None or r > hi:
                hi, arg_hi = r, (d, L, delta)
            lo = r if lo is None else min(lo, r)
            n_c += 1
print(f"   (i) N2b: (sufficient number)/(necessary number) between {float(lo):.4f} and {float(hi):.4f} in {n_c} cases (exact);")
print(f"       the largest value, {hi}, is at d = {arg_hi[0]}, L = {arg_hi[1]}, delta = {arg_hi[2]}: both numbers are proportional")
print("       to d up to a bounded factor")

LN2_UP = Fr(6931472, 10 ** 7)                 # a rational number above ln 2 = 0.693147180...
check(float(LN2_UP) > math.log(2), "E5 rational bound on ln 2")
n_ex = 0
for j in (2, 3, 4, 5):                        # u = log2(L/delta) = 2^j = 4, 8, 16, 32: log2(u) = j is an integer
    u = 2 ** j
    for L in (1, 2, 3, 7, 100):
        delta = Fr(L, 2 ** u)                 # L/delta = 2^u
        if delta >= 1:
            continue
        eta = delta * u / L                   # = u 2^(-u)
        check(eta <= Fr(1, 4), ("E5(ii) eta", u, L))
        log_inv_eta = u - j                   # log2(1/eta) = u - log2(u)
        check(2 * log_inv_eta >= u, ("E5(ii) half", u, L))
        for K in (Fr(0), Fr(1, 2), Fr(1), Fr(3), Fr(10), Fr(333, 10), Fr(10 ** 3), Fr(10 ** 9)):
            nB = max(1, math.ceil(L * K / (delta * log_inv_eta)))
            steps_A = K * LN2_UP / eta        # an upper bound on K ln 2/eta
            bound = 1 + Fr(27, 10) * K * L / (delta * u)
            check(nB + steps_A <= bound, ("E5(ii) exact", u, L, K))
            n_ex += 1
print(f"   (ii) N2c: n_B + K ln 2/eta <= 1 + 2.7 K L/(delta log2(L/delta)) in {n_ex} cases with log2(L/delta) = 4, 8, 16, 32")
print("        (exact, with 0.6931472 in the place of ln 2)")
n_fl = 0
worst = 0.0
TOL = 1e-9
for L in (1, 2, 3, 5, 8, 16, 50, 100, 1000, 10 ** 4):
    for i in range(1, 400):
        delta = i / 400.0
        if L / delta < 16:
            continue
        u = math.log2(L / delta)
        eta = delta * u / L
        lie = math.log2(1 / eta)
        check(eta <= 0.25 + TOL and lie >= u / 2 - TOL, ("E5(ii) grid eta", L, delta))
        for K in (0.0, 0.5, 1.0, 2.0, 3.0, 7.0, 10.0, 33.3, 100.0, 1e3, 1e6, 1e9):
            nB = max(1, math.ceil(L * K / (delta * lie) - TOL))
            total = nB + K * math.log(2) / eta
            bound = 1 + 2.7 * K * L / (delta * u)
            check(total <= bound * (1 + TOL), ("E5(ii) grid", L, delta, K))
            if K > 0:
                worst = max(worst, (total - 1) / (K * L / (delta * u)))
            n_fl += 1
print(f"        and in {n_fl} cases of a grid with L/delta >= 16 (floating point, relative tolerance 1e-9);")
print(f"        largest (n_B + K ln 2/eta - 1)/(K L/(delta log2(L/delta))) on the grid: {worst:.4f}; 2 + ln 2 = {2 + math.log(2):.4f}")


def coeff(u):
    return u / (u - math.log2(u)) + math.log(2)


def root(a, b):
    """The point of [a, b] at which coeff crosses 2.7 (coeff - 2.7 has different signs at a and at b)."""
    fa = coeff(a) - 2.7
    check(fa * (coeff(b) - 2.7) < 0, ("E5(ii) bracket", a, b))
    for _ in range(80):
        mid = (a + b) / 2
        if (coeff(mid) - 2.7) * fa > 0:
            a = mid
        else:
            b = mid
    return (a + b) / 2


# log2(u)/u increases up to u = e and decreases after it, so coeff does the same on (1, infinity)
grid = [2 + i / 1000.0 for i in range(0, 2001)]                  # u from 2 to 4, that is 4 <= L/delta <= 16
check(all(g * 2 ** (-g) <= 0.5 + 1e-12 for g in grid), "E5(ii) eta below 1/2 for u in [2, 4]")
u_max = max(grid, key=coeff)
check(abs(u_max - math.e) < 2e-3, "E5(ii) maximum at u = e")
r1, r2 = root(2.0, math.e), root(math.e, 4.0)
check(all((coeff(g) > 2.7) == (r1 < g < r2) for g in grid), "E5(ii) interval")
print(f"        below the hypothesis, with u = log2(L/delta) between 2 and 4 (there eta = u 2^(-u) <= 1/2): the leading coefficient")
print(f"        u/(u - log2 u) + ln 2 of n_B + K ln 2/eta is {coeff(2.0):.3f} at u = 2, {coeff(3.0):.3f} at u = 3 (L/delta = 8), at most {coeff(math.e):.3f} (at u = e),")
print(f"        and above 2.7 exactly for {r1:.3f} < u < {r2:.3f}, that is for L/delta between {2 ** r1:.2f} and {2 ** r2:.2f};")
print("        for such L/delta and large K the bound n_B + K ln 2/eta of the proof is above the count (the proof then")
print("        does not give the count; this does not say that the protocol asks more)")

print()
print("FAILED CHECKS:", fails)
print(f"time {time.time() - T0:.1f} s", file=sys.stderr)
sys.exit(1 if fails else 0)
