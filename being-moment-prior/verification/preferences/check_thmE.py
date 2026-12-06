"""Referee check of Theorem E (preferences.md, Section 3.3) and the remarks after it.

(a) identity:  C_o(a;beta) - C_o(beta;beta) = kappa_o * d/d eps V_c(beta^eps) at 0,
    kappa_o = 1 / sum_w c(w) N_o(w),  for mu(i) = lambda(obs(i)) c(w(i)).
    V_c(beta^eps) is computed as an exact polynomial in eps (coefficient lists of Fractions)
    from the definition: every instance draws its action independently.
    Environments: an arbitrary random utility table for every joint action of a world.
    Also: for mu NOT of that form the identity fails in general (so it is not a tautology of my code).
(b) the two environments of the necessity proof.
Examples: 'act alike' (uniform mixing is stable and worst); a best pure policy that is not stable;
the absent-minded driver with a second instance that always exists.
"""
import random
from fractions import Fraction as Fr
from itertools import product

from reflib import Structure, random_structure, instance_coherent

rng = random.Random(31337)


# ---- polynomials in eps: lists of Fractions, lowest degree first ----
def padd(p, q):
    n = max(len(p), len(q))
    return [(p[i] if i < len(p) else 0) + (q[i] if i < len(q) else 0) for i in range(n)]


def pmul(p, q):
    r = [Fr(0)] * (len(p) + len(q) - 1)
    for i, a in enumerate(p):
        for j, b in enumerate(q):
            r[i + j] += a * b
    return r


def pscale(p, s):
    return [s * a for a in p]


def expected_world_utility(S, F, w, beta, actions, override=None, poly_obs=None, poly_action=None):
    """E_beta[U_w(F_w(a~))], with optionally one instance's action overridden (override=(i,a)),
    and optionally beta(poly_obs) replaced by (1-eps) beta + eps*delta_{poly_action}: then the
    result is a polynomial in eps.  Always returns a polynomial (list)."""
    ids = S.inst_in(w)
    total = [Fr(0)]
    for joint in product(actions, repeat=len(ids)):
        prob = [Fr(1)]
        for i, act in zip(ids, joint):
            o = S.inst[i][1]
            if override is not None and override[0] == i:
                p = [Fr(1)] if act == override[1] else [Fr(0)]
            else:
                base = beta[o][act]
                if o == poly_obs:
                    # (1-eps)*base + eps*[act == poly_action]
                    p = [base, (Fr(1) if act == poly_action else Fr(0)) - base]
                else:
                    p = [base]
            prob = pmul(prob, p)
        total = padd(total, pscale(prob, F[w][joint]))
    return total


def C_dev(S, F, beta, actions, o, a):
    """C_o(a; beta)."""
    ids = S.inst_with(o)
    tot = sum(S.inst[i][2] for i in ids)
    return sum(S.inst[i][2] / tot *
               expected_world_utility(S, F, S.inst[i][0], beta, actions, override=(i, a))[0]
               for i in ids)


def C_stay(S, F, beta, actions, o):
    ids = S.inst_with(o)
    tot = sum(S.inst[i][2] for i in ids)
    return sum(S.inst[i][2] / tot *
               expected_world_utility(S, F, S.inst[i][0], beta, actions)[0]
               for i in ids)


def V_poly(S, F, c, beta, actions, o, a):
    total = [Fr(0)]
    for w in range(S.nW):
        total = padd(total, pscale(expected_world_utility(S, F, w, beta, actions, poly_obs=o, poly_action=a), c[w]))
    return total


def V_val(S, F, c, beta, actions):
    return sum(c[w] * expected_world_utility(S, F, w, beta, actions)[0] for w in range(S.nW))


def random_env(S, actions):
    F = {}
    for w in range(S.nW):
        ids = S.inst_in(w)
        F[w] = {joint: Fr(rng.randint(-10, 10), 10) for joint in product(actions, repeat=len(ids))}
    return F


def random_beta(S, actions):
    beta = {}
    for o in S.obs:
        if rng.random() < 0.25:
            pick = rng.choice(actions)
            beta[o] = {a: Fr(1 if a == pick else 0) for a in actions}
        else:
            ws = [rng.randint(0, 4) for _ in actions]
            if sum(ws) == 0:
                ws[0] = 1
            beta[o] = {a: Fr(x, sum(ws)) for a, x in zip(actions, ws)}
    return beta


def coherent_instance_structure():
    nW = rng.randint(1, 3)
    nO = rng.randint(1, 3)
    obs = ['o%d' % j for j in range(nO)]
    c = [Fr(rng.randint(1, 6), rng.randint(1, 4)) for _ in range(nW)]
    lam = {o: Fr(rng.randint(1, 6), rng.randint(1, 4)) for o in obs}
    while True:
        inst = []
        for w in range(nW):
            n = rng.randint(1, 4)
            for _ in range(n):
                o = rng.choice(obs)
                inst.append((w, o, lam[o] * c[w]))
        if len(inst) <= 9:
            break
    return Structure(nW, inst), c, lam


def part_a():
    n = 0
    max_deg = 0
    for trial in range(400):
        S, c, lam = coherent_instance_structure()
        actions = ['a', 'b'] if rng.random() < 0.6 else ['a', 'b', 'x']
        if len(actions) == 3 and max(len(S.inst_in(w)) for w in range(S.nW)) > 3:
            actions = ['a', 'b']
        F = random_env(S, actions)
        beta = random_beta(S, actions)
        for o in S.obs:
            kappa = 1 / sum(c[w] * S.count(o, w) for w in range(S.nW))
            # kappa as the note also writes it: lambda(o) / sum of mu over the instances with o
            assert kappa == lam[o] / sum(S.inst[i][2] for i in S.inst_with(o))
            for a in actions:
                lhs = C_dev(S, F, beta, actions, o, a) - C_stay(S, F, beta, actions, o)
                poly = V_poly(S, F, c, beta, actions, o, a)
                deriv = poly[1] if len(poly) > 1 else Fr(0)
                assert poly[0] == V_val(S, F, c, beta, actions)
                assert lhs == kappa * deriv, (lhs, kappa * deriv)
                max_deg = max(max_deg, len(poly) - 1)
                n += 1
    print('Theorem E(a): identity checked exactly in %d (structure, environment, beta, o, a) cases'
          % n)
    print('  (1-3 worlds, 1-3 observations, up to 4 instances per world, 2-3 actions, random utility'
          ' tables; degree in eps up to %d)' % max_deg)
    # non-coherent mu: the identity should fail for some case
    fails = 0
    tot = 0
    for trial in range(200):
        S, c, lam = coherent_instance_structure()
        inst = [(w, o, mu * Fr(rng.randint(1, 5), rng.randint(1, 5))) for (w, o, mu) in S.inst]
        S2 = Structure(S.nW, inst)
        if instance_coherent(S2) is not None:
            continue
        tot += 1
        actions = ['a', 'b']
        F = random_env(S2, actions)
        beta = random_beta(S2, actions)
        bad = False
        for o in S2.obs:
            kappa = 1 / sum(c[w] * S2.count(o, w) for w in range(S2.nW))
            for a in actions:
                lhs = C_dev(S2, F, beta, actions, o, a) - C_stay(S2, F, beta, actions, o)
                poly = V_poly(S2, F, c, beta, actions, o, a)
                deriv = poly[1] if len(poly) > 1 else Fr(0)
                if lhs != kappa * deriv:
                    bad = True
        fails += bad
    print('  control: with mu not of the form lambda*c the identity fails in %d of %d random cases'
          % (fails, tot))


def part_b():
    # one world, two instances with the same observation, weights mu0 != mu1
    n = 0
    for trial in range(200):
        mu0 = Fr(rng.randint(1, 9), rng.randint(1, 9))
        mu1 = Fr(rng.randint(1, 9), rng.randint(1, 9))
        if mu0 == mu1:
            continue
        extra = rng.randint(0, 2)
        inst = [(0, 'o', mu0), (0, 'o', mu1)] + [(0, 'o', Fr(1, 3))] * extra
        S = Structure(1, inst)
        cw = Fr(rng.randint(1, 5))
        # want u0 > u1 > 0 with mu1*u1 > mu0*u0  (possible iff mu1 > mu0); else swap roles
        lo, hi = (0, 1) if mu1 > mu0 else (1, 0)   # 'lo' is the instance that gains, with the smaller mu
        mus = [mu0, mu1]
        # u_lo > u_hi and mus[hi]*u_hi > mus[lo]*u_lo   <=>  mus[lo]/mus[hi] < u_hi/u_lo < 1
        ratio = (mus[lo] / mus[hi] + 1) / 2
        u_lo = Fr(1, 10); u_hi = ratio * u_lo
        actions = ['a', 'b']
        F = {0: {}}
        for joint in product(actions, repeat=len(inst)):
            F[0][joint] = Fr(1, 2) + (u_lo if joint[lo] == 'a' else 0) - (u_hi if joint[hi] == 'a' else 0)
        # V_c(beta) = const + c (u_lo - u_hi) beta(o)(a): check on a grid, maximiser is 'always a'
        grid = [Fr(k, 10) for k in range(11)]
        vals = {p: V_val(S, F, [cw], {'o': {'a': p, 'b': 1 - p}}, actions) for p in grid}
        assert all(vals[p] == vals[Fr(0)] + cw * (u_lo - u_hi) * p for p in grid)
        beta = {'o': {'a': Fr(1), 'b': Fr(0)}}
        gain = C_dev(S, F, beta, actions, 'o', 'b') - C_stay(S, F, beta, actions, 'o')
        tot = sum(m for (_, _, m) in inst)
        assert gain == (mus[hi] * u_hi - mus[lo] * u_lo) / tot
        assert gain > 0        # the maximiser of V_c is not stable
        n += 1
    print('Theorem E(b), one world: %d cases with mu(i0) != mu(i1): V_c is linear in beta(o)(a) as'
          ' stated, its maximiser "always a" is unstable, deviation value as stated' % n)
    # two worlds
    n = 0
    for trial in range(200):
        c = [Fr(rng.randint(1, 6), rng.randint(1, 4)) for _ in range(2)]
        mu0 = Fr(rng.randint(1, 9), rng.randint(1, 9))
        mu1 = Fr(rng.randint(1, 9), rng.randint(1, 9))
        if mu0 / mu1 == c[0] / c[1]:
            continue
        S = Structure(2, [(0, 'o', mu0), (1, 'o', mu1)])
        # gain world g, loss world l with c_g u_g > c_l u_l but mu_g u_g < mu_l u_l
        g, l = (0, 1) if mu0 / mu1 < c[0] / c[1] else (1, 0)
        mus = [mu0, mu1]
        ratio = (mus[g] / mus[l] + c[g] / c[l]) / 2      # = u_l/u_g
        u_g = Fr(1, 10) / (1 + ratio); u_l = ratio * u_g
        actions = ['a', 'b']
        F = {g: {('a',): Fr(1, 2) + u_g, ('b',): Fr(1, 2)},
             l: {('a',): Fr(1, 2) - u_l, ('b',): Fr(1, 2)}}
        grid = [Fr(k, 10) for k in range(11)]
        vals = {p: V_val(S, F, c, {'o': {'a': p, 'b': 1 - p}}, actions) for p in grid}
        assert all(vals[p] == vals[Fr(0)] + (c[g] * u_g - c[l] * u_l) * p for p in grid)
        assert c[g] * u_g > c[l] * u_l
        beta = {'o': {'a': Fr(1), 'b': Fr(0)}}
        gain = C_dev(S, F, beta, actions, 'o', 'b') - C_stay(S, F, beta, actions, 'o')
        assert gain > 0
        n += 1
    print('Theorem E(b), two worlds: %d cases with mu(i0)/mu(i1) != c(w0)/c(w1): maximiser of V_c'
          ' unstable' % n)


def examples():
    # act alike
    S = Structure(1, [(0, 'o', 1), (0, 'o', 1)])
    actions = ['a', 'b']
    F = {0: {j: Fr(1 if j[0] == j[1] else 0) for j in product(actions, repeat=2)}}
    half = {'o': {'a': Fr(1, 2), 'b': Fr(1, 2)}}
    assert all(C_dev(S, F, half, actions, 'o', a) == C_stay(S, F, half, actions, 'o') for a in actions)
    grid = [Fr(k, 100) for k in range(101)]
    vals = [V_val(S, F, [Fr(1)], {'o': {'a': p, 'b': 1 - p}}, actions) for p in grid]
    assert min(vals) == vals[50] == Fr(1, 2)
    print("example 'utility 1 if they act alike': the 1/2-1/2 policy is stable and has the lowest"
          " V (1/2) on a grid of 101 policies")
    # act differently: best pure policy not stable
    F = {0: {j: Fr(1 if j[0] != j[1] else 0) for j in product(actions, repeat=2)}}
    for pick in actions:
        pure = {'o': {a: Fr(1 if a == pick else 0) for a in actions}}
        other = [a for a in actions if a != pick][0]
        assert C_dev(S, F, pure, actions, 'o', other) > C_stay(S, F, pure, actions, 'o')
    print("example 'utility 1 if they act differently': no pure policy is stable (so the best pure"
          " policy is not stable)")
    # absent-minded driver with two instances that always exist (second irrelevant after EXIT at first)
    acts = ['C', 'E']
    F = {0: {('E', 'C'): Fr(0), ('E', 'E'): Fr(0), ('C', 'E'): Fr(4), ('C', 'C'): Fr(1)}}
    for pick in acts:
        pure = {'o': {a: Fr(1 if a == pick else 0) for a in acts}}
        other = [a for a in acts if a != pick][0]
        assert C_dev(S, F, pure, acts, 'o', other) > C_stay(S, F, pure, acts, 'o')
    best = max(((V_val(S, F, [Fr(1)], {'o': {'C': p, 'E': 1 - p}}, acts), p) for p in [Fr(k, 300) for k in range(301)]))
    star = {'o': {'C': Fr(2, 3), 'E': Fr(1, 3)}}
    assert best[1] == Fr(2, 3) and best[0] == Fr(4, 3)
    assert all(C_dev(S, F, star, acts, 'o', a) <= C_stay(S, F, star, acts, 'o') for a in acts)
    print('absent-minded driver, modelled with a second instance that always exists and equal'
          ' weights: neither pure policy is stable; p(continue)=2/3 maximises V (4/3) and is stable')


if __name__ == '__main__':
    part_a()
    part_b()
    examples()
