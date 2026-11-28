"""Checks of the editor who decided the second reader's findings on the referee round,
part property-online (Sections 8.4 and 8.5 of the note; proofs/property-online.md, Section 11.6,
"Second reader").

The report decided is verification/property-online-referee-round.md.  This script shares no code
with proofs/code/property-online_editor_referee.py or with
verification/code/property-online_referee_round_check.py.  Rule NH is coded from the slope as the
note prints it,

    c = 1/4 (G_{V+1}(S+1) - G_{V+1}(S-1)) + sigma 2^(V-2),   G_v(s) = (v+1)^(-1/2) exp(s^2/(2(v+1))),

in decimal arithmetic with 50 digits; a tie is a difference of scores below 1e-40, and the script
counts differences between 1e-40 and 1e-25 (there must be none).  Probabilities are rational
numbers.  Standard library only.

Run:  python3 property-online_editor_second_reader.py > property-online_editor_second_reader.out

Parts
  1  Finding 1.  Example 6.5a with both tests and with the test B2 alone: the rule's answer to
     x2 in every round of every sequence of questions; the expected discrepancy, exactly.
  2  Finding 4.  Remark (1) of Example 6.5a as now worded: the four rules that break a tie at x1
     and at x2 towards a fixed answer; claim (a) on every sequence, claim (b) exactly.
  3  Finding 4.  The earlier wording of Remark (1) for two of these rules, and a way of breaking
     ties that depends on the record.
  4  Finding 2.  With weights that are not those of program length, a property given by a
     random table has a test of one bit.
"""
import itertools
import math
import random
from decimal import Decimal, getcontext
from fractions import Fraction

getcontext().prec = 50
QUARTER = Decimal(1) / Decimal(4)
TIE = Decimal(10) ** -40
GUARD = Decimal(10) ** -25
near_ties = [0]

START = (0, 0, 0)      # (book S, count V, sign: 0 none yet, +1 or -1 one sign so far, 2 both signs)


def G(v, s):
    return (Decimal(s * s) / Decimal(2 * (v + 1))).exp() / Decimal(v + 1).sqrt()


def step(state, g):
    S, V, sg = state
    if g == 0:
        return state
    return (S + g, V + 1, g if sg in (0, g) else 2)


_slopes = {}


def slope(state):
    if state not in _slopes:
        S, V, sg = state
        c = QUARTER * (G(V + 1, S + 1) - G(V + 1, S - 1))
        if V >= 1 and sg in (1, -1):
            c += Decimal(sg) * Decimal(2) ** (V - 2)
        _slopes[state] = c
    return _slopes[state]


def dec(fr):
    fr = Fraction(fr)
    return Decimal(fr.numerator) / Decimal(fr.denominator)


def answer(states, tests, weights, x, prefer):
    """The answer of Rule NH to x (answers 0 and 1); `prefer` is taken when the scores tie."""
    sc = []
    for y in (0, 1):
        s = Decimal(0)
        for st, B, w in zip(states, tests, weights):
            if (x, y) in B:
                s += w * slope(st)
        sc.append(s)
    d = sc[0] - sc[1]
    if abs(d) <= TIE:
        return prefer
    if abs(d) < GUARD:
        near_ties[0] += 1
    return 0 if d < 0 else 1


def incr(B, x, a, y):
    return int((x, a) in B) - int((x, y) in B)


X = ("x1", "x2")


def play(seq, tests, weights, f, tie):
    """Rows (question, a_t(x1), a_t(x2), human's answer, states before the round); one more row
    for the rule after the last round."""
    states = tuple(START for _ in tests)
    rows = []
    for x in seq:
        a = {z: answer(states, tests, weights, z, tie[z]) for z in X}
        rows.append((x, a["x1"], a["x2"], f[x], states))
        states = tuple(step(st, incr(B, x, a[x], f[x])) for st, B in zip(states, tests))
    a = {z: answer(states, tests, weights, z, tie[z]) for z in X}
    rows.append((None, a["x1"], a["x2"], None, states))
    return rows


def expected_delta(n_max, q, tests, weights, f, tie, idx):
    """E Delta_n(tests[idx]) for n = 1, ..., n_max, exactly, for the scaffold of one call that asks
    x2 with probability q and x1 otherwise: a recursion over the states of the books."""
    px = {"x1": 1 - q, "x2": q}
    B = tests[idx]
    dist = {tuple(START for _ in tests): Fraction(1)}
    cum = Fraction(0)
    out = []
    most_states = 1
    for t in range(1, n_max + 1):
        new = {}
        for states, pr in dist.items():
            a = {z: answer(states, tests, weights, z, tie[z]) for z in X}
            cum += pr * sum(px[z] * incr(B, z, a[z], f[z]) for z in X)
            for z in X:
                ns = tuple(step(st, incr(Bk, z, a[z], f[z])) for st, Bk in zip(states, tests))
                new[ns] = new.get(ns, Fraction(0)) + pr * px[z]
        dist = new
        most_states = max(most_states, len(dist))
        out.append(cum / t)
    return out, most_states


def closed(n, q):
    return (1 - (1 - q) ** n) / n


def sequences(longest):
    for n in range(1, longest + 1):
        for seq in itertools.product(X, repeat=n):
            yield seq


WEIGHTS = [(Fraction(1, 2), Fraction(1, 2)), (Fraction(3, 10), Fraction(1, 10)),
           (Fraction(1, 100), Fraction(1, 2)), (Fraction(6, 10), Fraction(1, 2 ** 20)),
           (Fraction(1, 2 ** 20), Fraction(6, 10))]
QS = [Fraction(1, 2), Fraction(1, 10), Fraction(1, 100), Fraction(1, 1000)]

# ---------------------------------------------------------------------------------------------
print("Part 1. Finding 1: Example 6.5a with both tests, and with B2 alone (ties to the least answer)")
B1 = {("x1", 1), ("x2", 1)}
B2 = {("x2", 0)}
f = {"x1": 0, "x2": 1}
least = {"x1": 0, "x2": 0}
LONGEST = 12
same_at_x2 = zero_until_tau = books_zero = True
dev_x1_both = set()
dev_x1_alone = set()
count = 0
for w1, w2 in WEIGHTS:
    for seq in sequences(LONGEST):
        count += 1
        tau = seq.index("x2") + 1 if "x2" in seq else None
        both = play(seq, [B1, B2], [dec(w1), dec(w2)], f, least)
        alone = play(seq, [B2], [dec(w2)], f, least)
        for t, (rb, ra) in enumerate(zip(both, alone), start=1):
            same_at_x2 &= (rb[2] == ra[2])
            want = 0 if (tau is None or t <= tau) else 1
            zero_until_tau &= (rb[2] == want and ra[2] == want)
            if tau is None or t <= tau:
                books_zero &= all(st == START for st in rb[4]) and all(st == START for st in ra[4])
        dev_x1_both.add(sum(1 for r in both[:-1] if r[0] == "x1" and r[1] != r[3]))
        dev_x1_alone.add(sum(1 for r in alone[:-1] if r[0] == "x1" and r[1] != r[3]))
print(f"   {len(WEIGHTS)} pairs of weights, every sequence of 1 to {LONGEST} questions ({count} plays of each family):")
print("   the rule's answer to x2 is the same with {B1, B2} and with {B2} alone, in every round:", same_at_x2)
print("   it is 0 in every round up to the first in which x2 is asked, and 1 afterwards:", zero_until_tau)
print("   up to that round every book and every count is 0, in both families:", books_zero)
print("   rounds in which the imitator's answer to x1 differs from the human's: with both tests",
      sorted(dev_x1_both), "; with B2 alone", sorted(dev_x1_alone))
N_MAX = 60
exact = equal = bound_c = cond_note = True
for w1, w2 in WEIGHTS:
    for q in QS:
        e_both, _ = expected_delta(N_MAX, q, [B1, B2], [dec(w1), dec(w2)], f, least, 1)
        e_alone, _ = expected_delta(N_MAX, q, [B2], [dec(w2)], f, least, 0)
        for n in range(1, N_MAX + 1):
            exact &= (e_both[n - 1] == closed(n, q))
            equal &= (e_both[n - 1] == e_alone[n - 1])
            cond_note &= (e_both[n - 1] / q >= 1 - n * q / 2) and (e_both[n - 1] <= Fraction(1, n))
print(f"   E Delta_n(B2) = (1 - (1-q)^n)/n as rational numbers, n = 1..{N_MAX}, q in {[str(q) for q in QS]}:", exact)
print("   the same number with B2 alone in the family:", equal)
print("   Pr[answer 0 | the run asks x2] >= 1 - n q/2 and E Delta_n(B2) <= 1/n in all these cases:", cond_note)
print("        n       q     n q    Pr[answer 0 | the run asks x2]   1 - n q/2")
for n, q in ((40, Fraction(1, 400)), (40, Fraction(1, 40)), (40, Fraction(1, 4)), (1000, Fraction(1, 10 ** 4))):
    e, _ = expected_delta(n, q, [B2], [dec(Fraction(1, 2))], f, least, 0)
    print(f"   {n:6d}  {str(q):>7}  {float(n * q):6.2f}        {float(e[-1] / q):.4f}                 {float(1 - n * q / 2):8.4f}")

# ---------------------------------------------------------------------------------------------
print("Part 2. Finding 4: Remark (1) as now worded; ties at x1 go to a1 and ties at x2 to a2")
for a1, a2 in itertools.product((0, 1), repeat=2):
    tie = {"x1": a1, "x2": a2}
    fh = {"x1": a1, "x2": 1 - a2}
    T2 = {("x2", a2)}
    T1 = {("x1", 1 - a1), ("x2", 1 - a2)}
    clash = all((("x2", y) in T1) or (("x2", y) in T2) for y in (0, 1))
    keeps_both_at_x1 = (("x1", fh["x1"]) not in T1) and (("x1", fh["x1"]) not in T2)
    human_at_x2 = (("x2", fh["x2"]) in T1) and (("x2", fh["x2"]) not in T2)
    claim_a = True
    plays = 0
    for w1, w2 in WEIGHTS[:4]:
        for seq in sequences(LONGEST):
            plays += 1
            tau = seq.index("x2") + 1 if "x2" in seq else None
            rows = play(seq, [T1, T2], [dec(w1), dec(w2)], fh, tie)
            later_x1 = None
            if tau is not None:
                later = [t for t in range(tau + 1, len(seq) + 1) if seq[t - 1] == "x1"]
                later_x1 = later[0] if later else None
            for t, r in enumerate(rows, start=1):
                want = a2 if (tau is None or t <= tau) else 1 - a2
                claim_a &= (r[2] == want)
            for t, r in enumerate(rows[:-1], start=1):
                given = r[1] if r[0] == "x1" else r[2]
                claim_a &= ((r[0], given) in T2) == (t == tau)
                claim_a &= (given != r[3]) == (t == tau or t == later_x1)
    claim_b = True
    for w1, w2 in WEIGHTS[:4]:
        for q in QS[:3]:
            e, _ = expected_delta(40, q, [T1, T2], [dec(w1), dec(w2)], fh, tie, 1)
            claim_b &= all(e[n - 1] == closed(n, q) for n in range(1, 41))
    print(f"   a1 = {a1}, a2 = {a2}: no answer to x2 keeps both: {clash}; the human keeps both at x1: {keeps_both_at_x1};"
          f" at x2 the human is in B1 and not in B2: {human_at_x2};")
    print(f"      claim (a) on {plays} plays: {claim_a}; E Delta_n(B2) = (1 - (1-q)^n)/n exactly, n = 1..40: {claim_b}")

# ---------------------------------------------------------------------------------------------
print("Part 3. Finding 4: the earlier wording of Remark (1) (B1 = 'the answer is 1' and f(x1) = 0 kept)")
# (i) ties to the least answer at x1 and to the greatest at x2: f(x2) := 0, B2 := {(x2, 1)}
tie = {"x1": 0, "x2": 1}
fh = {"x1": 0, "x2": 0}
T2 = {("x2", 1)}
clash = all((("x2", y) in B1) or (("x2", y) in T2) for y in (0, 1))
ok = True
for q in QS[:3]:
    e, _ = expected_delta(40, q, [B1, T2], [dec(Fraction(1, 2)), dec(Fraction(1, 2))], fh, tie, 1)
    ok &= all(e[n - 1] == closed(n, q) for n in range(1, 41))
print(f"   (i) ties: least at x1, greatest at x2.  No answer to x2 keeps both: {clash} (the answer 0 is in neither test);")
print(f"       E Delta_n(B2) = (1 - (1-q)^n)/n all the same: {ok}")
# (ii) ties to the greatest answer at x1 and to the least at x2: the rule gives 0 to x2 while all
#      slopes are 0, so the earlier wording keeps the human and the tests of the example
tie = {"x1": 1, "x2": 0}
print("   (ii) ties: greatest at x1, least at x2; human and tests of Example 6.5a unchanged")
print("        weights            most rounds in B2   a_t(x2) = 1 after tau always   E Delta_20(B2), q = 1/10   closed form   equal exactly   (K(B2)+2)/20")
for w1, w2 in WEIGHTS[:4]:
    most = 0
    after = True
    for seq in sequences(14):
        tau = seq.index("x2") + 1 if "x2" in seq else None
        rows = play(seq, [B1, B2], [dec(w1), dec(w2)], f, tie)
        most = max(most, sum(1 for r in rows[:-1] if r[0] == "x2" and r[2] == 0))
        if tau is not None:
            after &= all(r[2] == 1 for r in rows[tau:])
    q = Fraction(1, 10)
    e, states = expected_delta(20, q, [B1, B2], [dec(w1), dec(w2)], f, tie, 1)
    bound = (math.log2(1 / w2) + 2) / 20
    print(f"        ({float(w1):.3g}, {float(w2):.3g})".ljust(27)
          + f"{most:10d}            {str(after):>5}                    {float(e[-1]):.6f}            {float(closed(20, q)):.6f}       {str(e[-1] == closed(20, q)):>5}        {bound:.4f}")
    assert e[-1] <= bound
# (iii) a way of breaking ties that depends on the record: at x1 the answer 0 while every book and
#       every count is 0, and the answer 1 otherwise; at x2 the answer 0.  While all slopes are 0
#       the rule gives 0 to both questions, so a recipe that looks only at these two answers keeps
#       the human and the tests of Example 6.5a.
print("   (iii) ties at x1: the answer 0 while every book and count is 0, the answer 1 otherwise; ties at x2: the answer 0;")
print("         human and tests of Example 6.5a unchanged")
for w1, w2 in (WEIGHTS[0], WEIGHTS[3]):
    most = 0
    after = True
    for seq in sequences(LONGEST):
        states = (START, START)
        in_b2 = 0
        tau = seq.index("x2") + 1 if "x2" in seq else None
        for t, x in enumerate(seq, start=1):
            tie = {"x1": 0 if all(st == START for st in states) else 1, "x2": 0}
            a = {z: answer(states, [B1, B2], [dec(w1), dec(w2)], z, tie[z]) for z in X}
            if tau is not None and t > tau:
                after &= (a["x2"] == 1)
            in_b2 += int(x == "x2" and a["x2"] == 0)
            states = tuple(step(st, incr(B, x, a[x], f[x])) for st, B in zip(states, [B1, B2]))
        most = max(most, in_b2)
    print(f"         weights ({float(w1):.3g}, {float(w2):.3g}): most rounds in B2 on a sequence of at most {LONGEST} questions: {most};"
          f" a_t(x2) = 1 after tau always: {after}")

# ---------------------------------------------------------------------------------------------
print("Part 4. Finding 2: a property given by a random table, at weight 1/2")
rng = random.Random(20261128)
table = {x: rng.randint(0, 1) for x in range(1, 2001)}
Bf = {(x, 1 - table[x]) for x in table}          # "the answer is not the table's"
st = (START,)
wrong = 0
for x in range(1, 2001):
    a = answer(st, [Bf], [dec(Fraction(1, 2))], x, 0)
    wrong += int(a != table[x])
    st = (step(st[0], incr(Bf, x, a, table[x])),)
print(f"   2000 questions, the human answers by a table of 2000 random bits; the single test 'the answer is not")
print(f"   the table's' has weight 1/2, a price of 1 bit: Rule NH differs from the table in {wrong} round(s); bound log2(2) + 2 = 3")
print("differences of scores between 1e-40 and 1e-25 met anywhere above (must be 0):", near_ties[0])
