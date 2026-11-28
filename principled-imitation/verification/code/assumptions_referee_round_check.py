"""Second reader's check of the referee round of the part "assumptions" (28 November 2026).

Usage (from the project folder):
  python3 verification/code/assumptions_referee_round_check.py > verification/code/assumptions_referee_round_check.out

Written without reading the code of proofs/code/assumptions_editor_referee.py; it shares no code with
any other script. It tests the numbers and the small arguments that the referee round put into
research/sections/assumptions.md (Section 3.7, Section 9, Section 10):

  part A  the threshold of I1 ("below 1 only when n exceeds (2L/gamma - 1) K ln 2") and the rounds
          for a failure probability
  part B  the printed idea of I1: exact enumeration of the protocol with one posterior draw per run on
          random scaffolds whose inputs depend on the answers; the exchangeability inequality
          Pr[g' errs first-or-tied] >= 1/2 Pr[g' errs]; the one-round inequality; the three-function
          example of the proof file (Section 7.2)
  part C  "the price of the bet" (Proposition 7.5(a)) as the note prints it: an imitator that answers
          each run with one member, but chooses the member from the run's top-level input
  part D  numbers of Section 9.1, of test 5 and of the paragraph on the imitator built from tests
  part E  Section 3.7: Example 2.3 (0.44), the floors of Examples 3.3 and 3.3a, Theorem 3.2(c) exactly
          on random small instances, Theorem 3.2(b) by simulation on a small scaffold
  part F  N8 and "What survives": the constants, the count of units, the additive-work numbers

Runs in a few seconds and uses little memory.
"""
import itertools
import math
import random
from fractions import Fraction

LN2 = math.log(2)


# ---------------------------------------------------------------- part A
def part_a():
    print("== part A: where the bound of I1 is below 1")
    worst_lo, worst_hi, cases = 1e9, 0.0, 0
    for L in (1, 2, 4, 7, 10, 50, 1000):
        for gam in (1.0, 0.75, 0.5, 0.2, 0.05, 1e-3):
            for K in (0.3, 1, 2, 10, 137, 1e4, 1e9):
                x = gam / (2 * L)
                # smallest real n with 2^K (1-x)^n < 1 is n* = K ln2 / -ln(1-x)
                nstar = K * LN2 / -math.log1p(-x)
                lo = (2 * L / gam - 1) * K * LN2
                hi = (2 * L / gam) * K * LN2
                assert lo <= nstar * (1 + 1e-12) <= hi * (1 + 1e-12) + 1e-12
                # check directly: at n = floor(lo) the bound is still >= 1
                n = math.floor(lo)
                assert K * LN2 + n * math.log1p(-x) >= -1e-9
                worst_lo = min(worst_lo, nstar / lo)
                worst_hi = max(worst_hi, nstar / hi)
                cases += 1
    print(f"  {cases} triples (L, gamma, K): (2L/gamma - 1) K ln 2 <= exact threshold <= (2L/gamma) K ln 2 in every case;"
          f" at n = floor((2L/gamma - 1) K ln 2) the bound is still >= 1 in every case")
    print(f"  ratio exact/lower >= {worst_lo:.4f}, ratio exact/upper <= {worst_hi:.4f}")
    print(f"  L = 1, gamma = 1, K = 1: exact threshold {LN2 / -math.log1p(-0.5):.4f} (= K), lower 0.6931, upper 1.3863")
    bad = 0
    for L in (1, 5, 30):
        for gam in (1.0, 0.1):
            for K in (1, 100):
                for eta in (0.3, 0.01):
                    n = math.ceil((2 * L / gam) * (K * LN2 + math.log(1 / eta)))
                    if 2 ** K * math.exp(-gam * n / (2 * L)) > eta * (1 + 1e-12):
                        bad += 1
    print(f"  n >= (2L/gamma)(K ln 2 + ln(1/delta)) gives 2^K e^(-gamma n/(2L)) <= delta: {bad} failures in 24 cases")


# ---------------------------------------------------------------- part B
def make_instance(rng, nx, nz, L, m):
    # scaffold: for each z a decision tree: history of answers -> next input, or absent = stop
    trees = []
    for _ in range(nz):
        t = {}
        level = [()]
        for d in range(L):
            nxt = []
            for h in level:
                if d > 0 and rng.random() < 0.2:
                    continue
                t[h] = rng.randrange(nx)
                nxt.append(h + (0,))
                nxt.append(h + (1,))
            level = nxt
        trees.append(t)
    fs = set()
    while len(fs) < m:
        fs.add(tuple(rng.randrange(2) for _ in range(nx)))
    fs = sorted(fs)
    rng.shuffle(fs)
    ws = [Fraction(rng.randrange(1, 12)) for _ in range(m)]
    tot = sum(ws) * rng.choice([1, 1, 3])
    ws = [x / tot for x in ws]
    return trees, fs, ws


def run_inputs(tree, g, L):
    h, xs = (), []
    while h in tree and len(xs) < L:
        x = tree[h]
        xs.append(x)
        h = h + (g[x],)
    return xs


def first_err(tree, f, g, L):
    # index (1-based) of the first call of run_f at whose input g differs from f; inf if none
    for j, x in enumerate(run_inputs(tree, f, L), start=1):
        if g[x] != f[x]:
            return j
    return math.inf


def part_b():
    print("== part B: the idea of the proof of I1, by exact enumeration")
    rng = random.Random(7)
    inst = 0
    sets_checked = 0
    worst_exch = Fraction(10)   # smallest ratio Pr[j'<inf, j'<=j] / (1/2 Pr[j'<inf])
    worst_round = Fraction(0)
    per_member_min = Fraction(10)   # smallest ratio (refutation prob of a member) / (gamma/(2L))
    while inst < 80:
        L = rng.choice([1, 2, 3, 4])
        nx = rng.choice([3, 4, 5])
        nz = rng.choice([2, 3, 5])
        m = rng.choice([3, 4, 5, 6])
        trees, fs, ws = make_instance(rng, nx, nz, L, m)
        f = fs[0]
        J = [[first_err(trees[z], f, g, L) for z in range(nz)] for g in fs]
        D = [Fraction(sum(1 for z in range(nz) if J[i][z] < math.inf), nz) for i in range(m)]
        bad = [i for i in range(m) if D[i] > 0]
        if not bad:
            continue
        gam = min(D[i] for i in bad)
        inst += 1
        for r in range(m):
            for sub in itertools.combinations(range(1, m), r):
                S = (0,) + sub
                W = sum(ws[i] for i in S)
                R = sum(ws[i] for i in S if D[i] > 0)
                if R == 0:
                    continue
                post = {i: ws[i] / W for i in S}
                # exchangeability inequality
                lhs = Fraction(0)
                rhs = Fraction(0)
                for g in S:
                    for g2 in S:
                        for z in range(nz):
                            p = post[g] * post[g2] * Fraction(1, nz)
                            if J[g2][z] < math.inf:
                                rhs += p
                                if J[g2][z] <= J[g][z]:
                                    lhs += p
                if rhs > 0:
                    worst_exch = min(worst_exch, lhs / (rhs / 2))
                assert 2 * lhs >= rhs
                # one round of the protocol: draw g from the posterior, run it, ask a uniform call
                removed = Fraction(0)
                refuted = {i: Fraction(0) for i in S}
                for g in S:
                    for z in range(nz):
                        xs = run_inputs(trees[z], fs[g], L)
                        for jj in range(1, L + 1):
                            p = post[g] * Fraction(1, nz) * Fraction(1, L)
                            if jj <= len(xs):
                                x = xs[jj - 1]
                                for i in S:
                                    if fs[i][x] != f[x]:
                                        refuted[i] += p
                                        if D[i] > 0:
                                            removed += p * ws[i]
                sets_checked += 1
                assert removed >= gam / (2 * L) * R
                worst_round = max(worst_round, (R - removed) / (R * (1 - gam / (2 * L))))
                for i in S:
                    if D[i] > 0:
                        per_member_min = min(per_member_min, refuted[i] / (gam / (2 * L)))
    print(f"  {inst} random instances (L <= 4, inputs that depend on the answers, runs that may stop early,"
          f" 3 to 6 functions, total weight 1 or 1/3); {sets_checked} surviving sets that contain the human")
    print(f"  exchangeability: Pr[g' leaves the human's run, no later than g] >= 1/2 Pr[g' leaves it] in every case;"
          f" smallest ratio {float(worst_exch):.4f}")
    print(f"  one round removes at least gamma/(2L) of the weight of the surviving members whose runs differ:"
          f" largest ratio E[weight left]/((1 - gamma/(2L)) weight) = {float(worst_round):.4f}")
    print(f"  per member, the refutation probability can be far below gamma/(2L): smallest ratio {float(per_member_min):.4f}")
    # the three-function example of the proof file, recomputed by hand-coded enumeration
    a, b, c = 0, 1, 2
    tree = {(): a, (0,): b, (1,): c}
    f, g, h = (0, 0, 0), (1, 0, 0), (0, 1, 0)
    fs = [f, g, h]
    ws = [Fraction(1, 100), Fraction(98, 100), Fraction(1, 100)]
    ref = [Fraction(0)] * 3
    for i in range(3):
        xs = run_inputs(tree, fs[i], 2)
        for jj in (1, 2):
            if jj <= len(xs):
                x = xs[jj - 1]
                for k in range(3):
                    if fs[k][x] != f[x]:
                        ref[k] += ws[i] * Fraction(1, 2)
    removed = ref[1] * ws[1] + ref[2] * ws[2]
    print(f"  three-function example: Pr[h refuted in round 1] = {ref[2]} = {float(ref[2]):.4f} (gamma/(2L) = 1/4);"
          f" Pr[g refuted] = {ref[1]}; expected weight removed = {float(removed):.4f} >= (1/4)(0.99) = 0.2475")


# ---------------------------------------------------------------- part C
def part_c():
    print("== part C: 'every imitator that answers each run with one member' (the price of the bet, Section 9.2)")
    # one call per run at an input uniform on {1,2,3}
    X = (1, 2, 3)
    h0 = {1: 0, 2: 0, 3: 0}
    h1 = {1: 1, 2: 1, 3: 1}
    fdag = {1: 1, 2: 0, 3: 0}       # h0 altered on {1}; runs meet the altered set with probability eps = 1/3
    D = lambda u, v: Fraction(sum(1 for x in X if u[x] != v[x]), 3)
    eps = D(fdag, h0)
    print(f"  class {{h0, h1}}, D(h0, h1) = {D(h0, h1)}, so h0 is isolated at every scale gamma <= 1;"
          f" human f = h0 altered on {{1}}: eps = {eps}; D(f, h1) = {D(fdag, h1)} >= eps, so no member is closer")
    # imitator choosing the member from the input of the run
    err = Fraction(sum(1 for x in X if (h1 if x == 1 else h0)[x] != fdag[x]), 3)
    print(f"  imitator 'answer the run with h1 if its input is 1, with h0 otherwise': run differs with probability {err}")
    # imitator choosing the member without seeing the run, any mixture q h1 + (1-q) h0
    worst = min(q * D(fdag, h1) + (1 - q) * D(fdag, h0) for q in (Fraction(k, 10) for k in range(11)))
    print(f"  any imitator that chooses its member without seeing z: run differs with probability >= {worst} = eps")


# ---------------------------------------------------------------- part D
def part_d():
    print("== part D: numbers")
    th = de = 0.1
    for n in (1e5, 50, 1e4, 2e9):
        print(f"  n = {n:9.3g}: K paid for = {n * th * de / LN2:.5g} bits")
    n = 1e9 * LN2 / (th * de)
    print(f"  K = 1e9: n = {n:.4g} answers, {n / 2000:.4g} years of 2000 hours")
    print(f"  certificate ln 20/(theta delta) = {math.log(20) / (th * de):.2f}; at a year per answer {math.ceil(math.log(20) / (th * de))} human-years")
    print(f"  twenty sequential batches: K <= 20 theta delta / ln 2 = {20 * th * de / LN2:.4f} bits")
    print(f"  not deterministic: n = K ln 2/(2 theta^2 delta^2) = {LN2 / (2 * th**2 * de**2):.1f} K"
          f" (from sqrt(K ln2/(2n))/theta = delta)")
    for K in (30, 1000):
        print(f"  test 5 break-even, K = {K}: (K ln 2 + ln 20)/(theta delta) = {(K * LN2 + math.log(20)) / (th * de):.1f}")
    print(f"  Pr6 example: L (20 + 2)/n at L = 10, n = 2200: {10 * 22 / 2200}")
    print(f"  3.4 count quoted from Section 9.1: K ln 2/(theta delta) at K = 1e9 = {1e9 * LN2 / 0.01:.3g} (note: 7e10)")


# ---------------------------------------------------------------- part E
def part_e():
    print("== part E: Section 3.7")
    # Example 2.3: Pr[nu1 never refuted] = prod_k 2/(2 + omega_k), omega_k = 1/(1 + 2^k)
    p = 1.0
    for k in range(200):
        p *= 2 / (2 + 1 / (1 + 2 ** k))
    print(f"  Example 2.3: Pr[the exact member is refuted] = {1 - p:.6f}; afterwards the run of nu2 differs half the time (TV 1/2)")
    for ell, L in ((1, 2), (3, 4), (8, 10)):
        print(f"  Example 3.3 floor (L-1)/(2^ell+1) at ell = {ell}, L = {L}: {(L - 1) / (2 ** ell + 1):.5f}")
    # Monte Carlo of Example 3.3, seed, ell = 3, L = 4, n = 200: expected unfaithful calls of the deployed run
    rng = random.Random(3)
    ell, L, n, reps = 3, 4, 200, 400
    tot = 0.0
    for _ in range(reps):
        s = 0
        alive = set(range(2 ** ell))
        T = rng.randrange(n)
        for t in range(T):
            z = [rng.randrange(L) for _ in range(2 ** ell)]
            alive = {sig for sig in alive if z[sig] == z[s]}
        # deployed run on a fresh z: mixture weights f: 1/2, nu_sig: 2^-(ell+1) for alive sig
        a = len(alive)
        tot += (L - 1) * a / (2 ** ell + a)
    print(f"  Example 3.3 by simulation (seed, ell = 3, L = 4, n = 200, {reps} runs): mean unfaithful calls {tot / reps:.4f}"
          f" >= floor {(L - 1) / (2 ** ell + 1):.4f}")
    a1 = Fraction(1, 32) / (Fraction(1, 2) + Fraction(1, 16))
    print(f"  Example 3.3a floor: (1/32)/(1/2 + 1/16) = {a1}")
    # Theorem 3.2(c): E[w(nu_c*)] <= max_nu Pr[nu_c* = nu], exact on random instances
    rng = random.Random(11)
    worst = Fraction(0)
    for _ in range(2000):
        nh = rng.randrange(2, 8)
        w = [Fraction(rng.randrange(1, 10)) for _ in range(nh)]
        tw = sum(w) * rng.choice([1, 2])
        w = [x / tw for x in w]
        nc = rng.randrange(1, 9)
        pc = [Fraction(rng.randrange(1, 10)) for _ in range(nc)]
        tp = sum(pc)
        pc = [x / tp for x in pc]
        mp = [rng.randrange(nh) for _ in range(nc)]
        E = sum(pc[c] * w[mp[c]] for c in range(nc))
        pr = [sum(pc[c] for c in range(nc) if mp[c] == v) for v in range(nh)]
        assert E <= max(pr)
        worst = max(worst, E / max(pr))
    print(f"  Theorem 3.2(c): E[w(nu_c*)] <= max_nu Pr[nu_c* = nu] on 2000 random instances; largest ratio {float(worst):.4f}")
    # one-to-one map with uniform coins: bound = 1/#values; L^-n for asked indices
    print(f"  one-to-one map, asked indices of n = 3 rounds, L = 4: likeliest value {Fraction(1, 4 ** 3)} = L^-n")
    # Theorem 3.2(b): simulation. Scaffold: one call at input x uniform on {0,1} (L = 1).
    # Human P(1|x) = 0.5 at both inputs; nu(1|x) = 0.8 at x = 0 and 0.5 at x = 1. Mixture irrelevant
    # for d_t since L = 1 and the input law does not depend on the answerer: d = 1/2 H^2 at x = 0.
    H2 = 1 - (math.sqrt(0.5 * 0.8) + math.sqrt(0.5 * 0.2))
    d = 0.5 * H2
    rng = random.Random(5)
    for delta in (0.1, 0.3):
        viol = 0
        reps = 4000
        for _ in range(reps):
            logratio = 0.0
            hit = False
            for t in range(1, 301):
                x = rng.randrange(2)
                y = 1 if rng.random() < 0.5 else 0
                if x == 0:
                    logratio += math.log((0.8 if y else 0.2) / 0.5)
                if logratio > -2 * math.log(delta) - 2 * d * t:
                    hit = True
                    break
            viol += hit
        print(f"  Theorem 3.2(b), simulation (L = 1, H^2 = {H2:.4f} at one of two inputs), delta = {delta}:"
              f" Pr[the likelihood ratio ever exceeds delta^-2 exp(-2 sum d_t) within 300 rounds] = {viol / reps:.4f} <= {delta}")


# ---------------------------------------------------------------- part F
def part_f():
    print("== part F: N8, additive work, 'What survives'")
    worst = 10.0
    cnt = 0
    for g in range(1, 400):
        for N in range(g, 200 * g + 1, max(1, g // 2)):
            de = Fraction(g, 2 * N)
            if de > Fraction(1, 20):
                continue
            de = float(de)
            a = (1 - 10 * de) / (8 * math.log2(g / (2 * de)))
            b = 1 / (16 * math.log2(g / de))
            assert a >= b
            worst = min(worst, a / b)
            cnt += 1
    print(f"  (1 - 10 delta)/(8 log2(g/(2 delta))) >= 1/(16 log2(g/delta)): {cnt} cases, smallest ratio {worst:.4f}")
    for th in (0.1, 0.05, 0.01):
        for L in (10, 101, 10 ** 4):
            k = math.floor(th * L)
            g = L / (2 * k + 1)
            assert g < 1 / (2 * th) + 1e-12 or k == 0
    print("  k = floor(theta L) tolerated faults by replication: g = L/(2k+1) < 1/(2 theta) whenever k = theta L (checked on a grid)")
    print(f"  additive work: (1 - 0.2 - 0.2) K = 0.6 K; 50/0.6 = {50 / 0.6:.2f}, so at most 2^83 candidates")
    for L in (10, 100, 10 ** 4):
        m = L // 10
        print(f"    R3 for this class at L = {L}, k = {m}: L K ln2/((k+1) delta) = {L * LN2 / ((m + 1) * 0.1):.1f} K")
    print(f"  N8 sufficient number 2g K ln 2/delta + 1 vs L K ln 2/((k+1) delta): L/(k+1) = g(2k+1)/(k+1) < 2g")


if __name__ == "__main__":
    part_a()
    part_b()
    part_c()
    part_d()
    part_e()
    part_f()
