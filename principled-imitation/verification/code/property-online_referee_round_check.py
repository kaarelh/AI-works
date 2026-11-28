"""Second reader's check of the referee round, part property-online (Sections 8.4 and 8.5).

Independent of proofs/code/property-online_editor_referee.py: Rule NH is coded here from the proof
file's definition (slope = 1/2 c^N + 1/2 c^H, Lemma 1.4(c), (d)), the expected discrepancy of
Example 6.5a is computed by an exact dynamic programme over the rehearsal (not by enumerating
question sequences), and random games replace exhaustive ones.  Standard library only.

Run:  python3 property-online_referee_round_check.py > property-online_referee_round_check.out

Parts
  A  Example 6.5a: E Delta_n(B2) exactly for n up to 300; the conditional probability against
     1 - (n-1)q/2 (proof file) and 1 - n q/2 (note); the same with B2 alone in the family (no
     clash); the tie rule of Remark (1) with B1 unchanged.
  B  Remark 3.3a / Pr5: random games with a clash, long horizons; bounds (i) and (ii).
  C  Rule NH as printed in the note: slope has the sign of the book (all histories of length
     <= 10); the second part of the potential; the constant 1.39.
  D  Example 7.1 under Rule NH (ties to the least answer).
  E  Proposition 8.1 by brute force, with and without one further function g of weight 1/4.
  F  Arithmetic: Corollary 7.7(b) for kappa = 1 and kappa = K ln 2; the table of Section 9.13.
"""
import itertools
import math
import random
from fractions import Fraction


def G(v, s):
    return (v + 1) ** -0.5 * math.exp(s * s / (2.0 * (v + 1)))


def cN(s, v):
    return 0.5 * (G(v + 1, s + 1) - G(v + 1, s - 1))


def cH(hist):
    nz = [g for g in hist if g != 0]
    if not nz:
        return 0.0
    if all(g == nz[0] for g in nz):
        return nz[0] * 2.0 ** (len(nz) - 1)
    return 0.0


def slope_hist(hist):
    s = sum(hist)
    v = sum(1 for g in hist if g != 0)
    return 0.5 * cN(s, v) + 0.5 * cH(hist)


def uH(hist):
    nz = [g for g in hist if g != 0]
    if not nz:
        return 1.0
    if all(g == nz[0] for g in nz):
        return 2.0 ** (len(nz) - 1)
    return 0.0


class NH:
    """Rule NH on a finite family of set tests, histories kept explicitly."""

    def __init__(self, tests, weights, answers, tie=min):
        self.tests, self.w, self.answers, self.tie = tests, weights, answers, tie
        self.hist = [tuple() for _ in tests]

    def answer(self, x, tie=None):
        tie = tie or self.tie
        sl = [slope_hist(h) for h in self.hist]
        sc = {y: sum(w * c for B, w, c in zip(self.tests, self.w, sl) if (x, y) in B)
              for y in self.answers}
        m = min(sc.values())
        cands = [y for y in self.answers if sc[y] <= m + 1e-12 * (1 + abs(m))]
        return tie(cands)

    def update(self, x, a, y):
        self.hist = [h + (int((x, a) in B) - int((x, y) in B),)
                     for h, B in zip(self.hist, self.tests)]


print("Part A. Example 6.5a")


def dp_expected(n, q, tests, weights, f, bad, tie_by_q=None):
    """Exact E Delta_n(B2) = (1/n) sum_t q Pr[a_t(x2) = bad]: a dynamic programme over the
    rehearsal state (the histories of the tests), with exact probabilities."""
    dist = {tuple(tuple() for _ in tests): Fraction(1)}
    total = Fraction(0)
    for t in range(1, n + 1):
        new = {}
        for hist, pr in dist.items():
            r = NH(tests, weights, [0, 1])
            r.hist = list(hist)
            rule = {}
            for x in ("x1", "x2"):
                tie = tie_by_q[x] if tie_by_q else min
                rule[x] = r.answer(x, tie)
            if rule["x2"] == bad:
                total += pr * q
            for x, px in (("x1", 1 - q), ("x2", q)):
                r2 = NH(tests, weights, [0, 1])
                r2.hist = list(hist)
                r2.update(x, rule[x], f[x])
                key = tuple(r2.hist)
                # compress: only (S, V, sign) matter for the slopes
                key = tuple(compress(h) for h in key)
                new[key] = new.get(key, Fraction(0)) + pr * px
        dist = new
    return total / n


def compress(h):
    """A history with the same sum, count and purity, of minimal length."""
    s = sum(h)
    nz = [g for g in h if g != 0]
    v = len(nz)
    pure = (not nz) or all(g == nz[0] for g in nz)
    if pure:
        return tuple(nz)
    # impure: v increments, both signs, sum s; e.g. one of the minority sign first
    plus = (v + s) // 2
    minus = v - plus
    return tuple([-1] * minus + [1] * plus) if minus > 0 and plus > 0 else tuple(nz)


B1 = {("x1", 1), ("x2", 1)}
B2 = {("x2", 0)}
F = {"x1": 0, "x2": 1}
ok_all = True
rows = []
for weights in [(0.5, 0.5), (0.3, 0.1), (0.01, 0.9), (0.9, 2.0 ** -30)]:
    for q in (Fraction(1, 2), Fraction(1, 7), Fraction(1, 100), Fraction(1, 1000)):
        for n in (1, 3, 10, 40, 300):
            e = dp_expected(n, q, [B1, B2], weights, F, bad=0)
            c = (1 - (1 - q) ** n) / n
            ok_all &= (e == c)
            cond = e / q
            ok_all &= cond >= 1 - Fraction(n - 1) * q / 2
            ok_all &= cond >= 1 - Fraction(n) * q / 2
            if weights == (0.5, 0.5) and n in (40, 300):
                rows.append((n, q, float(e), float(cond), float(1 - (n - 1) * q / 2)))
print("   E Delta_n(B2) = (1-(1-q)^n)/n exactly, and Pr[break | x2 asked] >= 1-(n-1)q/2 >= 1-nq/2,")
print("   4 weight pairs x 4 values of q x n in {1,3,10,40,300}:", ok_all)
print("        n        q     E Delta_n(B2)   Pr[break | x2]   1-(n-1)q/2")
for n, q, e, c, b in rows:
    print(f"   {n:6d}  {str(q):>7}   {e:.6e}      {c:.6f}       {b:.6f}")

# B2 alone: no second property, no clash
same = True
for q in (Fraction(1, 7), Fraction(1, 100)):
    for n in (5, 40):
        e1 = dp_expected(n, q, [B2], (0.5,), F, bad=0)
        e2 = dp_expected(n, q, [B1, B2], (0.5, 0.5), F, bad=0)
        same &= (e1 == e2)
print("   with the family {B2} alone (no clash at x2) E Delta_n(B2) is the same:", same)

# Remark (1) of Example 6.5a, a tie rule that is neither least nor greatest: least at x1,
# greatest at x2; f(x2) := the answer the rule does not give at ties = 0; B2 := {(x2, 1)};
# B1 left as it is ("the answer is 1").
F_alt = {"x1": 0, "x2": 0}
B2_alt = {("x2", 1)}
clash = all((("x2", y) in B1) or (("x2", y) in B2_alt) for y in (0, 1))
e_alt = dp_expected(40, Fraction(1, 100), [B1, B2_alt], (0.5, 0.5), F_alt, bad=1,
                    tie_by_q={"x1": min, "x2": max})
print(f"   Remark (1), ties least at x1 and greatest at x2, B1 unchanged: every answer to x2 in"
      f" B1 or B2: {clash}; the human never enters B1 either: "
      f"{all(('x', F_alt[x]) not in B1 for x in F_alt)};")
print(f"      E Delta_40(B2) = {float(e_alt):.6e}, closed form"
      f" {float((1 - (1 - Fraction(1, 100)) ** 40) / 40):.6e}")

# the game (human answers every round): Remark 3.3a(d), one answer 1 at x1 after the clash
r = NH([B1, B2], (0.5, 0.5), [0, 1])
seq = ["x1", "x2", "x2", "x1", "x1", "x2", "x1"]
log = []
for x in seq:
    a = r.answer(x)
    log.append((x, a, F[x]))
    r.update(x, a, F[x])
print("   game play (question, imitator, human):", log)

print("Part B. Random games with a clash (Remark 3.3a, Pr5)")
rng = random.Random(7)
worst_i = 0.0
worst_ii = 0.0
games = 0
for game in range(300):
    nx, ny = rng.randint(2, 5), rng.randint(2, 4)
    X = list(range(nx))
    Y = list(range(ny))
    m = rng.randint(2, 6)
    tests = [set((x, y) for x in X for y in Y if rng.random() < 0.4) for _ in range(m)]
    # force a clash at question 0 between tests 0 and 1
    for y in Y:
        if (0, y) not in tests[0] and (0, y) not in tests[1]:
            tests[rng.randint(0, 1)].add((0, y))
    raw = [rng.random() ** 3 + 1e-6 for _ in range(m)]
    tot = sum(raw) * rng.uniform(1.0, 1.5)
    weights = [w / tot for w in raw]
    kept = rng.randint(0, 1)           # the human never enters this test
    r = NH(tests, weights, Y, tie=rng.choice([min, max]))
    for t in range(rng.choice([50, 200, 400])):
        x = rng.choice(X)
        a = r.answer(x)
        allowed = [y for y in Y if (x, y) not in tests[kept]]
        if not allowed:
            break
        # adversarial-ish human: often the answer that differs from the imitator's
        diff = [y for y in allowed if y != a]
        y = rng.choice(diff) if diff and rng.random() < 0.7 else rng.choice(allowed)
        r.update(x, a, y)
    for k, h in enumerate(r.hist):
        s = sum(h)
        v = sum(1 for g in h if g != 0)
        lam = math.log(1 / weights[k])
        worst_i = max(worst_i, s * s / ((v + 1) * (2 * lam + 1.39 + math.log(v + 1))))
        nz = [g for g in h if g != 0]
        if nz and all(g == nz[0] for g in nz):
            worst_ii = max(worst_ii, v / (math.log2(1 / weights[k]) + 2))
        if k == kept:
            assert all(g >= 0 for g in h)
    games += 1
print(f"   {games} games: largest S^2/(right side of (i)) = {worst_i:.3f};"
      f" largest V/(log2(1/pi)+2) over pure histories = {worst_ii:.3f} (both must be <= 1)")

print("Part C. Rule NH as printed")
sign_ok = True
for L in range(0, 11):
    for h in itertools.product((-1, 0, 1), repeat=L):
        s = sum(h)
        v = sum(1 for g in h if g != 0)
        nz = [g for g in h if g != 0]
        sigma = nz[0] if nz and all(g == nz[0] for g in nz) else 0
        printed = 0.25 * (G(v + 1, s + 1) - G(v + 1, s - 1)) + (sigma * 2.0 ** (v - 2) if sigma else 0)
        if abs(printed - slope_hist(h)) > 1e-9 * (1 + abs(printed)):
            sign_ok = False
        if (printed > 1e-15) - (printed < -1e-15) != (s > 0) - (s < 0):
            sign_ok = False
print("   printed slope = 1/2 c^N + 1/2 c^H, and it has the sign of the book, on all",
      sum(3 ** L for L in range(11)), "histories of length <= 10:", sign_ok)
print("   1/2 u^H along +1,+1,...:", [0.5 * uH((1,) * k) for k in range(7)],
      "; after a change of sign:", 0.5 * uH((1, 1, -1)))
print(f"   2 ln 2 = {2 * math.log(2):.5f} <= 1.39: {2 * math.log(2) <= 1.39};"
      " (1/2) 2^(V-1) <= 1/pi  <=>  V <= log2(1/pi) + 2")

print("Part D. Example 7.1 under Rule NH, ties to the least answer")
r = NH([set((x, 1) for x in range(1, 1001))], (1.0,), [0, 1])
ans, books, wrong = [], [], 0
for x in range(1, 1001):
    a = r.answer(x)
    ans.append(a)
    wrong += int(a != x % 2)
    r.update(x, a, x % 2)
    books.append(sum(r.hist[0]))
print(f"   n = 1000: answers alternate 0,1,0,1,...: {ans == [t % 2 == 0 and 1 or 0 for t in range(1, 1001)] or ans[:6]};"
      f" max |S| = {max(abs(b) for b in books)}; wrong in {wrong} of 1000 rounds")

print("Part E. Proposition 8.1 by brute force")


def mixture_bad(N, A, p, K, asked, new, f, extra=None):
    """Posterior probability of the bad answer 0 at the question `new` after the human f has
    answered the questions in `asked`; class: f (weight 2^-K), all memorisers (total 1/2),
    and optionally extra = (g, weight)."""
    num = Fraction(0)
    den = Fraction(0)
    hyps = [(f, Fraction(1, 2 ** K))]
    if extra:
        hyps.append(extra)
    for D in itertools.chain.from_iterable(itertools.combinations(range(N), d) for d in range(N + 1)):
        for tab in itertools.product(range(1, A + 1), repeat=len(D)):
            w = Fraction(1, 2) * p ** len(D) * (1 - p) ** (N - len(D)) * Fraction(1, A) ** len(D)
            h = {x: 0 for x in range(N)}
            h.update(dict(zip(D, tab)))
            hyps.append((h, w))
    for h, w in hyps:
        if all(h[x] == f[x] for x in asked):
            den += w
            if h[new] == 0:
                num += w
    return num / den


N, A, p, K = 5, 2, Fraction(1, 4), 7     # p/A = 1/8, k* = floor((K-1)/3) = 2
f = {x: 1 for x in range(N)}
kstar = (K - 1) // 3
g = dict(f)
g[N - 1] = 2                              # differs from f at the unasked question x* = N-1
for k in range(0, 3):
    asked = list(range(k))
    new = k
    b0 = mixture_bad(N, A, p, K, asked, new, f)
    mu = Fraction(1, 2) * (p / A) ** k / (Fraction(1, 2) * (p / A) ** k + Fraction(1, 2 ** K))
    b1 = mixture_bad(N, A, p, K, asked, new, f, extra=(g, Fraction(1, 4)))
    formula = (1 - p) * Fraction(1, 2) * (p / A) ** k / (Fraction(1, 2) * (p / A) ** k + Fraction(1, 2 ** K) + Fraction(1, 4))
    print(f"   k = {k} (k* = {kstar}): without g {float(b0):.5f} = (1-p)mu_k {float((1 - p) * mu):.5f}"
          f" [{b0 == (1 - p) * mu}], >= (1-p)/2 = {float((1 - p) / 2):.5f}: {b0 >= (1 - p) / 2};"
          f"  with g {float(b1):.5f} = editor's formula [{b1 == formula}], < (1-p)/5 = {float((1 - p) / 5):.5f}"
          f" (the editor's claim is for k = 1): {b1 < (1 - p) / 5}; < (1-p)/2: {b1 < (1 - p) / 2}")
print(f"   class weights with g: 2^-K + 1/2 + 1/4 = {float(Fraction(1, 2 ** K) + Fraction(3, 4)):.4f} <= 1")

print("Part F. Arithmetic")
mx = max(n * math.sinh(1 / math.sqrt(n)) ** 2 for n in range(1, 200001))
print(f"   max over n <= 2e5 of n sinh^2(1/sqrt n) = {mx:.5f} (< 1.39: {mx < 1.39}; sinh(1)^2 = {math.sinh(1) ** 2:.5f})")
for K in (10, 1000):
    k1 = (2 * K * math.log(2) + 1.39, K * math.log(2))
    kk = K * math.log(2)
    print(f"   K = {K}: kappa = 1: divergence bound {k1[0]:.2f} = 2 x {k1[1]:.2f} + 1.39, test term K ln2/kappa = {kk:.2f};"
          f" kappa = K ln 2: test term 1, divergence bound {2 * kk + 1.39 * kk ** 2:.1f} (K^2 (ln 2)^2 x 1.39 = {1.39 * kk ** 2:.1f})")
print("   table of Section 9.13 recomputed:")
for n, q in ((1000, 1e-2), (1000, 1e-3), (1000, 1e-4), (10000, 1e-5), (100000, 1e-7)):
    pb = -math.expm1(n * math.log1p(-q)) / n
    print(f"     n = {n:6d}, q = {q:.0e}: {pb:.3e}, conditional {pb / q:.4f}, 1-(n-1)q/2 = {1 - (n - 1) * q / 2:.4f},"
          f" 1-nq/2 = {1 - n * q / 2:.4f}")
print(f"   n = 200, q = 0.002: (1-(1-q)^n)/(nq) = {(1 - 0.998 ** 200) / 0.4:.4f}")
print(f"   Examples 2.3/2.5: log2(1/(1/(2n))) + 2 = log2 n + 3, e.g. n = 1024: {math.log2(2 * 1024) + 2}")
