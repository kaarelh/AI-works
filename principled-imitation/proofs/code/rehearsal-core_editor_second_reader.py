#!/usr/bin/env python3
"""Part rehearsal-core: checks of the editor who decided the findings of the second reader of the
referee round (verification/rehearsal-core-referee-round.md).
Record: proofs/rehearsal-core.md, Section 18.5, "Second reader".

Written from the statements: Sections 3.1 and 3.5 of research/sections/rehearsal-core.md,
Remark 3.2a(i) of proofs/assumptions.md, Theorem 13.1(a2) of proofs/rehearsal-core.md.  The script
shares no code with the earlier scripts.  Probabilities are exact fractions; a square root, a
logarithm or an exponential is evaluated in floating point where an exact probability is compared
with a bound.  Nothing is sampled.  Run time: about six seconds.

E1 (finding 1)  The example of Remark 3.2a(i) of proofs/assumptions.md in exact fractions: the
     probability that the mixture gives the wrong answer at an input not yet asked, after s distinct
     questions, for K = 100 and K = 1000; that it decreases in s; that it is above 1/2 for every s
     with 11 s < K and below 1/2 for the first s with 11 s > K.
E2 (finding 1)  Two small classes in which the tables that fit the data outweigh the human, and the
     mixture nevertheless gives an input not yet asked the human's answer with probability above
     1/2.  So "the fitting tables outweigh the human" does not imply "the imitator answers an input
     not yet asked more as the tables do than as the human does".
E3 (finding 2)  The step now printed in the proof of V1(a): (i) the Chernoff bound for the lower
     tail of a binomial frequency; (ii) the case r > u^2 with u := sqrt(2 ln(1/delta)/m);
     (iii) the case r = 0, in which a display without the restriction is false; (iv) the two
     inequalities obtained by solving for sqrt(r); (v) the probability that the bound of the
     statement fails, for all r of a grid.
E4 (finding 3, and the passages named under "Length")  Arithmetic.
"""
import math
from fractions import Fraction as Fr
from itertools import combinations
from math import comb

OUT = []


def say(s=""):
    print(s)
    OUT.append(s)


# ---------------------------------------------------------------------------------------------
say("== E1. Finding 1: the example of Remark 3.2a(i) of proofs/assumptions.md, exactly ==")
# X = [N], N = 1024.  The human f = 0 has weight 2^-K.  For every set A of inputs the member
# "0 on A, 1 elsewhere" has weight c (2N)^-|A|, c := (1 - 2^-K)/(1 + 1/(2N))^N, so that the weights
# add up to 1 and a recorded question costs log2(2N) = 11 bits.
N = 1024
for K in (100, 1000):
    wf = Fr(1, 2 ** K)
    c = (1 - wf) / (Fr(2 * N + 1, 2 * N) ** N)
    assert wf + c * (Fr(2 * N + 1, 2 * N) ** N) == 1

    def fit(s, c=c):
        """Total weight of the members whose set A contains s given asked inputs."""
        return c * Fr(1, (2 * N) ** s) * (Fr(2 * N + 1, 2 * N) ** (N - s))

    def wrong(s, c=c, wf=wf):
        """Pr[the mixture answers 1 at a given input not yet asked] after s distinct questions:
        the fitting members whose set A does not contain that input, over all that fit."""
        notx = c * Fr(1, (2 * N) ** s) * (Fr(2 * N + 1, 2 * N) ** (N - s - 1))
        return notx / (fit(s) + wf)

    assert all(fit(s) == (1 - wf) * Fr(1, (2 * N + 1) ** s) for s in (0, 1, 7, 50))
    smax = max(s for s in range(0, 200) if fit(s) > wf)
    assert all(wrong(s) > wrong(s + 1) for s in range(0, 150))
    last_below = max(s for s in range(0, 200) if 11 * s < K)
    first_above = min(s for s in range(0, 200) if 11 * s > K)
    assert all(wrong(s) > Fr(1, 2) for s in range(0, last_below + 1))
    assert wrong(first_above) < Fr(1, 2)
    say(f"  K = {K}: the fitting tables outweigh the human for s <= {smax} distinct questions; 11 s < K holds for s <= {last_below}")
    say(f"    Pr[wrong answer at an input not yet asked] decreases in s; it is {float(wrong(last_below)):.4f} at s = {last_below} "
        f"and {float(wrong(first_above)):.6f} at s = {first_above}")
    if K == 100:
        say(f"    s = 8: {float(wrong(8)):.4f}; s = 9: {float(wrong(9)):.4f}; s = 10: {float(wrong(10)):.5f}; s = 11: {float(wrong(11)):.2e}")
    else:
        say(f"    s = 81: {float(wrong(81)):.4f}; s = 90: {float(wrong(90)):.4f}; s = 91: {float(wrong(91)):.4f}; "
            f"s = 92: {float(wrong(92)):.2e}; s = 93: {float(wrong(93)):.2e}")
say("  n questions have s <= n distinct ones, so in this example the answer at an input not yet asked is wrong with")
say("  probability above 1/2 for as long as n b < K (b = 11), both for K = 100 and for K = 1000")
bad = []
for K in range(1, 400):
    wf = Fr(1, 2 ** K)
    s = (K - 1) // 11
    odds = (1 - wf) * Fr(1, (2 * N + 1) ** s) / wf
    if not Fr(2 * N, 2 * N + 1) * odds / (1 + odds) > Fr(1, 2):
        bad.append(K)
say(f"  (the note makes the statement for K = 100 and K = 1000 only; among the integers K < 400 it would be false for K in {bad})")

# ---------------------------------------------------------------------------------------------
say()
say("== E2. Finding 1: the general clause does not follow ==")
# Class I.  16 inputs, the human f = 0 with weight 2^-40.  The other members are the tables
# t(A, x*): answer 0 on A, 1 at the one input x* outside A, 0 at every other input; weight
# 64^-(|A| + 1), for |A| <= 2.  A table of the data {(0, 0), (1, 0)} is one with A = {0, 1}.
N1, K1 = 16, 40
wf = Fr(1, 2 ** K1)
members = [(frozenset(A), xs, Fr(1, (4 * N1) ** (size + 1)))
           for size in range(0, 3) for A in combinations(range(N1), size)
           for xs in range(N1) if xs not in A]
assert sum(w for _, _, w in members) + wf <= 1
asked = frozenset({0, 1})
fitting = [(A, xs, w) for A, xs, w in members if xs not in asked]       # the answers were 0 and 0
w_tables = sum(w for A, xs, w in fitting if A == asked)
w_fit = sum(w for A, xs, w in fitting)
p_wrong = sum(w for A, xs, w in fitting if xs == 5) / (w_fit + wf)        # input 5 was not asked
assert w_tables > wf and p_wrong < Fr(1, 2)
say(f"  class I (16 inputs, K = {K1}; a table differs from the human at one input outside its set):")
say(f"    weight of the tables of the data / weight of the human = {float(w_tables / wf):.3g}; "
    f"Pr[wrong answer at an input not yet asked] = {p_wrong} = {float(p_wrong):.4f}")
# Class II.  8 inputs, K = 30.  The class of Remark 3.2a(i) with total weight 1/2 - 2^-K, and one
# more hypothesis that answers as the human does except at one input x1, with weight 1/2.
N2, K2 = 8, 30
wf = Fr(1, 2 ** K2)
wg = Fr(1, 2)
c2 = (Fr(1, 2) - wf) / (Fr(2 * N2 + 1, 2 * N2) ** N2)
assert wf + wg + c2 * (Fr(2 * N2 + 1, 2 * N2) ** N2) == 1
s = 2                                                                     # two asked inputs, not x1
fit2 = c2 * Fr(1, (2 * N2) ** s) * (Fr(2 * N2 + 1, 2 * N2) ** (N2 - s))
notx2 = c2 * Fr(1, (2 * N2) ** s) * (Fr(2 * N2 + 1, 2 * N2) ** (N2 - s - 1))
p_wrong2 = notx2 / (fit2 + wf + wg)                                       # at an unasked input other than x1
assert fit2 > wf and p_wrong2 < Fr(1, 2)
say(f"  class II (8 inputs, K = {K2}; the tables of Remark 3.2a(i), 4 bits a question, and one hypothesis of weight 1/2")
say(f"    that differs from the human at one input): weight of the fitting tables / weight of the human = {float(fit2 / wf):.3g}; "
    f"Pr[wrong answer at an input not yet asked] = {float(p_wrong2):.4f}")

# ---------------------------------------------------------------------------------------------
say()
say("== E3. Finding 2: the bound with r-hat in the proof of V1(a) ==")


def binom_cdf(m, r, kmax):
    """Pr[Bin(m, r) <= kmax], exact for a Fraction r."""
    if kmax < 0:
        return Fr(0)
    return sum(comb(m, k) * r ** k * (1 - r) ** (m - k) for k in range(0, min(kmax, m) + 1))


worst = 0.0
for m in (1, 2, 3, 5, 8, 13, 30, 60):
    for rn in range(1, 40):
        r = Fr(rn, 40)
        for en in range(1, 40):
            eps = Fr(en, 40)                                   # 0 < eps < 1
            p = binom_cdf(m, r, math.floor(m * (1 - eps) * r))  # r-hat <= (1 - eps) r
            bound = math.exp(-float(eps) ** 2 * float(r) * m / 2)
            worst = max(worst, float(p) / bound)
            assert float(p) <= bound * (1 + 1e-12), (m, r, eps)
say(f"  (i) Pr[r-hat <= (1 - eps) r] / exp(-eps^2 r m/2), largest over 8 values of m, 39 of r, 39 of eps in (0, 1): {worst:.4f} (<= 1)")

worst = 0.0
cases = 0
for m in (5, 10, 20, 50, 100, 200):
    for delta in (0.5, 0.2, 0.1, 0.05, 0.01):
        u = math.sqrt(2 * math.log(1 / delta) / m)
        for rn in range(1, 200):
            r = Fr(rn, 200)
            if float(r) <= u * u:
                continue
            eps = u / math.sqrt(float(r))
            assert 0 < eps < 1
            p = float(binom_cdf(m, r, math.floor(m * (float(r) - u * math.sqrt(float(r))) + 1e-12)))
            worst = max(worst, p / delta)
            cases += 1
            assert p <= delta * (1 + 1e-12), (m, delta, r)
say(f"  (ii) r > u^2, eps = u/sqrt(r): Pr[r-hat <= r - u sqrt(r)]/delta, largest over {cases} cases: {worst:.4f} (<= 1)")
say("  (iii) r = 0: r-hat = 0 surely, so Pr[r-hat <= r - u sqrt(r)] = Pr[0 <= 0] = 1, which is above every delta < 1;")
say("        a display 'Pr[r-hat <= r - sqrt(2 r ln(1/delta)/m)] <= delta' therefore needs r > 0, and the proof treats r <= u^2 apart")

viol = checked = 0
for m in (1, 3, 10, 40, 150):
    for delta in (0.9, 0.5, 0.1, 0.01):
        u = math.sqrt(2 * math.log(1 / delta) / m)
        for k in range(0, m + 1):
            rh = k / m
            exact = rh + u * u / 2 + (u / 2) * math.sqrt(u * u + 4 * rh)   # the solution of the quadratic
            final = rh + u * math.sqrt(rh) + u * u                        # the bound of the statement
            if not exact <= final + 1e-12:
                viol += 1
            for rn in range(0, 1001):
                r = rn / 1000
                if r - u * math.sqrt(r) < rh - 1e-12:
                    checked += 1
                    if not r < exact + 1e-9:
                        viol += 1
assert viol == 0
say(f"  (iv) r - u sqrt(r) < r-hat implies r < r-hat + u^2/2 + (u/2) sqrt(u^2 + 4 r-hat) <= r-hat + u sqrt(r-hat) + u^2: {checked} grid points, {viol} violations")

worst = 0.0
arg = None
for m in (1, 2, 4, 7, 15, 40, 120):
    for delta in (0.9, 0.5, 0.25, 0.1, 0.03, 0.01):
        ell = math.log(1 / delta)
        for rn in range(0, 301):
            r = Fr(rn, 300)
            pf = Fr(0)
            for k in range(m + 1):
                rh = k / m
                if float(r) > rh + math.sqrt(2 * rh * ell / m) + 2 * ell / m + 1e-12:
                    pf += comb(m, k) * r ** k * (1 - r) ** (m - k)
            if float(pf) / delta > worst:
                worst, arg = float(pf) / delta, (m, delta, float(r))
            assert float(pf) <= delta * (1 + 1e-12)
say(f"  (v) Pr[r > r-hat + sqrt(2 r-hat ln(1/delta)/m) + 2 ln(1/delta)/m]/delta, largest over 7 values of m, 6 of delta, 301 of r: "
    f"{worst:.4f} at (m, delta, r) = ({arg[0]}, {arg[1]}, {arg[2]:.3f}) (<= 1)")

# ---------------------------------------------------------------------------------------------
say()
say("== E4. Finding 3 and the passages named under 'Length': arithmetic ==")
ln2 = math.log(2)
K0 = 1e9
say(f"  V1(c): the tolerance sqrt(2 (K0 ln 2 + ln(1/delta))/m) is below 1 only for m > 2 (K0 ln 2 + ln(1/delta)) = "
    f"{2 * (K0 * ln2 + math.log(20)):.4g} at K0 = 1e9, delta = 0.05")
say(f"  R1 at K = 1e9: the bound on the expected number of unfaithful calls is below L only for n > K ln 2 = {K0 * ln2:.4g}")
say(f"  R3 at K = 1e9, theta = 0.1, excess failure 0.1: K ln 2/(0.1 0.1) = {K0 * ln2 / 0.01:.4g} answers "
    f"(Section 3.4 of the note writes 7e10, Section 9.1 writes 6.9e10)")

say()
say("no failed check")
with open(__file__.replace(".py", ".out"), "w") as fh:
    fh.write("\n".join(OUT) + "\n")
