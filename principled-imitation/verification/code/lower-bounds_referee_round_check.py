"""Second reader's check of the referee round of the part lower-bounds.

Independent of the editor's script proofs/code/lower-bounds_referee_round.py (no code shared).
Tests the sentences of research/sections/lower-bounds.md that state numbers, after the referee round.
Standard library only.  Deterministic (fixed seeds).  Runs in well under a minute.

Parts
  (A) N2: the two bounds from n >= N - delta (N + L)/p, the converse "fewer than L/(4 delta) + 1",
      K <= log2(L/(2 delta) + 2), the Bayes-risk remark.
  (B) N2a: N p - delta (N + L) >= L (1 - sqrt(2 delta) - delta) - delta with N = ceil(L/sqrt(2 delta)).
  (C) N2b: the steps of the idea and the arithmetic of the bound; the upper bound of Proposition 3.2.
  (D) N2c: arithmetic of the count; Monte Carlo of Protocol AB exactly as the note words it,
      with eta = delta log2(L/delta)/L and n_B = max{1, ceil(L K/(delta log2(1/eta)))}.
  (E) the rare-points class: the chain of the bound; the exact least number of random questions
      for the best deployed system (own dynamic programme); "only if L/delta > 2^27"; "about 7".
  (F) N5: the scaffold as the note words it, brute force over replacement patterns.
  (G) N6 and the comparison with R2: ranges, Lemma 6.2 at the chosen bias, the two numbers of rounds, ratios.
  (H) N2d: (a), (b), (c) and the numbers for K = 1e9, L = 1000, delta = 0.01.
  (I) N3: the protocol with n questions, exactly; one question gives 1/2 + 1/(2N).
  (J) S2 and Remark 4.4a: domination with weights of total below 1; the law of the length.
  (K) N1: the display and the statement for functions on random small protocols, exactly.
"""
import itertools
import math
import random
from fractions import Fraction as Fr

random.seed(20261128)
ok = True


def check(cond, msg):
    global ok
    if not cond:
        ok = False
        print("   FAILED:", msg)


def ceil_fr(x):
    return -((-x.numerator) // x.denominator)


def p_meet(L, N):
    return 1 - (1 - Fr(1, N)) ** L


# ---------------------------------------------------------------- (A) N2
print("(A) N2")
cnt = cnt_int = 0
min_slack = None
for L in range(1, 31):
    for den in range(6, 121):
        dl = Fr(1, den) if den % 2 == 0 else Fr(2, 2 * den + 1)  # mix of deltas <= 1/6
        if dl > Fr(1, 6):
            continue
        N = ceil_fr(L / (2 * dl))
        p = p_meet(L, N)
        lb = N - dl * (N + L) / p
        check(lb >= L / (4 * dl) - Fr(3 * L, 2), f"N2 3L/2 L={L} dl={dl}")
        sl = lb - (L / (4 * dl) - Fr(3 * L, 2))
        min_slack = sl if min_slack is None else min(min_slack, sl)
        if (L / (2 * dl)).denominator == 1:
            check(lb >= L / (4 * dl) - L, f"N2 L L={L} dl={dl}")
            cnt_int += 1
        half = (N + 1) // 2
        check(half < L / (4 * dl) + 1, "converse count")
        check((1 - Fr(half, N)) * p <= dl, "converse failure")
        check(p <= 2 * dl, "p <= 2 delta (Bayes remark)")
        check(math.log2(N + 1) <= math.log2(float(L / (2 * dl)) + 2) + 1e-12, "K bound")
        cnt += 1
print(f"   {cnt} pairs (L, delta <= 1/6): n >= L/(4d) - 3L/2 follows (least slack {float(min_slack):.4f});")
print(f"   {cnt_int} with L/(2d) an integer: n >= L/(4d) - L follows; ceil(N/2) < L/(4d) + 1 cells give failure <= p/2 <= d;")
print("   p <= 2d, so a prior weight below 1/2 on the f_i gives Bayes risk below d when f0 is deployed unasked")
# 4 K ln 2 is the ratio of L K ln2/delta to L/(4 delta)
print("   ratio (L K ln 2/d)/(L/(4d)) = 4 K ln 2 (identity)")

# ---------------------------------------------------------------- (B) N2a
print("(B) N2a")
cnt = 0
worst = 1e9
for L in range(1, 41):
    for k in range(1, 400):
        dl = k / 400
        N = math.ceil(L / math.sqrt(2 * dl))
        p = 1 - (1 - 1 / N) ** L
        lhs = N * p - dl * (N + L)
        rhs = L * (1 - math.sqrt(2 * dl) - dl) - dl
        check(lhs >= rhs - 1e-9, f"N2a L={L} dl={dl}")
        worst = min(worst, lhs - rhs)
        cnt += 1
print(f"   {cnt} pairs with 0 < delta < 1: the bound follows from N p - delta (N + L) (least slack {worst:.4f})")

# ---------------------------------------------------------------- (C) N2b
print("(C) N2b")
for N in range(1, 60):
    for k in range(0, N + 1):
        kap = Fr(k, N)
        e = Fr(sum(range(1, k + 1)) + (N - k) * k, N)
        check(e == k - Fr(k * (k - 1), 2 * N), "step 1 identity")
        check(e >= N * (kap - kap * kap / 2) >= N * kap / 2, "step 1 bounds")
cnt = 0
for L in range(1, 25):
    for den in range(20, 200, 2):
        dl = Fr(1, den)
        N = L / (2 * dl)
        if N.denominator != 1:
            continue
        N = int(N)
        p = p_meet(L, N)
        for m in (1, 2, 3, 7):
            lb = Fr(m * N, 2) * (1 - Fr(2 * L, N) - dl / p)
            check(lb >= (1 - 10 * dl) * m * L / (8 * dl), "N2b numbers")
            # Proposition 3.2: mean number in a chosen block <= (N + 1)/2 = L/(4 delta) + 1/2
            mean = Fr(sum(min(a, N - 1) for a in range(1, N + 1)), N)
            check(mean <= Fr(N + 1, 2) == L / (4 * dl) + Fr(1, 2), "Prop 3.2 mean")
            check((1 - Fr((m + 1) // 2, m)) * p <= dl, "Prop 3.2 failure")
            K = m * math.log2(N)
            check(abs(float((1 - 10 * dl) * m * L / (8 * dl)) - float(1 - 10 * dl) * K * L / (8 * float(dl) * math.log2(L / (2 * float(dl))))) < 1e-6, "K form")
            cnt += 1
print(f"   step 1 of the idea: k - k(k-1)/(2N) >= N kappa/2 for all k <= N < 60; {cnt} cases (L, delta, d):")
print("   (dN/2)(1 - 2L/N - delta/p) >= (1 - 10 delta) d L/(8 delta), the two forms agree, and the protocol of")
print("   Proposition 3.2 has failure <= delta and mean questions per chosen block <= L/(4 delta) + 1/2")

# ---------------------------------------------------------------- (D) N2c
print("(D) N2c")
cnt = 0
for L in (1, 2, 3, 7, 10, 64, 1000):
    for e10 in range(40, 300, 7):
        u = e10 / 10
        dl = L / 2 ** u
        if not (0 < dl < 1):
            continue
        eta = dl * math.log2(L / dl) / L
        check(math.log2(1 / eta) >= u / 2 - 1e-12, "log2(1/eta) >= u/2")
        for K in (0.5, 1, 5, 50, 1e9):
            nB = max(1, math.ceil(L * K / (dl * math.log2(1 / eta))))
            q = nB + K * math.log(2) / eta
            check(q <= 1 + (2 + math.log(2)) * K * L / (dl * u) + 1e-9, "count with 2 + ln 2")
            check(q <= 1 + 2.7 * K * L / (dl * math.log2(L / dl)) + 1e-9, "count 2.7")
            check(L * K / (nB * math.log2(1 / eta)) <= dl + 1e-12, "failure bound")
            cnt += 1
print(f"   {cnt} triples with L/delta >= 16: log2(1/eta) >= log2(L/delta)/2, the count is at most")
print("   1 + (2 + ln 2) K L/(delta log2(L/delta)) <= 1 + 2.7 K L/(delta log2(L/delta)), and L K/(n_B log2(1/eta)) <= delta")


def simulate_ab(members, w, f, zs, nxt, L, dl, rng, reps):
    """Protocol AB as worded in Section 4.3.  Returns (largest number of questions on a simulated path,
    mean over trainings of the exact probability that the deployed vote's run differs from the human's)."""
    K = math.log2(1 / w[f])
    eta = dl * math.log2(L / dl) / L
    nB = max(1, math.ceil(L * K / (dl * math.log2(1 / eta))))
    inputs = sorted({x for g in members for z in zs for x in run(g, z, nxt, L)[0]})  # X1
    human = {z: run(members[f], z, nxt, L) for z in zs}
    most_q = 0
    tot = 0.0
    disagree = 0
    for _ in range(reps):
        alive = list(range(len(members)))
        nq = 0
        votes = []
        while len(votes) < nB:
            W = sum(w[i] for i in alive)

            def wt(x, y):
                return sum(w[i] for i in alive if members[i][x] == y) / W
            split = [x for x in inputs if max(wt(x, 0), wt(x, 1)) <= 1 - eta]
            if split:                                       # step (A)
                x = split[0]
                nq += 1
                alive = [i for i in alive if members[i][x] == members[f][x]]
                continue
            vote = tuple(0 if wt(x, 0) >= wt(x, 1) else 1 for x in range(len(members[0])))
            z = rng.choice(zs)                              # step (B)
            xs, _ = run(vote, z, nxt, L)
            J = rng.randrange(1, L + 1)
            if J <= len(xs):
                x = xs[J - 1]
                nq += 1
                if vote[x] != members[f][x]:
                    disagree += 1
                alive = [i for i in alive if members[i][x] == members[f][x]]
            votes.append(vote)
        most_q = max(most_q, nq)
        bad = sum(1 for v in votes for z in zs if run(v, z, nxt, L) != human[z])
        tot += bad / (len(votes) * len(zs))
    bound = 1 + 2.7 * K * L / (dl * math.log2(L / dl))
    return most_q, bound, tot / reps, nB, disagree


def run(h, z, nxt, L):
    xs, ys = [], []
    for _ in range(L):
        x = nxt(z, tuple(ys))
        if x is None:
            break
        xs.append(x)
        ys.append(h[x])
    return xs, ys


rng = random.Random(7)
worst_rate = 0.0
n_cls = 0
over = 0
n_dis = 0
n_pos = 0
for trial in range(12):
    m = 7
    L = rng.choice((2, 3))
    dl = Fr(1, 8) if L == 2 else Fr(3, 32)
    dl = float(dl)
    mem = set()
    while len(mem) < 8:
        mem.add(tuple(rng.randint(0, 1) for _ in range(m)))
    members = sorted(mem)
    raw = [rng.choice((1, 1, 40)) for _ in members]    # unequal weights: light members survive steps (A)
    w = [r / sum(raw) for r in raw]
    zs = list(range(4))
    table = {}

    def nxt(z, ys, table=table):
        if (z, ys) not in table:
            table[(z, ys)] = rng.randrange(m)
        return table[(z, ys)]
    for z in zs:
        for r in range(L):
            for ys in itertools.product((0, 1), repeat=r):
                nxt(z, ys)
    for f in range(len(members)):
        mq, bound, rate, nB, dis = simulate_ab(members, w, f, zs, nxt, L, dl, rng, 60)
        n_dis += dis
        n_pos += 1 if rate > 0 else 0
        check(mq <= bound, "AB question count")
        worst_rate = max(worst_rate, rate / dl)
        # a Monte Carlo estimate: flag only a clear excess (more than 3 standard errors of a rate <= 1 over 60 reps)
        if rate > dl + 3 * math.sqrt(dl / 60):
            over += 1
        n_cls += 1
check(over == 0, "AB failure clearly above delta")
print(f"   Protocol AB as worded (eta, n_B as in the note), {n_cls} humans in 12 random classes of 8 functions on 7 inputs,")
print("   scaffolds of L = 2 (delta = 1/8) or 3 (delta = 3/32) calls whose questions depend on the answers, 60 trainings each:")
print(f"   (weights 1 or 40, normalised): questions never above the count; {n_dis} audits in all found a disagreement;")
print(f"   {n_pos} humans have a positive estimated rate of unfaithful deployed runs, the largest {worst_rate:.2f} times delta")

# ---------------------------------------------------------------- (E) rare-points class
print("(E) the rare-points class")
cnt = 0
for den in range(8, 200):
    dl = 1 / den
    for L in (1, 2, 5, 10, 100):
        for K in (1, 2, 10, 1000):
            lhs = math.log(2 * (1 - 2 * dl)) * (L * K / (4 * dl) - 1)
            check(lhs >= 0.1 * K * L / dl - 0.4 - 1e-9, "rare chain")
            check(4 * dl / L <= 1, "probability 4 delta/L <= 1")
            cnt += 1
print(f"   {cnt} triples with delta <= 1/8: ln(2(1 - 2 delta))(L K/(4 delta) - 1) >= 0.1 K L/delta - 0.4")


def rare_failure(K, L, dl, n):
    """Exact minimax failure (= Bayes failure under the uniform prior, by symmetry) of the best deployed
    system after n independent random questions: E[1 - 2^(-J)], J the number of distinct unasked rare inputs
    met by the run.  Own dynamic programme over the number of distinct rare inputs asked."""
    q = 4 * dl / L
    # distribution of the number k of distinct rare inputs asked after n draws
    dist = [0.0] * (K + 1)
    dist[0] = 1.0
    for _ in range(n):
        new = [0.0] * (K + 1)
        for k, pr in enumerate(dist):
            if pr == 0.0:
                continue
            pnew = (K - k) * q / K
            new[k] += pr * (1 - pnew)
            if k < K:
                new[k + 1] += pr * pnew
        dist = new
    fail = 0.0
    for k, pr in enumerate(dist):
        u = K - k
        # J: distinct unasked rare inputs met in L calls
        jd = [0.0] * (u + 1)
        jd[0] = 1.0
        for _ in range(L):
            nj = [0.0] * (u + 1)
            for j, pj in enumerate(jd):
                if pj == 0.0:
                    continue
                pn = (u - j) * q / K
                nj[j] += pj * (1 - pn)
                if j < u:
                    nj[j + 1] += pj * pn
            jd = nj
        fail += pr * sum(pj * (1 - 2.0 ** (-j)) for j, pj in enumerate(jd))
    return fail


cases = [(4, 2, 1 / 8), (8, 4, 1 / 8), (8, 4, 1 / 16), (16, 4, 1 / 8), (32, 16, 1 / 32), (20, 10, 1 / 8)]
for K, L, dl in cases:
    lo, hi = 0, 1
    while rare_failure(K, L, dl, hi) > dl:
        hi *= 2
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if rare_failure(K, L, dl, mid) > dl:
            lo = mid
        else:
            hi = mid
    bound = 0.1 * K * L / dl - 0.4
    check(hi >= bound, "rare: exact least n above the bound")
    print(f"   K = {K:2d}, L = {L:2d}, delta = 1/{round(1 / dl):2d}: least n = {hi:5d}; bound {bound:7.1f}; "
          f"R1 count {math.ceil(L * K * math.log(2) / dl):6d}; n/(K L/delta) = {hi / (K * L / dl):.3f}")
print(f"   ln 2/0.1 = {math.log(2) / 0.1:.3f} ('about 7')")
# only if: 0.1x - 0.4 > 1 + 2.7 x/u forces u > 27
for u in (4, 10, 20, 26.9, 27):
    for x in (1, 10, 1e3, 1e9, 1e15):
        check(not (0.1 * x - 0.4 > 1 + 2.7 * x / u), "2^27")
check(0.1 * 1e9 - 0.4 > 1 + 2.7 * 1e9 / 28, "possible above 27")
print("   0.1x - 0.4 > 1 + 2.7x/u fails for all x when u <= 27 and holds for large x when u = 28")
for dl in (Fr(1, 20), Fr(1, 40), Fr(1, 100)):
    check(Fr(2) / (1 - 10 * dl) * 8 == 16 / (1 - 10 * dl), "16/(1-10d)")
print("   rehearsal on the classes of N2b: (2 d L/delta)/((1 - 10 delta) d L/(8 delta)) = 16/(1 - 10 delta)")

# ---------------------------------------------------------------- (F) N5
print("(F) N5")


def n5_run(k, g, regions, values, repl):
    """The scaffold of N5 as the note words it.  values[r] is the member's value on region r;
    repl is a dict call index -> replacement in {0, 1, None (declined)}.  Returns (outcome, calls)."""
    L = g * (k + 1) + k
    calls = 0
    out = 0
    for r in regions:
        c0 = c1 = 0
        used = 0
        while c0 < k + 1 and c1 < k + 1:
            if used == 2 * k + 1 or calls == L:
                return 0, calls             # cut-off
            ans = values[r]
            if calls in repl:
                ans = repl[calls]
            calls += 1
            used += 1
            if ans == 0:
                c0 += 1
            elif ans == 1:
                c1 += 1
        if c1 == k + 1:
            out = 1
    return out, calls


cases = 0
for k in range(0, 3):
    for g in range(1, 3):
        Nreg = 3
        L = g * (k + 1) + k
        for member in range(Nreg + 1):               # 0: zero function; i: 1 on region i - 1
            values = [1 if member == r + 1 else 0 for r in range(Nreg)]
            for regions in itertools.product(range(Nreg), repeat=g):
                o0, c0 = n5_run(k, g, regions, values, {})
                check(c0 == g * (k + 1), "N5 calls of the human system")
                for nr in range(0, k + 2):
                    for pos in itertools.combinations(range(L), nr):
                        for vals in itertools.product((0, 1, None), repeat=nr):
                            o, c = n5_run(k, g, regions, values, dict(zip(pos, vals)))
                            if nr <= k:
                                check(o == o0 and c <= L, f"N5 tolerance k={k} g={g}")
                cases += 1
# k + 1 replacements can change the outcome (zero function, one region)
for k in range(0, 3):
    o, _ = n5_run(k, 1, (0,), [0, 0, 0], {i: 1 for i in range(k + 1)})
    check(o == 1, "k + 1 replacements change the outcome")
for k in range(0, 5):
    for g in range(1, 6):
        for den in (8, 10, 20, 40):
            dl = Fr(g, 2 * g * den)  # makes N = g/(2 delta) = g * den an integer
            L = g * (k + 1) + k
            check(g / (4 * dl) - g == (1 - 4 * dl) * (L - k) / (4 * (k + 1) * dl), "N5 identity")
print(f"   {cases} (k <= 2, g <= 2, member, regions drawn): every pattern of at most k replacements (0, 1 or declined)")
print("   leaves the outcome and stays within L calls; the human system makes g(k + 1) calls; k + 1 replacements")
print("   can change the outcome; g/(4 delta) - g = (1 - 4 delta)(L - k)/(4 (k + 1) delta) exactly")

# ---------------------------------------------------------------- (G) N6
print("(G) N6")


def tau(L, th):
    a, b = 0.5 + th, 0.5 - th
    return 0.5 * sum(math.comb(L, j) * abs(a ** j * b ** (L - j) - b ** j * a ** (L - j)) for j in range(L + 1))


for eps in (1 / 16, 1 / 20, 1 / 64, 1 / 100):
    check(4 * eps <= 0.25 or eps > 1 / 16, "range (a)")
for L in (1, 2, 5, 16, 100, 400):
    for eps in (1 / 64, 1 / 100, 1 / 1000):
        th = 16 * eps / math.sqrt(L)
        check(th <= 0.25 and 2 * L * th * th <= 0.5 + 1e-12, "range (b)")
        check(tau(L, th) >= th * math.sqrt(L) * (1 - 2 * L * th * th) - 1e-12, "Lemma 6.2")
for eps in (0.01, 0.05, 0.1, 0.3):
    s = eps * eps / (2 * (1 + eps))
    check(abs(s + math.sqrt(s * s + 2 * s) - eps) < 1e-12, "R2(b) threshold")
print("   b = 4 eps <= 1/4 iff eps <= 1/16; b = 16 eps/sqrt(L) <= 1/4 and 2 L b^2 <= 1/2 for eps <= 1/64;")
print("   tau_L(b) >= b sqrt(L)(1 - 2 L b^2) by exact binomial sums; s + sqrt(s^2 + 2s) = eps at n = (1 + eps) L K ln 2/eps^2")
print(f"   ratios: (K ln 2/(2 eps^2))/(K/(512 eps^2)) = {256 * math.log(2):.1f}; 8192 ln 2 (1 + eps) from "
      f"{8192 * math.log(2):.0f} to {8192 * math.log(2) * (1 + 1 / 64):.0f} for eps <= 1/64")

# ---------------------------------------------------------------- (H) N2d
print("(H) N2d")
cnt = 0
for den in (5, 8, 10, 20, 40, 100):
    dl = Fr(1, den)
    for L in (1, 2, 5, 10):
        if (L / (2 * dl)).denominator != 1:
            continue
        for r in (1, 3, 10, 1000):
            F = r * dl
            if dl < Fr(1, 4):
                n = L / (4 * dl) - L
                check(r * L / n == 4 * F / (1 - 4 * dl), "(a)")
                check((4 * F / (1 - 4 * dl) < 1) == (F < Fr(1, 4) - dl), "(a) below 1")
            if dl <= Fr(1, 20):
                for d in (1, 4):
                    K = d * math.log2(L / (2 * dl))
                    n = (1 - 10 * dl) * d * L / (8 * dl)
                    check(abs(float(r * L / n) - float(8 * F) * math.log2(L / (2 * dl)) / (float(1 - 10 * dl) * K)) < 1e-9, "(b)")
            for K in (1, 10, 1000):
                for k in (0, 2):
                    n = math.ceil(L * K * math.log(2) / ((k + 1) * float(dl)))
                    check(r * L / n >= float(F) / (K * math.log(2) / (k + 1) + float(dl) / L) - 1e-9, "(c)")
            cnt += 1
K, L, dl = 1e9, 1000, 0.01
be_r = K * math.log(2)
be_b = (1 - 10 * dl) * K / (8 * math.log2(L / (2 * dl)))
print(f"   {cnt} cases: (a), (b), (c) follow from N2, N2b and R1 (R3); 4F/(1 - 4d) < 1 exactly when F < 1/4 - d")
print(f"   K = 1e9, L = 1000, delta = 0.01: K ln 2 = {be_r:.3g}; (1 - 10d) K/(8 log2(L/(2d))) = {be_b:.3g}")

# ---------------------------------------------------------------- (I) N3
print("(I) N3")
for N in range(1, 7):
    for n in range(0, N + 1):
        least = None
        subsets = list(itertools.combinations(range(N), n))
        # members: 0 = zero function, j = 1 on set j - 1; shift i: one call in set i
        for i in range(N):
            for mem in range(N + 1):
                good = Fr(0)
                for I in subsets:
                    if mem >= 1 and (mem - 1) in I:
                        good += 1          # the member is identified
                    else:
                        truth = 1 if mem == i + 1 else 0
                        if i in I:
                            good += 1 if truth == 0 else 0
                        else:
                            good += Fr(1, 2)
                s = good / len(subsets)
                least = s if least is None else min(least, s)
        check(least == Fr(1, 2) + Fr(n, 2 * N), f"N3 protocol N={N} n={n}")
    for a in (Fr(1, 10), Fr(1, 3), Fr(1, 2)):
        check(ceil_fr(2 * a * N) <= N, "ceil(2aN) <= N")
print("   N <= 6, every n <= N: least success probability over shifts and members is exactly 1/2 + n/(2N);")
print("   n = 1 gives 1/2 + 1/(2N); ceil(2aN) <= N for a <= 1/2")

# ---------------------------------------------------------------- (J) S2 and Remark 4.4a
print("(J) S2 and Remark 4.4a")
for _ in range(200):
    nl = random.randint(1, 5)
    nz = random.randint(1, 6)
    laws = []
    for _ in range(nl):
        raw = [random.randint(0, 5) for _ in range(nz)]
        if sum(raw) == 0:
            raw[0] = 1
        laws.append([Fr(x, sum(raw)) for x in raw])
    raw = [random.randint(1, 9) for _ in range(nl)]
    tot = Fr(random.randint(1, 10), 10)            # weights of total at most 1
    pis = [tot * Fr(x, sum(raw)) for x in raw]
    mix = [sum(pis[i] * laws[i][z] for i in range(nl)) / sum(pis) for z in range(nz)]  # proportional to pi_i
    for i in range(nl):
        for z in range(nz):
            check(laws[i][z] <= mix[z] / pis[i], "domination")
print("   200 random families with weights of total at most 1, mixture drawn proportionally: D_i <= mixture/pi_i")


def q3(l):
    return Fr(4, (l + 1) * (l + 2) * (l + 3))


reach = Fr(1)
tail_sum = Fr(0)
for l in range(0, 200):
    check(sum(q3(j) for j in range(l)) == 1 - Fr(2, (l + 1) * (l + 2)), "partial sums")
    check(reach == Fr(2, (l + 1) * (l + 2)), "reach probability")
    check(reach * Fr(2, l + 3) == q3(l), "stop probability")
    reach *= 1 - Fr(2, l + 3)
    if l >= 1:
        tail_sum += Fr(2, (l + 1) * (l + 2))
        check(tail_sum == 1 - Fr(2, l + 2), "mean length partial sums")
    fac = Fr(2 ** l) / q3(l)
    check(fac == Fr(2 ** l * (l + 1) * (l + 2) * (l + 3), 4), "factor")
    check(fac < Fr(2 ** l * (l + 2) ** 3, 4), "below (l+2)^3/4")
    smaller = fac < 2 ** (2 * l + 1)
    check(smaller == (l == 0 or l >= 6), f"comparison with 2^(2l+1) at l={l}")
check(sum(Fr(2 ** l, 2 ** (2 * l + 1)) for l in range(60)) == 1 - Fr(1, 2 ** 60), "weights 2^(-2l-1)")
# the simpler law 1/((l+1)(l+2)): mean length partial sums grow like ln M
mean_simple = sum(Fr(l, (l + 1) * (l + 2)) for l in range(2000))
check(mean_simple > 6, "simpler law has infinite mean")
print("   q_l = 4/((l+1)(l+2)(l+3)): partial sums 1 - 2/((M+1)(M+2)); the procedure that stops at l with")
print("   probability 2/(l+3) reaches l with probability 2/((l+1)(l+2)) and stops there with probability q_l;")
print("   mean length 1 (partial sums 1 - 2/(M+2)); factor 2^l (l+1)(l+2)(l+3)/4 < 2^l (l+2)^3/4;")
print("   it is below 2^(2l+1) exactly for l = 0 and l >= 6 (tested up to 199), exact arithmetic")

# ---------------------------------------------------------------- (K) N1
print("(K) N1")
cnt = 0
for _ in range(300):
    nx = 3
    Y = (0, 1, 2)
    P = [[Fr(random.randint(1, 4)) for _ in Y] for _ in range(nx)]
    P = [[v / sum(row) for v in row] for row in P]
    X0 = {random.randrange(nx)}
    if random.random() < 0.5:
        X0.add(random.randrange(nx))
    Pp = [row[:] for row in P]
    for x in X0:
        raw = [Fr(random.randint(0, 4)) for _ in Y]
        if sum(raw) == 0:
            raw[0] = Fr(1)
        Pp[x] = [v / sum(raw) for v in raw]
    x = random.choice(sorted(X0))
    # protocol: one question at a random input (law qlaw), or nothing; deployed answer at x is a random
    # function of (question, answer) with a declined option (symbol 3)
    qlaw = [Fr(random.randint(0, 3)) for _ in range(nx + 1)]
    if sum(qlaw) == 0:
        qlaw[-1] = Fr(1)
    qlaw = [v / sum(qlaw) for v in qlaw]
    dep = {}
    for xq in range(nx + 1):
        for y in Y:
            raw = [Fr(random.randint(0, 3)) for _ in range(4)]
            if sum(raw) == 0:
                raw[3] = Fr(1)
            dep[(xq, y)] = [v / sum(raw) for v in raw]

    def law(S):
        R = [Fr(0)] * 4
        for xq in range(nx + 1):
            if xq == nx:
                for o in range(4):
                    R[o] += qlaw[xq] * dep[(xq, 0)][o]
            else:
                for y in Y:
                    for o in range(4):
                        R[o] += qlaw[xq] * S[xq][y] * dep[(xq, y)][o]
        return R
    R, Rp = law(P), law(Pp)
    gam = sum(qlaw[xq] for xq in X0)

    def tv(a, b):
        return sum(abs(a[i] - b[i]) for i in range(len(a))) / 2
    Px = P[x] + [Fr(0)]
    Ppx = Pp[x] + [Fr(0)]
    check(tv(R, Px) + tv(Rp, Ppx) >= tv(Px, Ppx) - gam, "N1 display")
    check(tv(R, Rp) <= gam, "N1 TV(R, R') <= gamma")
    cnt += 1
# functions: f(x) = 0, f'(x) = 1 at x in X0
for _ in range(300):
    gam = Fr(random.randint(0, 10), 10)
    # protocol asks x with probability gam; otherwise sees nothing; deploys a random answer
    a = [Fr(random.randint(0, 3)) for _ in range(3)]       # answers 0, 1, declined when nothing asked
    if sum(a) == 0:
        a[2] = Fr(1)
    a = [v / sum(a) for v in a]
    b0 = [Fr(random.randint(0, 3)) for _ in range(3)]
    b0 = [v / sum(b0) for v in b0] if sum(b0) else [Fr(1), Fr(0), Fr(0)]
    b1 = [Fr(random.randint(0, 3)) for _ in range(3)]
    b1 = [v / sum(b1) for v in b1] if sum(b1) else [Fr(0), Fr(1), Fr(0)]
    wrong_f = (1 - gam) * (1 - a[0]) + gam * (1 - b0[0])
    wrong_fp = (1 - gam) * (1 - a[1]) + gam * (1 - b1[1])
    check(wrong_f + wrong_fp >= 1 - gam, "N1 functions")
    if gam == 0:
        check(max(wrong_f, wrong_fp) >= Fr(1, 2), "N1 functions, gamma = 0")
print(f"   {cnt} random pairs of samplers on 3 inputs, X0 of one or two inputs, random protocols with one question")
print("   and random deployed answer laws with a declined answer: the display and TV(R, R') <= gamma hold;")
print("   300 cases for functions: wrong-or-declined probabilities add up to at least 1 - gamma, and to 1/2 each at most once for gamma = 0")

print("all checks passed" if ok else "SOME CHECKS FAILED")
