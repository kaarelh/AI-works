"""Referee 12 checks for research/threadMA-mechanistic-flags.md (thread MA, mechanistic flags).

Pure Python.  Usage (from this directory):  python3 -B referee12_checks.py > referee12_checks.out
The note's simulation module is imported unchanged (research/threadMA_flags.py) for part E.

A. MA4(a) on random finite classes with exact Bayes: hypotheses are lists of units (enable bit, content),
   content in {const0, const1, bit_a, bit_b, xor_ab} with prefix-free code lengths (2, 2, 3, 3, 2);
   h(y) = XOR of the outputs of the enabled units that y dispatches, so every executed unit is decisive.
   tau(h) forces h's first untested executed unit at y to the constant that flips h(y).  For each
   instance: the exact c = max over h' of log2(w(tau^-1(h')) / w(h')), the check
   u >= 2^-c th / (1 + 2^-c th) with th the N*-fraction of the majority coalition, and MA4(b)'s bound
   c <= max|kappa| + log2(#units).
B. MA4 is about N* (an untested *decisive* unit), not coverage: a two-hypothesis counterexample.
C. MA6(c): a law over problem-1 worlds in which the coverage flag fires at every first defection but
   at only half of the paired first insights.
D. MA5(b): Monte Carlo on the silent class with several ask rules: E[asks on p] >= (1 - eta) pi / omega.
E. The note's toy (imported): doubt-only rules at thresholds between the note's 0.1 and 0.02, in the
   note's three variants and in V0, a near-calibrated variant (troll prior pi = 1e-4, so that the human,
   who has no troll gene, is a typical draw in every field).  Asks are split by the kind of step.
"""
import itertools
import math
import os
import random
import sys
import time
from collections import defaultdict

T0 = time.time()
HERE = os.path.dirname(os.path.abspath(__file__))

# ---------------------------------------------------------------------------------------------
# A. MA4(a) and MA4(b) on random finite classes
# ---------------------------------------------------------------------------------------------
CONTENTS = ['c0', 'c1', 'ba', 'bb', 'xab']
CLEN = {'c0': 2, 'c1': 2, 'ba': 3, 'bb': 3, 'xab': 2}          # Kraft sum = 1
NU = 3                                                          # units per hypothesis


def unit_out(content, bits):
    a, b = bits
    return {'c0': 0, 'c1': 1, 'ba': a, 'bb': b, 'xab': a ^ b}[content]


def run(h, y):
    """h = tuple of (enable, content); y = (dispatched unit set, (a, b)).  Returns (label, executed)."""
    disp, bits = y
    ex = [j for j in sorted(disp) if h[j][0] == 1]
    lab = 0
    for j in ex:
        lab ^= unit_out(h[j][1], bits)
    return lab, ex


def weight(h):
    return 2.0 ** (-sum(1 + CLEN[c] for _, c in h))             # 1 bit per enable flag


ALLH = list(itertools.product(list(itertools.product([0, 1], CONTENTS)), repeat=NU))
WALL = [weight(h) for h in ALLH]


def part_a(trials=4000, seed=12):
    rng = random.Random(seed)
    worst_margin = float('inf')
    fired = 0
    viol = 0
    cmax = 0.0
    cbound = 2 + math.log2(NU)                                  # max |kappa| + log2(#units)
    for _ in range(trials):
        # inputs: dispatch sets over the NU units, random bits
        def rand_y():
            disp = frozenset(j for j in range(NU) if rng.random() < 0.45)
            return (disp, (rng.randrange(2), rng.randrange(2)))
        human = rng.choices(ALLH, weights=WALL)[0]
        data = [rand_y() for _ in range(rng.randrange(1, 5))]
        y = rand_y()
        lab_d = [run(human, x)[0] for x in data]
        cons = [i for i, h in enumerate(ALLH) if all(run(h, x)[0] == l for x, l in zip(data, lab_d))]
        Wc = sum(WALL[i] for i in cons)
        mass = defaultdict(float)
        for i in cons:
            mass[run(ALLH[i], y)[0]] += WALL[i]
        ell = max(sorted(mass), key=lambda k: mass[k])
        u = 1.0 - mass[ell] / Wc
        # N*: an executed unit at y (all executed units are decisive) that never ran on the data
        S = []
        for i in cons:
            h = ALLH[i]
            lab, ex = run(h, y)
            if lab != ell:
                continue
            ran = set()
            for x in data:
                ran.update(run(h, x)[1])
            untested = [j for j in ex if j not in ran]
            if untested:
                S.append((i, untested[0]))
        if not S:
            continue
        th = sum(WALL[i] for i, _ in S) / mass[ell]
        pre = defaultdict(float)
        for i, j in S:
            h = list(ALLH[i])
            out = unit_out(h[j][1], y[1])
            h[j] = (1, 'c1' if out == 0 else 'c0')
            h2 = tuple(h)
            assert run(h2, y)[0] != ell                      # the twin differs at y
            assert all(run(h2, x)[0] == l for x, l in zip(data, lab_d))   # and is consistent
            pre[h2] += WALL[i]
        c = max(math.log2(pre[h2] / weight(h2)) for h2 in pre)
        cmax = max(cmax, c)
        bound = 2.0 ** (-c) * th / (1 + 2.0 ** (-c) * th)
        fired += 1
        worst_margin = min(worst_margin, u - bound)
        if u < bound - 1e-12:
            viol += 1
    print('A. MA4(a) on random XOR-unit classes (%d hypotheses, %d units each; %d trials; c per instance)' % (len(ALLH), NU, trials))
    print('   instances with N* nonempty: %d; twin consistent and different at y: asserted in all' % fired)
    print('   violations of u >= 2^-c th/(1+2^-c th): %d; smallest margin u - bound = %.2e' % (viol, worst_margin))
    print('   largest exact c = %.3f bits; MA4(b) bound max|kappa| + log2(#units) = %.3f bits' % (cmax, cbound))
    print()


# ---------------------------------------------------------------------------------------------
# B. Coverage without decisiveness: no doubt guarantee
# ---------------------------------------------------------------------------------------------
def part_b():
    # Two consistent hypotheses at a fresh notebook y.  Both run a "log" unit at y that never ran on the
    # data and whose output is discarded (not decisive).  R is a reasoner-type deviator (wrong at y through
    # its always-run core), P is the human.  Prior: R 0.99, P 0.01 (both consistent with D).
    wR, wP = 0.99, 0.01
    u = wP / (wR + wP)
    cov_frac = 1.0      # every member of C_l = {R} runs the untested log unit
    nstar_frac = 0.0    # the untested unit is not decisive, so R is not in N*
    print('B. MA4 needs N*, not N_cov: committed label = R\'s, a mistake; coverage fraction of C_l = %.2f,' % cov_frac)
    print('   N* fraction = %.2f, doubt u = %.3f.  "Wherever coverage fires, u >= 2^-c th/(1+2^-c th)" fails for' % (nstar_frac, u))
    print('   every c < log2(th (1-u)/u) = %.2f bits at th = 1; a class with deletion twins can still contain R and P.' % math.log2((1 - u) / u))
    print()


# ---------------------------------------------------------------------------------------------
# C. MA6(c): first defections versus first insights
# ---------------------------------------------------------------------------------------------
def part_c():
    # Problem 1: H1 = {P1 = (c, none), S = (c, s*, b*)} with branching emission (S's emission unit runs only
    # in s*).  Human P1.  Law over worlds: w(S)/w(P1) is 3/7 or 7/3 with probability 1/2 each.
    # Paired problem 2 (MA6(b)): H2 = sigma H1, human sigma S, same data (which avoid s*).
    rows = []
    for ratio in (3 / 7, 7 / 3):
        maj_special = ratio > 1                     # the coalition writing the special label is heavier
        cov_fires = maj_special                     # C_l = {S} (novel emission unit) or {P1} (not novel)
        defection_1 = maj_special                   # problem 1: human writes core; majority special
        insight_2 = True                            # problem 2: human sigma S writes i* at the first s*-step
        rows.append((cov_fires, defection_1, insight_2))
    pf_def = sum(r[0] for r in rows if r[1]) / sum(r[1] for r in rows)
    pf_ins = sum(r[0] for r in rows if r[2]) / sum(r[2] for r in rows)
    print('C. MA6(c), law: w(S)/w(P1) in {3/7, 7/3} equally likely.  Coverage fires (structural, same in both')
    print('   problems at sigma-related states).  Pr[cov fires | first defection, problem 1] = %.2f;' % pf_def)
    print('   Pr[cov fires | first insight, paired problem 2] = %.2f.  Equality holds only for insights the' % pf_ins)
    print('   majority anticipates.  (The sigma-image of the problem-1 world has human sigma P1 = P1: no insight.)')
    print()


# ---------------------------------------------------------------------------------------------
# D. MA5(b): asks needed to catch silent insights
# ---------------------------------------------------------------------------------------------
def part_d(reps=200000, seed=5):
    rng = random.Random(seed)
    n, eta = 16, 0.25
    raw = [2.0 ** rng.uniform(-1, 1) for _ in range(n)]
    law = [x / sum(raw) for x in raw]
    omega = max(law)
    cum = list(itertools.accumulate(law))

    def draw_t():
        x = rng.random()
        return next(i for i in range(n) if x < cum[i])

    by_law = sorted(range(n), key=lambda j: -law[j])
    rules = {
        'ask the 4 likeliest steps': lambda: by_law[:4],
        'ask a random 6 steps': lambda: rng.sample(range(n), 6),
        'ask each step w.p. 0.3': lambda: [j for j in range(n) if rng.random() < 0.3],
        'ask all steps': lambda: list(range(n)),
    }
    print('D. MA5(b) on the silent class, n = %d, eta = %.2f, omega = %.4f (1/omega = %.2f); %d problems per rule'
          % (n, eta, omega, 1 / omega, reps))
    print('   | rule | pi (catch rate) | E[asks on p] | bound (1-eta) pi/omega | holds |')
    print('   |---|---|---|---|---|')
    for name, rule in rules.items():
        asks = 0
        hits = 0
        ins = 0
        for _ in range(reps):
            t = draw_t() if rng.random() < eta else None
            order = rule()
            for j in order:                       # asks stop at a hit (the run is then on the human's chain)
                asks += 1
                if j == t:
                    hits += 1
                    break
            ins += t is not None
        pi = hits / ins
        ea = asks / reps
        b = (1 - eta) * pi / omega
        print('   | %s | %.4f | %.3f | %.3f | %s |' % (name, pi, ea, b, 'yes' if ea >= b - 0.02 else 'NO'))
    print()


# ---------------------------------------------------------------------------------------------
# E. The note's toy: doubt thresholds between 0.1 and 0.02
# ---------------------------------------------------------------------------------------------
def part_e():
    sys.path.insert(0, os.path.join(HERE, '..', 'research'))
    import threadMA_flags as M                                   # imported unchanged
    rules = [('doubt 0.1', lambda pr: pr.u >= 0.1, None),
             ('doubt 0.029', lambda pr: pr.u >= 0.029, None),
             ('doubt 0.025', lambda pr: pr.u >= 0.025, None),
             ('doubt 0.0009', lambda pr: pr.u >= 0.0009, None),
             ('doubt 0.1 + cov', lambda pr: pr.u >= 0.1 or pr.flag['cov'], 'cov')]
    seeds = [1000 + i for i in range(M.HUMANS)]
    variants = [('V0 near-calibrated', dict(dH=0.03, dL=0.03, pi=1e-4))] + list(M.VARIANTS)
    print('E. Toy (threadMA_flags.py, imported unchanged; %d humans, same seeds): committed mistakes per human;' % M.HUMANS)
    print('   asks per human, split into steps with a first call in A / a live troll trigger in C / other steps')
    print('   | variant | rule | T1 | T2 | T3 | exposed (A) | silent (B) | asks (A first call / C trigger / other) |')
    print('   |---|---|---|---|---|---|---|---|')
    for vname, V in variants:
        worlds = [M.World(s, V['dH']) for s in seeds]
        for rname, rule, fl in rules:
            if rname == 'doubt 0.0009' and not vname.startswith('V3'):
                continue
            tot = defaultdict(float)
            split = defaultdict(float)

            def counted(pr, rule=rule, split=split):
                fire = rule(pr)
                if fire:
                    split['A' if pr.newE else ('C' if pr.top[2] != 0 else 'o')] += 1
                return fire
            for W in worlds:
                L = M.Learner(W, V['dL'], V['pi'])
                st = defaultdict(float)
                M.run_ask(W, L, counted, fl, st)
                for k, v in st.items():
                    tot[k] += v
            h = float(len(worlds))
            print('   | %s | %s | %s | %.1f (%.1f / %.1f / %.1f) |' % (vname.split()[0], rname,
                  ' | '.join('%.2f' % (tot['mis_' + k] / h) for k in ['T1', 'T2', 'T3', 'A', 'B']), tot['asks'] / h,
                  split['A'] / h, split['C'] / h, split['o'] / h))
    print()


if __name__ == '__main__':
    print('Referee 12 checks for threadMA-mechanistic-flags.md  (python3 -B referee12_checks.py)')
    print()
    part_a()
    part_b()
    part_c()
    part_d()
    part_e()
    print('runtime %.0f s' % (time.time() - T0))
