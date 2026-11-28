"""Checks of the editor who decided the findings of the second reader of the referee round,
part hellinger-runs (28 November 2026; Sections 3.2 and 5.2 of the note).

The report decided is verification/hellinger-runs-referee-round.md.  The record is in
proofs/hellinger-runs.md, section "Checking", subsection "Referee round", part "Second reader";
the numbers (1) to (5) below are the numbers of the checks named there under "By script".
The script shares no code with proofs/code/hellinger-runs_referee_round.py or with
verification/code/hellinger-runs_referee_round_check.py.  Standard library only; one fixed seed
(part (5)); about three seconds.  Part (1) is exact (fractions); the other parts are finite sums
in floating point, compared with a margin of at most 1e-12.

Usage:  python3 hellinger-runs_editor_second_reader.py > hellinger-runs_editor_second_reader.out

 (1) finding 1: the pointwise inequality of part (b) of the printed proof of L4, with both cases,
     and those of parts (a) and (c) with the differences that the note states;
 (2) finding 2: on the scaffold of N6(b) the squared Hellinger distances of the single calls add
     up to the distance of the run laws, nearly;
 (3) the parenthesis in Section 3.3 of the proof file: two coins of opposite bias, N calls;
 (4) finding 3: the two numerical comparisons in the proof of Proposition 3.4;
 (5) finding 4: the converse sigma_A <= 2 L H^2 (Proposition 2.5) and its example.
"""
from fractions import Fraction as F
from math import comb, sqrt
import itertools
import random

fails = 0


def check(cond, msg):
    global fails
    if not cond:
        fails += 1
        print("FAIL:", msg)


# ---------------------------------------------------------------------------------------- (1)
n_b = 0
for mn in range(1, 60):
    m = 1 + F(mn, 7)                       # 1 < m < 9.5
    for un in range(0, 200):
        u = F(un, 23)                      # 0 <= u < 8.7
        lhs = max(m - u, 0) ** 2
        rhs = (m * m - 1) * max(1 - u * u, 0)
        check(lhs >= rhs, f"(b) pointwise, m={m}, u={u}")
        if u <= 1:
            check(lhs - rhs == (1 - m * u) ** 2, f"(b) difference, m={m}, u={u}")
        else:
            check(rhs == 0, f"(b) right side for u > 1, m={m}, u={u}")
        n_b += 1
n_ac = 0
for un in range(0, 400):
    u = F(un, 37)
    lhs = F(1, 2) * max(2 - u, 0) ** 2
    rhs = F(3, 2) - u
    check(lhs >= rhs, "(a) pointwise")
    if u <= 2:
        check(lhs - rhs == F(1, 2) * (u - 1) ** 2, "(a) difference")
    else:
        check(rhs < 0, "(a) right side negative for u > 2")
    for kn in range(1, 40):
        k = 1 + F(kn, 5)
        lhs = max(1 - u, 0) ** 2
        rhs = (1 - 1 / k) * (1 - k * u * u)
        check(lhs >= rhs, "(c) pointwise")
        if u <= 1:
            check(lhs - rhs == (1 - k * u) ** 2 / k, "(c) difference")
        else:
            check(rhs < 0, "(c) right side negative for u > 1")
        n_ac += 1
print("(1) printed proof of L4, pointwise inequalities, exact rational arithmetic")
print(f"    part (b): {n_b} pairs (m, u): inequality, difference (1 - m u)^2 for u <= 1, right side 0 for u > 1")
print(f"    parts (a) and (c): 400 values of u, {n_ac} pairs (kappa, u), with the stated differences")
for s in (1e-9, 1e-4, 0.01, 0.1, 0.25, 0.3, 1.0, 7.0):
    v = s + sqrt(s * s + 2 * s)
    m = 1 + v
    b = ((m - 1) ** 2 + 2 * m * m * s) / (m * m - 1)
    check(abs(b - v) <= 1e-12 * max(1, v), f"(b) bound at the stated m, sigma={s}")
    check(v <= 2 * sqrt(s) + 1e-15 if s <= 0.25 else 1 < 2 * sqrt(s), f"(b) 2 sqrt(sigma), sigma={s}")
print("    part (b): the bound at m = 1 + sigma + sqrt(sigma^2 + 2 sigma) and the bound 2 sqrt(sigma): 8 values of sigma")


# ---------------------------------------------------------------------------------------- (2)
def tv_coins(N, d):
    """Total variation between N answers of Bern(1/2 + d) and N answers of Bern(1/2 - d)."""
    p, q = 0.5 + d, 0.5 - d
    return 0.5 * sum(comb(N, k) * abs(p ** k * q ** (N - k) - q ** k * p ** (N - k)) for k in range(N + 1))


print("(2) the scaffold of N6(b): one input, L calls, b = 16 eps/sqrt(L)")
lo_h, hi_h, lo_t, hi_t = 9.0, 0.0, 9.0, 0.0
for L in (1, 4, 25, 100, 400):
    for eps in (1 / 64, 1 / 200):
        b = 16 * eps / sqrt(L)
        h1 = 1 - sqrt(1 - 4 * b * b)
        hL = 1 - (1 - 4 * b * b) ** (L / 2)
        t = tv_coins(L, b)
        check(hL <= L * h1 + 1e-15, "H2 of the run at most the sum")
        lo_h, hi_h = min(lo_h, hL / (L * h1)), max(hi_h, hL / (L * h1))
        lo_t, hi_t = min(lo_t, t / (b * sqrt(L))), max(hi_t, t / (b * sqrt(L)))
        print(f"    L = {L:3d}, eps = {eps:.5f}: sum of the single distances {L * h1:.5f}, distance of the run {hL:.5f},"
              f" ratio {hL / (L * h1):.4f}; TV of the run {t:.5f} = {t / (b * sqrt(L)):.3f} b sqrt(L); TV of one call {2 * b:.5f}")
print(f"    ratio of the distance of the run to the sum: between {lo_h:.4f} and {hi_h:.4f};"
      f" TV of the run: between {lo_t:.3f} and {hi_t:.3f} times b sqrt(L)")

# ---------------------------------------------------------------------------------------- (3)
n_all = n_low = 0
least_low, most_up, least_add = 9.0, 0.0, 1.0
for N in list(range(1, 60)) + [101, 201, 401, 801]:
    for i in range(1, 200):
        d = 0.5 * i / 200
        h1 = 1 - sqrt(1 - 4 * d * d)
        hN = 1 - (1 - 4 * d * d) ** (N / 2)
        t = tv_coins(N, d)
        check(2 * d * d - 1e-15 <= h1 <= 4 * d * d + 1e-15, "one call between 2 d^2 and 4 d^2")
        check(hN <= N * h1 + 1e-12, "N calls at most N times one call")
        check(t <= 2 * d * sqrt(2 * N) + 1e-12, "TV at most 2 d sqrt(2N)")
        most_up = max(most_up, t / (2 * d * sqrt(2 * N)))
        n_all += 1
        if N % 2 == 1 and N >= 3 and (N - 1) * d * d <= 0.25:
            check(t >= d * sqrt(N / 2) - 1e-12, "TV at least d sqrt(N/2)")
            least_low = min(least_low, t / (d * sqrt(N / 2)))
            n_low += 1
        if N * d * d <= 0.01:
            least_add = min(least_add, hN / (N * h1))
print("(3) two coins of bias +d and -d, N calls at one input (the parenthesis in Section 3.3)")
print(f"    {n_all} pairs (N, d): 2 d^2 <= H2 of one call <= 4 d^2; H2 of N calls <= N times that;"
      f" TV <= 2 d sqrt(2N) (largest ratio {most_up:.4f})")
print(f"    {n_low} pairs with N odd, N >= 3, (N - 1) d^2 <= 1/4: TV >= d sqrt(N/2) (least ratio {least_low:.4f})")
print(f"    where N d^2 <= 0.01: H2 of N calls is at least {least_add:.4f} times N times H2 of one call")

# ---------------------------------------------------------------------------------------- (4)
c = (1 / 7) * 0.5 * sqrt(3 / 64)
check(c >= 1 / 65, "delta sqrt(L)/65")
check((7 / 8) / (16 * 4225) >= 1 / 80000, "constant 8e4")
print("(4) Proposition 3.4")
print(f"    (1/7)(1/2) sqrt(3/64) = {c:.6f} >= 1/65 = {1 / 65:.6f};  (7/8)/(16*4225) = 1/{16 * 4225 * 8 / 7:.0f} >= 1/80000")

# ---------------------------------------------------------------------------------------- (5)
random.seed(5)


def run_laws(L, A, B):
    """A, B: history (tuple of answers) -> probability of the answer 1.  Run laws and sigma_A."""
    runs, sigma = {}, 0.0

    def rec(h, qa, qb):
        nonlocal sigma
        if len(h) == L:
            runs[h] = (qa, qb)
            return
        a, b = A[h], B[h]
        sigma += qa * (1 - sqrt(a * b) - sqrt((1 - a) * (1 - b)))
        rec(h + (1,), qa * a, qb * b)
        rec(h + (0,), qa * (1 - a), qb * (1 - b))

    rec((), 1.0, 1.0)
    return runs, sigma


def rnd():
    r = random.random()
    return 0.0 if r < 0.1 else 1.0 if r < 0.2 else random.random() ** random.choice((1, 3))


worst = 0.0
for trial in range(3000):
    L = random.randint(1, 5)
    hist = [h for j in range(L) for h in itertools.product((0, 1), repeat=j)]
    A = {h: rnd() for h in hist}
    B = {h: rnd() for h in hist}
    runs, sigma = run_laws(L, A, B)
    H2 = 1 - sum(sqrt(qa * qb) for qa, qb in runs.values())
    check(sigma <= 2 * L * H2 + 1e-12, "converse sigma_A <= 2 L H2")
    if H2 > 1e-12:
        worst = max(worst, sigma / (2 * L * H2))
print("(5) the converse after L4 (Proposition 2.5)")
print(f"    3000 random trees of at most 5 calls, two answers, both answerers see the history:"
      f" largest sigma_A/(2 L H2) = {worst:.4f}")
for L in (2, 10, 100):
    e = 1e-3
    H2 = 1 - sqrt(1 - e)
    sigma = H2 + e * (L - 1)
    check((L - 1) * H2 <= sigma <= 2 * L * H2, "example of Proposition 2.5")
    print(f"    the example at L = {L}, eps = {e}: sigma/H2 = {sigma / H2:.3f} (L - 1 = {L - 1}, 2L = {2 * L})")

print("failures:", fails)
