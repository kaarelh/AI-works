"""Checks of the editor who decided the second reader's findings on the part "assumptions"
(referee round, 28 November 2026; proofs/assumptions.md, Section 12.5, "Second reader").

Usage (from the project folder):
  python3 proofs/code/assumptions_editor_second_reader.py > proofs/code/assumptions_editor_second_reader.out

It shares no code with any other script. Everything is exact (fractions); the random instances are
seeded. It runs in about three seconds.

  block 1  finding 1: Proposition 7.5(a) needs "chosen independently of (z, rho)". The example of
           Section 7.2, and random instances in which a member chosen from the task beats the floor.
  block 2  finding 2: the rule of Ab5(a) and Ab6(a) (proofs/shift-abstain.md, Theorems 7.6 and 7.11,
           item 1), applied to whole runs on scaffolds whose questions depend on the answers. The
           number of delivered runs that differ from the human system's is at most eps*m, m being the
           size of the batch; it is NOT at most eps times the number of delivered runs. The example
           of Proposition 4.4, item 9.
  block 3  finding 5: if the human has no more than the average weight among N candidates, then
           K >= log2 N; the same for K_Pi with the weights of the sets [nu]_Pi; false for K_Pi with
           the weights of the single members.
  block 4  finding 9: the bound of R3 for the class of Proposition 6.4 at k/L = delta = 0.1.
"""
import itertools
import math
import random
from fractions import Fraction as F

LN2 = math.log(2)


# ------------------------------------------------------------------ scaffolds
def make_tree(rng, nx, L):
    """A scaffold for one task: history of answers -> next input; a missing history ends the run."""
    tree, level = {}, [()]
    for d in range(L):
        nxt = []
        for h in level:
            if d > 0 and rng.random() < 0.25:
                continue
            tree[h] = rng.randrange(nx)
            nxt += [h + (0,), h + (1,)]
        level = nxt
    return tree


def run(tree, g, L):
    """The run of the function g on the task with this tree: the list of (input, answer)."""
    h, out = (), []
    while h in tree and len(out) < L:
        x = tree[h]
        out.append((x, g[x]))
        h = h + (g[x],)
    return tuple(out)


# ------------------------------------------------------------------ block 1
def block1():
    print("== block 1: Proposition 7.5(a) and the clause 'chosen independently of (z, rho)'")
    X = (1, 2, 3)
    h0 = {x: 0 for x in X}
    h1 = {x: 1 for x in X}
    fd = {1: 1, 2: 0, 3: 0}
    D = lambda u, v: F(sum(u[x] != v[x] for x in X), len(X))
    print(f"  the example: D(h0, h1) = {D(h0, h1)}; D(f, h0) = {D(fd, h0)}, D(f, h1) = {D(fd, h1)}, so eps = {D(fd, h0)}"
          " and no member is closer than h0")
    dep = F(sum((h1 if x == 1 else h0)[x] != fd[x] for x in X), len(X))
    ind = min(q * D(fd, h1) + (1 - q) * D(fd, h0) for q in (F(k, 100) for k in range(101)))
    print(f"  member taken from the input (h1 at the input 1, h0 otherwise): the run differs with probability {dep}")
    print(f"  member chosen independently of the input, any mixture of h0 and h1: at least {ind}")
    rng = random.Random(11)
    cases = below = 0
    worst = F(1)
    for _ in range(4000):
        L = rng.choice([1, 2, 3])
        nx, nz, nh = rng.choice([3, 4, 5]), rng.choice([2, 3, 4, 6]), rng.choice([2, 3, 4])
        trees = [make_tree(rng, nx, L) for _ in range(nz)]
        H = [tuple(rng.randrange(2) for _ in range(nx)) for _ in range(nh)]
        f = tuple(rng.randrange(2) for _ in range(nx))
        runs_f = [run(t, f, L) for t in trees]
        dist = [F(sum(run(t, g, L) != rf for t, rf in zip(trees, runs_f)), nz) for g in H]
        floor = min(dist)                       # eps-dagger: every independent choice is at least this
        if floor == 0:
            continue
        # the best choice of a member from the task: wrong only where no member makes the human's run
        from_task = F(sum(all(run(t, g, L) != rf for g in H) for t, rf in zip(trees, runs_f)), nz)
        assert from_task <= floor
        cases += 1
        below += from_task < floor
        worst = min(worst, from_task / floor)
    print(f"  {cases} random instances with a human at positive run distance from every member (L <= 3, questions that"
          f" depend on the answers): a member taken from the task is below the floor in {below}; smallest ratio {float(worst):.4f}")


# ------------------------------------------------------------------ block 2
def rbat(runs, h, eps):
    """runs[c][i]: the run of member c at position i of the batch. Returns the set of delivered positions."""
    m = len(runs[h])
    S = set(range(m))
    while True:
        for c in range(len(runs)):
            diff = [i for i in S if runs[c][i] != runs[h][i]]
            if len(diff) > eps * m:
                S -= set(diff)
                break
        else:
            return S


def block2():
    print("== block 2: the count of Ab5(a) and Ab6(a) is eps*m of the batch, not eps of what is delivered")
    # the example of Proposition 4.4, item 9: one call per run, at the input that is the task
    m, eps = 10, F(2, 10)
    f = {x: 0 for x in range(1, m + 1)}
    h = {x: (1 if x <= 2 else 0) for x in range(1, m + 1)}
    c = {x: 1 for x in range(1, m + 1)}
    members = [h, f, c]                                   # h is the chosen member
    runs = [[((x, g[x]),) for x in range(1, m + 1)] for g in members]
    S = rbat(runs, 0, eps)
    wrong = [i + 1 for i in sorted(S) if runs[0][i] != runs[1][i]]
    print(f"  the example: ten tasks, eps = {eps}; delivered tasks {[i + 1 for i in sorted(S)]}, refused {m - len(S)};"
          f" unfaithful among the delivered {wrong}: {len(wrong)} <= eps*m = {eps * m}, and {len(wrong)} of {len(S)} delivered")
    rng = random.Random(5)
    cases = viol = exceed = all_wrong = 0
    worst = F(0)
    for _ in range(20000):
        L = rng.choice([1, 2, 3])
        nx, nz, nv = rng.choice([3, 4, 5, 6]), rng.choice([2, 3, 5, 8]), rng.choice([2, 3, 4, 5])
        trees = [make_tree(rng, nx, L) for _ in range(nz)]
        f = tuple(rng.randrange(2) for _ in range(nx))
        asked = set(rng.sample(range(nx), rng.randrange(0, nx)))    # at least one input is not asked
        nv = min(nv, 2 ** (nx - len(asked)))
        V = {f}
        while len(V) < nv:                                 # members that fit the answers at the asked inputs
            V.add(tuple(f[x] if x in asked else rng.randrange(2) for x in range(nx)))
        V = sorted(V)
        rng.shuffle(V)                                     # a fixed order; h is its first member
        m = rng.randrange(1, 11)
        batch = [rng.randrange(nz) for _ in range(m)]      # tasks from anywhere, with repetition
        eps = F(rng.randrange(1, 11), 10)
        runs = [[run(trees[z], g, L) for z in batch] for g in V]
        S = rbat(runs, 0, eps)
        hi = V.index(f)
        wrong = sum(1 for i in S if runs[0][i] != runs[hi][i])
        cases += 1
        viol += wrong > eps * m
        if S and wrong > eps * len(S):
            exceed += 1
            all_wrong += (wrong == len(S))
            worst = max(worst, F(wrong, len(S)) / eps)
    print(f"  {cases} random instances (L <= 3, questions that depend on the answers, 2 to 5 members that fit the answers,"
          " batches of 1 to 10 tasks from anywhere):")
    print(f"    delivered runs that differ from the human system's number more than eps*m in {viol} instances;")
    print(f"    they number more than eps times the delivered runs in {exceed} instances, and in {all_wrong} of these"
          f" every delivered run differs; largest ratio of their share among the delivered runs to eps: {float(worst):.2f}")


# ------------------------------------------------------------------ block 3
def block3():
    print("== block 3: 'no more than the average weight among N candidates' gives K >= log2 N")
    rng = random.Random(2)
    tot_k = bad_k = tot_pi = bad_pi = tot_mixed = bad_mixed = 0
    for _ in range(20000):
        n_in = rng.choice([1, 2, 3])                       # inputs of the closed system
        n_out = rng.choice([0, 1, 2])                      # inputs elsewhere
        nh = rng.randrange(2, 9)
        H = sorted({tuple(rng.randrange(2) for _ in range(n_in + n_out)) for _ in range(nh)})
        w = [F(rng.randrange(1, 60)) for _ in H]
        s = sum(w) * rng.choice([1, 1, 2])
        w = [x / s for x in w]                             # total weight at most 1
        cls = {}
        for g, x in zip(H, w):
            cls[g[:n_in]] = cls.get(g[:n_in], 0) + x       # weight of the set of members that agree on the inputs
        # candidates that answer differently from one another on the inputs: one member for each behaviour
        reps = {}
        for g in H:
            reps.setdefault(g[:n_in], g)
        cand = list(reps.values())
        for N in range(1, len(cand) + 1):
            S = rng.sample(cand, N)
            avg_single = sum(w[H.index(g)] for g in S) / N
            avg_sets = sum(cls[g[:n_in]] for g in S) / N
            for P in S:
                wp, wset = w[H.index(P)], cls[P[:n_in]]
                if wp <= avg_single:
                    tot_k += 1
                    bad_k += wp > F(1, N)                  # K < log2 N
                    tot_mixed += 1
                    bad_mixed += wset > F(1, N)            # K_Pi < log2 N although the single weight is not favoured
                if wset <= avg_sets:
                    tot_pi += 1
                    bad_pi += wset > F(1, N)
    print(f"  K with the weights of the members: {bad_k} violations in {tot_k} cases")
    print(f"  K_Pi with the weights of the sets [nu]_Pi: {bad_pi} violations in {tot_pi} cases")
    print(f"  K_Pi with the weights of the single members: K_Pi < log2 N in {bad_mixed} of {tot_mixed} cases (so this form is false)")
    k_pi = math.log2(1 / 0.91)
    print(f"  the example of Section 2.2: w(P) = w(nu) = 0.01, a third hypothesis of weight 0.9 agrees with P on the inputs:"
          f" K = {math.log2(100):.2f} >= 1, K_Pi = {k_pi:.3f} < 1")


# ------------------------------------------------------------------ block 4
def block4():
    print("== block 4: the bound of R3 for the class of Proposition 6.4, L K ln 2/((k + 1) delta), at k/L = delta = 0.1")
    for L in (10, 20, 100, 1000, 10 ** 4, 10 ** 6):
        k = L // 10
        print(f"  L = {L:>7}: {L * LN2 / ((k + 1) * 0.1):6.2f} K")
    print(f"  K ln 2/(theta delta) at theta = delta = 0.1: {LN2 / 0.01:.2f} K; the lower bound (1 - 2k/L - 2 delta) K = 0.6 K;"
          " K questions suffice")


if __name__ == "__main__":
    block1()
    block2()
    block3()
    block4()
