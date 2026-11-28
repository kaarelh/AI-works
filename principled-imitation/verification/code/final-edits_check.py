"""Checks behind verification/final-edits-check.md (accuracy of the sentences that commit 4ba0bf99 added or changed).

Usage, from the project folder:  python3 verification/code/final-edits_check.py
It reads files of the project and writes nothing.  Standard library only; it runs in a few seconds.

Parts:
  1. Coverage in bits (Section 0, answer 2; README, answer 2; Section 10, test 1).
  2. What a working life of answers pays for (Section 7.4, "What it does not say" (iv) after Ab6).
  3. "After n >= 30 L (b ln 2 + ln(1/delta))/eps rounds ... nothing is refused, with probability at least
     1 - 3 delta" and "about thirty times the price of R1" (Section 0, answer 7; README, answer 7).
  4. The bound of Ab2(d) with a plausible set that is certain to contain the human.
  5. What the data can show about the bound b: exact enumerations for Ab5 and for a rehearsal (Ab6).
  6. Enumeration with a bound b >= K that is not a rock (the sentence before the block on batches).
  7. The classes of the twenty-two objections (proofs/assumptions.md, Section 8).
  8. The certificate V1(a) for a pool; the example behind the last sentence of Section 0, answer 8.
  9. R7 for every set of inputs, with a human in the class, outside it, and one who varies (exact).
 10. Every sentence that the report quotes for replacement occurs exactly once in the named file.
"""
import itertools
import math
import pathlib
import re
from fractions import Fraction as Fr

ROOT = pathlib.Path(__file__).resolve().parents[2] if "__file__" in globals() else pathlib.Path(".")
if not (ROOT / "research" / "sections").exists():          # run from a scratch copy: use the project path
    ROOT = pathlib.Path("/home/user/AI-works/principled-imitation")
LN2 = math.log(2)


def head(s):
    print()
    print("=" * 100)
    print(s)
    print("=" * 100)


# ----------------------------------------------------------------------------------------------------
head("1. Coverage in bits.  Formula: failure probability <= 2^b L/n for a prefix-free language\n"
     "   (proofs/rehearsal-core.md, 'In bits' after Proposition 5.6; proofs/assumptions.md, Corollary 3.2')")
n, L = 10**5, 10
print(f"n = {n}, L = {L}")
print(f"log2(delta n/L) for delta = 0.1 : {math.log2(0.1 * n / L):.4f}   -> programs of at most "
      f"{math.floor(math.log2(0.1 * n / L))} bits")
print(f"log2(n/L)                      : {math.log2(n / L):.4f}   -> no delta < 1 reaches beyond "
      f"{math.floor(math.log2(n / L))} bits")
print(" b | 2^b L/n (prefix-free) | 1 - 2^b L/n | (2^(b+1)-1) L/n (all binary strings as programs)")
for b in range(8, 15):
    pf = Fr(2**b * L, n)
    al = Fr((2**(b + 1) - 1) * L, n)
    print(f"{b:2d} | {float(pf):21.4f} | {float(1 - pf):11.4f} | {float(al):.4f}")
bmax_01 = max(b for b in range(40) if Fr(2**b * L, n) <= Fr(1, 10))
bmax_1 = max(b for b in range(40) if Fr(2**b * L, n) < 1)
print(f"largest b with 2^b L/n <= 0.1: {bmax_01};  largest b with 2^b L/n < 1: {bmax_1}")
bmax_all = max(b for b in range(40) if Fr((2**(b + 1) - 1) * L, n) <= Fr(1, 10))
print(f"if all binary strings count as programs, the largest b with (2^(b+1)-1) L/n <= 0.1 is {bmax_all}"
      f" (for b = 9 the bound is {float(Fr((2**10 - 1) * L, n)):.4f} > 0.1)")
assert bmax_01 == 9 and bmax_1 == 13 and bmax_all == 8

# ----------------------------------------------------------------------------------------------------
head("2. A working life of answers (n = 10^5), L = 10, eps = eps' = 0.1, delta = 0.05.\n"
     "   Formulas: n >= 4 L (b ln 2 + ln(1/delta))/(eps eps')            (proofs/shift-abstain.md, Corollary 7.12);\n"
     "             n >= 2 L ceil(1/eps) (b ln 2 + ln(1/delta))/eps'      (Corollary 7.12 with item 3a of Theorem 7.11);\n"
     "             L K ln 2/n <= 0.1                                      (R1; proofs/rehearsal-core.md, Proposition 5.2(a))")
n, L, delta = 10**5, 10, 0.05
eps = Fr(1, 10)
epsp = Fr(1, 10)
ceil_inv = math.ceil(1 / eps)                      # exact: eps is a fraction
price = lambda b: 4 * L * (b * LN2 + math.log(1 / delta)) / float(eps * epsp)
price3a = lambda b: 2 * L * ceil_inv * (b * LN2 + math.log(1 / delta)) / float(epsp)
b_real = (n * float(eps * epsp) / (4 * L) - math.log(1 / delta)) / LN2
b3a_real = (n * float(epsp) / (2 * L * ceil_inv) - math.log(1 / delta)) / LN2
print(f"ceil(1/eps) = {ceil_inv}")
print(f"price of Corollary 7.12:      b <= {b_real:.3f}  -> {math.floor(b_real)} bits;  "
      f"n(31) = {price(31):.0f} <= 10^5 < n(32) = {price(32):.0f}")
print(f"with item 3a of Theorem 7.11: b <= {b3a_real:.3f}  -> {math.floor(b3a_real)} bits;  "
      f"n(67) = {price3a(67):.0f} <= 10^5 < n(68) = {price3a(68):.0f}")
K_R1 = 0.1 * n / (L * LN2)
print(f"R1 at failure probability 0.1: K = 0.1 n/(L ln 2) = {K_R1:.1f}   ('about 1440 bits')")
print(f"Section 9.1, first row (R3, theta = delta = 0.1): K = n theta delta/ln 2 = {n * 0.01 / LN2:.1f}")
K_R6b = (0.1 * n / (2 * L) - math.log(1 / delta)) / LN2
print(f"for comparison, R6(b) at 0.1 with delta = 0.05: K = {K_R6b:.1f}")
assert math.floor(b_real) == 31 and math.floor(b3a_real) == 67 and price(31) <= n < price(32)
assert price3a(67) <= n < price3a(68) and abs(K_R1 - 1442.7) < 0.05

# ----------------------------------------------------------------------------------------------------
head("3. 'After n >= 30 L (b ln 2 + ln(1/delta))/eps rounds the rule refuses nothing, with probability\n"
     "   at least 1 - 3 delta, on a batch of at least (b ln 2 + ln(1/delta))/eps independent tasks'.\n"
     "   Source: proofs/shift-abstain.md, Theorem 7.11, items 3 and 4:\n"
     "   gamma_Pi = 2 L (b ln 2 + ln(1/delta))/n;  event of probability >= 1 - 2 delta;  item 4 needs\n"
     "   eps >= 2 e^2 gamma_Pi and eps m >= b ln 2 + ln(1/delta'), and gives probability > 1 - delta'.")
e2 = math.e**2
print(f"e^2 = {e2:.4f} (note: 7.4);  2 e^2 = {2 * e2:.4f} (note: 14.8);  4 e^2 = {4 * e2:.4f} (Section 0: 30)")
assert e2 <= 7.4 and 2 * e2 <= 14.8 and 4 * e2 <= 30
# (i) n >= 30 L (...)/eps implies eps >= 2 e^2 gamma_Pi
worst = 0.0
for b in (1, 5, 31, 100, 1000):
    for L_ in (1, 2, 10, 100):
        for d in (0.3, 0.1, 0.05, 0.001):
            for e in (1.0, 0.5, 0.1, 0.01):
                n_ = 30 * L_ * (b * LN2 + math.log(1 / d)) / e
                gam = 2 * L_ * (b * LN2 + math.log(1 / d)) / n_
                worst = max(worst, 2 * e2 * gam / e)
print(f"(i)   with n = 30 L (b ln 2 + ln(1/delta))/eps:  2 e^2 gamma_Pi/eps = {worst:.4f} <= 1 on the whole grid")
assert worst <= 1
# (ii) the Chernoff step: kl(eps || p) >= eps when p <= eps/e^2, and the exact binomial tail
def kl(a, p):
    if a >= 1:
        return math.log(1 / p)
    return a * math.log(a / p) + (1 - a) * math.log((1 - a) / (1 - p))
mn = min(kl(e, e / e2 * s) / e for e in [k / 200 for k in range(1, 200)] for s in (1.0, 0.9, 0.5, 0.1, 0.01))
print(f"(ii)  min of kl(eps || p)/eps over eps in (0,1) and p <= eps/e^2 (grid): {mn:.4f} >= 1")
assert mn >= 1
def binom_tail_gt(m, p, t):
    """Pr[Bin(m, p) > t], exact summation in floating point."""
    k0 = math.floor(t) + 1
    tot = 0.0
    for k in range(k0, m + 1):
        tot += math.exp(math.lgamma(m + 1) - math.lgamma(k + 1) - math.lgamma(m - k + 1)
                        + k * math.log(p) + (m - k) * math.log1p(-p))
    return tot
worst_ratio = 0.0
for m in (5, 20, 50, 200, 1000):
    for e in (0.05, 0.1, 0.3, 0.7):
        for s in (1.0, 0.5, 0.1):
            p = e / e2 * s
            worst_ratio = max(worst_ratio, binom_tail_gt(m, p, e * m) / math.exp(-e * m))
print(f"(iii) largest ratio Pr[Bin(m, p) > eps m] / exp(-eps m) with p <= eps/e^2 (60 cases): {worst_ratio:.4f} <= 1")
assert worst_ratio <= 1
# (iv) the union bound and the two events
print("(iv)  2^b exp(-eps m) <= delta  if  eps m >= b ln 2 + ln(1/delta)   (identity);")
print("      (1 - 2 delta)(1 - delta) - (1 - 3 delta) = 2 delta^2 >= 0, so the two events together have")
print("      probability at least 1 - 3 delta (the batch must be independent of the rehearsal).")
for d in (0.3, 0.1, 0.05, 0.01):
    assert (1 - 2 * d) * (1 - d) >= 1 - 3 * d
# (v) the ratio to the price of R1
print("(v)   price over the price L K ln 2/eps of R1 at failure probability eps, with b = K:")
print("      30 (1 + ln(1/delta)/(K ln 2));  with 4 e^2 in the place of 30 in brackets")
for K in (31, 100, 1000, 10**9):
    for d in (0.05, 0.01):
        r = 30 * (1 + math.log(1 / d) / (K * LN2))
        print(f"      K = {K:>10}, delta = {d}: {r:6.2f}  [{r * 4 * e2 / 30:6.2f}]")
b, L, d, e = 31, 10, 0.05, 0.1
print(f"      example b = 31, L = 10, eps = 0.1, delta = 0.05: n >= {30 * L * (b * LN2 + math.log(1 / d)) / e:.0f} rounds, "
      f"batch of at least {(b * LN2 + math.log(1 / d)) / e:.0f} tasks")
bb = (10**5 * 0.1 / (30 * 10) - math.log(1 / 0.05)) / LN2
print(f"      with n = 10^5, L = 10, eps = 0.1, delta = 0.05 the condition with 30 holds for b <= {bb:.2f}")

# ----------------------------------------------------------------------------------------------------
head("4. Ab2(d) for a deterministic human with alpha = 2^(-K) (a top set that is certain to contain f).\n"
     "   Third term of the bound: L (K ln 2 + ln(1/(alpha delta)))/(alpha n) = L (2 K ln 2 + ln(1/delta)) 2^K/n\n"
     "   (proofs/shift-abstain.md, Theorem 5.6(a) with N_C = 1/alpha, and Remark 7.8(ii))")
for K in (10, 20, 30):
    Lx, dx = 10, 0.05
    n_need = Lx * (2 * K * LN2 + math.log(1 / dx)) * 2**K / 0.1
    print(f"K = {K}: this term is 0.1 at n = {n_need:.3g};   L K 2^K = {Lx * K * 2**K:.3g}")

# ----------------------------------------------------------------------------------------------------
head("5. What the data can show about the bound b (K = log2(1/w(human)), H_b = members of weight >= 2^(-b),\n"
     "   V = members of H_b that fit the answers).")

def bat(V, batch, eps, value):
    """The loop of Bat_eps / RBat_eps.  V: list of members, the first is h.  value(c, z) is the answer (or run)."""
    m = len(batch)
    h = V[0]
    S = set(range(m))
    while True:
        took = None
        for c in V:
            diff = [j for j in S if value(c, batch[j]) != value(h, batch[j])]
            if len(diff) > eps * m:
                took = diff
                break
        if took is None:
            return S
        S -= set(took)

print("5a. Ab5, questions drawn independently from one law.")
X = list(range(6))
members = {                      # name: (weight, function as a tuple over X)
    "h": (Fr(1, 2), (0, 0, 0, 0, 0, 0)),
    "g": (Fr(1, 4), (0, 0, 1, 0, 0, 0)),
    "f": (Fr(1, 64), (0, 0, 0, 1, 1, 1)),        # the human: K = 6
}
mu = {0: Fr(1, 3), 1: Fr(1, 3), 2: Fr(1, 3)}       # the law of the questions gives no mass to 3, 4, 5
b = 2
Hb = [k for k, (w, _) in members.items() if w >= Fr(1, 2**b)]
f = members["f"][1]
print(f"   class: h (weight 1/2), g (1/4), f (1/64, the human, K = 6);  b = {b};  H_b = {Hb}")
nq = 4
tot_empty = Fr(0)
outcomes = {}
for qs in itertools.product(mu, repeat=nq):
    pr = Fr(1)
    for x in qs:
        pr *= mu[x]
    V = [k for k in Hb if all(members[k][1][x] == f[x] for x in qs)]
    if not V:
        tot_empty += pr
        continue
    batch = [3, 4, 5, 3, 4, 5, 0, 1]
    S = bat(V, batch, Fr(1, 4), lambda c, z: members[c][1][z])
    wrong = sum(1 for j in S if members[V[0]][1][batch[j]] != f[batch[j]])
    key = (tuple(V), len(batch) - len(S), wrong)
    outcomes[key] = outcomes.get(key, Fr(0)) + pr
print(f"   after {nq} questions from mu, under the human f (K = 6 > b = 2):")
print(f"   Pr[no member of H_b fits, so that the data refute b >= K] = {tot_empty} = {float(tot_empty):.4f}")
for (V, refused, wrong), pr in sorted(outcomes.items(), key=lambda kv: -kv[1]):
    print(f"   Pr = {float(pr):.4f}: V = {list(V)}; on the batch (3,4,5,3,4,5,0,1) with eps = 1/4 the rule refuses "
          f"{refused} positions and gives {wrong} wrong answers (allowed by (a) if f were in V: 2)")
print("   The law of the questions does not depend on the human, and f and every member of V give the recorded")
print("   answers; so each such data set has the same probability under f as under a member of V.")

print()
print("5b. A rehearsal (Protocol R with the mixture as driver), exact law of the data under each human.")
INP = ("a", "b", "c")
cls = {                          # functions on the inputs a, b, c
    "f":  (Fr(1, 16), {"a": 0, "b": 0, "c": 0}),
    "g1": (Fr(1, 2),  {"a": 0, "b": 0, "c": 1}),
    "g2": (Fr(1, 4),  {"a": 0, "b": 1, "c": 0}),
    "g3": (Fr(1, 8),  {"a": 1, "b": 0, "c": 0}),
    "g4": (Fr(1, 16), {"a": 1, "b": 1, "c": 1}),
}
Lsc = 2                          # the scaffold: call 1 at a; call 2 at b if the first answer is 0, at c otherwise


def fits(name, data):
    return all(cls[name][1][x] == y for x, y in data)


def mix_prob(data, x, y):
    tot = sum(w for k, (w, _) in cls.items() if fits(k, data))
    return sum(w for k, (w, g) in cls.items() if fits(k, data) and g[x] == y) / tot


def run_of(name):
    g = cls[name][1]
    y1 = g["a"]
    x2 = "b" if y1 == 0 else "c"
    return ("a", y1, x2, g[x2])


def rehearse(human, n):
    """Exact law of the list of recorded pairs after n rounds when `human` answers."""
    law = {(): Fr(1)}
    for _ in range(n):
        new = {}
        for data, pr in law.items():
            for y1 in (0, 1):
                p1 = mix_prob(data, "a", y1)
                if p1 == 0:
                    continue
                x2 = "b" if y1 == 0 else "c"
                for J in (1, 2):                  # the second answer of the mixture does not matter for the question
                    x = "a" if J == 1 else x2
                    d2 = data + ((x, cls[human][1][x]),)
                    new[d2] = new.get(d2, Fr(0)) + pr * p1 * Fr(1, Lsc)
        law = new
    return law

nr = 4
laws = {k: rehearse(k, nr) for k in cls}
bad = 0
pairs = 0
for u, v in itertools.combinations(cls, 2):
    for data in set(laws[u]) | set(laws[v]):
        if fits(u, data) and fits(v, data):
            pairs += 1
            if laws[u].get(data, 0) != laws[v].get(data, 0):
                bad += 1
print(f"   class of 5 functions, scaffold of L = 2 calls whose second input depends on the first answer, n = {nr} rounds.")
print(f"   data lists that two members both fit, over all 10 pairs of members: {pairs};  "
      f"with different probability under the two as the human: {bad}")
assert bad == 0
b = 3
Hb = sorted((k for k, (w, _) in cls.items() if w >= Fr(1, 2**b)), key=lambda k: -cls[k][0])
print(f"   b = {b}: H_b = {Hb} (weights 1/2, 1/4, 1/8);  the human f has weight 1/16, K = 4 > b.")
for nn in (1, 2, 4, 6, 8):
    law = rehearse("f", nn)
    p_empty = Fr(0)
    p_silent_one = Fr(0)         # RBat with eps = 1 on the one task: the run of h is delivered
    p_silent_strict = Fr(0)      # eps < 1 on a batch of one task: delivered only if all of V make one run
    for data, pr in law.items():
        V = [k for k in Hb if fits(k, data)]
        if not V:
            p_empty += pr
            continue
        if run_of(V[0]) != run_of("f"):
            p_silent_one += pr
        runs = {run_of(k) for k in V}
        if len(runs) == 1 and runs != {run_of("f")}:
            p_silent_strict += pr
    print(f"   n = {nn}: Pr[V empty: the rehearsal shows that b < K] = {float(p_empty):.4f};  "
          f"Pr[V not empty and the run delivered for eps = 1 is not the human's] = {float(p_silent_one):.4f};  "
          f"the same for eps < 1 (a batch of one task) = {float(p_silent_strict):.4f}")
print("   So with b < K the rule goes wrong without a sign for as long as some member of H_b fits, and every such")
print("   data list is exactly as probable as under a human in V: no test of the data can tell the two apart.")

print()
print("5c. The data can confirm the bound in a class in which they refute every light member.")
two = {"f": (Fr(1, 2), (0, 0)), "g": (Fr(1, 2**20), (0, 1))}
bb = 1
print("   class: f (weight 1/2) and g (weight 2^-20), which differ at the second of two inputs; b = 1.")
for answer in (0, 1):
    fit2 = [k for k, (w, g) in two.items() if g[1] == answer]
    light = [k for k in fit2 if two[k][0] < Fr(1, 2**bb)]
    print(f"   a question at the second input answered {answer}: the members that fit are {fit2}; "
          f"those of weight below 2^-b: {light}")
print("   After the answer 0 every member that fits has weight at least 2^-b, so the data confirm b >= K (given that")
print("   the human is in the class); after the answer 1 no member of weight at least 2^-b fits, and they refute it.")
print("   In the class of all programs the first case never occurs: infinitely many functions fit any finite data,")
print("   and at most 2^b of them have a program of at most b bits.")

# ----------------------------------------------------------------------------------------------------
head("6. Enumeration with a bound b >= K need not be a rock (proofs/shift-abstain.md, Proposition 7.5(2):\n"
     "   it refuses every x with sep(x; A) <= b - K_D - c; 'At K_D = K = k nothing is forced').")
Xs = list(range(8))
zero = tuple(0 for _ in Xs)
point0 = tuple(1 if x == 0 else 0 for x in Xs)
print("   class: the zero function (the human) and the indicator of the input 0, weights 1/2 each; b = 1 >= K = 1.")
asked = [0]
V = [g for g in (zero, point0) if all(g[x] == zero[x] for x in asked)]
answered = [x for x in Xs if x not in asked and len({g[x] for g in V}) == 1]
print(f"   after the question at the input 0: V has {len(V)} member; frozen enumeration answers the unasked inputs "
      f"{answered}, all of them, and is never wrong.")
print("   So 'sound by theorem' does not make enumeration a rock below a complexity of about K: its radius is")
print("   b - K_D - c, which is about b while the data are few and falls to b - K as the data single out the human.")

# ----------------------------------------------------------------------------------------------------
head("7. The classes of the twenty-two objections (proofs/assumptions.md, Section 8, the table)")
txt = (ROOT / "proofs" / "assumptions.md").read_text()
sec8 = txt[txt.index("## 8. The objections"):txt.index("## 9. Numerical checks")]
rows = re.findall(r"^\| (O\d+) \| (.*?) \| (.*?) \|$", sec8, flags=re.M)
groups = {"fatal": [], "answered": [], "answerable": [], "outside": []}
for no, obj, klass in rows:
    first = klass.split()[0].strip(",;").lower()
    groups[first].append(no)
for k, v in groups.items():
    print(f"   {k:10s}: {len(v):2d}  {', '.join(v)}")
assert len(rows) == 22 and [len(groups[k]) for k in ("fatal", "answered", "answerable", "outside")] == [7, 5, 8, 2]
print("   named in the note as answered: O11 (hypotheses that model the experiment), O22 (break-even);")
print("   as answerable: O6 (A1), O9 (A2), O10 (A3), O7 ('exactly as far as any protocol can');")
print("   as outside the theorems: O17, O20.")
for no, want in (("O11", "answered"), ("O22", "answered"), ("O6", "answerable"), ("O9", "answerable"),
                 ("O10", "answerable"), ("O7", "answerable"), ("O17", "outside"), ("O20", "outside")):
    assert no in groups[want], (no, want)
print("   all eight are in the group in which the note names them.")

# ----------------------------------------------------------------------------------------------------
head("8. The certificate V1(a) for a pool.  It is issued with probability (1 - r)^m, and for the exact imitator\n"
     "   r = (1/L) E sum over the calls of (1 - sum_y P(y|x)^2)   (proofs/assumptions.md, Proposition 2.5(d)).")
print("   Pool of two members who each answer as a function and who disagree at a fraction q of the calls:")
print("   1 - sum_y P(y|x)^2 = 1/2 at such a call, so r = q/2 for runs of exactly L calls.")
for q in (0.001, 0.01, 0.05, 0.1):
    print(f"   q = {q}: the exact imitator of the pool passes m = 300 rounds with probability {(1 - q / 2)**300:.3g}")
print()
print("   Section 0, answer 8: 'at a kind of input that runs meet less often than about once in n rounds a listed")
print("   property that the human always keeps can still be broken nearly every time the input comes'.")
print("   Formula: (1 - (1 - q)^n)/(n q) >= 1 - (n - 1) q/2   (proofs/property-online.md, Example 6.5a), n = 10^5:")
for mult in (1, 0.5, 0.1, 0.01):
    nn = 10**5
    q = mult / nn
    val = -math.expm1(nn * math.log1p(-q)) / (nn * q)
    print(f"   q = {mult}/n: {val:.4f}   (lower bound 1 - (n - 1) q/2 = {1 - (nn - 1) * q / 2:.4f})")
    assert val >= 1 - (nn - 1) * q / 2 - 1e-12

# ----------------------------------------------------------------------------------------------------
head("9. R7 (proofs/rehearsal-core.md, Proposition 5.6; proofs/assumptions.md, Theorem 3.2(a), Corollary 3.2'):\n"
     "   exact probability that the deployed run meets a set Q of inputs although no question of rounds\n"
     "   1, ..., T - 1 lay in Q, for every nonempty Q, with three humans.  Class and scaffold of part 5b.")

def r7_exact(human, n):
    """human: input -> probability of the answer 1.  Returns ({Q: probability}, probability for the family of singletons)."""
    Qs = [frozenset(c) for r in (1, 2, 3) for c in itertools.combinations(INP, r)]
    acc = {Q: Fr(0) for Q in Qs}
    acc_single = Fr(0)
    law = {(): Fr(1)}
    prior_tot = sum(w for w, _ in cls.values())
    for _ in range(n):
        new = {}
        for data, pr in law.items():
            fit = [k for k in cls if fits(k, data)]
            if fit:                               # the mixture of the members that fit
                tot = sum(cls[k][0] for k in fit)
                p1 = {y: sum(cls[k][0] for k in fit if cls[k][1]["a"] == y) / tot for y in (0, 1)}
            else:                                 # no member fits: the mixture under the prior weights (statement of R7)
                p1 = {y: sum(w for w, g in cls.values() if g["a"] == y) / prior_tot for y in (0, 1)}
            asked = {x for x, _ in data}
            for y1 in (0, 1):
                if p1[y1] == 0:
                    continue
                x2 = "b" if y1 == 0 else "c"
                inputs = {"a", x2}
                for Q in Qs:
                    if not (asked & Q) and (inputs & Q):
                        acc[Q] += pr * p1[y1]
                if any(x not in asked for x in inputs):      # some singleton is met although it was not asked
                    acc_single += pr * p1[y1]
                for J in (1, 2):
                    x = "a" if J == 1 else x2
                    for y in (0, 1):
                        py = human[x] if y == 1 else 1 - human[x]
                        if py == 0:
                            continue
                        d2 = data + ((x, y),)
                        new[d2] = new.get(d2, Fr(0)) + pr * p1[y1] * Fr(1, Lsc) * py
        law = new
    return {Q: v / n for Q, v in acc.items()}, acc_single / n

nR7 = 6
humans = {
    "f, a member of the class":                {"a": Fr(0), "b": Fr(0), "c": Fr(0)},
    "the function (0, 1, 1), not in the class": {"a": Fr(0), "b": Fr(1), "c": Fr(1)},
    "a human who varies, not in the class":    {"a": Fr(1, 2), "b": Fr(1, 3), "c": Fr(3, 4)},
}
print(f"   n = {nR7} rounds, L = {Lsc}: the bound L/n is {float(Fr(Lsc, nR7)):.4f} for one set and "
      f"{float(min(Fr(1), Fr(3 * Lsc, nR7))):.4f} for the three singletons together")
for name, hum in humans.items():
    probs, p_single = r7_exact(hum, nR7)
    worstQ = max(probs, key=probs.get)
    print(f"   human: {name}")
    print(f"      largest probability over the 7 sets: {float(probs[worstQ]):.4f} (Q = {sorted(worstQ)});  "
          f"for some singleton: {float(p_single):.4f}")
    assert all(v <= Fr(Lsc, nR7) for v in probs.values()) and p_single <= Fr(3 * Lsc, nR7)
print("   The bound holds for every set and each of the three humans, as the proposition says (it assumes nothing about")
print("   the human or the class).  Every set of inputs that is defined from the human's own program is one of these sets.")

# ----------------------------------------------------------------------------------------------------
head("10. The sentences quoted for replacement in verification/final-edits-check.md: occurrences in the named file")
QUOTED = [
    ("research/sections/shift-abstain.md", "With a parameter that makes their soundness a theorem they are rocks below a complexity of about K; with a moderate parameter their soundness is an assumption that the data cannot confirm, a bet."),
    ("research/sections/assumptions.md", "Their soundness up to a rate ε is a theorem for a deterministic human and a known bound b on K, the hypothesis under which the soundness of the minimum rule is a theorem as well; what they change is the price."),
    ("research/sections/assumptions.md", "Given a batch that is fixed in advance, such a rule answers a part of it, visibly refuses the rest, and is silently wrong on at most a fraction ε of the batch, with certainty; and after a number of questions that is linear in b, a large batch of independent draws from the law of the questions is answered whole, with high probability."),
    ("research/sections/shift-abstain.md", "In the units of Section 9.1: with L = 10, ε = ε′ = 0.1 and δ = 0.05, the 10⁵ answers of a working life pay for a bound b of 31 bits in the price above (67 bits with the sharper count of Theorem 7.11, item 3a), where they pay for about 1440 bits in R1 at a failure probability of 0.1."),
    ("research/sections/open.md", "and the condition under which Ab5 refuses nothing on a batch of whole runs of different lengths."),
    ("research/sections/assumptions.md", "The language may be any that is fixed before the protocol's coins are drawn, also one whose programs may use the human's own program. So the bound covers, to the same number of bits, the guard on an internal variable of the researcher's notes where that variable is determined by the input: a property of inputs that is simple only given the human."),
    ("proofs/assumptions.md", "So the guard test is passed simultaneously, with probability 1 − η, for properties of up to log₂(n/L) − log₂(1/η) bits. Beyond that complexity each single property is still met unprepared with probability at most L/n, but some property of that size will be."),
    ("README.md", "That is not far: for n = 10⁵, L = 10 and δ = 0.1 it covers, all at once, the regions that programs of at most 9 bits decide."),
    ("README.md", "and after n ≥ 30·L·(b ln 2 + ln(1/δ))/ε rounds of rehearsal a batch of at least (b ln 2 + ln(1/δ))/ε independent tasks from the rehearsed law is delivered whole, with probability at least 1 − 3δ"),
    ("research/sections/shift-abstain.md", "The data cannot confirm the bound, and they refute it only when no function of weight at least 2^(−b) fits them."),
    ("research/sections/intro.md", "For a human who varies the second is not proved, and for new inputs as they arrive nothing of the kind is proved here."),
    ("research/sections/intro.md", "With a smaller plausible set the rule is a *whitelist*: it refuses what differs in a simple way from what was asked and acts elsewhere, and its soundness is an assumption that the data cannot confirm."),
    ("research/sections/assumptions.md", "So the statements that are made for a deterministic human do not apply to a pool as they stand: among them are the bound of R1 on unfaithful runs, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5 and Ab6. What holds for a pool is what is proved for a human who varies (Section 3.4), and the certificate V1(a) is issued for it only where its members nearly always give the same answer."),
    ("proofs/assumptions.md", "A pool varies unless its members all answer alike, so it is a sampler and not a function. The statements of the note that are made for a deterministic human therefore do not apply to it as they stand (the bound of R1 on unfaithful runs, the bound of R3 for the deployed mixture, R6(b), Ab1, Ab5, Ab6); what holds for it is what is proved for a human who varies, and the certificate of Section 2.3 is issued for it only where its members nearly always give the same answer."),
    ("proofs/assumptions.md", "Before, each of the two passages stated Ab5 in full; the second reader named this repetition."),
    ("research/sections/property-batch.md", "For all programs this proves the claim of the researcher's notes that a property is kept with probability at least 2^(−C(R)), C(R) being the complexity of the property, in this reading: for data that keep the property, up to a constant c of the machine, and with no answer counted as keeping the property."),
]
all_once = True
for path, s in QUOTED:
    c = (ROOT / path).read_text().count(s)
    all_once &= (c == 1)
    print(f"   {c}  {path}: {s[:70]}…")
print("   every quoted sentence occurs exactly once:", all_once)
assert all_once
print()
print("All assertions passed.")
