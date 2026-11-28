#!/usr/bin/env python3
"""Second reader of the referee round of part rehearsal-core: independent checks of the
mathematics that the editor added to or changed in research/sections/rehearsal-core.md
(Sections 1, 2, 3.1, 3.3 to 3.6 of the note).  Written from the statements of the section
source and of proofs/rehearsal-core.md, without reading or reusing the editor's script
(proofs/code/rehearsal-core_referee_round.py) beyond running it.

Exact (fractions) unless a block says otherwise; no sampling.  Runs in well under a minute.

Blocks
 A. V1(a): r and its bounds beta/L <= r <= beta/L + s_P, r >= s_P/2, for answerers that look
    at the history, on an adaptive scaffold whose runs have 1 to 3 calls (fractions).
 B. V1(a): the rule "no disagreement" and the bound with r-hat, exact binomial laws (floats).
 C. V1(b): the two-sided tolerance sqrt(2 (Lambda + ln(2/delta))/m) for one test, exact
    law of a sum of variables in {-1, 0, 1} (floats).
 D. V1(c): Delta(B) <= beta/L and Delta(B_P) = beta/L for kernels on a second adaptive scaffold
    (fractions); the display of V1(c) for K0 = 2 by the exact joint law of two recorded
    differences (floats); and an answerer that looks at the history, for which the display
    fails with probability 1 for m >= 74 (why (c) needs a sampler).
 E. R7 without A2: a rehearsal enumerated exactly on a third scaffold (L = 2, four inputs),
    a human outside a class of functions, and two fall-back imitators when no hypothesis fits,
    one of which looks at the history; every one of the 15 sets X0 (fractions).
 F. "Which K" (Section 1): an exact rehearsal where a hypothesis agrees with the human on the
    inputs that the scaffold can produce and differs elsewhere (fractions).
 G. Section 3.1, tables of the data: Remark 3.2a(i) of proofs/assumptions.md recomputed, and
    the probability with which the imitator gives the human's answer at an unasked input.
 H. Numbers of the section text.
"""
import itertools
import math
import random
from collections import defaultdict
from fractions import Fraction as Fr

import numpy as np

OUT = []


def say(s=""):
    print(s)
    OUT.append(s)


rng = random.Random(4417)


def rfrac(den=12):
    return Fr(rng.randint(0, den), den)


def rdist(k, den=12):
    cuts = sorted(rng.randint(0, den) for _ in range(k - 1))
    pts = [0] + cuts + [den]
    return [Fr(pts[i + 1] - pts[i], den) for i in range(k)]


def tv(a, b):
    return sum(abs(a[y] - b[y]) for y in range(len(a))) / 2


# ------------------------------------------------------------------------------------------
# Block A. Scaffold S1: answers {0, 1, 2}; z uniform on {0, 1, 2}; call 1 at input z;
# call 2 at input (z + y1) % 4 if y1 != 0, otherwise stop; call 3 at input 3 if y2 == 2.
# Inputs 0..3, L = 3.
say("== A. V1(a) for answerers that look at the history (scaffold of horizon 3, runs of 1 to 3 calls) ==")
LA = 3
YA = 3


def next1(z, ys):
    j = len(ys) + 1
    if j == 1:
        return z
    if j == 2:
        return (z + ys[0]) % 4 if ys[0] != 0 else None
    if j == 3:
        return 3 if ys[1] == 2 else None
    return None


def runs_hist(ans, nxt, zs):
    """ans(h, x) -> distribution on answers, h = (z, ys).  Returns list of
    (z, xs, ys, prob, list of answer laws at the calls)."""
    out = []

    def go(z, xs, ys, p, laws):
        x = nxt(z, ys)
        if x is None:
            out.append((z, tuple(xs), tuple(ys), p, list(laws)))
            return
        a = ans((z, tuple(ys)), x)
        for y in range(len(a)):
            if a[y]:
                go(z, xs + [x], ys + [y], p * a[y], laws + [a])
    for z, pz in zs:
        go(z, [], [], pz, [])
    return out


zsA = [(z, Fr(1, 3)) for z in range(3)]
worstA = {"low": None, "high": None}
cnt = 0
min_ratio_half = None
for inst in range(60):
    P = {x: rdist(YA) for x in range(4)}
    table = {}

    def A(h, x, table=table):
        if (h, x) not in table:
            table[(h, x)] = rdist(YA)
        return table[(h, x)]
    rs = runs_hist(A, next1, zsA)
    beta = sum(p * sum(tv(a, P[x]) for a, x in zip(laws, xs)) for z, xs, ys, p, laws in rs)
    sP = sum(p * sum(1 - sum(q * q for q in P[x]) for x in xs) for z, xs, ys, p, laws in rs) / LA
    # r computed from the round itself: J uniform, recorded answer of A is the run's answer,
    # human's answer a fresh draw
    r = Fr(0)
    for z, xs, ys, p, laws in rs:
        for x, y in zip(xs, ys):
            r += p * Fr(1, LA) * (1 - P[x][y])
    assert beta / LA <= r <= beta / LA + sP, inst
    assert r >= sP / 2
    cnt += 1
say(f"  {cnt} random pairs (answerer that looks at the history, sampler P), exact: beta/L <= r <= beta/L + s_P and r >= s_P/2 in all")
# the inequality 1 - sum a p in [TV, TV + 1 - sum p^2] on random distributions with 5 answers
for _ in range(2000):
    a, p = rdist(5, 30), rdist(5, 30)
    d = 1 - sum(x * y for x, y in zip(a, p))
    assert tv(a, p) <= d <= tv(a, p) + 1 - sum(y * y for y in p)
say("  1 - sum_y a(y)p(y) lies between TV(a, p) and TV(a, p) + 1 - sum_y p(y)^2: 2000 random pairs on 5 answers, exact")

# ------------------------------------------------------------------------------------------
say()
say("== B. V1(a): the rule 'no disagreement' and the bound with r-hat (exact binomial laws) ==")
from math import comb, log, sqrt, exp

worst_rule = 0.0
worst_a2 = 0.0
arg_a2 = None
for m in (1, 2, 3, 5, 10, 20, 50, 100, 300):
    for delta in (0.5, 0.2, 0.1, 0.05, 0.01):
        ell = log(1 / delta)
        # rule: a false certificate needs beta/L > ell/m, hence r > ell/m
        r0 = ell / m
        if r0 < 1:
            worst_rule = max(worst_rule, (1 - r0) ** m / delta)
        for r in np.linspace(0.001, 0.999, 400):
            # failure of the r-hat bound for r itself (beta/L <= r, so this is the worst case)
            pf = 0.0
            for k in range(m + 1):
                rh = k / m
                if r > rh + sqrt(2 * rh * ell / m) + 2 * ell / m + 1e-12:
                    pf += comb(m, k) * r ** k * (1 - r) ** (m - k)
            if pf / delta > worst_a2:
                worst_a2, arg_a2 = pf / delta, (m, delta, float(r))
say(f"  rule: (1 - ln(1/delta)/m)^m / delta, largest over m <= 300 and five delta: {worst_rule:.4f} (<= 1; the bound (1 - r)^m <= e^(-rm) gives < 1)")
say(f"  bound with r-hat: largest Pr[r > r-hat + sqrt(2 r-hat ln(1/delta)/m) + 2 ln(1/delta)/m]/delta over 9 m, 5 delta, 400 r: {worst_a2:.4f} at (m, delta, r) = ({arg_a2[0]}, {arg_a2[1]}, {arg_a2[2]:.3f}) (<= 1)")

# ------------------------------------------------------------------------------------------
say()
say("== C. V1(b): the tolerance for one test (exact law of a sum of variables in {-1, 0, 1}) ==")
worst_b = 0.0
for pp in np.linspace(0, 1, 11):
    for pm in np.linspace(0, 1 - pp, 6):
        base = np.array([pm, 1 - pp - pm, pp])
        mean = pp - pm
        for m in (1, 3, 10, 40, 150):
            dist = np.array([1.0])
            for _ in range(m):
                dist = np.convolve(dist, base)
            sums = np.arange(-m, m + 1) / m
            for pi in (1.0, 0.5, 0.1, 0.01):
                for delta in (0.5, 0.1, 0.01):
                    t = sqrt(2 * (log(1 / pi) + log(2 / delta)) / m)
                    pf = float(dist[np.abs(sums - mean) >= t - 1e-12].sum())
                    worst_b = max(worst_b, pf / (pi * delta))
say(f"  largest Pr[|recorded difference - Delta(B)| >= sqrt(2 (Lambda(B) + ln(2/delta))/m)]/(pi(B) delta): {worst_b:.4f} (<= 1)")

# ------------------------------------------------------------------------------------------
say()
say("== D. V1(c) (Theorem 13.1(b3)) ==")
# Scaffold S2: answers {0, 1}; z uniform on {0, 1}; call 1 at input z; call 2 at input 2 if
# y1 == z, else at input 3; call 3 at input y1 + y2 if y2 == 1.  Inputs 0..3, L = 3.
LD = 3


def next2(z, ys):
    j = len(ys) + 1
    if j == 1:
        return z
    if j == 2:
        return 2 if ys[0] == z else 3
    if j == 3:
        return ys[0] + ys[1] if ys[1] == 1 else None
    return None


zsD = [(0, Fr(1, 2)), (1, Fr(1, 2))]
pairs = [(x, y) for x in range(4) for y in (0, 1)]
tests = [frozenset(c) for r_ in range(len(pairs) + 1) for c in itertools.combinations(pairs, r_)]


def kern_ans(K):
    return lambda h, x: K[x]


def Delta(rs, P, B):
    tot = Fr(0)
    for z, xs, ys, p, laws in rs:
        for x, y in zip(xs, ys):
            tot += p * ((1 if (x, y) in B else 0) - sum(P[x][yy] for yy in (0, 1) if (x, yy) in B))
    return tot / LD


nstrict = 0
for inst in range(25):
    P = {x: rdist(2, 10) for x in range(4)}
    A = {x: rdist(2, 10) for x in range(4)}
    rs = runs_hist(kern_ans(A), next2, zsD)
    b = sum(p * sum(tv(A[x], P[x]) for x in xs) for z, xs, ys, p, laws in rs) / LD
    BP = frozenset((x, y) for (x, y) in pairs if A[x][y] > P[x][y])
    assert Delta(rs, P, BP) == b
    for B in tests:
        d = Delta(rs, P, B)
        assert d <= b
        nstrict += d < b
say(f"  25 random pairs of samplers on a second adaptive scaffold, all 256 tests: Delta(B) <= beta/L, and = for B_P (exact); strict in {nstrict} cases")


def round_law(rs, P):
    law = defaultdict(Fr)
    for z, xs, ys, p, laws in rs:
        law[None] += p * Fr(LD - len(xs), LD)
        for x, y in zip(xs, ys):
            for yp in (0, 1):
                if P[x][yp]:
                    law[(x, y, yp)] += p * Fr(1, LD) * P[x][yp]
    assert sum(law.values()) == 1
    return law


def g(o, B):
    if o is None:
        return 0
    x, y, yp = o
    return (1 if (x, y) in B else 0) - (1 if (x, yp) in B else 0)


worst_c = 0.0
for inst in range(8):
    hyps = [{x: rdist(2, 10) for x in range(4)} for _ in range(3)]
    w = [Fr(1, 4), Fr(1, 2), Fr(1, 8)]          # the human is hypothesis 0: K = 2
    P = hyps[0]
    A = {x: [1 - P[x][0] * Fr(1, 5) - Fr(2, 5) * P[x][1], 0] for x in range(4)}
    for x in A:
        A[x][1] = 1 - A[x][0]
    rs = runs_hist(kern_ans(A), next2, zsD)
    b = float(sum(p * sum(tv(A[x], P[x]) for x in xs) for z, xs, ys, p, laws in rs) / LD)
    K0 = 2
    fam = [i for i in range(3) if w[i] >= Fr(1, 2 ** K0)]   # hypotheses 0 and 1
    Bs = [frozenset((x, y) for (x, y) in pairs if A[x][y] > hyps[i][x][y]) for i in fam]
    law = round_law(rs, P)
    vec = defaultdict(float)
    for o, p in law.items():
        vec[tuple(g(o, B) for B in Bs)] += float(p)
    for m in (10, 30, 60):
        arr = np.zeros((2 * m + 1, 2 * m + 1))
        arr[m, m] = 1.0
        for _ in range(m):
            new = np.zeros_like(arr)
            for v, p in vec.items():
                new += p * np.roll(np.roll(arr, v[0], axis=0), v[1], axis=1)
            arr = new
        g0, g1 = np.meshgrid(np.arange(-m, m + 1), np.arange(-m, m + 1), indexing="ij")
        mx = np.maximum(g0, g1) / m
        for delta in (0.9, 0.5, 0.1):
            slack = sqrt(2 * (K0 * log(2) + log(1 / delta)) / m)
            pf = float(arr[mx + slack < b - 1e-12].sum())
            worst_c = max(worst_c, pf / delta)
say(f"  the display of V1(c) with K0 = 2 (two tests), 8 instances, m = 10, 30, 60, delta = 0.9, 0.5, 0.1: largest Pr[fails]/delta = {worst_c:.3e} (<= 1)")
# the answerer that repeats its first answer: two calls at inputs 0 and 1, the human a fair
# coin at both, the class is the human alone (K0 = 0).  A's answer law at each input, averaged
# over the histories, is the fair coin, so B_P is empty and its recorded difference is 0.
beta_rep = Fr(0) + Fr(1, 2)        # TV 0 at call 1, TV(point mass, fair coin) = 1/2 at call 2
m_fail = min(m for m in range(1, 1000) if sqrt(2 * log(10) / m) < float(beta_rep / 2))
say(f"  answerer that repeats its first answer: beta/L = {beta_rep / 2}; B_P is empty, so with delta = 0.1 the display")
say(f"    'beta/L <= 0 + sqrt(2 ln(1/delta)/m)' fails with probability 1 for every m >= {m_fail}: (c) needs an imitator that looks at the input only")

# ------------------------------------------------------------------------------------------
say()
say("== E. R7 when no hypothesis fits the recorded answers (exact rehearsal) ==")
# Scaffold S3: z uniform on {0, 1}; call 1 at input z; call 2 at input 2 + y1 if z == 0,
# otherwise stop.  L = 2, inputs 0..3, answers 0/1.
LE = 2


def next3(z, ys):
    j = len(ys) + 1
    if j == 1:
        return z
    if j == 2:
        return 2 + ys[0] if z == 0 else None
    return None


zsE = [(0, Fr(1, 2)), (1, Fr(1, 2))]
funcsE = [(0, 0, 0, 0), (1, 1, 0, 1), (0, 1, 1, 0)]
wE = [Fr(1, 3), Fr(1, 3), Fr(1, 6)]
humanE = {0: Fr(2, 3), 1: Fr(1, 4), 2: Fr(1, 2), 3: Fr(1, 5)}   # Pr[answer 1]; not in the class
X0s = [frozenset(c) for r_ in range(1, 5) for c in itertools.combinations(range(4), r_)]


def mixture_or(D, fallback):
    lik = []
    for f in funcsE:
        lik.append(all(f[x] == y for x, y in D))
    xi = sum(w for w, l in zip(wE, lik) if l)
    if xi > 0:
        return (lambda h, x: [1 - sum(w for w, l, f in zip(wE, lik, funcsE) if l and f[x] == 1) / xi,
                              sum(w for w, l, f in zip(wE, lik, funcsE) if l and f[x] == 1) / xi]), False
    return fallback(D), True


def fb_prior(D):
    def a(h, x):
        p1 = sum(w for w, f in zip(wE, funcsE) if f[x] == 1) / sum(wE)
        return [1 - p1, p1]
    return a


def fb_history(D):
    # looks at the history: repeats the first answer at the second call; at the first call
    # answers 1 with a probability that depends on the number of recorded pairs
    def a(h, x):
        z, ys = h
        if ys:
            return [Fr(1), Fr(0)] if ys[0] == 0 else [Fr(0), Fr(1)]
        q = Fr(1 + len(D) % 3, 4)
        return [1 - q, q]
    return a


for fname, fb in (("the mixture under the prior weights", fb_prior), ("an answerer that looks at the history", fb_history)):
    n = 7
    dist = {(): Fr(1)}
    acc = {S: Fr(0) for S in X0s}
    nofit_last = Fr(0)
    for t in range(1, n + 1):
        new = defaultdict(Fr)
        nofit_last = Fr(0)
        for D, pD in dist.items():
            ans, nf = mixture_or(D, fb)
            if nf:
                nofit_last += pD
            rs = runs_hist(ans, next3, zsE)
            asked = {x for x, _ in D}
            for S in X0s:
                if not (asked & S):
                    acc[S] += pD * sum(p for z, xs, ys, p, laws in rs if set(xs) & S)
            for z, xs, ys, p, laws in rs:
                stay = Fr(LE - len(xs), LE)
                if stay:
                    new[D] += pD * p * stay
                for x in xs:
                    for y, q in ((1, humanE[x]), (0, 1 - humanE[x])):
                        if q:
                            new[tuple(sorted(D + ((x, y),)))] += pD * p * Fr(1, LE) * q
        assert sum(new.values()) == 1
        dist = dict(new)
    worst = max(acc.values())
    assert worst <= LE
    say(f"  fall-back: {fname}; n = {n}: Pr[no hypothesis fits at the start of round n] = {float(nofit_last):.4f};")
    say(f"    largest over the 15 sets X0 of Pr[deployed run enters X0 unasked] = {float(worst / n):.4f} <= L/n = {LE / n:.4f}")

# ------------------------------------------------------------------------------------------
say()
say("== F. 'Which K' (Section 1): a hypothesis that agrees with the human where the scaffold asks ==")
# Two calls, at inputs 0 and 1, every run.  Inputs 0, 1, 2.  Human f = (0, 0, 0) with weight
# 1/8; g = (0, 0, 1) with weight 3/8 (agrees with f on {0, 1}); h = (0, 1, 0) with weight 1/2.
# So K = 3 and log2(1/w([P])) = 1.
cls = [((0, 0, 0), Fr(1, 8)), ((0, 0, 1), Fr(3, 8)), ((0, 1, 0), Fr(1, 2))]
LF = 2
nF = 40
# state: set of refuted members (only h can be refuted, by the question at input 1)
tot = 0.0
p_h_alive = 1.0
for t in range(1, nF + 1):
    # Lambda of the current mixture = sum over the two calls of -ln M(f(x)|x)
    lam_alive = 0.0
    for x in (0, 1):
        mass = sum(w for f, w in cls if f[x] == 0)
        lam_alive += -math.log(float(mass))
    tot += p_h_alive * lam_alive
    p_h_alive *= 0.5               # the question of the round is at input 1 with probability 1/2
say(f"  sum over {nF} rounds of E[Lambda(M^(t))] = {tot:.6f}; L ln(1/w([P])) = {LF * math.log(2):.6f}; L K ln 2 = {LF * 3 * math.log(2):.6f}")
say("    (the bound with the reading of K is attained in the limit here, and is a third of the bound with K)")

# ------------------------------------------------------------------------------------------
say()
say("== G. Section 3.1: tables of the data (Remark 3.2a(i) of proofs/assumptions.md) ==")
# X = [N], N = 1024, one call per run at a uniform input; the human f = 0 with weight 2^-K;
# for every set A of inputs the member '0 on A, 1 elsewhere' with weight c (2N)^-|A|,
# c = (1 - 2^-K)/(1 + 1/(2N))^N.  After s distinct asked inputs (all answered 0), the members
# that fit are those with A containing the asked set.  Pr[mixture answers 1 at an unasked x]:
N = 1024
for K in (100, 1000):
    lnc = math.log1p(-2.0 ** -K) - N * math.log1p(1 / (2 * N))
    res = []
    for s in ((8, 9, 10, 11) if K == 100 else (81, 90, 91, 92, 93)):
        # log of the total weight of the fitting tables, and of those with x in A
        ln_fit = lnc - s * math.log(2 * N) + (N - s) * math.log1p(1 / (2 * N))
        ln_fit_x = lnc - (s + 1) * math.log(2 * N) + (N - s - 1) * math.log1p(1 / (2 * N))
        ln_wf = -K * math.log(2)
        mxl = max(ln_fit, ln_wf)
        num1 = math.exp(ln_fit - mxl) - math.exp(ln_fit_x - mxl)          # tables with x not in A
        den = math.exp(ln_fit - mxl) + math.exp(ln_wf - mxl)
        res.append(f"s = {s}: {num1 / den:.4f}")
    say(f"  K = {K}: Pr[the imitator answers 1, against the human's 0, at an unasked input]: " + "; ".join(res))
say("    (b = log2(2N) = 11 bits per recorded question; n b = K at s = 9.1 for K = 100 and s = 90.9 for K = 1000.")
say("     While the fitting tables outweigh the human the imitator gives the human's answer with probability below 1/2.)")

# ------------------------------------------------------------------------------------------
say()
say("== H. Numbers of the section text ==")
ln2 = math.log(2)
n31 = 10 * 1e4 * ln2 / 0.1
say(f"  3.1: n = L K ln 2/0.1 = {n31:.4g} (L = 10, K = 1e4); /2000 h = {n31 / 2000:.1f} working years ('about 350')")
say(f"  3.1: L K ln 2/n < L iff n > K ln 2; < 1 iff n > L K ln 2 (identities)")
n, L = 1e5, 10
say(f"  3.3: log2(delta n/L) = {math.log2(0.1 * n / L):.3f} at delta = 0.1 -> b <= 9; log2(n/L) = {math.log2(n / L):.3f} -> b <= 13;")
say(f"       2^9 L/n = {2**9 * L / n:.4f} <= 0.1, 2^10 L/n = {2**10 * L / n:.4f} > 0.1; 2^13 L/n = {2**13 * L / n:.4f} < 1 < 2^14 L/n = {2**14 * L / n:.4f}")
# Kraft: in a prefix-free set at most 2^b words have length <= b; check by brute force for b = 4
say("       Kraft: sum over words of 2^-len <= 1 and each word of at most b bits adds at least 2^-b, so at most 2^b words; all strings of at most 9 bits: "
    f"{sum(2**l for l in range(10))} (> 1000 = delta n/L)")
nper = 1e9 * ln2 / (0.1 * 0.1)
say(f"  3.4: K ln 2/(theta delta) at K = 1e9, theta = delta = 0.1: {nper:.3g} answers ('7 10^10'); {nper / 2000:.3g} working years")
for k in (0, 1, 2, 10, 1000):
    gsteps = 7
    Lr = gsteps * (2 * k + 1)
    theta = Fr(k + 1, Lr)
    assert Fr(1, 2) < theta * gsteps <= 1
say("  3.4 (N8 reading): g critical units in 2k + 1 copies, theta = (k + 1)/L: theta g = (k + 1)/(2k + 1), in (1/2, 1] for all k checked")
# R3a consequence: k = floor(zeta a L/(1+D)) faults with failure 0; R3 with theta = (k+1)/L
worst_r3a = 0.0
for zeta in (0.1, 0.5, 1.0):
    for a in (0.05, 0.3, 1.0):
        for D in (0, 1, 5):
            for L_ in (1, 7, 100, 10 ** 4):
                for dp in (0.01, 0.1):
                    K = 50
                    nq = K * ln2 * (1 + D) / (zeta * a * dp)
                    k = math.floor(zeta * a * L_ / (1 + D))
                    excess = L_ * K * ln2 / ((k + 1) * nq)
                    worst_r3a = max(worst_r3a, excess / dp)
say(f"  3.4 (after R3a): with n = K ln 2 (1 + D)/(zeta a delta') the excess L K ln 2/((k + 1) n) over delta' is at most {worst_r3a:.4f} (<= 1) on a grid")
say(f"  3.5: L ln(20)/300 = {math.log(20) / 300:.5f} L ('at most 0.01 L'); by R3 with k + 1 >= 0.1 L: excess <= {math.log(20) / 300 / 0.1:.4f}")

with open(__file__.replace(".py", ".out"), "w") as fh:
    fh.write("\n".join(OUT) + "\n")
