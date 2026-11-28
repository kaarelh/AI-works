"""Part one-mind: checks of the editor who decided the findings of the second reader of the referee round
(verification/one-mind-referee-round.md).  Record: proofs/one-mind.md, Section 10.5, "Second reader".

Exact arithmetic (fractions) and enumeration.  The random generator only draws the codebooks and the
answers of D2.  The script shares no code with the earlier scripts.  Run time: under one second.

D1 (finding 4)  Example 3.1 by Bayes' rule over all functions of N questions.
     With distinct asked questions the posterior weight of the human is exactly 1/2.  The human alone has
     the largest posterior weight if some question was not asked, and shares it with the one function that
     fits if every question was asked.  With one question asked twice the weight is not 1/2 in general.
D2 (finding 4)  Example 3.6 at small sizes, by listing the class: whenever some function of the codebook
     fits the answers (distinct questions), a function has the largest posterior weight under w; under w^2
     the human has it (n >= 4).
D3 (findings 3 and 6; the new sentence of Section 9, item 2, of the proof file)  Class A of Definition 4.1,
     the run of one trap.  (i) The law of Proposition 4.2(a) by enumeration of all top-level inputs.
     (ii) E[unfaithful calls] <= L * Pr[run unfaithful], the ratio of the two sides, and the probability of
     at least L/4 unfaithful calls given an unfaithful run.  (iii) E[unfaithful calls] >=
     ((L+1)/2) * Pr[run unfaithful] (Chebyshev's sum inequality).  (iv) After n = N rounds, with
     E[k/(N+k)] >= 0.165 from the proof of Proposition 4.2(c): the draw's expected number of unfaithful
     calls against the committee's bound L ln 2 / n (R1 with K = 1).
D4 (finding 5)  Example 3.1: a final posterior draw is a function with probability 1/2 (distinct questions),
     so "with probability >= 1 - 2 delta, TV < b", with b below the distance of a function, is contradicted
     exactly when 2 delta < 1/2.
D5 (finding 7)  The least n/K at which each bound of Section 5.1 that contains K is below 1, and the bounds
     of R1 and R4 at K = 1e9, L = 1, n = 2e9 (a row of the table of Section 9.1 of the note).
"""
from fractions import Fraction as F
from itertools import product
from math import ceil, log, exp
import random

fails = 0


def check(cond, msg):
    global fails
    if not cond:
        fails += 1
        print("   FAILED:", msg)


# ---------------------------------------------------------------- D1
print("D1. Example 3.1 by Bayes' rule over all functions")


def ex31(N, eps, data):
    """data: list of (question, answer).  Returns (posterior weight of the human, w(P)*P(D),
    list of w(g)*g(D) over all functions g)."""
    def P(y):
        return 1 - eps if y == 1 else eps
    joint_P = F(1, 2)
    for z, y in data:
        joint_P *= P(y)
    joint_fun = []
    for g in product((0, 1), repeat=N):
        w = F(1, 2)
        for z in range(N):
            w *= P(g[z])
        fits = all(g[z] == y for z, y in data)
        joint_fun.append(w if fits else F(0))
    return joint_P / (joint_P + sum(joint_fun)), joint_P, joint_fun


cases = fresh = full = 0
for N in (2, 3, 4, 5):
    for eps in (F(1, 10), F(1, 4), F(1, 3), F(1, 2)):
        for k in range(N + 1):                       # the questions 0, ..., k-1 were asked once each
            for ys in product((0, 1), repeat=k):
                post, jP, jf = ex31(N, eps, list(zip(range(k), ys)))
                cases += 1
                check(post == F(1, 2), f"posterior weight {post} at N={N}, eps={eps}, answers={ys}")
                if k < N:
                    fresh += 1
                    check(jP > max(jf), "the human is not the only maximiser although a question is fresh")
                else:
                    full += 1
                    check(jP == max(jf) and sum(1 for w in jf if w == jP) == 1, "no tie with exactly one function")
print(f"   {cases} lists of answers to distinct questions (N = 2..5, eps = 1/10, 1/4, 1/3, 1/2): posterior weight of the human = 1/2 in all")
print(f"   {fresh} lists that leave a question unasked: the human alone has the largest posterior weight")
print(f"   {full} lists with every question asked: the human shares the largest weight with exactly one function")
post, _, _ = ex31(4, F(1, 10), [(0, 0), (0, 0)])
print(f"   one question asked twice and answered 0, 0 (eps = 1/10, N = 4): posterior weight of the human = {post}")
check(post == F(1, 11), "repeated question, same answer")
post, _, _ = ex31(4, F(1, 10), [(0, 0), (0, 1)])
print(f"   one question asked twice and answered 0, 1: posterior weight of the human = {post}")
check(post == 1, "two different answers refute every function")

# ---------------------------------------------------------------- D2
print("D2. Example 3.6 (codebook class) at small sizes, the class listed")
rng = random.Random(7)
pairs = fits_some = 0
for (n, K) in ((4, 2), (4, 3), (5, 2), (5, 4), (6, 3)):
    m = n + K - 2
    wP = F(1, 2 ** K)
    wf = (1 - wP) / 2 ** m
    for trial in range(40):
        Nz = n + 3
        book = [tuple(rng.randint(0, 1) for _ in range(Nz)) for _ in range(2 ** m)]
        zs = rng.sample(range(Nz), n)
        ys = [rng.randint(0, 1) for _ in range(n)]
        lik = [1 if all(s[z] == y for z, y in zip(zs, ys)) else 0 for s in book]
        pairs += 1
        best_fun_w = max(wf * l for l in lik)
        best_fun_w2 = max(wf ** 2 * l for l in lik)
        humanP = F(1, 2 ** n)
        if any(lik):
            fits_some += 1
            check(best_fun_w > wP * humanP, f"under w the human keeps the largest weight (n={n}, K={K})")
        else:
            check(best_fun_w == 0, "no function fits")
        check(wP ** 2 * humanP > best_fun_w2, f"under w^2 a function has the largest weight (n={n}, K={K})")
print(f"   {pairs} random pairs of a codebook and answers to distinct questions, (n, K) = (4,2), (4,3), (5,2), (5,4), (6,3)")
print(f"   in {fits_some} of them some function fits, and then a function has the largest posterior weight under w")
print(f"   under w^2 the human has the largest weight in all {pairs}")
print(f"   K = 4: 1 - exp(-2^(K-2)) = {1 - exp(-4):.5f};  K = 2: weights 1/4 and 3/2^(n+2), 2^n functions (the weights of Zhang's example)")
check(F(3, 4) / 2 ** 5 == F(3, 2 ** 7), "weights at K = 2, n = 5")

# ---------------------------------------------------------------- D3
print("D3. Class A: the run of one trap, and of one posterior draw")
# (i) the law of Proposition 4.2(a), by enumeration of all top-level inputs
enum_cases = 0
for N in (2, 3, 4):
    for L in (1, 2, 3, 4, 5):
        counts = {}
        a = 1                                         # the trap g_1; by symmetry any trap
        for z in product(range(1, N + 1), repeat=L):
            flag = 0
            c = 0
            for j in range(L):
                ans = 1 if ((flag == 0 and z[j] == a) or flag == a) else 0
                if ans == 1:
                    c += 1                            # the human g_0 answers 0 everywhere
                    if flag == 0:
                        flag = z[j]
            counts[c] = counts.get(c, 0) + 1
        tot = N ** L
        for i in range(1, L + 1):
            enum_cases += 1
            check(F(counts.get(L - i + 1, 0), tot) == (1 - F(1, N)) ** (i - 1) * F(1, N),
                  f"law of C at N={N}, L={L}, i={i}")
        check(F(counts.get(0, 0), tot) == (1 - F(1, N)) ** L, "C = 0")
print(f"   (i) Pr[C = L - i + 1] = (1 - 1/N)^(i-1)/N for a trap's run: {enum_cases} cases (N = 2..4, L = 1..5), all top-level inputs listed")
# (ii) trivial bound and its ratio; a quarter or more
lo, hi, cond = None, None, None
for N in (100, 144, 400, 900, 1600):
    for L in range(1, int(N ** 0.5) + 1):
        qs = [(1 - F(1, N)) ** (i - 1) * F(1, N) for i in range(1, L + 1)]
        pr_unf = sum(qs)
        e_calls = sum((L - i + 1) * qs[i - 1] for i in range(1, L + 1))
        c = ceil(F(L, 4))
        pr_quarter = sum(qs[: L - c + 1])
        check(e_calls <= L * pr_unf, "trivial bound")
        r = e_calls / (L * pr_unf)
        lo = r if lo is None else min(lo, r)
        hi = r if hi is None else max(hi, r)
        q = pr_quarter / pr_unf
        cond = q if cond is None else min(cond, q)
print(f"   (ii) N = 100..1600, L <= sqrt(N): E[unfaithful calls] / (L * Pr[run unfaithful]) between {float(lo):.4f} and {float(hi):.4f};")
print(f"        Pr[at least L/4 unfaithful calls | run unfaithful] >= {float(cond):.4f}")
# (iii) Chebyshev's sum inequality
bad = pairs3 = 0
for N in (2, 3, 5, 10, 50, 100, 400, 1600):
    for L in list(range(1, 41)) + [60, 100]:
        qs = [(1 - F(1, N)) ** (i - 1) * F(1, N) for i in range(1, L + 1)]
        pairs3 += 1
        if sum((L - i + 1) * qs[i - 1] for i in range(1, L + 1)) < F(L + 1, 2) * sum(qs):
            bad += 1
check(bad == 0, "E[C] >= ((L+1)/2) Pr[C >= 1]")
print(f"   (iii) E[unfaithful calls] >= ((L+1)/2) * Pr[run unfaithful] in all {pairs3} pairs (N from 2 to 1600, L up to 100)")
# (iv) after n = N rounds
for (n, L) in ((100, 10), (400, 20), (1600, 40)):
    N = n
    e_calls = F(165, 1000) * sum((L - i + 1) * (1 - F(1, N)) ** (i - 1) * F(1, N) for i in range(1, L + 1))
    check(e_calls * n > F(8, 100) * L * L, "more than 0.08 L^2/n")
    print(f"   (iv) n = N = {n}, L = {L}: the draw's run has E[unfaithful calls] >= {float(e_calls):.5f} = {float(e_calls) * n / L ** 2:.4f} L^2/n;"
          f" the committee's at most L ln 2/n = {L * log(2) / n:.5f}")

# ---------------------------------------------------------------- D4
print("D4. Example 3.1: a final posterior draw is a function with probability 1/2 (distinct questions)")
for eps in (F(1, 10), F(1, 2)):
    d = 1 - (1 - eps) ** 3
    print(f"   eps = {eps}: the distance is at least {float(d):.4f} with probability 1/2; 'with probability >= 1 - 2 delta, TV < b' with b below it fails iff 2 delta < 1/2")

# ---------------------------------------------------------------- D5
print("D5. Least n/K at which a bound is below 1 (delta = 0.1, theta = 1/4, K = 1e9)")
K = 1e9
for L in (1, 10):
    r1 = L * log(2)                                   # L K ln2 / n < 1
    r2 = 2 * L * log(2)                               # sqrt(2 L K ln2 / n) < 1
    r3 = log(2) / 0.25                                # K ln2 / (theta n) < 1
    r4 = 2 * L * L / (L + 1) * log(2)
    r6b = 2 * L * (K * log(2) + log(10)) / K
    r6c = L * (56 * K * log(2) + 80 * log(10)) / K
    print(f"   L = {L}: R1 {r1:.2f}, R2 {r2:.2f}, R3 {r3:.2f}, R4 {r4:.2f}, R6(b) {r6b:.2f}, R6(c) {r6c:.1f}")
    check(min(r1, r2, r3, r4, r6b, r6c) >= log(2) - 1e-12, "every bound needs n >= K ln 2")
n = 2e9
print(f"   K = 1e9, L = 1, n = 2e9: the bound of R1 is {K * log(2) / n:.3f} and that of R4 is {2 * K * log(2) / (2 * n):.3f}")

print()
print("FAILED CHECKS:", fails)
