"""Second reader of the referee round of part shift-abstain: numerical checks of the sentences of
Sections 6 and 7 of the note (research/sections/shift-abstain.md) that were changed or added in that
round and that carry numbers or bounds.  Written without reading the code of the editor's script
proofs/code/shift-abstain_referee_round.py (only its saved output was compared with a fresh run).

Parts
 A  S1(b) and its example (Example 2.2 of proofs/shift-abstain.md): 0.4975, 0.0463, the factor
    L/(2 ln L), the limit L/(2 - 1/L) > L/2; the second case L = 1000.
 B  S1(a) with the truncated form, on random finite laws.
 C  S4(i), "What it does not say": a kind of call made fewer than L/n times per run in expectation is
    asked fewer than once in expectation over n rounds (the arithmetic of Lemma 1.2: n*E[count]/L).
 D  S4(ii): the two upper factors 2^(2l+1) and 2^l (l+1)(l+2)(l+3)/4 (weights sum to 1), and the
    inversion of l = k + 2 log k + c into 2^k >= 2^l/(2^c l^2).
 E  S5: the ratio 2 ln 2 of Example 3.2(ii); the length K ln 2/q below which the bound is void.
 F  N7(a) and its Idea: the block count of the Idea, min over compositions of N into at most Q+1
    parts of sum floor(b^2/4), is >= (N^2/(Q+1) - (Q+1))/4 and gives the product >= 3N/16 for
    Q + 1 <= N/2; the learner of (c) has product < N/2.  The exact minimum over all deterministic
    learners (brute force, N <= 7) is at least the block count (it is larger in general, because the
    Idea counts only the mistakes inside each block's own gap).
 G  After N7: 2^K min{1/2, 3/(16 j)} - 1 follows from (a); halving finds the threshold with K questions.
 H  Ab2: the top set has at most 1/alpha members and lies in the ratio set (random posteriors with
    ties); the wording "at least as heavy, itself included" differs under ties.
 I  Ab2, "What it does not say": the orders L*K*2^K and L^2*K*4^K of the n at which (d) is small.
 J  Ab3: 2^s - 1 programs of fewer than s bits; with s > 2K + c the bound exceeds 4^K.
 K  Ab4, last row (Theorem 4.5): the second claim follows from the first (exact minimal n by the
    first claim, on a grid); Example 4.5a: the saving N1/2 >= a/(8 sigma) - 1/2.
 L  The table of Section 7.4, row of Thr_eta: L K/(n r) and L K ln 2 2^r/n from Ab1(b) with eta = 2^-r.
 M  The definition of "sound" in the first paragraph of Section 7: a rule that is sound, in the
    note's words, for all functions on a finite domain gives no answer at all, also at asked inputs.

Run:  python3 shift-abstain_referee_round_check.py   (fixed seeds; a few seconds; well below 1 GB)
"""
import itertools
import math
import random
from fractions import Fraction

random.seed(20261128)
OK = []


def check(name, cond, msg=""):
    OK.append((name, bool(cond)))
    print(("PASS " if cond else "FAIL ") + name + ("  " + msg if msg else ""))


# ---------------------------------------------------------------- A
print("A  S1(b), Example 2.2")
def ex22(L, om, n):
    kappa = (1 + om * (L - 1)) / L
    surv = 1 - (1 - kappa) ** n
    left = (1 - om) * L * L * surv / (n * (1 + om * (L - 1)))
    Ebeta = (1 - om) * L * surv / n
    sum_pi = surv / kappa
    dbar_a = (L - 1) * (1 - (1 - om) * sum_pi / n)
    B = (L - 1) / dbar_a  # d_f(a) = L-1, d_f(x0) = 1 = dbar(x0)
    K = math.log2(1 / om)
    claimed = B * L * K * math.log(2) / n
    return left, claimed, B, Ebeta
for (L, om, n, l_exp, c_exp) in [(100, 0.01, 10 ** 4, 0.4975, 0.0463), (1000, 0.001, 10 ** 6, 0.4997, 0.00691)]:
    left, claimed, B, Eb = ex22(L, om, n)
    print(f"   L={L} n={n}: left={left:.4f} claimed={claimed:.4g} B={B:.5f} ratio={left/claimed:.3f} L/(2lnL)={L/(2*math.log(L)):.3f}")
    check(f"A.{L} numbers", round(left, 4) == l_exp and abs(claimed - c_exp) / c_exp < 2e-3)
    check(f"A.{L} 'about L/(2 ln L)'", abs(left / claimed / (L / (2 * math.log(L))) - 1) < 0.02)
    check(f"A.{L} E beta <= L K ln2/n (R1)", Eb <= L * math.log2(1 / om) * math.log(2) / n + 1e-15)
for L in [2, 3, 10, 100, 10 ** 4]:
    check(f"A.limit L={L}", L / (2 - 1 / L) > L / 2)

# ---------------------------------------------------------------- B
print("B  S1(a), truncated form")
viol = 0
for _ in range(20000):
    k = random.randint(1, 6)
    D0 = [random.random() for _ in range(k)]; s = sum(D0); D0 = [x / s for x in D0]
    D1 = [random.random() ** 3 for _ in range(k)]; s = sum(D1); D1 = [x / s for x in D1]
    if random.random() < 0.3:
        D0[0] = 0.0; s = sum(D0); D0 = [x / s for x in D0] if s > 0 else D0
    phimax = random.uniform(0.5, 3)
    Phi = [random.uniform(0, phimax) for _ in range(k)]
    B = random.uniform(0, 4)
    lhs = sum(a * b for a, b in zip(D1, Phi))
    rhs = B * sum(a * b for a, b in zip(D0, Phi)) + phimax * sum(D1[i] for i in range(k) if D1[i] > B * D0[i])
    viol += lhs > rhs + 1e-12
check("B truncated S1(a) on 20000 random cases", viol == 0, f"violations {viol}")

# ---------------------------------------------------------------- C
print("C  S4(i): rare kinds of call")
# A kind of call X0 occurs at each of the L calls independently with prob pc; E[count] = L pc.
# Over n rounds the expected number of questions in X0 is n * E[count]/L = n*pc.
for (L, n, pc) in [(10, 1000, 0.0005), (20, 500, 0.001), (5, 200, 0.004)]:
    Ecount = L * pc
    print(f"   L={L} n={n} E[count]={Ecount:.4f} vs L/n={L/n:.4f}: expected questions in X0 = {n*pc:.3f}")
    check(f"C L={L}", (Ecount < L / n) == (n * pc < 1))

# ---------------------------------------------------------------- D
print("D  S4(ii) and Remark 4.4a")
tot = Fraction(0)
for l in range(0, 400):
    tot += Fraction(4, (l + 1) * (l + 2) * (l + 3))
check("D weights of the lengths: partial sum to 399 equals 1 - 2/(401*402), so the weights add up to 1", tot == 1 - Fraction(2, 401 * 402))
for l in range(0, 60):
    # weight of a program of length l: 2^-l * 4/((l+1)(l+2)(l+3)); factor its inverse
    f2 = Fraction(2 ** l * (l + 1) * (l + 2) * (l + 3), 4)
    f1 = 2 ** (2 * l + 1)
    if not (f2 < f1) == (l == 0 or l >= 6):
        check(f"D comparison l={l}", False)
check("D factor 2^l(l+1)(l+2)(l+3)/4 < 2^(2l+1) exactly for l = 0 and l >= 6 (l < 60)", True)
for c in [0, 3, 10]:
    for k in [1, 2, 5, 20, 100]:
        l = k + 2 * math.log2(k) + c
        if not 2 ** k >= 2 ** l / (2 ** c * l * l) - 1e-9:
            check(f"D inversion k={k} c={c}", False)
check("D inversion 2^k >= 2^l/(2^c l^2) for l = k + 2 log k + c", True)

# ---------------------------------------------------------------- E
print("E  S5")
for K in [3, 10, 100]:
    for q in [0.5, 0.1, 0.01]:
        bound = (1 - q) * K * math.log(2) / q
        ex = K * (1 - q) / (2 * q)
        if abs(bound / ex - 2 * math.log(2)) > 1e-12:
            check("E ratio", False)
        # trivial bound: at most (1-q) t wrong answers among t steps; the bound is below it iff t > K ln2/q
        t0 = K * math.log(2) / q
        if not ((1 - q) * (t0 * 1.01) > bound and (1 - q) * (t0 * 0.99) < bound):
            check("E threshold", False)
check("E Example 3.2(ii) within 2 ln 2; bound non-trivial exactly after K ln2/q steps", True)

# ---------------------------------------------------------------- F
print("F  N7(a) and its Idea")
def block_table(N, Qmax):
    # f[j] = min over compositions of N into at most j positive parts of sum floor(b^2/4)
    INF = 10 ** 18
    prev = [0] + [INF] * N
    out = {}
    for j in range(1, Qmax + 2):
        cur = prev[:]
        for t in range(1, N + 1):
            best = cur[t]
            for b in range(1, t + 1):
                v = prev[t - b] + (b * b) // 4
                if v < best:
                    best = v
            cur[t] = best
        out[j - 1] = cur[N]
        prev = cur
    return out

def best_blocks(N, Q):
    return block_table(N, Q)[Q]

def brute(N, Q):
    # all deterministic learners without abstention: on the all-ones path the learner chooses at each
    # input 1..N-1 to ask or to predict 0/1; after a 0 answer it predicts 0 (optimal, all later labels 0).
    # Minimum over learners of sum over s of Sil(s), with at most Q questions on every run.
    best = None
    for acts in itertools.product((0, 1, 2), repeat=N - 1):  # 2 = ask
        if sum(a == 2 for a in acts) > Q:
            continue
        total = 0
        for s in range(N):
            for x in range(1, N):
                a = acts[x - 1]
                label = 1 if x <= s else 0
                # has a 0 been seen before x? a question at x' < x with x' > s
                seen0 = any(acts[xx - 1] == 2 and xx > s for xx in range(1, x))
                if a == 2:
                    continue
                pred = 0 if seen0 else a
                total += pred != label
        best = total if best is None else min(best, total)
    return best
for N in range(2, 8):
    for Q in range(0, N):
        bv = brute(N, Q)
        if bv < best_blocks(N, Q) or bv < (N * N / (Q + 1) - (Q + 1)) / 4 - 1e-9:
            check(f"F brute N={N} Q={Q}", False)
check("F exact minimum over all deterministic learners without abstention (N <= 7, all Q) is at least the block count of the Idea and the bound of (a)", True)
worst_prod = 1e9
for N in range(2, 121):
    tab = block_table(N, max(0, N // 2 - 1))
    for Q in range(0, N // 2):  # Q + 1 <= N/2
        v = tab[Q]
        if v < (N * N / (Q + 1) - (Q + 1)) / 4 - 1e-9:
            check(f"F (a) N={N} Q={Q}", False)
        prod = v / N * (Q + 1)
        worst_prod = min(worst_prod, prod / N)
        if prod < 3 * N / 16 - 1e-9:
            check(f"F 3N/16 N={N} Q={Q}", False)
    for Q in range(0, N):
        if N % (Q + 1) == 0:
            b = N // (Q + 1)
            Esil = (b - 1) / 2
            if not Esil * (Q + 1) < N / 2:
                check(f"F (c) N={N} Q={Q}", False)
check("F (a) and product >= 3N/16 for Q+1 <= N/2, from the block count (N <= 120); (c) < N/2", True, f"smallest product/N {worst_prod:.4f}")

# ---------------------------------------------------------------- G
print("G  after N7")
for K in range(1, 12):
    N = 2 ** K
    for j in [0.1, 0.375, 0.5, 1, 2, 5, 50]:
        # smallest Q with: Q+1 > N/2 (allowed, no constraint) or (Q+1) >= 3N/(16 j)
        Qmin = None
        for Q in range(0, N):
            if Q + 1 > N / 2 or (Q + 1) * j >= 3 * N / 16:
                Qmin = Q; break
        claim = N * min(0.5, 3 / (16 * j)) - 1
        if Qmin is None or Qmin < claim - 1e-9:
            check(f"G K={K} j={j}", False)
    # halving
    for s in range(N):
        lo, hi, q = 0, N - 1, 0
        while lo < hi:
            mid = (lo + hi + 1) // 2  # ask input x = mid: answer 1 iff s >= mid
            q += 1
            if s >= mid:
                lo = mid
            else:
                hi = mid - 1
        if lo != s or q != K:
            check(f"G halving K={K} s={s}", False)
check("G 2^K min{1/2,3/(16j)} - 1 from (a); halving uses exactly K questions", True)

# ---------------------------------------------------------------- H
print("H  Ab2: top set and ratio set")
tie_diff = 0
for _ in range(20000):
    k = random.randint(1, 8)
    w = [random.choice([1, 2, 3, 4]) * random.random() ** 0 for _ in range(k)] if random.random() < 0.5 else [random.random() for _ in range(k)]
    s = sum(w); w = [x / s for x in w]
    order = sorted(range(k), key=lambda i: -w[i])  # stable: ties in a fixed order
    alpha = random.choice([0.05, 0.1, 0.2, 0.3, 0.5, 1.0])
    top, cum = [], 0.0
    for i in order:
        cum += w[i]
        if w[i] >= alpha * cum - 1e-15:
            top.append(i)
    wmax = max(w)
    ratio = [i for i in range(k) if w[i] >= alpha * wmax - 1e-15]
    if len(top) > 1 / alpha + 1e-9 or not set(top) <= set(ratio):
        check("H top set", False)
    # reader's wording: "total weight of the hypotheses that are at least as heavy, itself included"
    top2 = [i for i in range(k) if w[i] >= alpha * sum(w[j] for j in range(k) if w[j] >= w[i]) - 1e-15]
    tie_diff += set(top2) != set(top)
check("H top set <= 1/alpha members and inside the ratio set (20000 cases)", True, f"cases where the 'at least as heavy' wording gives another set: {tie_diff}")

# ---------------------------------------------------------------- I
print("I  Ab2(d): orders of n")
for K in [10, 20, 30]:
    for L in [10, 100]:
        delta = 0.05
        alpha = 2.0 ** (-K)
        third = L * (K * math.log(2) + math.log(1 / (alpha * delta))) / alpha  # times 1/n
        r = third / (L * K * 2 ** K)
        alpha_s = delta * 2.0 ** (-K)
        G = 0.5 * math.log(1 / (alpha_s * 2.0 ** (-K))) + math.log(1 / delta)  # ln S omitted (>= 0)
        n_s = 2 * G * (L / alpha_s) ** 2  # n at which (L/alpha) sqrt(2G/n) = 1
        rs = n_s / (L * L * K * 4 ** K)
        print(f"   K={K} L={L}: third term = {r:.3f} * L K 2^K / n;  samplers: term 1 at n = {rs:.1f} * L^2 K 4^K (ln S left out)")
        if not (1 <= r <= 3 and rs >= 1):
            check("I orders", False)
check("I the n of (d) is of the order of L K 2^K (functions) and at least L^2 K 4^K (samplers)", True)

# ---------------------------------------------------------------- J
print("J  Ab3")
for s in range(1, 30):
    if sum(2 ** l for l in range(s)) != 2 ** s - 1:
        check("J count", False)
for K in range(1, 40):
    for c in range(0, 5):
        s = 2 * K + c + 1
        if not 2 ** s - 1 > 4 ** K:
            check("J 4^K", False)
check("J 2^s - 1 strings shorter than s; with s > 2K + c (c >= 0) the bound exceeds 4^K", True)

# ---------------------------------------------------------------- K
print("K  Ab4 last row and Example 4.5a")
bad = 0
for L in [1, 2, 5, 10, 50]:
    for sig in [0.2, 0.05, 0.01, 0.001]:
        for a in [0.0, 0.1, 0.3, 0.5, 0.8]:
            N0f = (1 - a) * L / (2 * sig)
            N0 = round(N0f)
            if abs(N0 - N0f) > 1e-9 or N0 < 1:
                continue
            p = 1 - (1 - 1 / N0) ** L
            # first claim: sig >= ((N0 - n) p - L a)/(N0 + L)  ->  smallest n allowed
            nmin = N0 - (sig * (N0 + L) + L * a) / p
            second = (1 - a) ** 2 * L / (4 * sig) - L
            bad += nmin < second - 1e-9
check("K second claim of Theorem 4.5 follows from the first on the grid", bad == 0, f"violations {bad}")
for (L, sig) in [(10, 1e-3), (10, 1e-4), (10, 1e-5)]:
    # pi with p_pi = 1-(1-pi)^L = 4 sig; N1 with a = 1 - (1 - N1 pi)^L ~ 0.2
    pi = 1 - (1 - 4 * sig) ** (1 / L)
    N1 = math.floor((1 - (1 - 0.2) ** (1 / L)) / pi)
    a = 1 - (1 - N1 * pi) ** L
    print(f"   L={L} sigma={sig}: N1={N1} a={a:.3f} N1/2={N1/2} a/(8 sigma)-1/2={a/(8*sig)-0.5:.1f} 1/(1-a)^2={1/(1-a)**2:.2f}")
    if not N1 / 2 >= a / (8 * sig) - 0.5 - 1e-9:
        check("K Example 4.5a", False)
check("K Example 4.5a: N1/2 >= a/(8 sigma) - 1/2 (saving of order p_a/p_s)", True)

# ---------------------------------------------------------------- L
print("L  table row Thr_eta")
for r in [1, 3, 10]:
    eta = 2.0 ** (-r)
    L, K, n = 7, 40, 10 ** 5
    w = L * K / (n * math.log2(1 / eta)); ab = L * K * math.log(2) / (n * eta)
    if abs(w - L * K / (n * r)) > 1e-15 or abs(ab - L * K * math.log(2) * 2 ** r / n) > 1e-12:
        check("L", False)
check("L L K/(n r) and L K ln2 2^r/n", True)

# ---------------------------------------------------------------- M
print("M  'sound for a set of functions' as the first paragraph of Section 7 defines it")
# domain {0,1,2}, answers {0,1}; data: input 0 asked, answer 0.  'Sound for all functions' in the
# note's words: every answer given is the answer of each function.  Then no answer can be given at the
# asked input 0 either, since the functions differ there.  With 'each function that fits the data'
# the answer 0 at input 0 is allowed.
funcs = list(itertools.product((0, 1), repeat=3))
fits = [g for g in funcs if g[0] == 0]
allowed_all = [y for y in (0, 1) if all(g[0] == y for g in funcs)]
allowed_fit = [y for y in (0, 1) if all(g[0] == y for g in fits)]
print(f"   answers allowed at the asked input: note's wording {allowed_all}, with 'that fit the data' {allowed_fit}")
check("M the note's wording forbids answering the asked input (row 1 of the table says only unasked inputs are refused)", allowed_all == [] and allowed_fit == [0])

print()
print("all passed" if all(c for _, c in OK) else "SOME FAILED", f"({sum(c for _, c in OK)}/{len(OK)})")
