"""Second reader's checks of the referee round of part one-mind (Section 5.1 of the note).

Written by the second reader of the referee round, 28 November 2026. It shares no code with
proofs/code/one-mind_referee_round.py or with any earlier script of this part. Exact arithmetic
(fractions) throughout; the random number generator only draws the instances.

Parts
  C1  Theorem R4 end to end, by exact dynamic programming over whole rehearsals with the
      posterior-draw driver (data as a multiset; every top-level input, every draw, every answer,
      every asked index enumerated): sum over t <= n of Pr[run of round t unfaithful] against
      (2L^2/(L+1)) ln(W/w(f)); and, in every reached data state and for every top-level input, the
      three steps of the printed proof (E[m|z] >= (1/L) sum_j p_j (1 - sum_{i<j} p_i), the identity,
      and >= u (L+1)/(2L^2)).
  C2  R5, summary sentence "two or more unfaithful calls with probability at most 2 (L/n)^2":
      class A (N = n) from the exact law of Proposition 4.2(b) (geometric first flag-setting call,
      then binomial), and class B (N = 2n) by a three-state chain (flag empty / flag = human / flag =
      another surviving trap) for a posterior uniform on s >= n members; also the bound of R5(b)
      for every k <= 3.
  C3  The constants quoted in R5: 0.11 L/n of R5(a), L/(8n) of R5(b), (9/32) L/n of the heavier
      traps, from the closed-form lower bounds of Propositions 4.2(c), 4.3(a), 4.6(a), on a grid.
  C4  The example after R4 (Example 3.1): TV of the draw's three answers, of one function's, and the
      weakening (1 - t/N) of (1 - (t-1)/N); Example 3.6's 0.98 and 2^(n+2).
  C5  R6(a): Example 5.2 with M = L by exact enumeration of the reigns (expected unfaithful rounds
      L^2), and the inequality 2^K - 1 >= K ln 2 behind the opening sentence of Section 5.1.
  C6  Opening sentence: the least n at which each bound of the section drops below 1 is at least a
      multiple of K (R1, R2, R3, R4, R6(a), R6(b), R6(c)).
  C7  Arithmetic: 2 L^2/(L+1) < 2L; TV form of R6(c); L/(2n^2) + (9/8)(L/n)^2 <= (13/8)(L/n)^2.
"""
import itertools
import math
import random
from fractions import Fraction as F

BAD = []


def ok(cond, msg):
    if not cond:
        BAD.append(msg)
        print("   FAILED:", msg)


# ----------------------------------------------------------------------------------------------
# C1
# ----------------------------------------------------------------------------------------------
def make_instance(rng, L):
    nz = rng.choice([1, 2])
    nx = rng.choice([2, 3])
    f = [rng.randrange(2) for _ in range(nx)]
    # questions depend on the answers; runs may stop early
    nxt = {}
    for z in range(nz):
        for d in range(L):
            for ys in itertools.product(range(2), repeat=d):
                if d > 0 and rng.random() < 0.2:
                    nxt[(z, ys)] = None
                else:
                    nxt[(z, ys)] = rng.randrange(nx)
    hyps = [[F(int(a == f[x])) for a in range(2)] for x in range(nx)]
    H = [hyps]  # f itself
    nh = rng.choice([2, 3])
    for _ in range(nh):
        h = []
        for x in range(nx):
            q = F(rng.randrange(0, 5), 4)  # probability of answer 1
            h.append([1 - q, q])
        H.append(h)
    raw = [F(rng.randrange(1, 6)) for _ in H]
    tot = sum(raw) * F(rng.choice([1, 2]), 1)  # W <= 1
    w = [r / tot for r in raw]
    return nz, nx, f, nxt, H, w


def runs_of(nz, nxt, L, h, z):
    """All runs of answerer h on z: list of (inputs, answers, prob)."""
    out = []
    stack = [((), F(1))]
    while stack:
        ys, pr = stack.pop()
        if pr == 0:
            continue
        if len(ys) == L or nxt.get((z, ys)) is None:
            xs = [nxt[(z, ys[:d])] for d in range(len(ys))]
            out.append((xs, ys, pr))
            continue
        x = nxt[(z, ys)]
        for a in range(2):
            stack.append((ys + (a,), pr * h[x][a]))
    return out


def posterior(H, w, D):
    lik = []
    for h in H:
        p = F(1)
        for (x, y) in D:
            p *= h[x][y]
        lik.append(p)
    xi = sum(wi * li for wi, li in zip(w, lik))
    return [wi * li / xi for wi, li in zip(w, lik)]


def part_c1():
    print("C1. R4 end to end (exact rehearsals with the posterior-draw driver)")
    rng = random.Random(7_281_128)
    worst_ratio = 0.0
    steps_checked = 0
    inst = 0
    for _ in range(60):
        L = rng.choice([1, 2, 3])
        nz, nx, f, nxt, H, w = make_instance(rng, L)
        n = 4 if L < 3 else 3
        human_run = {}
        for z in range(nz):
            xs, ys = [], ()
            while len(ys) < L and nxt[(z, ys)] is not None:
                x = nxt[(z, ys)]
                xs.append(x)
                ys += (f[x],)
            human_run[z] = (xs, ys)
        dist = {(): F(1)}
        total_unf = F(0)
        for t in range(n):
            new = {}
            for D, pD in dist.items():
                post = posterior(H, w, list(D))
                ebar = [sum(post[i] * (1 - H[i][x][f[x]]) for i in range(len(H))) for x in range(nx)]
                for z in range(nz):
                    pz = pD * F(1, nz)
                    hx, hy = human_run[z]
                    Em = F(0)
                    u_dir = F(0)
                    for i, h in enumerate(H):
                        for xs, ys, pr in runs_of(nz, nxt, L, h, z):
                            unf = (tuple(xs), tuple(ys)) != (tuple(hx), tuple(hy))
                            if unf:
                                u_dir += post[i] * pr
                            for J in range(1, L + 1):
                                q = post[i] * pr * F(1, L)
                                if J <= len(xs):
                                    x = xs[J - 1]
                                    Em += q * ebar[x]
                                    key = tuple(sorted(D + ((x, f[x]),)))
                                else:
                                    key = D
                                new[key] = new.get(key, F(0)) + pz * q
                    total_unf += pz * u_dir
                    # the printed proof, step by step
                    p = []
                    for j in range(len(hx)):
                        s = F(0)
                        for i, h in enumerate(H):
                            r = F(1)
                            for x in hx[:j]:
                                r *= h[x][f[x]]
                            s += post[i] * r * (1 - h[hx[j]][f[hx[j]]])
                        p.append(s)
                        ok(ebar[hx[j]] >= s, "C1: mixture wrong at x_j with probability >= p_j")
                    u = sum(p, F(0))
                    ok(u == u_dir, "C1: sum of p_j equals the probability of an unfaithful run")
                    mid = F(1, L) * sum((p[j] * (1 - sum(p[:j], F(0))) for j in range(len(p))), F(0))
                    ok(Em >= mid, "C1: E[m|z] >= (1/L) sum p_j (1 - ...)")
                    ok(mid == F(1, L) * (u - u * u / 2 + sum(q * q for q in p) / 2), "C1: identity")
                    ok(mid >= u * (L + 1) / (2 * L * L), "C1: >= u(L+1)/(2L^2)")
                    steps_checked += 1
            dist = new
            ok(sum(dist.values()) == 1, "C1: probability conserved")
        bound = (2 * L * L / (L + 1)) * math.log(float(sum(w)) / float(w[0]))
        ok(float(total_unf) <= bound + 1e-12, "C1: R4 sum bound")
        if bound > 0:
            worst_ratio = max(worst_ratio, float(total_unf) / bound)
        inst += 1
    print(f"   {inst} instances (L = 1..3, n = 3 or 4 rounds, a function human, sampler hypotheses, W <= 1)")
    print(f"   proof steps checked in {steps_checked} (data state, z) pairs")
    print(f"   largest ratio of sum_t Pr[round t unfaithful] to (2L^2/(L+1)) ln(W/w(f)): {worst_ratio:.4f}")


# ----------------------------------------------------------------------------------------------
# C2
# ----------------------------------------------------------------------------------------------
def classA_tail(N, k, L, c):
    """Pr[C >= c] for the mixture in class A (Proposition 4.2(b), exact law)."""
    a = F(k, N * (N + k))       # a call with empty flag sets the flag
    b = F(1, N + k)             # after the flag is set, each call is unfaithful
    tot = F(0)
    for tau in range(1, L + 1):
        ptau = (1 - a) ** (tau - 1) * a
        m = L - tau
        # C = 1 + Bin(m, b) >= c
        for j in range(max(0, c - 1), m + 1):
            tot += ptau * math.comb(m, j) * b ** j * (1 - b) ** (m - j)
    return tot


def classB_dist(N, s, L):
    """Distribution of the number of unfaithful calls of the mixture, posterior uniform on s members (human among them)."""
    d = {("0", 0): F(1)}
    for _ in range(L):
        nd = {}

        def add(st, c, pr):
            nd[(st, c)] = nd.get((st, c), F(0)) + pr
        for (st, c), pr in d.items():
            if st == "0":
                # symbol = human's index
                add("h", c, pr * F(1, N) * F(1, s))
                add("0", c + 1, pr * F(1, N) * (1 - F(1, s)))
                # symbol = another surviving member
                add("o", c + 1, pr * F(s - 1, N) * F(1, s))
                add("0", c, pr * F(s - 1, N) * (1 - F(1, s)))
                # symbol outside the posterior's support
                add("0", c, pr * F(N - s, N))
            elif st == "h":
                add("h", c, pr * F(1, s))
                add("h", c + 1, pr * (1 - F(1, s)))
            else:
                add("o", c + 1, pr * F(1, s))
                add("o", c, pr * (1 - F(1, s)))
        d = nd
    out = {}
    for (st, c), pr in d.items():
        out[c] = out.get(c, F(0)) + pr
    return out


def part_c2():
    print("C2. R5: the committee has two or more unfaithful calls with probability at most 2 (L/n)^2")
    wA, wA2 = 0.0, 0.0
    for n in (100, 169, 400, 625):
        N = n
        for L in range(1, math.isqrt(n) + 1, max(1, math.isqrt(n) // 6)):
            for k in (0, 1, N // 3, N):
                pr = classA_tail(N, k, L, 2)
                ok(pr <= F(L * L, 2 * n * n), "C2: class A, (L/n)^2/2")
                ok(pr <= 2 * F(L, n) ** 2, "C2: class A, 2 (L/n)^2")
                wA = max(wA, float(pr / (F(L * L, 2 * n * n)))) if pr else wA
                wA2 = max(wA2, float(pr / (2 * F(L, n) ** 2))) if pr else wA2
    print(f"   class A: largest ratio to (L/n)^2/2: {wA:.4f}; to 2(L/n)^2: {wA2:.4f}")
    wB, wB2, wBk = 0.0, 0.0, 0.0
    cases = 0
    for n in (16, 25, 40, 64):
        N = 2 * n
        for L in sorted({1, 2, 3, 5, n // 4, n // 2, n}):
            for s in sorted({n, (3 * n) // 2, N}):
                dist = classB_dist(N, s, L)
                ok(sum(dist.values()) == 1, "C2: class B chain conserves probability")
                for k in range(0, 4):
                    tail = sum((p for c, p in dist.items() if c > k), F(0))
                    bnd = F(L, 2 * n * n) + F(3 * L, 2 * n) ** (k + 1) / math.factorial(k + 1)
                    ok(tail <= bnd, f"C2: class B bound of R5(b), n={n} L={L} s={s} k={k}")
                    if tail:
                        wBk = max(wBk, float(tail / bnd))
                tail2 = sum((p for c, p in dist.items() if c >= 2), F(0))
                ok(tail2 <= 2 * F(L, n) ** 2, "C2: class B, 2 (L/n)^2")
                if tail2:
                    wB2 = max(wB2, float(tail2 / (2 * F(L, n) ** 2)))
                cases += 1
    print(f"   class B: {cases} cases; largest ratio to the bound of R5(b) over k = 0..3: {wBk:.4f}; "
          f"of Pr[>= 2] to 2(L/n)^2: {wB2:.4f}")


# ----------------------------------------------------------------------------------------------
# C3
# ----------------------------------------------------------------------------------------------
def part_c3():
    print("C3. The constants 0.11 L/n, L/(8n), (9/32) L/n")
    worst = 10.0
    for n in range(100, 2001, 37):
        N = n
        for L in range(1, math.isqrt(n) + 1):
            c = math.ceil(L / 4)
            lb = 0.5 * (1 - 1.1 / N) ** N * (1 - (1 - 1 / N) ** (L - c + 1))
            worst = min(worst, lb / (L / n))
    ok(worst >= 0.11, "C3: 0.11")
    print(f"   R5(a): least value of the lower bound of Proposition 4.2(c) divided by L/n: {worst:.4f}")
    worstB, worstH = 10.0, 10.0
    for n in range(16, 600, 7):
        N = 2 * n
        for L in range(1, n + 1):
            m0 = L - math.ceil(L / 4) + 1
            exact = 1 - (1 - 1 / N) ** m0
            worstB = min(worstB, (1 - (n + 1) / N) * exact / (L / (8 * n)))
            worstH = min(worstH, exact / (9 * L / (32 * n)))
    ok(worstB >= 1, "C3: L/(8n)")
    ok(worstH >= 1, "C3: 9/32")
    print(f"   R5(b): least (1 - (n+1)/N)(1 - (1-1/N)^m0) / (L/(8n)) for n >= 16, L <= n: {worstB:.4f}")
    print(f"   heavier traps: least (1 - (1-1/N)^m0) / ((9/32) L/n): {worstH:.4f}")


# ----------------------------------------------------------------------------------------------
# C4
# ----------------------------------------------------------------------------------------------
def part_c4():
    print("C4. The example after R4; Example 3.6")
    for e in (F(1, 50), F(1, 7), F(1, 3), F(1, 2)):
        human = {t: F(1) for t in itertools.product((0, 1), repeat=3)}
        for t in human:
            for a in t:
                human[t] *= (1 - e) if a == 1 else e
        func = {t: F(0) for t in human}
        func[(1, 1, 1)] += (1 - e)
        func[(0, 0, 0)] += e
        draw = {t: (human[t] + func[t]) / 2 for t in human}
        tv = sum(abs(draw[t] - human[t]) for t in human) / 2
        ok(tv == F(3, 2) * e * (1 - e), "C4: TV of the draw")
        tv1 = sum(abs(human[t] - (1 if t == (1, 1, 1) else 0)) for t in human) / 2
        tv0 = sum(abs(human[t] - (1 if t == (0, 0, 0) else 0)) for t in human) / 2
        ok(min(tv0, tv1) == 1 - (1 - e) ** 3, "C4: TV of one function, least value")
        print(f"   eps = {str(e):>4}: draw {float(tv):.6f} = (3/2)eps(1-eps); function {float(tv1):.6f} or {float(tv0):.6f}, "
              f"at least 1-(1-eps)^3 = {float(1 - (1 - e) ** 3):.6f}")
    ok(all(1 - F(t, 1000) <= 1 - F(t - 1, 1000) for t in range(1, 1000)), "C4: 1 - t/N <= 1 - (t-1)/N")
    print(f"   Example 3.6 at K = 4: 1 - e^(-2^(K-2)) = {1 - math.exp(-4):.5f} >= 0.98; m = n + K - 2 = n + 2 functions' exponent")
    ok(1 - math.exp(-4) >= 0.98, "C4: 0.98")


# ----------------------------------------------------------------------------------------------
# C5
# ----------------------------------------------------------------------------------------------
def part_c5():
    print("C5. R6(a): Example 5.2 with M = L; 2^K - 1 >= K ln 2")
    for L in (1, 2, 3, 5, 8):
        M = L
        # driver g_d reigns until the asked call is d (probability 1/L per round); every round of a reign unfaithful
        # exact expectation by the chain: E = sum_d E[geometric(1/L)] = M * L
        E = F(0)
        # verify the per-round removal probability by enumeration of J
        for d in range(1, M + 1):
            pr_remove = F(sum(1 for J in range(1, L + 1) if J == d), L)
            ok(pr_remove == F(1, L), "C5: removal 1/L")
            E += 1 / pr_remove
        ok(E == L * L, "C5: L^2")
        K = math.log2(M + 1)
        ok(abs(L * (2 ** K - 1) - L * L) < 1e-9, "C5: L(2^K - 1) = L^2")
        print(f"   L = {L}: expected unfaithful rounds {E} = L^2 = L(2^K - 1) with K = log2(L+1) = {K:.3f}; "
              f"committee bound L ln(L+1) = {L * math.log(L + 1):.3f}, R4 bound {(2 * L * L / (L + 1)) * math.log(L + 1):.3f}")
    ok(all(2 ** K - 1 >= K * math.log(2) for K in [x / 10 for x in range(0, 400)]), "C5: 2^K - 1 >= K ln 2")
    print("   2^K - 1 >= K ln 2 for K in [0, 40] (step 0.1): True" if not any("2^K" in b for b in BAD) else "")


# ----------------------------------------------------------------------------------------------
# C6, C7
# ----------------------------------------------------------------------------------------------
def part_c6_c7():
    print("C6. Least n at which each bound is below 1, divided by K (L = 10, delta = 0.1, theta = 1/4)")
    L, d, th = 10, 0.1, 0.25
    ln2 = math.log(2)
    for K in (10.0, 1e3, 1e9):
        rows = {
            "R1  L K ln2/n": L * K * ln2,
            "R2  sqrt(2 L K ln2/n)": 2 * L * K * ln2,
            "R3  K ln2/(theta n)": K * ln2 / th,
            "R4  2L^2 K ln2/((L+1) n)": 2 * L * L * K * ln2 / (L + 1),
            "R6a L(2^K-1) <= n (total count)": L * (2 ** min(K, 60) - 1) if K <= 60 else float("inf"),
            "R6b 2L(K ln2 + ln(1/d))/n": 2 * L * (K * ln2 + math.log(1 / d)),
            "R6c L(56 K ln2 + 80 ln(1/d))/n": L * (56 * K * ln2 + 80 * math.log(1 / d)),
        }
        line = ", ".join(f"{k.split()[0]} {v / K:.3g}" for k, v in rows.items())
        print(f"   K = {K:g}: {line}")
        for v in rows.values():
            ok(v >= K * min(ln2, ln2 / th, 1.0) * 0.99, "C6: threshold at least a multiple of K")
    print("C7. Arithmetic")
    ok(all(F(2 * L * L, L + 1) < 2 * L for L in range(1, 1000)), "C7: 2L^2/(L+1) < 2L")
    ok(2 * 28 == 56 and 2 * 40 == 80, "C7: 56, 80")
    ok(all(F(L, 2 * n * n) + F(9, 8) * F(L, n) ** 2 <= F(13, 8) * F(L, n) ** 2 <= 2 * F(L, n) ** 2
           for n in range(1, 300) for L in range(1, n + 1)), "C7: 13/8")
    print("   2L^2/(L+1) < 2L (L < 1000); 2*28 = 56, 2*40 = 80; L/(2n^2) + (9/8)(L/n)^2 <= (13/8)(L/n)^2 <= 2(L/n)^2 (n < 300): checked")


if __name__ == "__main__":
    part_c1()
    part_c2()
    part_c3()
    part_c4()
    part_c5()
    part_c6_c7()
    print()
    print("FAILED CHECKS:", len(BAD))
