"""Second reader of the referee round, part property-batch: independent numerical checks.

Run from the project folder:
    python3 verification/code/property-batch_referee_round_check.py > verification/code/property-batch_referee_round_check.out
No input files; fixed seeds; well under a minute; a few MB of memory.

Written without reusing proofs/code/property-batch_referee_round.py (it was read only after this script
was planned; no function is copied).  Each block names the sentence of research/sections/property-batch.md
(assembled Sections 8.1 to 8.7) that it tests.

 (1) Section 8.2, Pr3: 2 e^(-N a(B)) = pi(B) delta, and exact coverage of the divergence form for one test.
 (2) Section 8.2, the objection paragraph / Remark 5.5(c): the largest Q'(B1) + Q'(B2) over matching laws,
     against a(B1) + a(B2); and, exactly, that the human system rarely has both tests unseen while Q(E) is
     above a(B1) + a(B2).
 (3) Section 8.2 / Remark 5.5(a): Pr[Q' matching] >= 1 - delta - N q, exactly, on a small scaffold of my own
     (two calls, the second input depends on the first answer), with several deviating imitators.
 (4) Section 8.2, the coin bullet: fraction of functions f with every test within sqrt((Lambda + ln(2/delta))/(2u)),
     exactly over all f; and the clause "matching with probability at least 1 - delta - N^2/(2u)" by simulation.
 (5) Section 8.3: r(nu) = sqrt(a/2) for a test of weight w(nu); 2 r(nu) is the term of Pr4; where the right side
     of Pr4 can be below 1; 2 K ln 2 for K = 1e9.
 (6) Section 8.6, Pr2(a): Theorem 4.2 and Corollary 4.3 on random finite classes closed under redrawing.
 (7) Section 8.6, Pr2(b): the formula, by brute-force enumeration of the memoriser class (exact rationals),
     with repeated inputs; the threshold 0.51; the closed class with weights (C_R - 1) : 1.
 (8) Section 8.6, Pr2(c): the bound of Theorem 4.11(B3) over a grid of l and d.
 (9) Section 8.7, Pr7(a): exact fraction of functions F whose test frequencies leave the printed band.
(10) Section 8.7, Pr7(b): exact total variation of m answers to one input (and to two inputs) against m^2/(2s).
(11) Section 8.7, the certificate of Proposition 6.4: coverage by simulation, and the rate sqrt(q) m^(-1/4).
"""
import itertools
import math
import random
from fractions import Fraction as Fr


def kl(p, q):
    def t(a, b):
        if a == 0:
            return 0.0
        if b == 0:
            return math.inf
        return a * math.log(a / b)
    return t(p, q) + t(1 - p, 1 - q)


def kl_ok_exact(k, N, q, pi, delta):
    """kl(k/N || q) <= ln(2/(pi delta))/N, decided in rationals:  exp(N kl) <= 2/(pi delta)."""
    q = Fr(q)
    if q == 0:
        return k == 0
    if q == 1:
        return k == N
    v = Fr(1)
    if k:
        v *= (Fr(k, N) / q) ** k
    if N - k:
        v *= (Fr(N - k, N) / (1 - q)) ** (N - k)
    return v <= Fr(2) / (Fr(pi) * Fr(delta))


print("(1) Pr3: the identity and exact coverage for one test")
for N, pi, delta in ((10, 0.5, 0.05), (100, 2 ** -20, 0.1), (1000, 0.25, 0.01)):
    a = (math.log(1 / pi) + math.log(2 / delta)) / N
    print("    N = %4d, pi = %.3g, delta = %.2f: 2 e^(-N a) = %.6g, pi delta = %.6g" % (N, pi, delta, 2 * math.exp(-N * a), pi * delta))
worst = 0.0
for N in (5, 20, 60):
    for q in [i / 40 for i in range(1, 40)]:
        for pi in (1.0, 0.5, 0.1):
            delta = 0.1
            a = (math.log(1 / pi) + math.log(2 / delta)) / N
            fail = sum(math.comb(N, k) * q ** k * (1 - q) ** (N - k) for k in range(N + 1) if kl(k / N, q) > a)
            worst = max(worst, fail / (pi * delta))
print("    largest exact failure probability / (pi delta) over N in {5, 20, 60}, 39 values of q, pi in {1, 1/2, 1/10}: %.4f (must be <= 1)" % worst)

# ---------------------------------------------------------------------------------------------------
print()
print("(2) Remark 5.5(c), as used in Section 8.2: two unseen tests B1, B2 with E inside their union")
for N, delta, p1, p2 in ((50, 0.05, 0.5, 0.5), (1000, 0.05, 0.25, 0.25), (3835, 0.05, 2 ** -20, 2 ** -20), (20, 0.5, 0.5, 0.125)):
    a1 = math.log(2 / (p1 * delta)) / N
    a2 = math.log(2 / (p2 * delta)) / N
    # largest q with kl(0||q) <= a is 1 - e^(-a); for disjoint B1, B2 a matching law can put this much on each
    m1, m2 = 1 - math.exp(-a1), 1 - math.exp(-a2)
    ok1 = kl(0, m1) <= a1 + 1e-12 and kl(0, m1 + 1e-9) > a1
    print("    N = %4d, delta = %.2f, weights %.3g, %.3g: sup of Q'(B1) + Q'(B2) over matching laws = %.6f < a(B1) + a(B2) = %.6f: %s; boundary exact: %s"
          % (N, delta, p1, p2, m1 + m2, a1 + a2, m1 + m2 < a1 + a2, ok1))
# the human system: Pr[neither test occurred in N runs and Q(E) > a(B1) + a(B2)] must be at most delta
worst = 0.0
for N in (5, 10, 40, 200):
    for delta in (0.05, 0.2, 0.5):
        for p1, p2 in ((0.5, 0.5), (0.25, 0.5), (0.01, 0.01)):
            a1 = math.log(2 / (p1 * delta)) / N
            a2 = math.log(2 / (p2 * delta)) / N
            for s in [i / 200 for i in range(1, 200)]:      # s = Q(B1 u B2) >= Q(E); worst case Q(E) = s
                if s > a1 + a2:
                    worst = max(worst, (1 - s) ** N / delta)
print("    human system: largest Pr[B1, B2 both unseen] / delta over laws with Q(E) > a(B1) + a(B2): %.3g (must be <= 1)" % worst)

# ---------------------------------------------------------------------------------------------------
print()
print("(3) Remark 5.5(a), as used in Section 8.2: an imitator that answers as the human until the first input of the")
print("    rare kind, and in any way from then on, is matching with probability at least 1 - delta - N q (exact).")
# Scaffold: z in {0,1,2,3} uniform; call 1 at input z; call 2 at input 10 (rare kind) if z = 3 and answer 1,
# else at input 4 + answer.  Answers in {0,1}.  A run is (z, y1, y2).
H1 = {0: Fr(1, 3), 1: Fr(1, 2), 2: Fr(2, 3), 3: Fr(1, 5), 4: Fr(1, 4), 5: Fr(3, 4), 10: Fr(1, 2)}


def law(p_at_rare):
    L = {}
    for z in range(4):
        for y1 in (0, 1):
            w = Fr(1, 4) * (H1[z] if y1 else 1 - H1[z])
            x2 = 10 if (z == 3 and y1 == 1) else 4 + y1
            p2 = p_at_rare if x2 == 10 else H1[x2]
            for y2 in (0, 1):
                L[(z, y1, y2)] = w * (p2 if y2 else 1 - p2)
    return L


Qh = law(H1[10])
runs = sorted(Qh)
E = [r for r in runs if r[0] == 3 and r[1] == 1]
q = sum(Qh[r] for r in E)
fam = [
    ([r for r in runs if r[2] == 1], Fr(1, 4)),
    ([r for r in runs if r[1] == r[2]], Fr(1, 4)),
    ([r for r in runs if r in E and r[2] == 0], Fr(1, 8)),
    ([r for r in runs if r in E and r[2] == 1], Fr(1, 8)),
    ([r for r in runs if r[0] == 3], Fr(1, 8)),
]


def compositions(n, k):
    if k == 1:
        yield (n,)
        return
    for f in range(n + 1):
        for rest in compositions(n - f, k - 1):
            yield (f,) + rest


def multinom(c):
    n, v = sum(c), 1
    for k in c:
        v *= math.comb(n, k)
        n -= k
    return v


def p_matching(Q, Qp, N, delta):
    tot = Fr(0)
    qv = [Q[r] for r in runs]
    for c in compositions(N, len(runs)):
        pr = Fr(multinom(c))
        zero = False
        for qq, k in zip(qv, c):
            if k:
                if qq == 0:
                    zero = True
                    break
                pr *= qq ** k
        if zero:
            continue
        ok = True
        for B, pi in fam:
            k = sum(c[runs.index(r)] for r in B)
            if not kl_ok_exact(k, N, sum(Qp[r] for r in B), pi, delta):
                ok = False
                break
        if ok:
            tot += pr
    return tot


print("    q = Q(E) = %s" % q)
allok = True
for p_rare in (Fr(0), Fr(1), Fr(1, 10)):
    Qi = law(p_rare)
    agree = all(Qi[r] == Qh[r] for r in runs if r not in E)
    for N, delta in ((2, Fr(1, 10)), (3, Fr(1, 10)), (4, Fr(1, 5))):
        pm = p_matching(Qh, Qi, N, delta)
        b = 1 - delta - N * q
        allok &= agree and pm >= b
        print("    imitator answers 1 at the rare input with probability %-4s: laws agree outside E: %s; N = %d, delta = %-4s: Pr[matching] = %.5f >= %.5f: %s"
              % (p_rare, agree, N, delta, float(pm), float(b), pm >= b))
print("    all rows hold: %s" % allok)

# ---------------------------------------------------------------------------------------------------
print()
print("(4) Section 8.2, the coin bullet")
u = 10
delta = 0.1
tests = []
for t in range(u):                                           # "the input is t and the answer is 1"
    tests.append(({(t, 1)}, 1 / 40))
tests.append(({(x, 1) for x in range(u)}, 1 / 4))             # "the answer is 1"
tests.append(({(x, x % 2) for x in range(u)}, 1 / 4))        # "the answer is the parity of the input"
tests.append(({(x, 0) for x in range(u // 2)} | {(x, 1) for x in range(u // 2, u)}, 1 / 4))
assert sum(p for _, p in tests) <= 1
bad = 0
for f in itertools.product((0, 1), repeat=u):
    out = False
    for B, pi in tests:
        qf = sum(1 for x in range(u) if (x, f[x]) in B) / u
        qc = len(B) / (2 * u)
        if abs(qf - qc) > math.sqrt((math.log(1 / pi) + math.log(2 / delta)) / (2 * u)) + 1e-12:
            out = True
            break
    bad += out
print("    u = %d, delta = %.2f, %d tests: fraction of the 2^u functions outside the band = %.4f (must be <= delta)" % (u, delta, len(tests), bad / 2 ** u))
rng = random.Random(1)
for u, N, delta in ((200, 6, 0.05), (60, 5, 0.1)):
    fam2 = [(lambda x, y: y == 1, 0.25), (lambda x, y: y == x % 2, 0.25), (lambda x, y: x < u // 3 and y == 0, 0.25)]
    for t in range(4):
        fam2.append(((lambda t: (lambda x, y: x == t))(t), 0.05))
    coin = [sum(0.5 for x in range(u) for y in (0, 1) if B(x, y)) / u for B, _ in fam2]
    trials, good = 20000, 0
    for _ in range(trials):
        f = [rng.randint(0, 1) for _ in range(u)]
        xs = [rng.randrange(u) for _ in range(N)]
        ok = True
        for (B, pi), qc in zip(fam2, coin):
            k = sum(1 for x in xs if B(x, f[x]))
            if kl(k / N, qc) > math.log(2 / (pi * delta)) / N:
                ok = False
                break
        good += ok
    print("    u = %d, N = %d, delta = %.2f: Pr[the coin is matching] ~ %.4f (20000 draws of f and the runs) >= 1 - delta - N^2/(2u) = %.4f"
          % (u, N, delta, good / trials, 1 - delta - N * N / (2 * u)))

# ---------------------------------------------------------------------------------------------------
print()
print("(5) Section 8.3")
for K, N, delta in ((20, 100, 0.05), (1000, 5000, 0.01)):
    a = (K * math.log(2) + math.log(2 / delta)) / N
    r = math.sqrt((K * math.log(2) + math.log(2 / delta)) / (2 * N))
    print("    K_nu = %d, N = %d, delta = %.2f: r(nu) = %.6f, sqrt(a/2) = %.6f; 2 r(nu) = %.6f, sqrt((2K ln2 + 2 ln(2/delta))/N) = %.6f"
          % (K, N, delta, r, math.sqrt(a / 2), 2 * r, math.sqrt((2 * K * math.log(2) + 2 * math.log(2 / delta)) / N)))
viol = 0
cnt = 0
for tv in [i / 60 for i in range(0, 31)]:
    for K in (1, 10, 100):
        for N in (1, 10, 100, 1000, 10000):
            for delta in (0.01, 0.1, 0.5):
                rhs = 3 * tv + math.sqrt((2 * K * math.log(2) + 2 * math.log(2 / delta)) / N)
                cnt += 1
                if rhs < 1 and not (tv < 1 / 3 and N > 2 * K * math.log(2)):
                    viol += 1
print("    grid of %d (TV, K_nu, N, delta): right side of Pr4 below 1 without TV < 1/3 and N > 2 K_nu ln 2: %d cases (must be 0)" % (cnt, viol))
print("    2 K ln 2 for K = 1e9: %.4g runs" % (2e9 * math.log(2)))

# ---------------------------------------------------------------------------------------------------
print()
print("(6) Section 8.6, Pr2(a): Theorem 4.2 and Corollary 4.3 on random closed classes")
rng = random.Random(5)
X = [0, 1, 2]
Y = [0, 1, 2]
Rset = {(x, y) for x in X for y in Y if y != (x % 3)}           # the answer x mod 3 violates R
worst_mean, worst_seen, worst_floor = 0.0, 0.0, 0.0
for trial in range(300):
    C = rng.choice([1.5, 2.0, 5.0, 17.0])
    base = []
    for i in range(rng.randint(2, 6)):
        nu = {}
        for x in X:
            raw = [rng.random() for _ in Y] + [rng.random() * rng.choice([0, 0.5])]   # last: no answer
            s = sum(raw)
            nu[x] = [v / s for v in raw[:3]]
        base.append(nu)
    ws = [rng.random() for _ in base]
    s = sum(ws)
    ws = [w / s for w in ws]
    hyps, wts = [], []
    for nu, w in zip(base, ws):
        cond = {}
        for x in X:
            v = sum(nu[x][y] for y in Y if (x, y) not in Rset)
            cond[x] = [0.0] * 3 if v >= 1 else [nu[x][y] / (1 - v) if (x, y) in Rset else 0.0 for y in Y]
        hyps += [nu, cond]
        wts += [w * (C - 1) / C, w / C]                       # preimages of cond: nu and cond, together C times w/C
    n = rng.randint(1, 6)
    data = []
    for _ in range(n):
        x = rng.choice(X)
        y = rng.choice([y for y in Y if (x, y) in Rset])
        data.append((x, y))
    lik = [math.prod(h[x][y] for x, y in data) for h in hyps]
    M = sum(w * l for w, l in zip(wts, lik))
    if M == 0:
        continue
    post = [w * l / M for w, l in zip(wts, lik)]

    def v(h, x):
        return sum(h[x][y] for y in Y if (x, y) not in Rset)

    mean_inv = sum(p / math.prod(1 - v(h, x) for x, _ in data) for p, h in zip(post, hyps) if p > 0)
    seen = sum(sum(p * v(h, x) for p, h in zip(post, hyps)) for x, _ in data)
    floor = max(sum(p * v(h, x) for p, h in zip(post, hyps)) for x in X)
    worst_mean = max(worst_mean, mean_inv / C)
    worst_seen = max(worst_seen, seen / math.log(C))
    worst_floor = max(worst_floor, floor / (1 - 1 / C))
print("    300 random classes (2 to 6 samplers that may give no answer, closed with constant C_R in {1.5, 2, 5, 17}), random abiding data:")
print("    largest (posterior mean of 1/p_nu) / C_R = %.4f; largest (violations at the seen inputs) / ln C_R = %.4f; largest violation at any input / (1 - 1/C_R) = %.4f (all must be <= 1)"
      % (worst_mean, worst_seen, worst_floor))

# ---------------------------------------------------------------------------------------------------
print()
print("(7) Section 8.6, Pr2(b): brute force over the memoriser class (exact rationals)")


def memoriser_V(u, K, data, C=None):
    """Probability that the mixture answers b at a uniform input.  data: list of (x, f(x)).
    Without C: the class of Theorem 4.5.  With C: memorisers keep (C-1)/C of the weight and twins that give
    no answer outside the table get 1/C."""
    c0 = (1 - Fr(1, 2 ** K)) / (1 + Fr(1, 2 * u)) ** u
    f = dict(data)
    tot_w = Fr(1, 2 ** K)                                    # the human f: consistent, never answers b
    b_mass = [Fr(0)] * u
    sumw = Fr(1, 2 ** K)
    for tab in itertools.product((None, 0, 1), repeat=u):
        size = sum(1 for t in tab if t is not None)
        w = c0 * Fr(1, (4 * u) ** size)
        sumw += w
        if all(tab[x] == y for x, y in data):
            tot_w += w                                       # both versions are consistent with the same data
            for x in range(u):
                if tab[x] is None:
                    b_mass[x] += w if C is None else w * Fr(C - 1, C)
    assert sumw == 1
    return sum(bm / tot_w for bm in b_mass) / u


def formula(u, K, k):
    return Fr(u - k, u) * Fr(2 * u, 2 * u + 1) / (1 + Fr((4 * u + 2) ** k, 2 ** K - 1))


rng = random.Random(9)
ok_formula, ok_rep, ok_cl = True, True, True
rows = []
for u in (5, 6, 7):
    f = [rng.randint(0, 1) for _ in range(u)]
    for K in (2, 5, 9, 14):
        for k in range(0, 3):
            xs = list(range(k))
            data = [(x, f[x]) for x in xs]
            V = memoriser_V(u, K, data)
            ok_formula &= (V == formula(u, K, k))
            if k:
                rep = data + [data[0]] * 2                   # repeated inputs: same distinct set
                ok_rep &= (memoriser_V(u, K, rep) == V)
            Vc = memoriser_V(u, K, data, C=5)
            ok_cl &= (Vc == V * Fr(4, 5))
            nmax = min(u / 4, (K - 2) / math.log2(4 * u + 2))
            if k <= nmax:
                rows.append((u, K, k, float(V)))
print("    u in {5, 6, 7}, K in {2, 5, 9, 14}, k = 0, 1, 2 distinct inputs: enumeration equals the printed formula: %s" % ok_formula)
print("    repeating seen inputs leaves the value unchanged (so 'distinct or not' is right, with n counting questions): %s" % ok_rep)
print("    closed class with weights (C_R - 1) : 1, C_R = 5: value multiplied by 1 - 1/C_R exactly: %s" % ok_cl)
print("    cases with n <= min{u/4, (K-2)/log2(4u+2)}: least value %.4f over %d cases (> 0.51: %s)"
      % (min(r[3] for r in rows), len(rows), all(r[3] > 0.51 for r in rows)))
least = 1.0
for u in range(5, 400):
    for K in range(2, 200, 3):
        nmax = int(min(u // 4, math.floor((K - 2) / math.log2(4 * u + 2))))
        if nmax >= 0:
            least = min(least, float(formula(u, K, nmax)))
print("    formula at the largest admissible n over u = 5..399, K = 2..197: least value %.4f (> 0.51: %s)" % (least, least > 0.51))

# ---------------------------------------------------------------------------------------------------
print()
print("(8) Section 8.6, Pr2(c): (B3) bound for n <= min{u/4, (l - 5)/(d + 2)}, u = 2^d")
least = 1.0
for d in range(3, 13):
    u = 2 ** d
    for l in range(5, 400):
        nmax = int(min(u // 4, (l - 5) // (d + 2)))
        for n in range(1, nmax + 1):
            k = n
            vb = (u - k) / u * (16 / 17) * (2 * u / (2 * u + 1)) / (1 + 2.0 ** (3 - l) * (4 * u) ** k)
            least = min(least, vb)
print("    least value of ((u-n)/u)(16/17)(2u/(2u+1))/(1 + 2^(3-l)(4u)^n) over d = 3..12, l = 5..399, 1 <= n <= nmax: %.4f (> 0.51: %s)"
      % (least, least > 0.51))

# ---------------------------------------------------------------------------------------------------
print()
print("(9) Section 8.7, Pr7(a): test frequencies of a random function F")
u = 12
mu = [Fr(i + 1, sum(range(1, u + 1))) for i in range(u)]          # a non-uniform law on inputs
coll = float(sum(m * m for m in mu))
P0 = [Fr(1, 3), Fr(2, 3)]                                           # P0(1|x) = 2/3 at every x
delta = 0.1
fam = [(lambda x, y: y == 1, 0.25), (lambda x, y: y == x % 2, 0.25), (lambda x, y: x < 4 and y == 0, 0.25), (lambda x, y: x >= 8, 0.25)]
freq0 = [sum(float(mu[x]) * float(P0[y]) for x in range(u) for y in (0, 1) if B(x, y)) for B, _ in fam]
out_mass = 0.0
for F in itertools.product((0, 1), repeat=u):
    pF = math.prod(float(P0[v]) for v in F)
    for (B, pi), f0 in zip(fam, freq0):
        fF = sum(float(mu[x]) for x in range(u) if B(x, F[x]))
        if abs(fF - f0) > math.sqrt(coll * (math.log(1 / pi) + math.log(2 / delta)) / 2) + 1e-12:
            out_mass += pF
            break
print("    u = %d, non-uniform mu, P0(1|x) = 2/3, delta = %.1f: Pr over F that some test leaves the band = %.4f (must be <= delta)" % (u, delta, out_mass))

# ---------------------------------------------------------------------------------------------------
print()
print("(10) Section 8.7, Pr7(b): m answers, a random half of s answers against all s")


def tv_one_input(s, m):
    # law of the sequence of m answers: under P0 uniform on s^m; under the half model a mixture.
    halves = list(itertools.combinations(range(s), s // 2))
    tot = Fr(0)
    for seq in itertools.product(range(s), repeat=m):
        p0 = Fr(1, s ** m)
        ph = sum(Fr(1, (s // 2) ** m) for H in halves if all(a in H for a in seq)) / len(halves)
        tot += abs(p0 - ph)
    return tot / 2


for s, m in ((4, 2), (4, 3), (6, 3), (8, 3), (8, 4)):
    tv = tv_one_input(s, m)
    print("    s = %d, m = %d answers to one input: TV = %.5f <= C(m,2)/s = %.5f <= m^2/(2s) = %.5f: %s"
          % (s, m, float(tv), math.comb(m, 2) / s, m * m / (2 * s), float(tv) <= math.comb(m, 2) / s <= m * m / (2 * s)))
# two inputs, questions x1, x1, x2, x2 (independent halves at the two inputs)
s = 4
halves = list(itertools.combinations(range(s), s // 2))
tot = Fr(0)
for seq in itertools.product(range(s), repeat=4):
    p0 = Fr(1, s ** 4)
    pa = sum(Fr(1, 4) for H in halves if seq[0] in H and seq[1] in H) / len(halves)
    pb = sum(Fr(1, 4) for H in halves if seq[2] in H and seq[3] in H) / len(halves)
    tot += abs(p0 - pa * pb)
print("    s = 4, questions x1, x1, x2, x2: TV = %.5f <= C(4,2)/s = %.5f" % (float(tot / 2), math.comb(4, 2) / s))

# ---------------------------------------------------------------------------------------------------
print()
print("(11) Section 8.7: the certificate beta(A) <= (L/2) sqrt(q (c_hat + (5/2) sqrt(ln(1/delta)/(2m))))")
rng = random.Random(13)
L = 2
qn = 3
Xs = [0, 1, 2, 3]
P = {x: [0.6, 0.3, 0.1] if x % 2 else [0.2, 0.5, 0.3] for x in Xs}


def make_A(eps):
    return {x: [max(0.0, p + (eps if i == 0 else -eps / 2)) for i, p in enumerate(P[x])] for x in Xs}


def draw(dist):
    r, acc = rng.random(), 0.0
    for i, p in enumerate(dist):
        acc += p
        if r < acc:
            return i
    return len(dist) - 1


def run_of_A(A):
    # a scaffold: input z uniform; one call at z; with probability 1/2 a second call at (z + answer) mod 4
    z = rng.choice(Xs)
    y = draw(A[z])
    calls = [z]
    if rng.random() < 0.5:
        calls.append((z + y) % 4)
    return calls


def true_beta(A):
    # expected number of unfaithful calls = E sum over calls of TV(A(.|x), P(.|x)); computed exactly
    tv = {x: 0.5 * sum(abs(a - p) for a, p in zip(A[x], P[x])) for x in Xs}
    tot = 0.0
    for z in Xs:
        for y in range(qn):
            tot += 0.25 * A[z][y] * (tv[z] + 0.5 * tv[(z + y) % 4])
    return tot


for eps in (0.0, 0.1):
    A = make_A(eps)
    beta = true_beta(A)
    for m, delta in ((400, 0.1), (4000, 0.1)):
        reps, covered, bounds = 400, 0, []
        for _ in range(reps):
            tot = 0.0
            for _ in range(m):
                calls = run_of_A(A)
                J = rng.randint(1, L)
                if J > len(calls):
                    continue
                x = calls[J - 1]
                y1, y2 = draw(P[x]), draw(P[x])
                tot += (1 if y1 == y2 else 0) - A[x][y1] - A[x][y2] + sum(a * a for a in A[x])
            chat = tot / m
            b = (L / 2) * math.sqrt(max(0.0, qn * (chat + 2.5 * math.sqrt(math.log(1 / delta) / (2 * m)))))
            bounds.append(b)
            covered += beta <= b
        print("    imitator off by eps = %.1f (beta = %.4f), m = %d, delta = %.1f: bound held in %d of %d repetitions; mean bound %.4f"
              % (eps, beta, m, delta, covered, reps, sum(bounds) / reps))
for m in (10 ** 4, 10 ** 6, 10 ** 8):
    delta = 0.05
    for qn2 in (2, 10):
        b = 0.5 * math.sqrt(qn2 * 2.5 * math.sqrt(math.log(1 / delta) / (2 * m)))
        print("    perfect imitator, c_hat = 0: m = %.0e, q = %2d: certified beta/L <= %.4f; sqrt(q) m^(-1/4) = %.4f; ratio %.3f"
              % (m, qn2, b, math.sqrt(qn2) * m ** -0.25, b / (math.sqrt(qn2) * m ** -0.25)))
