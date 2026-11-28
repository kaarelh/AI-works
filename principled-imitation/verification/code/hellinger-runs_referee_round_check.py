"""Second reader of the referee round, part hellinger-runs (28 November 2026).

Independent checks of the mathematical sentences that the referee round put into Sections 3.2
and 5.2 of the note (research/sections/hellinger-runs.md).  Written without reading the code of
proofs/code/hellinger-runs_referee_round.py; it imports no script of the project and needs numpy
and mpmath only.  Runs in well under a minute.

Blocks:
 1  the one-step inequality of the printed proof of L4, on random and on extreme laws of v,
    including an attempt to maximise lhs - rhs by local search;
 2  the three pointwise inequalities of parts (a), (b), (c) and the stated differences, on a grid;
 3  Lemma L4 (a), (b), (c), the three identities for Psi and the summed inequality, by exact
    enumeration of random adaptive trees (own implementation: answerers see the whole history,
    the inputs depend on the answers, runs stop early);
 4  part (b): the value of the bound at m = 1 + sigma + sqrt(sigma^2 + 2 sigma), and the boundary
    sigma = 1/4 of the bound 2 sqrt(sigma);
 5  the converse of "What it does not say" after L4 (Proposition 2.5 and its example), from run laws;
 6  R2: the equation u + sqrt(u^2 + 2u) = eps in 40 digits; the Markov form for an imitator kept
    for good, (a) to (c) with delta n in place of n; the comparison in "Cost" at n = N L;
 7  the per-call mixture (Example 4.6) by enumeration of all records for B = 2N, N <= 3; the
    threshold L >= 6;
 8  H1: the step Q(G) <= -ln(1 - Q(G)) <= KL(Q* || Q) for Q*(G) = 0; Example 4.4 recomputed;
 9  H2: Lemma 5.0 (Hoelder) on random pairs, the bound Post <= odds^s, the arithmetic at lambda = 2,
    s = 1/2, r runs (sqrt(2r) eps and separation);
 10 the example at lambda = 1 (Example 5.4): H^2 = 1 - 1/sqrt 2 and the probability 1/4, exactly
    for small d; the coefficients of Theorems 5.5 and 5.7 at alpha = 1/2 and lambda = 2;
 11 the quotation of N6 (Theorem 6.3, consequence 2, of proofs/lower-bounds.md): the arithmetic.
"""
import itertools
import math
import random
import sys
import time
from fractions import Fraction as Fr

import numpy as np
import mpmath as mp

t0 = time.time()
R = random.Random(20261128)
NR = np.random.default_rng(20261128)
EPS = 1e-12
FAIL = []


def check(cond, msg):
    if not cond:
        FAIL.append(msg)
        print("    FAILED:", msg)


def dist(k, zeros=True):
    p = NR.dirichlet(np.ones(k) * R.choice([0.2, 1.0, 5.0]))
    if zeros and k > 1 and R.random() < 0.3:
        idx = R.sample(range(k), R.randint(1, k - 1))
        p[idx] = 0.0
        p = p / p.sum()
    return p


def h2(p, q):
    return 1.0 - float(np.sum(np.sqrt(p * q)))


def tv(p, q):
    return 0.5 * float(np.sum(np.abs(p - q)))


def kl(p, q):
    s = 0.0
    for a, b in zip(p, q):
        if a > 0:
            if b == 0:
                return math.inf
            s += a * math.log(a / b)
    return s


# ------------------------------------------------------------------------------------------
print("1  one step: E[max(m - c v, 0)^2] <= max(m - c, 0)^2 + 2 m^2 (1 - E v), v >= 0, E v^2 <= 1")


def onestep_gap(m, c, probs, vals):
    lhs = float(np.sum(probs * np.maximum(m - c * vals, 0.0) ** 2))
    rhs = max(m - c, 0.0) ** 2 + 2 * m * m * (1 - float(np.sum(probs * vals)))
    return lhs - rhs


worst = -1e9
for _ in range(100000):
    k = R.randint(1, 4)
    probs = NR.dirichlet(np.ones(k))
    vals = NR.random(k) * 3
    m2 = float(np.sum(probs * vals ** 2))
    if m2 > 0:
        vals = vals * math.sqrt(R.choice([1.0, R.random()]) / m2)
    m = R.choice([1.0, 2.0, 0.1 + 5 * R.random()])
    c = R.choice([0.0, m, m * R.random(), m * (1 + 3 * R.random()), 6 * R.random()])
    worst = max(worst, onestep_gap(m, c, probs, vals))
# local search for a violation: two-point laws with E v^2 = 1
best = -1e9
for _ in range(300):
    m = 0.1 + 4 * R.random()
    c = 6 * R.random()
    t = R.random()
    lo = R.random()
    for it in range(200):
        t2 = min(max(t + 0.05 * R.gauss(0, 1), 1e-6), 1 - 1e-6)
        lo2 = min(max(lo + 0.05 * R.gauss(0, 1), 0.0), 1.0)
        c2 = max(c + 0.1 * R.gauss(0, 1), 0.0)
        hi2 = math.sqrt((1 - (1 - t2) * lo2 ** 2) / t2)
        g = onestep_gap(m, c2, np.array([1 - t2, t2]), np.array([lo2, hi2]))
        hi = math.sqrt((1 - (1 - t) * lo ** 2) / t)
        if g > onestep_gap(m, c, np.array([1 - t, t]), np.array([lo, hi])):
            t, lo, c = t2, lo2, c2
    hi = math.sqrt((1 - (1 - t) * lo ** 2) / t)
    best = max(best, onestep_gap(m, c, np.array([1 - t, t]), np.array([lo, hi])))
print("    100000 random laws: max lhs - rhs = %.3e; local search (300 starts): max lhs - rhs = %.3e" % (worst, best))
check(worst <= 1e-12 and best <= 1e-12, "one-step inequality")
# the two cases of its proof, separately: case c <= m uses (x)_+^2 <= x^2 and 2mc <= 2m^2;
# case c > m uses max(m - c v, 0) <= m max(1 - v, 0) pointwise and E(1-v)_+^2 <= E(1-v)^2 <= 2(1 - Ev)
viol = 0
for _ in range(100000):
    m = 0.1 + 4 * R.random()
    c = m * (1 + 3 * R.random())
    v = 3 * R.random()
    if max(m - c * v, 0) > m * max(1 - v, 0) + 1e-15:
        viol += 1
print("    case c > m, pointwise max(m - c v, 0) <= m max(1 - v, 0): %d violations in 100000" % viol)
check(viol == 0, "case c > m")

# ------------------------------------------------------------------------------------------
print("2  the pointwise inequalities of parts (a), (b), (c), exact on a rational grid")
nbad = 0
npts = 0
for ui in range(0, 401):
    u = Fr(ui, 100)
    # (a)
    a_l = Fr(1, 2) * max(2 - u, 0) ** 2
    a_r = Fr(3, 2) - u
    nbad += a_l < a_r
    if u <= 2:
        nbad += (a_l - a_r) != Fr(1, 2) * (u - 1) ** 2
    for mi in (101, 110, 150, 200, 300, 700):
        m = Fr(mi, 100)
        b_l = max(m - u, 0) ** 2
        b_r = (m * m - 1) * max(1 - u * u, 0)
        nbad += b_l < b_r
        if u <= 1:
            nbad += (b_l - b_r) != (1 - m * u) ** 2
        npts += 1
    for ki in (101, 150, 200, 500, 10000):
        kap = Fr(ki, 100)
        c_l = max(1 - u, 0) ** 2
        c_r = (1 - 1 / kap) * (1 - kap * u * u)
        nbad += c_l < c_r
        if u <= 1:
            nbad += (c_l - c_r) != (1 - kap * u) ** 2 / kap
        else:
            nbad += c_r >= 0
print("    %d grid points: %d failures (inequalities, differences, and 'for u > 1 the right side is negative' in (c))"
      % (npts, nbad))
check(nbad == 0, "pointwise inequalities")

# ------------------------------------------------------------------------------------------
print("3  Lemma L4 on random adaptive trees (exact enumeration)")


def random_tree(L, ny):
    """Each node: (stop?, A-law, B-law, children).  Laws depend on the whole history; whether the
    run stops depends on the history too (the scaffold), and is the same for both answerers."""
    def node(depth):
        if depth == L or (depth > 0 and R.random() < 0.3):
            return None
        a, b = dist(ny), dist(ny)
        return (a, b, [node(depth + 1) for _ in range(ny)])
    return node(0)


def runs(tree, nz_laws):
    """List of (qa, qb, sum of H2 along the run, psi) for every run, top-level z drawn from nz_laws."""
    out = []

    def rec(nd, qa, qb, s, psi):
        if nd is None:
            out.append((qa, qb, s, psi))
            return
        a, b, ch = nd
        hh = h2(a, b)
        for y in range(len(a)):
            if a[y] == 0 and b[y] == 0:
                continue
            npsi = psi * math.sqrt(b[y] / a[y]) if a[y] > 0 else 0.0
            rec(ch[y], qa * a[y], qb * b[y], s + hh, npsi)
    for pz, tr in nz_laws:
        rec(tr, pz, pz, 0.0, 1.0)
    return out


stat = dict(a=0.0, b=0.0, c1=-1e9, c0=0.0, id1=0.0, id2=0.0, id3=-1e9, summ=-1e9, nz=0, nruns=0)
for inst in range(2500):
    L = R.randint(1, 5)
    ny = R.randint(2, 3)
    nz = R.randint(1, 3)
    pz = NR.dirichlet(np.ones(nz))
    allr = []
    for z in range(nz):
        tr = random_tree(L, ny)
        allr += runs(tr, [(float(pz[z]), tr)])
    stat["nruns"] += len(allr)
    qa = np.array([r[0] for r in allr])
    qb = np.array([r[1] for r in allr])
    sj = np.array([r[2] for r in allr])
    psi = np.array([r[3] for r in allr])
    sigma = float(np.sum(qa * sj))
    H2 = 1 - float(np.sum(np.sqrt(qa * qb)))
    TV = 0.5 * float(np.sum(np.abs(qa - qb)))
    # identities (means over the run of A)
    stat["id1"] = max(stat["id1"], abs(float(np.sum(qa * psi)) - (1 - H2)))
    stat["id2"] = max(stat["id2"], abs(float(np.sum(qa * np.maximum(1 - psi ** 2, 0))) - TV))
    for m in (1.0, 1.3, 2.0, 3.5):
        lhs = float(np.sum(qa * np.maximum(m - psi, 0) ** 2))
        stat["summ"] = max(stat["summ"], lhs - ((m - 1) ** 2 + 2 * m * m * sigma))
    if sigma > 0:
        stat["a"] = max(stat["a"], H2 / (4 * sigma))
        stat["b"] = max(stat["b"], TV / min(1.0, sigma + math.sqrt(sigma ** 2 + 2 * sigma)))
    else:
        check(TV < 1e-12, "sigma = 0 implies equal laws")
    # events: random sets, and the set where qb = 0
    for _ in range(20):
        G = NR.random(len(allr)) < R.random()
        stat["id3"] = max(stat["id3"], float(np.sum(qa[G] * psi[G] ** 2)) - float(np.sum(qb[G])))
        for kap in (1.2, 2.0, 7.0):
            stat["c1"] = max(stat["c1"], float(np.sum(qa[G])) - kap * float(np.sum(qb[G])) - 2 * kap * sigma / (kap - 1))
    G0 = qb == 0
    if np.any(G0) and np.sum(qa[G0]) > 0:
        stat["nz"] += 1
        stat["c0"] = max(stat["c0"], float(np.sum(qa[G0])) / (2 * sigma))
print("    2500 trees, %d runs.  identities: |E Psi - (1 - H2)| <= %.1e, |E(1 - Psi^2)_+ - TV| <= %.1e, max E[Psi^2 1_G] - Q_B(G) = %.1e"
      % (stat["nruns"], stat["id1"], stat["id2"], stat["id3"]))
print("    summed inequality (m = 1, 1.3, 2, 3.5): max lhs - rhs = %.1e" % stat["summ"])
print("    (a) max H2/(4 sigma) = %.4f; (b) max TV/bound = %.4f; (c) max Q_A(G) - kappa Q_B(G) - 2 kappa sigma/(kappa-1) = %.1e;"
      " Q_B(G) = 0 (%d trees): max Q_A(G)/(2 sigma) = %.4f"
      % (stat["a"], stat["b"], stat["c1"], stat["nz"], stat["c0"]))
check(stat["id1"] < 1e-12 and stat["id2"] < 1e-12 and stat["id3"] < 1e-12, "identities")
check(stat["summ"] < 1e-12 and stat["a"] <= 1 and stat["b"] <= 1 + 1e-12 and stat["c1"] < 1e-12 and stat["c0"] <= 1 + 1e-12,
      "L4 parts")

# ------------------------------------------------------------------------------------------
print("4  part (b): the choice of m and the bound 2 sqrt(sigma)")
mp.mp.dps = 40
worst = mp.mpf(0)
for e in range(-12, 3):
    for f in (1, 2, 5):
        s = mp.mpf(f) * mp.mpf(10) ** e
        v = s + mp.sqrt(s * s + 2 * s)
        m = 1 + v
        val = ((m - 1) ** 2 + 2 * m * m * s) / (m * m - 1)
        worst = max(worst, abs(val - v) / v)
        # it is the minimum over m > 1
        for dm in (mp.mpf("0.999"), mp.mpf("1.001")):
            mm = 1 + v * dm
            check(((mm - 1) ** 2 + 2 * mm * mm * s) / (mm * mm - 1) >= val - mp.mpf(10) ** -30, "choice of m is optimal")
print("    relative error of the bound at the stated m, sigma from 1e-12 to 500: %.1e" % float(worst))
s = mp.mpf(1) / 4
print("    at sigma = 1/4: sigma + sqrt(sigma^2 + 2 sigma) = %s, 2 sqrt(sigma) = %s" % (mp.nstr(s + mp.sqrt(s * s + 2 * s), 20), mp.nstr(2 * mp.sqrt(s), 20)))
grid = np.linspace(1e-9, 0.25, 20001)
check(bool(np.all(grid + np.sqrt(grid ** 2 + 2 * grid) <= 2 * np.sqrt(grid) + 1e-15)), "sigma <= 1/4 branch")
check(bool(np.all(2 * np.sqrt(np.linspace(0.2500001, 50, 1000)) > 1)), "sigma > 1/4 branch")

# ------------------------------------------------------------------------------------------
print("5  the converse (Proposition 2.5 and its example), from the run laws")
for L in (2, 3, 10, 100, 1000):
    for e in (0.5, 0.01, 1e-4):
        # runs: answer 0 at call 1 (stop); answer 1 then L-1 calls.  A: 1 w.p. e at call 1, then 0s.
        # B: 0 at call 1, then 1s.  Run laws: A: (0): 1-e, (1,0,...,0): e.  B: (0): 1.
        H2 = 1 - math.sqrt(1 - e)
        h1 = h2(np.array([1 - e, e]), np.array([1.0, 0.0]))
        sigma = h1 + e * (L - 1) * h2(np.array([1.0, 0.0]), np.array([0.0, 1.0]))
        check(sigma >= (L - 1) * H2 - 1e-15 and sigma <= 2 * L * H2 + 1e-15, "converse example L=%d" % L)
    print("    L = %4d, e = 1e-4: sigma/H2 = %.3f (L - 1 = %d, 2L = %d)" % (L, sigma / H2, L - 1, 2 * L))

# ------------------------------------------------------------------------------------------
print("6  R2: proof, Markov form, Cost")
for eps in ("0.001", "0.1", "0.5", "1", "3"):
    e = mp.mpf(eps)
    u = e * e / (2 * (1 + e))
    print("    eps = %-5s: u + sqrt(u^2 + 2u) - eps = %s" % (eps, mp.nstr(u + mp.sqrt(u * u + 2 * u) - e, 5)))
    check(abs(u + mp.sqrt(u * u + 2 * u) - e) < mp.mpf(10) ** -35, "u at eps")
# Markov: on sigma_T <= s/delta, L4 gives (a) 4 s/delta, (b) phi(s/delta), (c) 2 Q_P + 4 s/delta and 2 s/delta;
# compare with R2 at delta n in place of n
for (L, K, n, d) in [(10, 30, 10 ** 6, 0.1), (3, 5, 2000, 0.05), (50, 100, 10 ** 9, 0.01)]:
    s = L * K * math.log(2) / (2 * n)
    nd = d * n
    sd = L * K * math.log(2) / (2 * nd)
    check(abs(4 * s / d - 2 * L * K * math.log(2) / nd) < 1e-15 and abs(s / d - sd) < 1e-18
          and abs(2 * s / d - L * K * math.log(2) / nd) < 1e-15, "Markov form")
print("    Markov form: 4s/delta, s/delta and 2s/delta equal the bounds of R2(a), (b), (c) with delta n for n (three cases)")
# Monte Carlo of the Markov step: any law of sigma_T with mean <= s
viol = 0
for _ in range(2000):
    x = NR.exponential(1.0, size=50) * R.random()
    s = float(np.mean(x)) * (1 + R.random())
    d = R.random()
    viol += float(np.mean(x > s / d)) > d + 1e-12
check(viol == 0, "Markov")
for (K, L, N) in [(5, 10, 400), (1, 3, 7), (100, 2, 10 ** 5)]:
    h1 = math.sqrt(K * math.log(2) / (2 * N))
    r2d = math.sqrt(L * K * math.log(2) / (2 * N * L))
    r2b = math.sqrt(2 * L * K * math.log(2) / (N * L))
    check(abs(h1 - r2d) < 1e-15 and abs(r2b - 2 * h1) < 1e-15, "Cost")
print("    Cost: at n = N L, the last case of R2 equals H1 and R2(b) is twice H1 (three cases)")

# ------------------------------------------------------------------------------------------
print("7  per-call mixture after recorded runs (Example 4.6), all records, B = 2N")


def percall(N, L):
    B = 2 * N
    worst_min = math.inf
    mean_avg = 0.0
    mean_draw = 0.0
    for seq in itertools.product(range(B), repeat=N):
        # weights after t-1 runs: f 1/2, g_b 1/(2B) if b not visited (likelihood 1), else 0
        avg_q = np.zeros(B)
        avg_d = np.zeros(B)
        for t in range(1, N + 1):
            visited = set(seq[:t - 1])
            tot = 0.5 + (B - len(visited)) / (2 * B)
            om = (1 / (2 * B)) / tot
            for z in range(B):
                if z in visited:
                    qz, dz = 1.0, 1.0
                else:
                    qz = (1 - om) ** L      # per-call mixture: each call answers 1 w.p. om
                    dz = 1 - om             # draw per run: the drawn g_z answers 1 at every call
                avg_q[z] += qz / N
                avg_d[z] += dz / N
        kl_avg = float(np.mean(-np.log(avg_q)))
        kl_draw = float(np.mean(-np.log(avg_d)))
        worst_min = min(worst_min, kl_avg)
        mean_avg += kl_avg / B ** N
        mean_draw += kl_draw / B ** N
    return worst_min, mean_avg, mean_draw


for N in (1, 2, 3):
    for L in (1, 3, 5, 6, 10):
        mn, av, dr = percall(N, L)
        check(mn >= L / (8 * N) - 1e-12, "L/(8N) at N=%d L=%d" % (N, L))
        check(dr <= math.log(2) / N + 1e-12, "H1 holds for the draw per run")
        if L >= 6:
            check(mn > math.log(2) / N, "fails once L >= 6")
        print("    N = %d, L = %2d: least divergence %.5f, mean %.5f | L/(8N) %.5f, ln2/N %.5f | draw per run %.5f"
              % (N, L, mn, av, L / (8 * N), math.log(2) / N, dr))
print("    8 ln 2 = %.4f, so L/(8N) > ln2/N exactly for L >= 6" % (8 * math.log(2)))

# ------------------------------------------------------------------------------------------
print("8  H1: the step for events of probability zero; Example 4.4")
worst = -1e9
for _ in range(20000):
    k = R.randint(2, 6)
    q = dist(k, zeros=False)
    p = dist(k, zeros=False)
    zero = R.sample(range(k), R.randint(1, k - 1))
    p[zero] = 0
    p = p / p.sum()
    QG = float(np.sum(q[zero]))
    if QG > 1 - 1e-9:
        continue
    a = QG
    keep = [i for i in range(k) if i not in zero]
    b = -math.log(float(np.sum(q[keep])))  # -ln(1 - Q(G)), computed from the complement
    c = kl(p, q)
    worst = max(worst, a - b, (b - c) / max(1.0, c))
print("    Q(G) <= -ln(1 - Q(G)) <= KL(Q* || Q) for Q*(G) = 0: max violation %.1e (the second step relative to max(1, KL))" % worst)
check(worst <= 1e-12, "H1 events")
# Example 4.4: one call, answers 0/1; P = Bern(1/2) w .01, A = Bern(.4) w .89, B = Bern(.99) w .10
hyp = [(0.5, 0.01), (0.4, 0.89), (0.99, 0.10)]
vals = []
for t in range(6):
    e = 0.0
    for seq in itertools.product((0, 1), repeat=t):
        pr = 0.5 ** t
        w = [wt * np.prod([th if y else 1 - th for y in seq]) for th, wt in hyp]
        w = np.array(w) / sum(w)
        m1 = float(np.sum(w * np.array([th for th, _ in hyp])))
        e += pr * kl(np.array([0.5, 0.5]), np.array([1 - m1, m1]))
    vals.append(e)
print("    Example 4.4: " + ", ".join("%.5f" % v for v in vals))
check(["%.5f" % v for v in vals] == ["0.00321", "0.01058", "0.02451", "0.03794", "0.04298", "0.03988"], "Example 4.4")
check(vals[5] < vals[4], "not monotone")

# ------------------------------------------------------------------------------------------
print("9  H2: Lemma 5.0, the s-th power, arithmetic at lambda = 2, s = 1/2, r runs")
worst = -1e9
for _ in range(20000):
    k = R.randint(2, 6)
    p, q = dist(k, zeros=False), dist(k)
    s = R.random()
    lhs = float(np.sum(p * (q / p) ** s))
    rhs = (1 - h2(p, q)) ** (2 * min(s, 1 - s))
    worst = max(worst, lhs - rhs)
print("    E_P[(q/p)^s] <= (1 - H2)^(2 min(s, 1-s)): max lhs - rhs = %.1e" % worst)
check(worst <= 1e-12, "Lemma 5.0")
viol = 0
for _ in range(20000):
    w = NR.dirichlet(np.ones(R.randint(2, 6)))
    s = R.random()
    odds = w / w[0]
    viol += int(np.any(w > odds ** s + 1e-15))
print("    posterior weight <= (odds against the first hypothesis)^s: %d violations" % viol)
check(viol == 0, "odds^s")
# sum_nu w^(lambda s) <= 1 needs lambda s >= 1: a Kraft weight family with sum 1
w = np.array([2.0 ** -(i + 1) for i in range(60)])
for lam, s in ((2, 0.5), (1.5, 1 / 1.5), (3, 0.5), (1.2, 0.9)):
    check(lam * s < 1 - 1e-12 or np.sum(w ** (lam * s)) <= 1 + 1e-12, "sum w^(lambda s)")
for (K, eps, d) in [(1, 0.5, 0.1), (10, 0.1, 0.05), (1000, 0.01, 1e-6)]:
    N = math.ceil((K * math.log(2) + math.log(1 / d)) / eps ** 2)
    beta = 2.0 ** K * (1 - eps ** 2) ** N if K < 1000 else math.exp(K * math.log(2) + N * math.log1p(-eps ** 2))
    check(beta <= d, "H2 arithmetic")
    print("    K = %d, eps = %g, delta = %g: N = %d, beta = %.3e <= delta; TV <= sqrt(2 H2) < sqrt(2) eps" % (K, eps, d, N, beta))
for r in (1, 4, 100):
    for h in (1e-4, 0.01, 0.2):
        joint = 1 - (1 - h) ** r
        check(joint <= r * h + 1e-15 and math.sqrt(2 * joint) <= math.sqrt(2 * r) * math.sqrt(h) + 1e-15, "r runs")
print("    r runs: 1 - (1 - h)^r <= r h and TV <= sqrt(2 r h) < sqrt(2r) eps; 1 - (1 - 0.01)^r at r = 10, 100, 1000: %.3f %.3f %.3f"
      % tuple(1 - 0.99 ** r for r in (10, 100, 1000)))

# ------------------------------------------------------------------------------------------
print("10 the example at lambda = 1 (Example 5.4); Theorems 5.5, 5.7")
print("    H2(table, coin) for one uniform input = 1 - 1/sqrt(2) = %.4f" % (1 - 1 / math.sqrt(2)))
for d in range(2, 11, 2):
    D = 2 ** d
    Nmax = int(2 ** (d / 2))
    # posterior mass of the tables is 1/(1 + 2^-R), R = number of repeats; exact distribution of R by DP
    worst = 1.0
    for N in range(1, Nmax + 1):
        # distribution of the number of distinct values after N uniform draws from D values
        distn = {0: 1.0}
        for _ in range(N):
            nd = {}
            for v, pr in distn.items():
                nd[v + 1] = nd.get(v + 1, 0) + pr * (D - v) / D
                nd[v] = nd.get(v, 0) + pr * v / D
            distn = nd
        E = sum(pr * (2.0 ** -(N - v)) / (1 + 2.0 ** -(N - v)) for v, pr in distn.items())
        worst = min(worst, E)
    check(worst >= 0.25, "1/4 at d=%d" % d)
    print("    d = %2d: least expected posterior mass of the tables over N <= 2^(d/2) = %d: %.4f (>= 1/4)" % (d, Nmax, worst))
a, b = 0.37, 0.81  # ln(1/w)/N and KL
check(abs((a + 0.5 * b) / (2 * min(0.5, 0.5)) - (a + 0.5 * b)) < 1e-15, "Theorem 5.5 at alpha 1/2")
check(abs((a + b / 2) / (2 * min(1 / 2, 1 - 1 / 2)) - (a + 0.5 * b)) < 1e-15, "Theorem 5.7 at lambda 2")
print("    Theorem 5.5 at alpha = 1/2 and Theorem 5.7 at lambda = 2 both give ln(1/w)/N + KL/2")

# ------------------------------------------------------------------------------------------
print("11 the quotation of N6 (lower-bounds, Theorem 6.3, consequence 2)")
ok = True
for L in (1, 2, 3, 10, 1000):
    for eps in (1 / 64, 0.01, 1e-4):
        th = 16 * eps / math.sqrt(L)
        ok &= th <= 0.25 + 1e-15 and 2 * L * th * th <= 0.5 + 1e-15
        K = 7
        ok &= abs(K / (32 * th * th) - L * K / (8192 * eps * eps)) < 1e-6 * L * K / (8192 * eps * eps)
print("    theta = 16 eps/sqrt(L) <= 1/4, 2 L theta^2 = 512 eps^2 <= 1/2 and K/(32 theta^2) = L K/(8192 eps^2) for eps <= 1/64: %s" % ok)
check(ok, "N6 arithmetic")
print("    ratio of the constants for runs: 8192 ln 2 (1 + eps) at eps = 1/64: %.0f" % (8192 * math.log(2) * (1 + 1 / 64)))

print()
print("failures: %d" % len(FAIL))
sys.stderr.write("run time %.0f s\n" % (time.time() - t0))
