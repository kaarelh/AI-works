"""Checks made by the editor who decided the findings of the second reader of the referee round, part
shift-abstain (report: verification/shift-abstain-referee-round.md; record: proofs/shift-abstain.md,
Section 12.8, "Second reader").

Each part belongs to one finding and tests what the decision on it rests on.  Its author had run the
second reader's script (verification/code/shift-abstain_referee_round_check.py) and the first editor's
script (proofs/code/shift-abstain_referee_round.py) and had read their saved outputs, the descriptions
at the head of both, and of the second reader's script the first lines of part A and the code of parts
K, L and M.  Part E1(a) is part M of that script, done again; no other part repeats code of either.  Exact arithmetic
(fractions and whole numbers) everywhere; floating point is used only for a first guess in part E4,
which is then corrected exactly, and in printed lines.

 E1 (finding F1)  "Sound for a set of functions".  On small classes of functions with weights: in the
    wording without "that fits the data", a rule that is sound for all functions of a domain may give no
    answer at any input, asked or not; and enumeration with a budget is then not sound for the set of
    hypotheses within its budget, because a member of that set that does not fit the data gives another
    answer at an asked input.  With "that fits the data" enumeration is sound for that set, and a rule
    that is sound for all functions that fit may answer exactly at the asked inputs.
 E2 (finding F2)  "Every unasked input below some complexity" holds for every rule.  With a number, a
    rule that refuses every x with sep(x; A) <= r refuses every unasked input of complexity at most r
    (when the test {x} costs no more than x), and the converse fails: the two notions differ.
 E3 (finding F3)  The two prices of S4(ii): the weights 4/((l+1)(l+2)(l+3)) of the length add up to 1;
    the two factors on the bound; the number of laws with disjoint supports; a factor on a bound of the
    form c/n is the same factor on the number of rounds that suffice.
 E4 (finding F4, and the letter of S3)  Proposition 2.4(c): from the first inequality of its proof to
    n >= (L/(4 delta) - L)/beta, on a grid; and a rehearsal on D_0 for the constructed scaffold whose
    number of rounds is of the order of 1/beta and at least the bound.
 E5 (finding F5, and the sentence of Ab2 "What it does not say" named in Section 4 of the report)
    The patches of a hypothesis and the two plausible sets, computed from their definitions.  The patches
    of a hypothesis of largest posterior weight are in the ratio set exactly when the test costs at most
    log2(1/alpha) bits; those of another plausible hypothesis need not be.  An instance in which alpha
    equals the weight of the human, so that the human is in both sets: Min over the ratio set refuses an
    unasked input, and Min over the top set answers it, although a test of at most K bits separates it
    from the asked input.  On random posteriors: the top set lies in the ratio set, has at most 1/alpha
    members, and contains every hypothesis of posterior weight at least alpha.
 E6 (finding F8)  The bound 2^s - 1 with s > 2K + c against 4^K: it exceeds 4^K if c >= 0 and K >= 1,
    not for c = -1; it is at least 2^c * 4^K for every integer c.

Run:  python3 shift-abstain_editor_second_reader.py     (fixed seed; a few seconds; well below 1 GB)
"""
import itertools
import math
import random
from fractions import Fraction as Fr

random.seed(2026112813)
RESULTS = []


def check(name, cond, msg=""):
    RESULTS.append(bool(cond))
    print(("PASS " if cond else "FAIL ") + name + ("  [" + msg + "]" if msg else ""))


# ------------------------------------------------------------------------------------------- E1
print("E1  finding F1: 'sound for a set of functions'")


def allowed(members, x, answers=(0, 1)):
    """The answers that a rule may give at x if every answer must be the answer of each member."""
    return [y for y in answers if all(g[x] == y for g in members)]


# (a) all functions on a domain of 3 inputs; input 0 asked and answered 0
dom = 3
funcs = list(itertools.product((0, 1), repeat=dom))
human = (0, 0, 0)
asked = [0]
fit = [g for g in funcs if all(g[x] == human[x] for x in asked)]
lit = [allowed(funcs, x) for x in range(dom)]
new = [allowed(fit, x) for x in range(dom)]
print("   all 8 functions of 3 inputs, input 0 asked: answers allowed at inputs 0, 1, 2")
print("   without 'that fits the data':", lit, "  with it:", new)
check("E1a without the clause no answer is allowed anywhere; with it exactly at the asked input",
      lit == [[], [], []] and new == [[0], [], []])

# (b) enumeration with a budget, on random classes of functions with weights 2^-length
cases = with_misfit = unsound_literal = sound_fit = answers_asked = 0
for _ in range(4000):
    dom = random.choice((3, 4))
    allf = list(itertools.product((0, 1), repeat=dom))
    size = random.randint(3, len(allf))
    cls = random.sample(allf, size)
    length = {g: random.randint(1, 6) for g in cls}           # weight 2^-length
    human = random.choice(cls)
    budget = random.randint(length[human], 6)                 # b >= K
    asked = random.sample(range(dom), random.randint(1, dom - 1))
    Hb = [g for g in cls if length[g] <= budget]              # the hypotheses within the budget
    V = [g for g in Hb if all(g[x] == human[x] for x in asked)]
    # enumeration answers the common value where all members of V agree, and refuses elsewhere
    ans = {}
    for x in range(dom):
        a = allowed(V, x)
        if a:
            ans[x] = a[0]
    cases += 1
    answers_asked += all(x in ans and ans[x] == human[x] for x in asked)
    sound_fit += all(all(g[x] == y for x, y in ans.items()) for g in V)
    misfit = [g for g in Hb if g not in V]
    if misfit:
        with_misfit += 1
        unsound_literal += all(any(g[x] != y for x, y in ans.items()) for g in misfit)
check("E1b enumeration answers every asked input with the recorded answer", answers_asked == cases,
      f"{cases} classes")
check("E1b enumeration is sound for every member within its budget that fits the data", sound_fit == cases)
check("E1b it is sound for no member within its budget that does not fit the data",
      unsound_literal == with_misfit and with_misfit > 0, f"{with_misfit} classes have such a member")

# ------------------------------------------------------------------------------------------- E2
print("E2  finding F2: rock and whitelist with a number")
cases = vacuous = incl = converse_fails = 0
for _ in range(3000):
    n_in = random.randint(3, 6)
    X = list(range(n_in))
    asked = set(random.sample(X, random.randint(1, n_in - 1)))
    # a toy complexity of every nonempty set of inputs (its cheapest test); K(x) := K({x})
    subsets = [frozenset(s) for k in range(1, n_in + 1) for s in itertools.combinations(X, k)]
    KQ = {s: random.randint(1, 12) for s in subsets}
    Kx = {x: KQ[frozenset([x])] for x in X}
    sep = {}
    for x in X:
        cand = [KQ[s] for s in subsets if x in s and not (s & asked)]
        sep[x] = min(cand) if cand else math.inf
    refuses = {x for x in X if x not in asked and random.random() < 0.5}   # any frozen rule
    cases += 1
    # the old clause: "refuses every unasked input below some complexity"
    r0 = min(Kx.values())
    vacuous += all(x in refuses for x in X if x not in asked and Kx[x] < r0)
    # a rule that refuses every x with sep <= r is a rock below complexity r
    r = random.randint(1, 12)
    by_sep = {x for x in X if sep[x] <= r}
    by_K = {x for x in X if x not in asked and Kx[x] <= r}
    incl += by_K <= by_sep
    converse_fails += not (by_sep <= by_K)
check("E2 every rule 'refuses every unasked input below some complexity' (take the least complexity)",
      vacuous == cases, f"{cases} rules, the rule that refuses nothing among them")
check("E2 a rule that refuses every x with sep <= r refuses every unasked input of complexity <= r", incl == cases)
check("E2 the converse fails in some cases: an input of larger complexity can have sep <= r",
      converse_fails > 0, f"{converse_fails} of {cases} cases")

# ------------------------------------------------------------------------------------------- E3
print("E3  finding F3: the two prices of S4(ii)")
q = lambda l: Fr(4, (l + 1) * (l + 2) * (l + 3))
ok = all(sum(q(l) for l in range(M + 1)) == 1 - Fr(2, (M + 2) * (M + 3)) for M in range(0, 300))
check("E3 weights of the lengths: the partial sum to M is 1 - 2/((M+2)(M+3)), so they add up to 1", ok)
ok = True
for l in range(0, 200):
    first = 1 / (Fr(1, 2 ** (l + 1)) * Fr(1, 2 ** l))          # weight 2^(-l-1) for the length, 2^-l for the bits
    second = 1 / (q(l) * Fr(1, 2 ** l))
    ok &= first == 2 ** (2 * l + 1) and second == Fr(2 ** l * (l + 1) * (l + 2) * (l + 3), 4)
    ok &= second < Fr(2 ** l * (l + 2) ** 3, 4)
check("E3 from above: the factors 2^(2l+1) and 2^l (l+1)(l+2)(l+3)/4 < 2^l (l+2)^3/4 on a bound", ok)
ok = True
for k in range(1, 400):
    for c in range(0, 6):
        # the least whole number l with l >= k + 2 log2 k + c, found without floating point
        l = k + c
        while 2 ** (l - k - c) < k * k:
            l += 1
        # among the laws of at most l bits there are 2^k with disjoint supports
        ok &= Fr(2 ** l, 2 ** (c + 1) * l * l) <= 2 ** k
        if 2 ** (l - k - c) == k * k:                          # l = k + 2 log k + c exactly
            ok &= Fr(2 ** l, 2 ** c * l * l) <= 2 ** k
check("E3 from below: 2^k >= 2^l/(2^c l^2) if l = k + 2 log k + c, and >= 2^l/(2^(c+1) l^2) for l rounded up", ok)
ok = True
for _ in range(2000):
    cst = Fr(random.randint(1, 10 ** 6), random.randint(1, 100))   # the bound is cst/n
    eps = Fr(1, random.randint(2, 1000))
    B = Fr(random.randint(1, 5000), random.randint(1, 50))
    need = lambda b: math.ceil(b * cst / eps)                      # least n with b*cst/n <= eps
    ok &= need(B) <= math.ceil(B * need(1)) and need(B) >= B * (need(1) - 1)
check("E3 a factor B on a bound cst/n multiplies the number of rounds that suffice by B (up to rounding)", ok)

# ------------------------------------------------------------------------------------------- E4
print("E4  finding F4: the lower bound of S3 (Proposition 2.4(c))")
bad = cnt = 0
tight = Fr(10 ** 9)
for L in range(1, 41):
    for N0 in range(2 * L, 40 * L + 1):                 # N0 = L/(2 delta) with delta <= 1/4
        delta = Fr(L, 2 * N0)
        p = 1 - (1 - Fr(1, N0)) ** L
        # first inequality of the proof: some member fails on Gamma with probability at least
        # (N0 - m) p/(N0 + L), m = beta*n being a bound on the expected number of questions in the cells
        m_min = N0 - delta * (N0 + L) / p                # the least m for which this is at most delta
        claim = Fr(L) / (4 * delta) - L
        cnt += 1
        bad += m_min < claim
        if claim > 0:
            tight = min(tight, m_min / claim)
check("E4 (N0 - beta n) p/(N0 + L) <= delta forces beta n >= L/(4 delta) - L", bad == 0,
      f"{cnt} pairs (L, delta); least ratio of the two sides {float(tight):.3f}")
# a rehearsal on D_0 for the scaffold of the proof: in each round z is in Gamma with probability beta,
# and then the call of a uniformly drawn slot is asked, a uniformly drawn cell.  Deployed: answer 1 at a
# cell whose answer was 1, and 0 elsewhere.  The zero function never fails; the member that is 1 at a
# cell c fails on Gamma with probability (1 - beta/N0)^n * p.
print("   a rehearsal on D_0 that asks whenever its task is in Gamma: least n with failure <= delta on Gamma")
ok = True
for (L, N0) in [(1, 4), (2, 8), (5, 40), (10, 200)]:
    delta = Fr(L, 2 * N0)
    p = 1 - (1 - Fr(1, N0)) ** L
    row = []
    for beta in (Fr(1), Fr(1, 4), Fr(1, 20), Fr(1, 100)):
        fails = lambda n: (1 - beta / N0) ** n * p > delta    # exact
        n = max(0, round(math.log(delta / p) / math.log(1 - beta / N0)))   # floating point: a first guess only
        while fails(n):
            n += 1
        while n > 0 and not fails(n - 1):
            n -= 1                                            # now n is the least number that does not fail
        bound = (Fr(L) / (4 * delta) - L) / beta
        ok &= n >= bound
        row.append((beta, n, bound))
    print(f"   L={L} delta={float(delta):.4f}: " + "; ".join(f"beta={float(b):g}: n={n} (bound {float(bd):g})" for b, n, bd in row))
    ok &= row[-1][1] >= 50 * row[0][1]
check("E4 this protocol needs at least the bound, and about 1/beta times as many rounds for small beta", ok)

# ------------------------------------------------------------------------------------------- E5
print("E5  finding F5 and the sentence of Ab2, 'What it does not say': patches and the two plausible sets")


def ratio_set(hyps, alpha):
    """hyps: list of (label, function, weight), all fitting the data; posterior weights are proportional."""
    wmax = max(w for _, _, w in hyps)
    return [h for h in hyps if h[2] >= alpha * wmax]


def top_set(hyps, alpha):
    """Order by weight, the heaviest first, ties in the order of the list; keep a hypothesis if its
    weight is at least alpha times the sum of its own weight and the weights ranked before it."""
    order = sorted(range(len(hyps)), key=lambda i: (-hyps[i][2], i))
    kept, cum = [], Fr(0)
    for i in order:
        cum += hyps[i][2]
        if hyps[i][2] >= alpha * cum:
            kept.append(hyps[i])
    return kept


def min_rule(members, x):
    """Probability with which Min over a set of functions answers 0 and 1 at x."""
    return tuple(min(Fr(int(g[x] == y)) for _, g, _ in members) for y in (0, 1))


def patched(fn, Q, b):
    return tuple(b if x in Q else v for x, v in enumerate(fn))


# (i) the Idea of Ab2(c): base hypotheses with weights 2^-len, each with its two patches for one test Q
# that contains no asked input and costs k bits (a patch has 2^-k times the weight of its hypothesis)
cases = heaviest_ok = in_cases = abst = others = other_ok = other_fail = 0
for _ in range(3000):
    dom = 4
    asked = [0]
    Q = set(random.sample(range(1, dom), random.randint(1, dom - 1)))
    nb = random.randint(2, 5)
    base = []
    for j in range(nb):
        fn = tuple([0] + [random.randint(0, 1) for _ in range(dom - 1)])     # all fit: answer 0 at input 0
        base.append((f"g{j}", fn, Fr(1, 2 ** random.randint(3, 9))))
    k = random.randint(1, 8)
    hyps = list(base)
    for (lab, fn, w) in base:
        for b in (0, 1):
            hyps.append((f"{lab}^Q,{b}", patched(fn, Q, b), w / 2 ** k))
    a_exp = random.randint(1, 10)
    alpha = Fr(1, 2 ** a_exp)                                               # log2(1/alpha) = a_exp
    R = ratio_set(hyps, alpha)
    labels = {lab for lab, _, _ in R}
    wmax = max(w for _, _, w in base)
    top_lab = next(lab for lab, _, w in base if w == wmax)
    cases += 1
    in_set = (f"{top_lab}^Q,0" in labels) and (f"{top_lab}^Q,1" in labels)
    heaviest_ok += in_set == (k <= a_exp)
    if in_set:
        in_cases += 1
        abst += all(min_rule(R, x) == (0, 0) for x in Q)
    # another plausible hypothesis, 2^gap times lighter than the heaviest: its patches are in the set
    # exactly when k + gap <= log2(1/alpha)
    for (lab, fn, w) in base:
        if lab in labels and w < wmax and k <= a_exp:
            others += 1
            both = (f"{lab}^Q,0" in labels) and (f"{lab}^Q,1" in labels)
            other_ok += both == (2 ** k * (wmax / w) <= 2 ** a_exp)
            other_fail += not both
check("E5 the patches of a heaviest hypothesis are in the ratio set exactly when the test costs <= log2(1/alpha) bits",
      heaviest_ok == cases, f"{cases} classes")
check("E5 and then Min over the ratio set refuses every input of the test with certainty",
      abst == in_cases and in_cases > 0, f"{in_cases} classes")
check("E5 the patches of another plausible hypothesis are in the set exactly when the cost plus its gap is <= log2(1/alpha)",
      other_ok == others and others > 0, f"{others} hypotheses with a test of <= log2(1/alpha) bits")
check("E5 so they can lie outside the set although the test costs <= log2(1/alpha) bits",
      other_fail > 0, f"{other_fail} of the {others}")

# (ii) the top set with alpha = w(f): inputs 0 (asked, answer 0), 1 (not asked), 2 to 5.  Eight
# hypotheses g_1..g_8 of weight 2^-5 that answer 0 at inputs 0 and 1 and differ at inputs 2 to 5; the
# human f = 0 everywhere, of weight 2^-8 (K = 8); every hypothesis has its two patches for the test
# Q = {1}, of 2^-k times its weight.
print("   alpha = w(f) = 2^-8; a test Q = {1} of k bits; what the two rules do at the unasked input 1")
ok_ratio = ok_top = ok_human = True
rows = []
for k in range(1, 12):
    base = [(f"g{j}", (0, 0) + tuple(int(c) for c in format(j, "04b")), Fr(1, 32)) for j in range(1, 9)]
    base.append(("f", (0, 0, 0, 0, 0, 0), Fr(1, 256)))
    hyps = list(base) + [(f"{lab}^Q,{b}", patched(fn, {1}, b), w / 2 ** k) for (lab, fn, w) in base for b in (0, 1)]
    assert sum(w for _, _, w in hyps) <= 1
    alpha = Fr(1, 256)
    R, T = ratio_set(hyps, alpha), top_set(hyps, alpha)
    ok_human &= any(lab == "f" for lab, _, _ in R) and any(lab == "f" for lab, _, _ in T)
    ok_human &= all(h in R for h in T) and len(T) <= 1 / alpha
    mr, mt = min_rule(R, 1), min_rule(T, 1)
    xi = sum(w for _, _, w in hyps)
    wmax_post = Fr(1, 32) / xi
    radius_top = wmax_post / alpha                         # the top set surely holds the patches if 2^k <= this
    rows.append((k, mr, mt, float(math.log2(radius_top))))
    ok_ratio &= (mr == (0, 0)) == (k <= 8)                 # refuses exactly when k <= log2(1/alpha) = K
    ok_top &= (mt == (0, 0)) == (k <= 4)
    ok_top &= not (2 ** k <= radius_top and mt != (0, 0))  # the sufficient condition of the proof file
for k, mr, mt, rad in rows:
    word = lambda m: "refuses" if m == (0, 0) else ("answers 0" if m == (1, 0) else str(m))
    print(f"   k={k:2d}: Min over the ratio set {word(mr):9s}  Min over the top set {word(mt):9s}  log2(w_max/alpha) = {rad:.3f}")
check("E5 the human is in both sets, the top set lies in the ratio set and has at most 1/alpha members", ok_human)
check("E5 Min over the ratio set refuses input 1 exactly for k <= 8 = log2(1/alpha) = K", ok_ratio)
check("E5 Min over the top set refuses input 1 exactly for k <= 4, and answers it for k = 5, ..., 8", ok_top)

# (iii) random posteriors with ties
random.seed(2026112815)
ok = True
for _ in range(20000):
    nh = random.randint(1, 12)
    hyps = [(f"h{j}", (0,), Fr(random.randint(1, 6), 64)) for j in range(nh)]
    tot = sum(w for _, _, w in hyps)
    hyps = [(lab, fn, w / tot) for lab, fn, w in hyps]     # posterior weights, total 1
    alpha = Fr(1, random.randint(1, 40))
    R, T = ratio_set(hyps, alpha), top_set(hyps, alpha)
    ok &= all(h in R for h in T) and len(T) <= 1 / alpha
    ok &= all(h in T for h in hyps if h[2] >= alpha)       # the hypotheses of posterior weight >= alpha
check("E5 on 20000 random posteriors: top set inside the ratio set, at most 1/alpha members, holds every weight >= alpha", ok)

# ------------------------------------------------------------------------------------------- E6
print("E6  finding F8: the bound 2^s - 1 of Ab3(a) with the s of Ab3(b)")
ok_pos = ok_order = True
neg = 0
for K in range(1, 60):
    for c in range(-3, 8):
        s = 2 * K + c + 1                                   # the least whole number above 2K + c
        if s < 1:
            continue
        strings = sum(2 ** j for j in range(s))             # binary strings of fewer than s bits
        assert strings == 2 ** s - 1
        if c >= 0:
            ok_pos &= strings > 4 ** K
        else:
            neg += strings < 4 ** K
        ok_order &= strings >= Fr(2) ** c * 4 ** K
check("E6 for c >= 0 and K >= 1 the bound exceeds 4^K", ok_pos)
check("E6 for a negative constant it can be below 4^K, so 'exceeds 4^K' rests on c >= 0", neg > 0, f"{neg} cases with c < 0")
check("E6 for every whole c it is at least 2^c * 4^K: of the order of 4^K or more", ok_order)

print()
print("all passed" if all(RESULTS) else "SOME FAILED", f"({sum(RESULTS)}/{len(RESULTS)})")
