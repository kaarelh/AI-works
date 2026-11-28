"""Checks of the editor who decided the two reports on Theorem 7.11 (Ab6) of proofs/shift-abstain.md.

The reports are verification/shift-abstain-ab6-check.md ("check report") and
verification/shift-abstain-ab6-attack.md ("attack report").  Each part below belongs to findings of these
reports, or to a passage that the editor added; Section 8.9 of the proof file quotes the output, and
Section 12.9 lists the decisions.  Before writing it the editor had read the whole of the lead's script
shift-abstain_batch_runs.py; of the check report's script the docstring and the first lines of its code; and
of the attack report's script the function that carries out the rule, the first lines of part A1, and part
B3 with the first lines of part C.  The rest of the two scripts was not read.  This script shares no code
with the other three.

Objects.  Inputs 0..nx-1, answers 0..ny-1.  A scaffold has finitely many pairs (z, rho) with rational
probabilities and a table nxt[(pair, answers so far)] that gives the next input or STOP, for at most L
calls.  A class is a list of functions (tuples) with rational weights of total at most 1.  The run of a
function g on a pair is the tuple of its (input, answer) calls.  Protocol R with the mixture: in a round a
pair is drawn, every call is answered by a draw from the mixture of the members that fit, J is uniform on
1..L, and if the run has a J-th call its input is put to the human f.  For functions the state of a
rehearsal is the set of members that fit, so the law of that set after n rounds is a Markov chain on
subsets, computed here without simulation (in floating point; all counts and all masses of sets of pairs
are exact, in rational arithmetic).

The rule RBat_eps: S := all positions; while some member c of V, in the order of V, has more than eps*m
positions in S on which its run differs from that of h, take the first such c and remove those positions.

Parts.
 1  Items 1 and 2 on random scaffolds whose questions depend on the answers; the description of the case
    eps*m < 1 (check report F5, N1; attack report WORDING 1); a batch of one task with eps = 1; and that
    eps*m is a fraction of the batch and not of the delivered runs (editor).
 2  Item 3: the strict inequality at T = 0 (F1; MINOR 2), the count that takes the pairs on which h is
    unfaithful once (MINOR 2; item 3a), also for the rule that compares outcomes (Remark 7.13(iv)); the
    events of Theorem 5.5(b) of proofs/one-mind.md and of item 3; and that h is a heaviest member that
    fits (F3; WORDING 3).  The numbers of rounds of Corollary 7.12.
 3  The factor 1/eps' of Corollary 7.12 is needed (F2).
 4  The guard of Section 8.8(D) (F4; MINOR 1).
 5  A task of the batch itself is refused far more often than item 3 says of a task that is independent
    of the batch (attack report MAJOR 1), on the class and the scaffold of the statement N2 of the note
    (proofs/lower-bounds.md, Definition 2.0).
 6  The same class: u(g) of the members that are not refuted (F2, second half; WORDING 2).
 7  Item 4 by exact binomial and multinomial sums; item 5(b) by the chain of a second rehearsal on the
    pairs of a batch (the nit N2 of the check report); the first member that fits after it, against the
    rule run again.

Run:  python3 shift-abstain_ab6_editor.py > shift-abstain_ab6_editor.out      (fixed seed; about 40 seconds;
      the times of the parts go to the standard error, so the output is the same in every run)
"""
import itertools
import math
import random
import sys
import time
from fractions import Fraction as Fr

rnd = random.Random(2026112813)
STOP = None
LN2 = math.log(2)
T_START = time.time()


def out(*a):
    print(*a, flush=True)


def clock(name):
    print(f"[{name}: {time.time() - T_START:.0f} s]", file=sys.stderr, flush=True)   # not part of the saved output


# ------------------------------------------------------------------------------------------------ objects
class Scaffold:
    def __init__(self, nx, ny, L, prob, nxt):
        self.nx, self.ny, self.L = nx, ny, L
        self.prob = list(prob)               # rational probabilities of the pairs
        self.npairs = len(self.prob)
        self.nxt = nxt                       # (pair, tuple of answers so far) -> input or STOP

    def next_input(self, p, hist):
        if len(hist) >= self.L:
            return STOP
        return self.nxt[(p, hist)]

    def run(self, g, p):
        hist, calls = (), []
        while True:
            x = self.next_input(p, hist)
            if x is STOP:
                return tuple(calls)
            calls.append((x, g[x]))
            hist += (g[x],)


def random_probs(k):
    a = [rnd.randint(1, 9) for _ in range(k)]
    s = sum(a)
    return [Fr(v, s) for v in a]


def random_scaffold(nx, ny, npairs, L, stop=0.25):
    """A random table; kept only if the inputs of a run depend on the answers and runs of two lengths occur."""
    funcs = list(itertools.product(range(ny), repeat=nx))
    while True:
        nxt = {}
        for p in range(npairs):
            for j in range(L):
                for hist in itertools.product(range(ny), repeat=j):
                    nxt[(p, hist)] = STOP if (j > 0 and rnd.random() < stop) else rnd.randrange(nx)
        sc = Scaffold(nx, ny, L, random_probs(npairs), nxt)
        lengths, adaptive = set(), False
        for p in range(npairs):
            seqs = set()
            for g in funcs:
                r = sc.run(g, p)
                lengths.add(len(r))
                seqs.add(tuple(x for x, _ in r))
            adaptive = adaptive or len(seqs) > 1
        if adaptive and len(lengths) > 1:
            return sc, sorted(lengths)


def labels(sc, H):
    """lab[g][p]: an integer that names the run of member g on pair p (equal integers, equal runs)."""
    names = {}
    lab = []
    for g in H:
        row = []
        for p in range(sc.npairs):
            row.append(names.setdefault((p, sc.run(g, p)), len(names)))
        lab.append(row)
    return lab


def rbat(lab, V, h, batch, eps):
    """V: the members that fit, in their order.  h: the chosen member.  batch: a sequence of pairs.
    eps: a Fraction.  Returns (S, taken): the set of delivered positions and the list of members taken."""
    m = len(batch)
    thr = eps * m
    S = set(range(m))
    taken = []
    lh = lab[h]
    dis = [[lab[c][p] != lh[p] for p in batch] for c in V]
    while True:
        found = None
        for k, d in enumerate(dis):
            cnt = 0
            for i in S:
                if d[i]:
                    cnt += 1
            if cnt > thr:
                found = k
                break
        if found is None:
            return S, taken
        taken.append(V[found])
        d = dis[found]
        S = {i for i in S if not d[i]}


def multisets(npairs, mmax):
    for m in range(1, mmax + 1):
        yield from itertools.combinations_with_replacement(range(npairs), m)


# ----------------------------------------------------------------------------- the chain of a rehearsal
def ask_law(sc, H, wf, members, pair_prob):
    """One round of Protocol R with the mixture of `members`: dict input -> probability that it is asked."""
    wV = sum(wf[g] for g in members)
    law = {}
    for p, q in enumerate(pair_prob):
        if q == 0:
            continue
        stack = [((), (), float(q))]
        while stack:
            hist, xs, pr = stack.pop()
            x = sc.next_input(p, hist)
            if x is STOP:
                for xx in xs:
                    law[xx] = law.get(xx, 0.0) + pr / sc.L
                continue
            for y in range(sc.ny):
                my = sum(wf[g] for g in members if H[g][x] == y) / wV
                if my > 0:
                    stack.append((hist + (y,), xs + (x,), pr * my))
    return law


def chain(sc, H, w, f, pair_prob=None, start=None):
    """Transition rows of the chain of version spaces (bit masks) reachable from `start`."""
    wf = [float(v) for v in w]
    pair_prob = sc.prob if pair_prob is None else pair_prob
    full = (1 << len(H)) - 1 if start is None else start
    agree = [sum(1 << g for g in range(len(H)) if H[g][x] == H[f][x]) for x in range(sc.nx)]
    trans, todo = {}, [full]
    while todo:
        V = todo.pop()
        if V in trans:
            continue
        members = [g for g in range(len(H)) if V >> g & 1]
        row, none = {}, 1.0
        for x, q in ask_law(sc, H, wf, members, pair_prob).items():
            V2 = V & agree[x]
            row[V2] = row.get(V2, 0.0) + q
            none -= q
        row[V] = row.get(V, 0.0) + none
        trans[V] = row
        todo.extend(V2 for V2 in row if V2 not in trans)
    return trans, full


def law_after(trans, full, n_list):
    dist, res = {full: 1.0}, {}
    if 0 in n_list:
        res[0] = dict(dist)
    for t in range(1, max(n_list) + 1):
        new = {}
        for V, q in dist.items():
            for V2, r in trans[V].items():
                new[V2] = new.get(V2, 0.0) + q * r
        dist = new
        if t in n_list:
            res[t] = dict(dist)
    return res


def members_of(mask, size):
    return [g for g in range(size) if mask >> g & 1]


# -------------------------------------------------------------------------------------------------- part 1
def part1():
    out("1. Items 1 and 2, and the case eps*m < 1, on scaffolds whose questions depend on the answers")
    nx, ny, npairs, L = 4, 2, 4, 3
    funcs = list(itertools.product(range(ny), repeat=nx))          # all 16 functions of 4 inputs
    eps_grid = [Fr(1), Fr(3, 4), Fr(1, 2), Fr(1, 3), Fr(3, 10), Fr(1, 4), Fr(1, 5), Fr(1, 7)]
    batches = list(multisets(npairs, 5))
    cases = viol = small = refusal = one_task_eps1 = all_unfaithful = 0
    worst = Fr(0)
    equiv_cases = equiv_fail = 0
    seen_lengths = set()
    for s in range(4):
        sc, lengths = random_scaffold(nx, ny, npairs, L)
        seen_lengths.update(lengths)
        lab = labels(sc, funcs)
        runs = [[sc.run(g, p) for p in range(npairs)] for g in funcs]
        # tau_c != tau_h exactly if c differs from h at an input of tau_h: every pair of functions, every pair
        for c in range(len(funcs)):
            for h in range(len(funcs)):
                for p in range(npairs):
                    meets = any(funcs[c][x] != funcs[h][x] for x, _ in runs[h][p])
                    equiv_cases += 1
                    equiv_fail += (lab[c][p] != lab[h][p]) != meets
        for trial in range(500):
            k = rnd.randint(1, 5)
            V = rnd.sample(range(len(funcs)), k)                   # an ordered set of members that fit
            f = rnd.choice(V)                                      # the human is one of them
            h = V[0] if trial % 2 == 0 else rnd.choice(V)          # the first member, or any member
            for batch in batches:
                m = len(batch)
                unanimous = [all(lab[c][p] == lab[h][p] for c in V) for p in batch]
                meets = [any(funcs[c][x] != funcs[h][x] for c in V for x, _ in runs[h][p]) for p in batch]
                for eps in eps_grid:
                    S, taken = rbat(lab, V, h, batch, eps)
                    T = len(taken)
                    wrong = sum(1 for i in S if lab[h][batch[i]] != lab[f][batch[i]])
                    R = {p for p in range(npairs) if any(lab[c][p] != lab[h][p] for c in taken)}
                    ok = wrong <= eps * m and T * eps < 1 and T <= m and T <= len(V) - 1
                    ok = ok and S == {i for i in range(m) if batch[i] not in R}
                    if eps * m < 1:
                        small += 1
                        ok = ok and wrong == 0 and S == {i for i in range(m) if unanimous[i]}
                        ok = ok and S == {i for i in range(m) if not meets[i]}
                    if m == 1 and eps == 1:
                        one_task_eps1 += 1
                        ok = ok and len(S) == 1
                    cases += 1
                    viol += not ok
                    refusal += len(S) < m
                    worst = max(worst, wrong / (eps * m))
                    all_unfaithful += (len(S) >= 1 and wrong == len(S) and len(S) < m)
    out(f"   4 random scaffolds ({nx} inputs, {npairs} pairs, horizon {L}; run lengths seen: {sorted(seen_lengths)}); "
        f"500 ordered sets V of 1 to 5 of the 16 functions for each, the human drawn from V, h the first member or a member drawn from V")
    out(f"   cases (V, f, h, batch of length <= 5, eps): {cases}; with eps*m < 1: {small}; with a refusal: {refusal}; violations: {viol}")
    out(f"   checked in every case: unfaithful delivered runs <= eps*m; T < 1/eps, T <= m, T <= |V| - 1; refused positions = those with pair in R")
    out(f"   checked if eps*m < 1: no unfaithful delivered run; delivered = positions where V is unanimous = positions where the run of h meets no input at which a member of V differs from h")
    out(f"   largest (unfaithful delivered runs)/(eps*m): {float(worst):.4f}")
    out(f"   tau_c != tau_h exactly if c differs from h at an input of tau_h: {equiv_cases} triples (c, h, pair) over all 16 functions, exceptions: {equiv_fail}")
    out(f"   a batch of one task with eps = 1: {one_task_eps1} cases, the task is delivered in all of them (counted in the violations if not)")
    out(f"   cases in which something is refused and every delivered run is unfaithful: {all_unfaithful}")
    # the instance of the text: f the human, h chosen, c a third member; ten tasks, eps = 1/5
    lab3 = [[0] * 10, [1, 1] + [0] * 8, [1, 1] + [2] * 8]         # run labels of f, h, c on the ten tasks
    S, taken = rbat(lab3, [1, 0, 2], 1, list(range(10)), Fr(1, 5))
    wrong = sum(1 for i in S if lab3[1][i] != lab3[0][i])
    out(f"   instance: h differs from f on tasks 1, 2 and c from h on tasks 3 to 10; m = 10, eps = 0.2: delivered {sorted(i + 1 for i in S)}, "
        f"steps {len(taken)}, unfaithful delivered runs {wrong} of {len(S)} (eps*m = 2)")
    return viol + equiv_fail


# -------------------------------------------------------------------------------------------------- part 2
def instance2():
    nx, ny, L = 4, 2, 3
    sc, _ = random_scaffold(nx, ny, 6, L)
    funcs = list(itertools.product(range(ny), repeat=nx))
    H = rnd.sample(funcs, 6)
    a = [rnd.randint(1, 12) for _ in H]
    tot = sum(a) * rnd.choice([1, 1, 2])                           # total weight 1 or 1/2
    order = sorted(range(6), key=lambda i: -a[i])
    H = [H[i] for i in order]
    w = [Fr(a[i], tot) for i in order]                             # non-increasing weights
    f = rnd.randrange(6)
    return sc, H, w, f


def part2():
    out("2. Item 3: the event of Theorem 5.5(b), the event E_Pi, the count with 2T and the count with T + 1")
    eps_grid = [Fr(1, 2), Fr(1, 3), Fr(3, 10), Fr(1, 5)]
    n_list, deltas = (10, 40, 160), (0.05, 0.2, 0.45)
    viol = 0
    worst55 = worstE = worsth = 0.0
    cases = t0 = strict_fail = incl_fail = 0
    worst2T = worstT1 = Fr(0)
    states = heavy_fail = proper_b = 0
    phi_cases = phi_viol = 0
    for inst in range(24):
        sc, H, w, f = instance2()
        lab = labels(sc, H)
        L = sc.L
        runs = [[sc.run(g, p) for p in range(sc.npairs)] for g in H]
        # two outcome maps for Remark 7.13(iv): the last answer of the run, and its number of calls
        labphi = [[[r[-1][1] if r else -1 for r in row] for row in runs], [[len(r) for r in row] for row in runs]]
        U = [{p for p in range(sc.npairs) if lab[g][p] != lab[f][p]} for g in range(len(H))]
        u = [sum((sc.prob[p] for p in U[g]), Fr(0)) for g in range(len(H))]
        # the bound b: every second instance takes the weight of f as the threshold, so that H_b is a part of H
        w_thr = w[-1] if inst % 2 == 0 else w[f]
        Hb = [g for g in range(len(H)) if w[g] >= w_thr]
        proper_b += len(Hb) < len(H)
        bln2, Kln2 = math.log(1 / w_thr), math.log(1 / w[f])
        trans, full = chain(sc, H, w, f)
        laws = law_after(trans, full, n_list)
        for n in n_list:
            for delta in deltas:
                gam = 2 * L * (bln2 + math.log(1 / delta)) / n
                p55 = pE = ph = 0.0
                for mask, q in laws[n].items():
                    fit = members_of(mask, len(H))
                    V = [g for g in fit if g in Hb]
                    if any(u[g] >= L * (math.log(1 / w[g]) + Kln2 + 2 * math.log(1 / delta)) / n for g in fit):
                        p55 += q
                    if any(u[g] >= gam for g in V):
                        pE += q
                    if u[V[0]] >= 2 * L * (Kln2 + math.log(1 / delta)) / n:
                        ph += q
                worst55, worstE, worsth = max(worst55, p55 / (2 * delta)), max(worstE, pE / (2 * delta)), max(worsth, ph / (2 * delta))
                viol += p55 > 2 * delta or pE > 2 * delta or ph > 2 * delta
        for mask in trans:                                         # every set of members that a rehearsal can leave
            fit = members_of(mask, len(H))
            V = [g for g in fit if g in Hb]                        # in the order of non-increasing weight
            h = V[0]
            states += 1
            heavy_fail += any(w[g] > w[h] for g in fit)            # h is a heaviest member of H that fits
            umax = max(u[g] for g in V)
            for batch in multisets(sc.npairs, 4):
                for eps in eps_grid:
                    S, taken = rbat(lab, V, h, batch, eps)
                    T = len(taken)
                    R = set()
                    for c in taken:
                        R |= {p for p in range(sc.npairs) if lab[c][p] != lab[h][p]}
                    mass = sum((sc.prob[p] for p in R), Fr(0))
                    cover = set(U[h])
                    for c in taken:
                        cover |= U[c]
                    cases += 1
                    incl_fail += not R <= cover
                    ok = mass <= u[h] + sum((u[c] for c in taken), Fr(0)) <= (T + 1) * umax
                    ok = ok and mass <= 2 * T * umax and T + 1 <= math.ceil(1 / eps)
                    viol += not ok
                    if T == 0:
                        t0 += 1
                        strict_fail += not (mass < 2 * T * umax)   # 0 < 0 is false
                    elif umax > 0:
                        worst2T = max(worst2T, mass / (2 * T * umax))
                        worstT1 = max(worstT1, mass / ((T + 1) * umax))
                    for lp in labphi:                              # the rule that compares outcomes
                        S2, taken2 = rbat(lp, V, h, batch, eps)
                        R2, cover2 = set(), set(U[h])
                        for c in taken2:
                            R2 |= {p for p in range(sc.npairs) if lp[c][p] != lp[h][p]}
                            cover2 |= U[c]
                        wrong2 = sum(1 for i in S2 if lp[h][batch[i]] != lp[f][batch[i]])
                        phi_cases += 1
                        phi_viol += not (wrong2 <= eps * len(batch) and len(taken2) * eps < 1 and R2 <= cover2
                                         and S2 == {i for i in range(len(batch)) if batch[i] not in R2})
    out(f"   24 instances (4 inputs, 6 functions with weights of total 1 or 1/2, 6 pairs, horizon 3); in {proper_b} of them H_b is a proper part of the class")
    out(f"   n in {n_list}, delta in {deltas}: largest Pr[some member that fits has u(g) >= the bound of Theorem 5.5(b)]/(2 delta): {worst55:.4f}")
    out(f"   largest Pr[not E_Pi]/(2 delta): {worstE:.4f};  largest Pr[u(h) >= 2L(K ln 2 + ln(1/delta))/n]/(2 delta): {worsth:.4f}")
    out(f"   sets of members that a rehearsal can leave: {states}; in which a member of H that fits is heavier than h: {heavy_fail}")
    out(f"   cases (set, batch of length <= 4, eps): {cases}; violations of  mass(R) <= u(h) + sum_t u(c_t) <= (T+1) max u,  mass(R) <= 2T max u,  T + 1 <= ceil(1/eps): {viol}")
    out(f"   R not inside U(h) + U(c_1) + ... + U(c_T): {incl_fail}")
    out(f"   cases with T = 0: {t0}; in all of them mass(R) = 0 = 2T gamma_Pi, so 'mass(R) < 2T gamma_Pi' fails there: {strict_fail}")
    out(f"   the rule that compares outcomes (last answer; number of calls), Remark 7.13(iv): {phi_cases} cases; violations of item 1 for outcomes, "
        f"of T < 1/eps, of 'refused = pair in R', or of R inside U(h) + U(c_1) + ... + U(c_T): {phi_viol}")
    out(f"   for T >= 1: largest mass(R)/(2T max u): {float(worst2T):.4f}; largest mass(R)/((T+1) max u): {float(worstT1):.4f}")
    # the count T + 1 is attained: tasks 0..k+1 of equal probability, one call that asks the task;
    # h is wrong at task 0, c_i at task i, the human nowhere; the batch has tasks 1..k, three times each
    for k in (1, 2, 4, 9):
        ntask = k + 2
        Hk = [tuple(1 if x == j else 0 for x in range(ntask)) for j in range(k + 1)] + [tuple([0] * ntask)]
        lab = [list(g) for g in Hk]                                # the run on task x is the answer at x
        V, h, fidx = list(range(k + 2)), 0, k + 1
        batch = [x for x in range(1, k + 1) for _ in range(3)]
        eps = Fr(1, k + 1)
        S, taken = rbat(lab, V, h, batch, eps)
        R = set()
        for c in taken:
            R |= {p for p in range(ntask) if lab[c][p] != lab[h][p]}
        umax = Fr(1, ntask)
        out(f"   attained: k = {k}: T = {len(taken)}, mass(R) = {float(Fr(len(R), ntask)):.3f}, (T+1) max u = {float((len(taken) + 1) * umax):.3f}, "
            f"2T max u = {float(2 * len(taken) * umax):.3f}")
        viol += Fr(len(R), ntask) != (len(taken) + 1) * umax
    # prices of Corollary 7.12
    Lh, b, delta, epsp = 10, 30, 0.05, 0.01
    out(f"   rounds for refused mass below eps' = {epsp} with L = {Lh}, b = {b}, delta = {delta}:")
    for eps in (1.0, 0.5, 0.3, 0.1, 0.01):
        a = 4 * Lh * (b * LN2 + math.log(1 / delta)) / (eps * epsp)
        c = 2 * Lh * math.ceil(1 / eps - 1e-12) * (b * LN2 + math.log(1 / delta)) / epsp
        out(f"     eps = {eps}: item 3: {a:,.0f}; with the count T + 1: {c:,.0f}; ratio {a / c:.2f}")
    r1 = Lh * b * LN2 / epsp
    r6 = 2 * Lh * (b * LN2 + math.log(1 / delta)) / epsp
    out(f"   for comparison, with K = b: R1 (in expectation over the rehearsal) {r1:,.0f}; R6(b) for the heaviest member that fits {r6:,.0f}; "
        f"Corollary 7.12 is 2/eps times the latter")
    return viol + incl_fail + heavy_fail + (strict_fail != t0) + phi_viol


# -------------------------------------------------------------------------------------------------- part 3
def part3():
    out("3. The factor 1/eps' of Corollary 7.12 is needed (check report, F2)")
    out("   class: the human and 2^b - 1 members of weight 2^-b, each wrong at one task of its own, of probability eps'; L = 1")
    bad = 0
    for b, q, delta in ((3, Fr(1, 100), Fr(1, 20)), (6, Fr(1, 100), Fr(1, 20)), (3, Fr(1, 1000), Fr(1, 20))):
        N = 2 ** b - 1
        assert N * q <= 1
        den = q.denominator
        num = [den - k * q.numerator for k in range(N + 1)]        # (1 - k q) = num[k]/den
        powk = [1] * (N + 1)
        n = 0
        while True:                                                # Pr[some member other than the human fits after n rounds]
            n += 1
            powk = [powk[k] * num[k] for k in range(N + 1)]
            s = sum((-1) ** (k + 1) * math.comb(N, k) * powk[k] for k in range(1, N + 1))
            if Fr(s, den ** n) <= 2 * delta:
                break
        approx = (b * LN2 + math.log(1 / (2 * float(delta)))) / float(q)
        cor = 4 * (b * LN2 + math.log(1 / float(delta))) / float(q)
        out(f"   b = {b}, eps' = {float(q)}, delta = {float(delta)}: Pr[some member other than the human fits] <= 2 delta first at n = {n}; "
            f"(b ln 2 + ln(1/(2 delta)))/eps' = {approx:.0f}; Corollary 7.12 asks for {cor:.0f}/eps rounds")
    # with the rule: b = 3, every set of members that fit, every choice of h in it
    b, N = 3, 7
    ntask = N + 1                                                  # task 0: all members agree; task i: member i is wrong
    H = [tuple([0] * ntask)] + [tuple(1 if x == i else 0 for x in range(ntask)) for i in range(1, N + 1)]
    lab = [list(g) for g in H]
    prob = [1 - N * Fr(1, 100)] + [Fr(1, 100)] * N
    checked = 0
    for mask in range(1 << N):
        others = [i for i in range(1, N + 1) if mask >> (i - 1) & 1]
        for h in [0] + others:
            V = [h] + [g for g in [0] + others if g != h]
            best = Fr(0)
            for task in range(ntask):                              # every batch of one task, eps = 1/2
                S, taken = rbat(lab, V, h, [task], Fr(1, 2))
                R = set()
                for c in taken:
                    R |= {p for p in range(ntask) if lab[c][p] != lab[h][p]}
                best = max(best, sum((prob[p] for p in R), Fr(0)))
            checked += 1
            bad += (best >= Fr(1, 100)) != bool(others)
    out(f"   b = 3, eps' = 0.01, eps = 1/2: for each of the {checked} pairs (set of members that fit, h): some batch of one task has mass(R) >= eps' "
        f"exactly if a member other than the human fits; exceptions: {bad}")
    return bad


# -------------------------------------------------------------------------------------------------- part 4
def part4():
    out("4. The guard of Section 8.8(D) (check report, F4; attack report, MINOR 1)")
    L = 3
    human = tuple((x % 8) % 2 for x in range(24))                  # input a + 8d: the parity of a
    H = [human]
    for depth in (0, 1, 2, None):
        H.append(tuple(1 - human[x] if (x % 8 >= 4 and (depth is None or x // 8 == depth)) else human[x] for x in range(24)))
    w = [Fr(40, 100)] + [Fr(15, 100)] * 4
    nxt = {}
    for a in range(8):
        for j in range(L):
            for hist in itertools.product((0, 1), repeat=j):
                nxt[(a, hist)] = (a + sum(hist)) % 8 + 8 * j
    rehearsed = [Fr(1, 4)] * 4 + [Fr(0)] * 4                       # tasks a < 4 only
    sc = Scaffold(24, 2, L, rehearsed, nxt)
    lab = labels(sc, H)
    names = ["parity, as in Section 8.8", "the guard at depth 0", "guard at depth 1", "guard at depth 2", "guard at all depths"]
    viol = 0
    for f in (0, 1):
        trans, full = chain(sc, H, w, f)
        law = law_after(trans, full, (200,))[200]
        surv = [sum(q for mask, q in law.items() if mask >> g & 1) for g in range(5)]
        both = law.get(0b00011, 0.0)
        out(f"   the human is {names[f]}: Pr[member fits after 200 rounds on tasks a < 4], for parity, the guards at depth 0, 1, 2 and at all depths: "
            + ", ".join(f"{s:.3g}" for s in surv) + f";  1 - Pr[exactly parity and the guard at depth 0 fit] = {1 - both:.2e}")
    out(f"   (11/12)^200 = {(11 / 12) ** 200:.3g};  (5/6)^200 = {(5 / 6) ** 200:.3g}")
    V, h = [0, 1], 0                                               # parity is the heavier member, so h = parity
    out("   V = {parity, guard at depth 0}, h = parity; a batch of 40 tasks of which k have a >= 4:")
    for eps in (Fr(1, 10), Fr(3, 10), Fr(3, 5)):
        row = []
        for k in (3, 4, 5, 12, 13, 23, 24, 25):
            batch = [4 + i % 4 for i in range(k)] + [i % 4 for i in range(40 - k)]
            S, taken = rbat(lab, V, h, batch, eps)
            refused = 40 - len(S)
            wrong_if_guard = sum(1 for i in S if lab[h][batch[i]] != lab[1][batch[i]])
            wrong_if_parity = sum(1 for i in S if lab[h][batch[i]] != lab[0][batch[i]])
            expect = k if k > eps * 40 else 0
            viol += refused != expect or wrong_if_parity != 0 or wrong_if_guard != (0 if refused else k) or wrong_if_guard > eps * 40
            row.append(f"k={k}: {refused}/{wrong_if_guard}")
        out(f"     eps = {float(eps)} (eps*m = {float(eps * 40):g}); refused / delivered unfaithful runs if the human is the guard:  " + "   ".join(row))
    out(f"   refused = k exactly if k > eps*m, else 0; if the human is parity no delivered run is unfaithful; violations: {viol}")
    return viol


# -------------------------------------------------------------------------------------------------- part 5
def needle(N, L):
    """The class and the scaffold of N2: f_0 = 0, f_i = 1 at cell i only; a task is L cells, asked in turn."""
    H = [tuple([0] * N)] + [tuple(1 if x == i else 0 for x in range(N)) for i in range(N)]
    w = [Fr(L, N + L)] + [Fr(1, N + L)] * N
    tasks = list(itertools.product(range(N), repeat=L))
    nxt = {}
    for p, z in enumerate(tasks):
        for j in range(L):
            for hist in itertools.product((0, 1), repeat=j):
                nxt[(p, hist)] = z[j]
    sc = Scaffold(N, 2, L, [Fr(1, len(tasks))] * len(tasks), nxt)
    return sc, H, w, tasks


def refused_alone(N, L, n):
    """Pr[a task from D_0, as a batch of one task with eps < 1, is refused] after n rounds; human f_0; L = 2."""
    assert L == 2
    q1, q2 = (1 - 1 / N) ** n, (1 - 2 / N) ** n
    both_asked = (1 / N) * (1 - q1) + (1 - 1 / N) * (1 - 2 * q1 + q2)
    return 1 - both_asked


def part5():
    out("5. A task of the batch against a task that is independent of the batch (attack report, MAJOR 1); class and scaffold of N2, human f_0")
    viol = 0
    # the formula against the chain and the rule, on a small case
    N, L = 5, 2
    sc, H, w, tasks = needle(N, L)
    lab = labels(sc, H)
    trans, full = chain(sc, H, w, 0)
    laws = law_after(trans, full, (3, 8))
    for n in (3, 8):
        pr = 0.0
        for mask, q in laws[n].items():
            V = members_of(mask, len(H))
            ref = sum(1 for p in range(len(tasks)) if not rbat(lab, V, V[0], [p], Fr(99, 100))[0])
            pr += q * ref / len(tasks)
        formula = refused_alone(N, L, n)
        viol += abs(pr - formula) > 1e-12
        out(f"   N = {N}, L = {L}, n = {n}: Pr[a task from D_0, submitted as a batch of one task with eps = 0.99, is refused]: chain and rule {pr:.6f}; formula {formula:.6f}")
    N, L, delta, eps = 1000, 2, 0.1, 0.99
    b = math.log2(N + L)
    p = 1 - (1 - 1 / N) ** L
    for n in (100, 400, 2000):
        gam = 2 * L * (b * LN2 + math.log(1 / delta)) / n
        pr = refused_alone(N, L, n)
        out(f"   N = {N}, L = {L}, b = log2(N + L), delta = {delta}, n = {n}: the task of a batch of one task from D_0 (eps = 0.99) is refused with probability {pr:.3f}; "
            f"mass of R if it is refused {p:.4f}, on average {pr * p:.4f}; bound of item 3 for a task independent of the batch {min(1.0, 2 * gam / eps):.3f}")
    return viol


# -------------------------------------------------------------------------------------------------- part 6
def part6():
    out("6. The class and the scaffold of N2: u(g) of the members that are not refuted (check report, F2; attack report, WORDING 2)")
    viol = 0
    for N, L in ((6, 3), (4, 2)):
        sc, H, w, tasks = needle(N, L)
        lab = labels(sc, H)
        ua = Fr(sum(1 for p in range(len(tasks)) if lab[1][p] != lab[0][p]), len(tasks))      # f_1 under f_0
        ub = Fr(sum(1 for p in range(len(tasks)) if lab[2][p] != lab[1][p]), len(tasks))      # f_2 under f_1
        uc = Fr(sum(1 for p in range(len(tasks)) if lab[0][p] != lab[1][p]), len(tasks))      # f_0 under f_1
        fa, fb = 1 - (1 - Fr(1, N)) ** L, 1 - (1 - Fr(2, N)) ** L
        viol += ua != fa or ub != fb or uc != fa
        out(f"   N = {N}, L = {L}, by enumeration of the {len(tasks)} tasks: u(f_i) under f_0 = {ua} = 1 - (1 - 1/N)^L; u(f_i) under f_j = {ub} = 1 - (1 - 2/N)^L; u(f_0) under f_j = {uc}")
    for N, L in ((30, 3), (300, 3)):
        out(f"   N = {N}, L = {L}: 1 - (1 - 1/N)^L = {1 - (1 - 1 / N) ** L:.4f} <= L/N = {L / N:.4f};  1 - (1 - 2/N)^L = {1 - (1 - 2 / N) ** L:.4f} <= 2L/N = {2 * L / N:.4f}")
    # the refused mass on this class, whatever n is: below 2L/(eps N) under f_0 and below 4L/(eps N) under f_j
    N, L = 40, 2
    sc, H, w, tasks = needle(N, L)
    lab = labels(sc, H)
    ntask = len(tasks)
    cases = 0
    worst = {0: Fr(0), 1: Fr(0)}
    for trial in range(1500):
        f = 0 if trial % 2 == 0 else rnd.randint(1, N)
        rest = [g for g in range(N + 1) if g != f and rnd.random() < rnd.choice([0.1, 0.5, 0.9])]
        V = sorted([f] + rest, key=lambda g: (-w[g], g))           # non-increasing weight; f_0 first if it fits
        h = V[0]
        m = rnd.randint(1, 8)
        focus = rnd.sample(range(N), 3)
        batch = [tasks.index((rnd.choice(focus), rnd.randrange(N))) if rnd.random() < 0.7 else rnd.randrange(ntask) for _ in range(m)]
        eps = rnd.choice([Fr(1, 2), Fr(1, 3), Fr(1, 4), Fr(1, 8)])
        S, taken = rbat(lab, V, h, batch, eps)
        R = set()
        for c in taken:
            R |= {p for p in range(ntask) if lab[c][p] != lab[h][p]}
        mass = Fr(len(R), ntask)
        kind = 0 if f == 0 else 1
        limit = (2 if kind == 0 else 4) * Fr(L, N) / eps
        cases += 1
        viol += not mass < limit
        worst[kind] = max(worst[kind], mass / limit)
    out(f"   N = {N}, L = {L}: {cases} random cases (human, set of members that fit, batch of up to 8 tasks, eps): mass(R) < 2L/(eps N) under f_0 and < 4L/(eps N) under f_j; "
        f"largest ratios {float(worst[0]):.3f} and {float(worst[1]):.3f}; violations: {viol}")
    return viol


# -------------------------------------------------------------------------------------------------- part 7
def part7():
    out("7. Item 4 and item 5(b)")
    viol = 0
    e2 = math.e ** 2
    # item 4, one member besides h: N_c is binomial(m, p_c), p_c = eps/e^2, m the least admissible number of tasks
    worst1 = 0.0
    n1 = 0
    for eps in (0.05, 0.1, 0.2, 0.3, 0.5, 0.7, 0.9):
        for dp in (0.2, 0.05, 0.01):
            b = 1.0
            m0 = math.ceil((b * LN2 + math.log(1 / dp)) / eps)
            for m in range(m0, m0 + 4):
                p = eps / e2
                tail = sum(math.comb(m, k) * p ** k * (1 - p) ** (m - k) for k in range(m + 1) if k > eps * m + 1e-12)
                n1 += 1
                worst1 = max(worst1, tail / dp)
                viol += tail > math.exp(-eps * m) or tail >= dp
    # item 4, two members besides h: the pair of a position lies in Delta(c_1) only, in Delta(c_2) only, in both, in neither
    worst2 = 0.0
    n2 = 0
    for trial in range(60):
        eps = rnd.choice([0.2, 0.3, 0.5, 0.7])
        dp = rnd.choice([0.2, 0.05])
        b = math.log2(3)
        pmax = eps / e2
        both = rnd.random() * pmax
        a1, a2 = pmax - both, (pmax - both) * rnd.random()
        m = math.ceil((b * LN2 + math.log(1 / dp)) / eps) + rnd.randint(0, 3)
        rest = 1 - a1 - a2 - both
        pr = 0.0
        for i in range(m + 1):
            for j in range(m + 1 - i):
                for k in range(m + 1 - i - j):
                    if i + k > eps * m + 1e-12 or j + k > eps * m + 1e-12:
                        pr += (math.comb(m, i) * math.comb(m - i, j) * math.comb(m - i - j, k)
                               * a1 ** i * a2 ** j * both ** k * rest ** (m - i - j - k))
        n2 += 1
        worst2 = max(worst2, pr / dp)
        viol += pr >= dp
    out(f"   item 4, exact: one member besides h, p_c = eps/e^2, m from the least admissible value: {n1} cases, largest Pr[a step]/delta' = {worst1:.4f}; "
        f"two members: {n2} cases, largest {worst2:.4f} (item 4 says below 1)")
    # item 5(b): n' further rounds on the pairs of a batch, from every set that the first rehearsal can leave
    worstb = worstg = 0.0
    cells = 0
    for inst in range(6):
        sc, H, w, f = instance2()
        lab = labels(sc, H)
        L = sc.L
        w_thr = w[-1] if inst % 2 == 0 else w[f]
        Hb = [g for g in range(len(H)) if w[g] >= w_thr]
        bln2, Kln2 = math.log(1 / w_thr), math.log(1 / w[f])
        first, full = chain(sc, H, w, f)
        for bt in range(5):
            m = rnd.randint(1, 6)
            batch = [rnd.randrange(sc.npairs)] * m if bt == 0 else [rnd.randrange(sc.npairs) for _ in range(m)]
            law_b = [Fr(batch.count(p), m) for p in range(sc.npairs)]
            ub = [sum((law_b[p] for p in range(sc.npairs) if lab[g][p] != lab[f][p]), Fr(0)) for g in range(len(H))]
            for start in first:
                trans, _ = chain(sc, H, w, f, pair_prob=law_b, start=start)
                laws = law_after(trans, start, (10, 40))
                for n2_ in (10, 40):
                    for d2 in (0.1, 0.45):
                        bound = 2 * L * (bln2 + math.log(1 / d2)) / n2_
                        pb = pg = 0.0
                        for mask, q in laws[n2_].items():
                            fit = members_of(mask, len(H))
                            if any(ub[g] >= bound for g in fit if g in Hb):
                                pb += q
                            if any(ub[g] >= L * (math.log(1 / w[g]) + Kln2 + 2 * math.log(1 / d2)) / n2_ for g in fit):
                                pg += q
                        cells += 1
                        worstb, worstg = max(worstb, pb / (2 * d2)), max(worstg, pg / (2 * d2))
                        viol += pb > 2 * d2 or pg > 2 * d2
    out(f"   item 5(b), exact: 6 instances, 5 batches each (one of them a single pair repeated), every start set, n' in (10, 40), delta'' in (0.1, 0.45): {cells} cells; "
        f"largest Pr[bad]/(2 delta''): {worstb:.4f}; for the bound with the weight of g: {worstg:.4f}")
    # after the further rounds: the first member that fits, against the rule run again (instance of the attack report, part D)
    lab5 = [[0, 0, 0, 0, 0], [1, 1, 0, 0, 0], [0, 0, 2, 2, 0]]     # runs of f, c_1 (= h), c_2 on five tasks
    S, taken = rbat(lab5, [1, 2, 0], 1, list(range(5)), Fr(1, 2))
    wrong = [sum(1 for i in range(5) if lab5[g][i] != lab5[0][i]) for g in range(3)]
    out(f"   five tasks, eps = 1/2 (eps*m = 2.5), members f, c_1 = h, c_2 unfaithful at {wrong} positions: the rule run again delivers {len(S)} of 5 "
        f"(c_2 differs from h at 4 > 2.5 positions); h alone delivers 5, of them {wrong[1]} unfaithful")
    viol += len(S) != 1
    return viol


if __name__ == "__main__":
    total = 0
    for part in (part1, part2, part3, part4, part5, part6, part7):
        total += part()
        clock(part.__name__)
    out(f"violations in all parts: {total}")
    out(f"2 e^2 = {2 * math.e ** 2:.4f}")
