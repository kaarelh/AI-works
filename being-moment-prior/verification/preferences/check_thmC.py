"""Referee check of Theorem C (preferences.md, Section 3.2).

1. (b) <=> (c): factorisation by propagation  vs  cycle products (simple cycles, and
   all closed walks up to length 4, i.e. the literal 'every cycle').
2. (a) <=> (b), by a direct search for a violation of transitivity:
   a chain x^0, x^1, ..., x^k in which every step is forced weakly upward by some
   observation-self (x^j, x^{j-1} differ only on W_o and Delta_o >= 0) and in which
   x^k is forced NOT to be >= x^0 (they differ only on some W_o' and Delta_o' < 0).
   'What agreement means' (first step of the proof) says these forced comparisons are
   exactly what an agreeing relation must satisfy; that step is checked separately in 3.
   The search is an exact linear feasibility problem (exactlp.py); every certificate
   found is then verified step by step with explicit utility levels inside (0,1).
   For tiny cases the same thing is also done by brute-force breadth-first search on
   an integer grid of utility levels.
3. 'What agreement means': for the environment of the proof (one designated instance per
   world of W_o decides between x_w and y_w), E_o(a;pi) - E_o(a';pi) computed from the
   definition equals Delta_o(x,y) / sum_v m_o(v).
4. The consequences: posterior = c normalised on W_o; D(x,y) = Delta_o(x,y)/lambda(o).
"""
import random
import sys
from fractions import Fraction as Fr
from itertools import product

from reflib import (Structure, random_structure, simple_cycles, cycle_product,
                    condition_c_simple, condition_c_walks, policy_coherent, m_table,
                    E_policy)
from exactlp import feasible

rng = random.Random(20261206)


# ---------- 2. LP search for a transitivity violation -------------------------

def find_violation(S):
    """Return (target o', steps) or None.  steps: list of (o, d) with d a dict world->Fraction."""
    obs = S.obs
    var = {}  # (o, w, sign) -> column ; ('s', o) -> column
    cols = 0
    for o in obs:
        for w in S.W(o):
            var[(o, w, +1)] = cols; cols += 1
            var[(o, w, -1)] = cols; cols += 1
        var[('s', o)] = cols; cols += 1
    for target in obs:
        A, b = [], []
        # m_o . d^o - s_o = 0
        for o in obs:
            row = [Fr(0)] * cols
            for w in S.W(o):
                row[var[(o, w, +1)]] = S.m(o, w)
                row[var[(o, w, -1)]] = -S.m(o, w)
            row[var[('s', o)]] = Fr(-1)
            A.append(row); b.append(Fr(0))
        # D_w = 0 outside W_target
        for w in range(S.nW):
            if w in S.W(target):
                continue
            row = [Fr(0)] * cols
            for o in obs:
                if w in S.W(o):
                    row[var[(o, w, +1)]] = Fr(1)
                    row[var[(o, w, -1)]] = Fr(-1)
            A.append(row); b.append(Fr(0))
        # m_target . D = -1
        row = [Fr(0)] * cols
        for w in S.W(target):
            for o in obs:
                if w in S.W(o):
                    row[var[(o, w, +1)]] += S.m(target, w)
                    row[var[(o, w, -1)]] -= S.m(target, w)
        A.append(row); b.append(Fr(-1))
        x = feasible(A, b)
        if x is not None:
            steps = []
            for o in obs:
                d = {w: x[var[(o, w, +1)]] - x[var[(o, w, -1)]] for w in S.W(o)}
                if any(v != 0 for v in d.values()):
                    steps.append((o, d))
            return target, steps
    return None


def verify_violation(S, target, steps):
    """Explicit chain of utility profiles in (0,1)^W; exact check of every comparison."""
    big = max(abs(v) for _, d in steps for v in d.values())
    t = Fr(1, 4) / (big * len(steps))
    x0 = [Fr(1, 2)] * S.nW
    chain = [list(x0)]
    for o, d in steps:
        x = list(chain[-1])
        for w, v in d.items():
            x[w] += t * v
        assert all(0 < v < 1 for v in x)
        prev = chain[-1]
        assert all(x[w] == prev[w] for w in range(S.nW) if w not in S.W(o))
        delta = sum(S.m(o, w) * (x[w] - prev[w]) for w in S.W(o))
        assert delta >= 0          # forced: x^j >= x^{j-1}
        chain.append(x)
    xk = chain[-1]
    assert all(xk[w] == x0[w] for w in range(S.nW) if w not in S.W(target))
    delta = sum(S.m(target, w) * (xk[w] - x0[w]) for w in S.W(target))
    assert delta < 0               # forced: NOT x^k >= x^0, although transitivity gives x^k >= x^0
    return True


# ---------- brute-force grid search (tiny cases) ------------------------------

def grid_violation(S, L):
    """BFS from the centre of the grid {0..L}^W along forced weak improvements.
    Returns True if some reachable y is forced NOT >= centre."""
    import numpy as np
    nW = S.nW
    states = np.array(list(product(range(L + 1), repeat=nW)), dtype=np.int64)
    index = {tuple(s): i for i, s in enumerate(states.tolist())}
    obs = S.obs
    masks = []
    weights = []
    for o in obs:
        Wo = S.W(o)
        mask = np.array([w in Wo for w in range(nW)])
        wt = np.array([int(S.m(o, w)) if w in Wo else 0 for w in range(nW)], dtype=np.int64)
        assert all(S.m(o, w).denominator == 1 for w in Wo)
        masks.append(mask); weights.append(wt)
    centre = tuple([L // 2] * nW)
    seen = np.zeros(len(states), dtype=bool)
    seen[index[centre]] = True
    frontier = [index[centre]]
    while frontier:
        new = []
        for i in frontier:
            x = states[i]
            diff = states - x
            for mask, wt in zip(masks, weights):
                same_outside = (diff[:, ~mask] == 0).all(axis=1) if (~mask).any() else np.ones(len(states), bool)
                ok = same_outside & ((diff * wt).sum(axis=1) >= 0) & ~seen
                idx = np.nonzero(ok)[0]
                seen[idx] = True
                new.extend(idx.tolist())
        frontier = new
    c = np.array(centre)
    diff = states - c
    for mask, wt in zip(masks, weights):
        same_outside = (diff[:, ~mask] == 0).all(axis=1) if (~mask).any() else np.ones(len(states), bool)
        bad = seen & same_outside & ((diff * wt).sum(axis=1) < 0)
        if bad.any():
            return True
    return False


# ---------- 3. what agreement means -------------------------------------------

def check_agreement_step(S):
    """Environment of the proof; E_o difference from the definition vs Delta_o / sum m."""
    actions = ['a', 'b', 'c']
    for o in S.obs:
        Wo = S.W(o)
        x = {w: Fr(rng.randint(0, 20), 20) for w in range(S.nW)}
        y = dict(x)
        for w in Wo:
            y[w] = Fr(rng.randint(0, 20), 20)
        designated = {w: rng.choice([i for i in S.inst_in(w) if S.inst[i][1] == o]) for w in Wo}
        a, a2 = rng.sample(actions, 2)
        F = {}
        for w in range(S.nW):
            if w in Wo:
                pos = S.inst_in(w).index(designated[w])
                F[w] = (lambda key, pos=pos, w=w: x[w] if key[pos] == a else y[w])
            else:
                F[w] = (lambda key, w=w: x[w])
        pi = {oo: rng.choice(actions) for oo in S.obs}
        lhs = E_policy(S, F, pi, o, a) - E_policy(S, F, pi, o, a2)
        delta = sum(S.m(o, w) * (x[w] - y[w]) for w in Wo)
        tot = sum(S.m(o, w) for w in Wo)
        assert lhs == delta / tot, (lhs, delta / tot)


# ---------- main ---------------------------------------------------------------

def main():
    n_struct = 0
    n_coh = 0
    n_viol = 0
    walks_checked = 0
    for trial in range(1500):
        coherent = rng.random() < 0.5
        S = random_structure(rng, coherent=coherent)
        n_struct += 1
        b = policy_coherent(S)
        c_simple = condition_c_simple(S)
        c_walks = condition_c_walks(S, 4)
        assert (b is not None) == c_simple == c_walks, 'b/c mismatch'
        check_agreement_step(S)
        v = find_violation(S)
        assert (v is None) == (b is not None), 'a/b mismatch'
        if v is not None:
            verify_violation(S, *v)
            n_viol += 1
        if b is not None:
            n_coh += 1
            c, lam, comps = b
            # posterior = c normalised on W_o
            for o in S.obs:
                post = S.posterior(o)
                tot = sum(c[w] for w in S.W(o))
                assert all(post[w] == c[w] / tot for w in S.W(o))
            # D(x,y) = Delta_o(x,y)/lambda(o) on pairs differing only on W_o
            for o in S.obs:
                for _ in range(5):
                    dx = {w: Fr(rng.randint(-9, 9), 10) for w in S.W(o)}
                    D = sum(c[w] * dx[w] for w in dx)
                    Delta = sum(S.m(o, w) * dx[w] for w in dx)
                    assert D == Delta / lam[o]
    print('random structures: %d (2-4 worlds, 2-4 observations, up to 2 instances per cell)' % n_struct)
    print('  coherent (b) holds: %d ; not: %d' % (n_coh, n_struct - n_coh))
    print('  (b) <=> (c) on simple cycles <=> (c) on all closed walks of length <= 4: all agree')
    print('  transitivity violation found by exact LP and verified step by step: %d' % n_viol)
    print('  violation exists <=> (b) fails: all agree')
    print('  "what agreement means" identity (E_o difference = Delta_o / sum m): all agree')
    print('  posterior = c normalised on W_o, D = Delta_o/lambda(o): all agree where (b) holds')

    # random structures in which many are exactly-coherent-looking near misses:
    # perturb one instance weight of a coherent structure
    near = 0
    for trial in range(400):
        S = random_structure(rng, coherent=True)
        i = rng.randrange(len(S.inst))
        w, o, mu = S.inst[i]
        inst = list(S.inst)
        inst[i] = (w, o, mu * Fr(rng.choice([2, 3, 5]), rng.choice([1, 7])))
        S2 = Structure(S.nW, inst)
        b = policy_coherent(S2)
        v = find_violation(S2)
        assert (v is None) == (b is not None) == condition_c_simple(S2)
        if v is not None:
            verify_violation(S2, *v)
            near += 1
    print('perturbed coherent structures: 400, of which %d became incoherent; all three tests agree' % near)

    # brute-force grid search, tiny cases
    grid_n = 0
    grid_bad = 0
    grid_missed = 0
    for trial in range(120):
        nW = rng.choice([2, 2, 3])
        nO = rng.randint(2, 3)
        obs = ['o%d' % j for j in range(nO)]
        inst = []
        for o in obs:
            ws = [w for w in range(nW) if rng.random() < 0.8]
            if not ws:
                ws = [rng.randrange(nW)]
            for w in ws:
                for _ in range(rng.choice([1, 1, 2])):
                    inst.append((w, o, 1))
        S = Structure(nW, inst)
        if set(S.worlds_with_instance()) != set(range(nW)):
            continue
        b = policy_coherent(S)
        L = 16 if nW == 2 else 16
        found = grid_violation(S, L)
        grid_n += 1
        if b is not None:
            assert not found, 'grid search found a violation for a coherent structure'
        else:
            grid_bad += 1
            if not found:
                grid_missed += 1
    print('brute-force grid search (levels 0..16, centre start): %d structures, %d incoherent;'
          % (grid_n, grid_bad))
    print('  violation found for every incoherent one: %s (missed %d); none found for a coherent one'
          % (grid_missed == 0, grid_missed))


if __name__ == '__main__':
    main()
