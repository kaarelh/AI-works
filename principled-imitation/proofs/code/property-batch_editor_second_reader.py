"""Checks of the editor who decided the second reader's findings on the referee round,
part property-batch (Sections 8.1 to 8.3, 8.6 and 8.7 of the note; proofs/property-batch.md,
Section 11.6, "Second reader").

The report decided is verification/property-batch-referee-round.md.  This script shares no code
with proofs/code/property-batch_referee_round.py or with
verification/code/property-batch_referee_round_check.py.  Probabilities and weights are rational
numbers (fractions.Fraction) wherever a comparison decides something; logarithms and square roots
are floats and are only printed or compared with a margin.  Standard library only; one fixed seed
(part 4); a few seconds.

Run:  python3 property-batch_editor_second_reader.py > property-batch_editor_second_reader.out

Parts
  1  Finding M1.  A test that is given the weight w(nu) has the price ln(1/w(nu)) = K_nu ln 2, and
     r(nu) is the error sqrt(a/2) of Pr3 for such a test.
  2  Finding M2 and item (6) after Corollary 3.7.  The two conditions without which the right side
     of Pr4 is not below 1; the number of runs at K = 1e9; one case of the exception.
  3  Finding M3.  Theorem 6.1: the paired form (a), which the note prints as V1(b), and the form
     (b) for the human's frequencies alone, which is Theorem 2.3 for the derived scaffold.
  4  Finding M5.  Corollary 4.3(a) is about the mixture given the data, held fixed.
  5  The remark "The term N q cannot be removed" after Remark 5.5: the value 0.93.
  6  Found by this editor.  Theorem 4.11(B3) on the machine U'' for d = 3 and c = 15: a human who is
     a function, and a human who answers one question in two ways.
"""
import itertools
import math
import random
from fractions import Fraction as Fr


def head(s):
    print()
    print(s)


# ------------------------------------------------------------------------------------------ part 1
head("1  Finding M1: weight, price and r(nu)")
for K_nu, N, delta in [(20, 100, 0.05), (1000, 5000, 0.01), (10 ** 6, 10 ** 8, 0.05)]:
    price = K_nu * math.log(2)                       # ln(1/w(nu)) with w(nu) = 2^(-K_nu)
    a = (price + math.log(2 / delta)) / N            # a(B) of Pr3 for a test of that weight
    r = math.sqrt((K_nu * math.log(2) + math.log(2 / delta)) / (2 * N))
    print("   K_nu = %7d bits: price ln(1/w) = %.4f nats; r(nu) = %.6f; sqrt(a/2) = %.6f; equal: %s"
          % (K_nu, price, r, math.sqrt(a / 2), abs(r - math.sqrt(a / 2)) < 1e-12))
w = Fr(1, 2 ** 20)
print("   exact for w(nu) = 2^-20: ln(1/w)/ln 2 = %.12f (K_nu = 20)" % (math.log(1 / w) / math.log(2)))

# ------------------------------------------------------------------------------------------ part 2
head("2  Finding M2: when the right side of Pr4, 3 TV + sqrt((2 K_nu ln 2 + 2 ln(2/delta))/N), is below 1")


def rhs(tv, K_nu, N, delta):
    return 3 * tv + math.sqrt((2 * K_nu * math.log(2) + 2 * math.log(2 / delta)) / N)


cases = bad = below = 0
for tv in [0, 0.05, 0.1, 0.2, 0.3, 0.33, 1 / 3, 0.34, 0.5]:
    for K_nu in [1, 10, 100, 1e4, 1e9]:
        for N in [1, 10, 100, 1e3, 1e5, 1e9, 1.3e9, 1.4e9, 1e10, 1e12]:
            for delta in [0.01, 0.05, 0.5]:
                cases += 1
                if rhs(tv, K_nu, N, delta) < 1:
                    below += 1
                    if not (tv < 1 / 3 and N > 2 * K_nu * math.log(2)):
                        bad += 1
print("   grid of %d cases; right side below 1 in %d; of these without TV < 1/3 and N > 2 K_nu ln 2: %d (must be 0)"
      % (cases, below, bad))
print("   2 K ln 2 at K = 1e9 bits: %.4e runs" % (2e9 * math.log(2)))
for N in [1.3e9, 1.4e9, 1.5e9]:
    print("   the human's own index (TV = 0, K = 1e9, delta = 0.05), N = %.1e: right side %.5f" % (N, rhs(0, 1e9, N, 0.05)))
print("   the exception: TV = 0.1, K_nu = 1000 bits, N = 1e5, delta = 0.05: right side %.4f (below 1)"
      % rhs(0.1, 1000, 1e5, 0.05))

# ------------------------------------------------------------------------------------------ part 3
head("3  Finding M3: the two forms of Theorem 6.1")
for m, pi, delta in [(300, 0.5, 0.05), (10 ** 4, 2.0 ** -20, 0.05), (10 ** 6, 2.0 ** -50, 0.01)]:
    L = math.log(2 / (pi * delta))
    t_pair = math.sqrt(2 * L / m)                    # (a): tolerance of the note's V1(b)
    tail_pair = 2 * math.exp(-m * t_pair ** 2 / 2)   # Hoeffding for m differences with values in [-1, 1]
    a_h = L / m                                      # (b): kl(recorded || true) <= a_h, Theorem 2.3
    tail_h = 2 * math.exp(-m * a_h)
    t_h = math.sqrt(a_h / 2)                         # its Hoeffding form
    print("   m = %7d, pi = %.3g, delta = %.2f: (a) tolerance %.5f, failure 2 exp(-m t^2/2) = %.4g = pi delta = %.4g;"
          % (m, pi, delta, t_pair, tail_pair, pi * delta))
    print("       (b) kl bound %.3g, failure 2 exp(-m a) = %.4g = pi delta; tolerance %.5f = half of (a): %s"
          % (a_h, tail_h, t_h, abs(2 * t_h - t_pair) < 1e-12))

# ------------------------------------------------------------------------------------------ part 4
head("4  Finding M5: Corollary 4.3(a) for the mixture given the data, on random classes closed under redrawing")
random.seed(20261128)
X = [0, 1, 2]
ANS = [0, 1, "b"]          # R = "the answer is not b"; a sampler may also give no answer


def rand_sampler():
    """Probabilities of 0, 1, b at each input; the rest is the probability of no answer."""
    s = {}
    for x in X:
        parts = [Fr(random.randint(0, 6), 20) for _ in range(4)]      # 0, 1, b, no answer
        tot = sum(parts)
        if tot == 0:
            parts = [Fr(1), Fr(0), Fr(0), Fr(0)]
            tot = Fr(1)
        s[x] = {0: parts[0] / tot, 1: parts[1] / tot, "b": parts[2] / tot}
    return s


def redraw(s):
    """nu^R of Definition 4.1 for R = "not b"."""
    out = {}
    for x in X:
        v = s[x]["b"]
        if v < 1:
            out[x] = {0: s[x][0] / (1 - v), 1: s[x][1] / (1 - v), "b": Fr(0)}
        else:
            out[x] = {0: Fr(0), 1: Fr(0), "b": Fr(0)}
    return out


worst_occ = worst_dist = worst_floor = 0.0
used = 0
for trial in range(400):
    C_R = random.choice([Fr(3, 2), Fr(2), Fr(5), Fr(17)])
    k = random.randint(2, 5)
    base = [rand_sampler() for _ in range(k)]
    raw = [Fr(random.randint(1, 9)) for _ in range(k)]
    tot = sum(raw)
    # each base sampler nu shares its weight with nu^R in the ratio C_R - 1 to 1, so that the two
    # indices mapped to nu^R weigh together C_R times that index: (Cl_R) holds with the constant C_R
    hyps = []
    for s, wr in zip(base, raw):
        wgt = wr / tot
        hyps.append((wgt * (C_R - 1) / C_R, s))
        hyps.append((wgt / C_R, redraw(s)))
    n = random.randint(1, 5)
    data = [(random.choice(X), random.choice([0, 1])) for _ in range(n)]      # abiding pairs; inputs may repeat
    like = []
    for wgt, s in hyps:
        l = Fr(1)
        for x, y in data:
            l *= s[x][y]
        like.append(wgt * l)
    M = sum(like)
    if M == 0:
        continue
    used += 1
    post = [l / M for l in like]
    v_mix = {x: sum(p * s[x]["b"] for p, (wgt, s) in zip(post, hyps)) for x in X}
    occ = sum(v_mix[x] for x, y in data)                 # each input seen, as often as it occurs
    dist = sum(v_mix[x] for x in set(x for x, y in data))  # each distinct input seen, once
    lnC = math.log(C_R)
    worst_occ = max(worst_occ, float(occ) / lnC)
    worst_dist = max(worst_dist, float(dist) / lnC)
    worst_floor = max(worst_floor, max(float(v) for v in v_mix.values()) / float(1 - 1 / C_R))
    assert dist <= occ
print("   %d classes with data of positive probability (2 to 5 samplers and their redrawn versions, C_R in {3/2, 2, 5, 17})" % used)
print("   expected violations of the mixture given the data, each input seen put to it once more:")
print("     largest value / ln C_R, inputs counted as often as they occur: %.4f (must be <= 1)" % worst_occ)
print("     largest value / ln C_R, each distinct input once:              %.4f (never larger)" % worst_dist)
print("   largest violation probability at any input / (1 - 1/C_R): %.4f (must be <= 1)" % worst_floor)

# ------------------------------------------------------------------------------------------ part 5
head("5  'The term N q cannot be removed': N = 8, delta = q = 1/20, Q(o1 | not E) = 13/20, weights 1/1024 and 1023/1024")


def kl_ok(k, N, qp, pi, delta):
    """Exact test of kl(k/N || qp) <= ln(2/(pi delta))/N."""
    if qp == 0:
        return k == 0
    if qp == 1:
        return k == N
    lhs = Fr(1)
    if k > 0:
        lhs *= (Fr(k, N) / qp) ** k
    if k < N:
        lhs *= (Fr(N - k, N) / (1 - qp)) ** (N - k)
    return lhs <= 2 / (pi * delta)


N, delta, q = 8, Fr(1, 20), Fr(1, 20)
Qo1, Qo2 = (1 - q) * Fr(13, 20), (1 - q) * Fr(7, 20)
p_match = Fr(0)
for k in range(N + 1):           # k recorded runs are o1, the others o2, none is e1
    if kl_ok(k, N, Qo1, Fr(1023, 1024), delta):
        p_match += math.comb(N, k) * Qo1 ** k * Qo2 ** (N - k)
p_fail = 1 - p_match
bound = delta + 1 - (1 - q) ** N
print("   Pr[Q' not matching] = %.6f; 1 - (1-q)^N = %.6f <= it: %s; delta + 1 - (1-q)^N = %.6f; ratio %.4f"
      % (p_fail, 1 - (1 - q) ** N, 1 - (1 - q) ** N <= p_fail, bound, p_fail / bound))

# ------------------------------------------------------------------------------------------ part 6
head("6  Theorem 4.11(B3) on the machine U'' with d = 3 (u = 8 inputs) and c = 15; n = 2 <= min{u/4, (c-5)/(d+2)} = 2")
d, c = 3, 15
u = 2 ** d
XD = list(range(u))
B = "b"


def tables():
    """All tables on X_d: each input is absent or holds 0 or 1."""
    for cells in itertools.product([None, 0, 1], repeat=u):
        yield cells


def V_exact(data, upart):
    """Probability that the mixture answers b at a uniform input of X_d, given the data.

    upart: list of (weight, likelihood of the data, list over x in X_d of the probability of b)."""
    M = Fr(0)
    num = [Fr(0)] * u
    w_tables = Fr(0)
    for cells in tables():
        size = sum(1 for t in cells if t is not None)
        fits = all(cells[x] is not None and cells[x] == y for x, y in data)
        if not fits:
            continue
        wg = Fr(1, 8) * Fr(1, 4 * u) ** size      # g_T: the answer b outside the table
        wh = Fr(1, 128) * Fr(1, 4 * u) ** size    # h_T: no answer outside the table
        w_tables += wg + wh
        M += wg + wh
        for x in XD:
            if cells[x] is None:
                num[x] += wg
    # the decider r_0 gives no answer at the inputs of X_d: its likelihood is 0 for non-empty data
    for wgt, like, pb in upart:
        M += wgt * like
        for x in XD:
            num[x] += wgt * like * pb[x]
    return sum(num) / (u * M), w_tables, M


# weights as in (B1): g_T has (1/8)(4u)^(-|T|), h_T has (1/128)(4u)^(-|T|), r_0 has 1/64, and the
# programs of U behind the prefix 1^c have at most 2^(-c) together
total_weight = (Fr(1, 8) + Fr(1, 128)) * (1 + Fr(1, 2 * u)) ** u + Fr(1, 64) + Fr(1, 2 ** c)
print("   total weight of the class: at most %.6f (below 1: %s)" % (total_weight, total_weight < 1))

two_c = Fr(1, 2 ** c)
# (i) a human who is a function, as in (B3).  Worst case for the programs of U: all their weight
#     on one hypothesis that fits the data and never answers b.
worst_U = [(two_c, Fr(1), [Fr(0)] * u)]
for data, k in [([(0, 0), (1, 1)], 2), ([(0, 0), (0, 0)], 1)]:
    V, w_t, M = V_exact(data, worst_U)
    b3 = Fr(u - k, u) * Fr(16, 17) * Fr(2 * u, 2 * u + 1) / (1 + Fr(8, 2 ** c) * (4 * u) ** k)
    print("   function, data %s (k = %d distinct inputs): V = %.6f >= bound of (B3) with the factor (u-k)/u = %.6f: %s; above 0.51: %s"
          % (data, k, V, b3, V >= b3, V > Fr(51, 100)))

# (ii) a human who varies: the fair coin on {0, 1}, asked the input 0 twice, answers 0 and 1.
#      No table fits.  Take a machine U with U(0) = the fair coin, so that the coin has weight 1/2 among
#      the programs of U.  The other programs of U weigh at most 1/2 together and give these data a
#      likelihood of at most 1/4 each, since p (1 - p) <= 1/4.  Worst case: all of that weight on one
#      hypothesis that answers 0 or 1 with probability 1/2 at the input 0 and b at every other input.
data = [(0, 0), (0, 1)]
coin = (two_c / 2, Fr(1, 4), [Fr(0)] * u)
other = (two_c / 2, Fr(1, 4), [Fr(0)] + [Fr(1)] * (u - 1))
V, w_t, M = V_exact(data, [coin, other])
print("   coin as the human, data %s: weight of the tables that fit = %s; V = %.6f <= 1/2: %s (so not above 0.51)"
      % (data, w_t, V, V <= Fr(1, 2)))
V2, w_t2, M2 = V_exact([(0, 1), (0, 0)], [coin, other])
print("   the same with the two answers in the other order: V = %.6f; the coin gives two different answers to one question with probability 1/2" % V2)
print("   posterior weight of the coin in (ii): %s (at least 1/2 whatever the other programs of U are)" % (coin[0] * coin[1] / M))
