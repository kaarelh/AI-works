"""Referee check of Proposition D, Corollary C' (converse) and two examples of Section 3.2.

Proposition D: for an incoherent structure, build the environment of the proof on EVERY
simple cycle whose product is not 1 (distinct worlds, distinct observations), including
cycles whose observations also occur in worlds outside the cycle, in other worlds of the
cycle (chords), or several times in one world.  Then enumerate ALL policies and check the
three bullets literally.

The environment has to be a function of the actions of the instances of each world.  The
proof does not say which instance carries 'the trade of the self o_j' when o_j occurs
several times in a world; I use one designated instance per (o_j, world), as in the
'what agreement means' step.  (Variant B below uses 'all instances of o_j in the world
trade' instead; under a policy the two are the same.)
"""
import random
from fractions import Fraction as Fr

from reflib import (Structure, random_structure, simple_cycles, cycle_product,
                    policy_coherent, E_policy, stable_policy, all_policies,
                    policy_assignment, world_utility)

rng = random.Random(4242)
ACTIONS = ['trade', 'other', 'third']


def build_env(S, ws, os_, variant):
    """ws = (w_0..w_{k-1}), os_ = (o_1..o_k); product rho > 1 assumed."""
    k = len(os_)
    rho = cycle_product(S, ws, os_)
    assert rho > 1
    r = [S.m(os_[j], ws[j]) / S.m(os_[j], ws[(j + 1) % k]) for j in range(k)]  # r_{j+1}
    # thetas < 1 with product 1/rho, all rational
    t = Fr(1, 2)
    while True:
        last = 1 / (rho * t ** (k - 1))
        if last < 1:
            break
        t = (1 + t) / 2
    theta = [t] * (k - 1) + [last]
    prod = Fr(1)
    for th in theta:
        prod *= th
    assert prod == 1 / rho and all(0 < th < 1 for th in theta)
    eps = Fr(1, 1000)
    a = [eps]
    b = []
    for j in range(k):
        bj = theta[j] * r[j] * a[j]
        b.append(bj)
        a.append(bj)
    assert b[k - 1] == a[0]
    # scale so that all levels stay well inside (0,1) around 1/2
    big = max(a + b)
    scale = Fr(1, 8) / big
    a = [v * scale for v in a]
    b = [v * scale for v in b]
    # fee
    phi = min(a + b) / 2
    while True:
        ok = all(S.m(os_[j], ws[j]) * (a[j] - phi) - S.m(os_[j], ws[(j + 1) % k]) * (b[j] + phi) > 0
                 for j in range(k))
        if ok:
            break
        phi /= 2
    # effects: self o_{j+1} (index j) raises w_j by a_j - phi and lowers w_{j+1} by b_j + phi
    up = {}    # world -> (obs, amount)
    down = {}
    for j in range(k):
        up[ws[j]] = (os_[j], a[j] - phi)
        down[ws[(j + 1) % k]] = (os_[j], b[j] + phi)
    F = {}
    for w in range(S.nW):
        ids = S.inst_in(w)
        if w not in up:
            F[w] = (lambda key: Fr(1, 2))
            continue
        o_up, amt_up = up[w]
        o_dn, amt_dn = down[w]
        pos_up = [p for p, i in enumerate(ids) if S.inst[i][1] == o_up]
        pos_dn = [p for p, i in enumerate(ids) if S.inst[i][1] == o_dn]
        if variant == 'A':      # one designated instance each
            pu = [rng.choice(pos_up)]
            pd = [rng.choice(pos_dn)]
        else:                   # all instances must trade
            pu, pd = pos_up, pos_dn

        def f(key, pu=pu, pd=pd, amt_up=amt_up, amt_dn=amt_dn):
            u = Fr(1, 2)
            if all(key[p] == 'trade' for p in pu):
                u += amt_up
            if all(key[p] == 'trade' for p in pd):
                u -= amt_dn
            return u
        F[w] = f
    return F, phi


def check_structure(S, stats):
    for ws, os_ in simple_cycles(S):
        if cycle_product(S, ws, os_) <= 1:
            continue        # the reversed cycle is in the list too
        outside = any(set(S.W(o)) - set(ws) for o in os_)
        chord = any(len(set(S.W(o)) & set(ws)) > 2 for o in os_)
        multi = any(S.count(o, w) > 1 for o in os_ for w in ws)
        for variant in 'AB':
            F, phi = build_env(S, ws, os_, variant)
            actions = ACTIONS[:2] if len(S.obs) > 3 else ACTIONS
            pols = list(all_policies(S, actions))
            util = lambda pi, w: world_utility(S, F, w, policy_assignment(S, pi))
            # which observations have any effect?
            effective = set()
            for pi in pols:
                for o in S.obs:
                    for a in actions:
                        pi2 = dict(pi); pi2[o] = a
                        if any(util(pi, w) != util(pi2, w) for w in range(S.nW)):
                            effective.add(o)
            assert effective == set(os_)
            stable = [pi for pi in pols if stable_policy(S, F, pi, actions)]
            assert stable, 'no stable policy'
            # bullet 1: every stable policy trades at all cycle observations
            for pi in stable:
                assert all(pi[o] == 'trade' for o in os_)
            # and every policy that trades at all of them is stable
            for pi in pols:
                if all(pi[o] == 'trade' for o in os_):
                    assert pi in stable
            pistar = stable[0]
            piprime = {o: 'other' for o in S.obs}
            # bullet 2
            diffs = [util(piprime, w) - util(pistar, w) for w in range(S.nW)]
            assert all(d >= 0 for d in diffs)
            assert sum(1 for d in diffs if d > 0) >= 2
            assert all((d == 2 * phi) if w in ws else (d == 0) for w, d in enumerate(diffs))
            # bullet 3
            for o in os_:
                e_star = E_policy(S, F, pistar, o, pistar[o])
                e_prime = E_policy(S, F, piprime, o, piprime[o])
                assert e_prime > e_star
            stats['envs'] += 1
            stats['outside'] += outside
            stats['chord'] += chord
            stats['multi'] += multi
            stats['maxk'] = max(stats['maxk'], len(os_))


def corollary_converse(S, c):
    """Corollary C' converse: given a positive c that does NOT satisfy m = lambda c on some
    observation, the proof's environment has a best policy of 'maximise sum c U' that is not stable."""
    for o in S.obs:
        Wo = S.W(o)
        for i0 in range(len(Wo)):
            for i1 in range(len(Wo)):
                w0, w1 = Wo[i0], Wo[i1]
                if w0 == w1:
                    continue
                if S.m(o, w0) / S.m(o, w1) < c[w0] / c[w1]:
                    # choose u0,u1 with  c0 u0 > c1 u1  but  m0 u0 < m1 u1
                    # i.e. u1/u0 strictly between m0/m1 and c0/c1
                    ratio = (S.m(o, w0) / S.m(o, w1) + c[w0] / c[w1]) / 2
                    u0 = Fr(1, 100); u1 = ratio * u0
                    u0, u1 = u0 / (1 + u1 * 100), u1 / (1 + u1 * 100)
                    d0 = rng.choice([i for i in S.inst_in(w0) if S.inst[i][1] == o])
                    d1 = rng.choice([i for i in S.inst_in(w1) if S.inst[i][1] == o])
                    p0 = S.inst_in(w0).index(d0); p1 = S.inst_in(w1).index(d1)
                    F = {w: (lambda key: Fr(1, 2)) for w in range(S.nW)}
                    F[w0] = lambda key: Fr(1, 2) + (u0 if key[p0] == 'a' else 0)
                    F[w1] = lambda key: Fr(1, 2) - (u1 if key[p1] == 'a' else 0)
                    actions = ['a', 'b']
                    pols = list(all_policies(S, actions))
                    V = lambda pi: sum(c[w] * world_utility(S, F, w, policy_assignment(S, pi))
                                       for w in range(S.nW))
                    best = max(V(pi) for pi in pols)
                    best_pols = [pi for pi in pols if V(pi) == best]
                    assert all(pi[o] == 'a' for pi in best_pols)
                    assert not any(stable_policy(S, F, pi, actions) for pi in best_pols)
                    return True
    return False


def main():
    stats = dict(envs=0, outside=0, chord=0, multi=0, maxk=0)
    n_inc = 0
    for trial in range(400):
        S = random_structure(rng, coherent=False, max_w=4, max_o=4)
        if policy_coherent(S) is not None:
            continue
        n_inc += 1
        check_structure(S, stats)
    print('Proposition D: %d incoherent random structures, %d (cycle, environment) pairs checked'
          % (n_inc, stats['envs']))
    print('  of these: cycle observation also occurs outside the cycle: %d; in a third world of'
          ' the cycle (chord): %d; several times in a cycle world: %d; longest cycle k = %d'
          % (stats['outside'], stats['chord'], stats['multi'], stats['maxk']))
    print('  bullets 1-3 hold in every case (all policies enumerated);')
    print('  the observations with any effect are exactly the cycle observations.')

    # Corollary C' converse
    n = 0
    hit = 0
    for trial in range(400):
        S = random_structure(rng, coherent=True)
        b = policy_coherent(S)
        c_true = b[0]
        # a wrong c: perturb
        c = {w: c_true[w] * Fr(rng.choice([1, 1, 2, 3]), rng.choice([1, 2])) for w in range(S.nW)}
        lam_ok = all(len({S.m(o, w) / c[w] for w in S.W(o)}) == 1 for o in S.obs)
        found = corollary_converse(S, c)
        assert found == (not lam_ok)
        n += 1; hit += found
    print("Corollary C' converse: %d (structure, c) pairs; unstable best policy found exactly when"
          " m_o(w)/c(w) is not constant on some W_o: %d cases" % (n, hit))

    # 'Agreement is one observation at a time' example
    S = Structure(1, [(0, 'o1', 1), (0, 'o2', 1)])
    F = {0: lambda key: Fr(2) if key == ('a', 'a') else (Fr(1) if key == ('b', 'b') else Fr(0))}
    assert stable_policy(S, F, {'o1': 'b', 'o2': 'b'}, ['a', 'b'])
    assert stable_policy(S, F, {'o1': 'a', 'o2': 'a'}, ['a', 'b'])
    print("example 'both doing b is stable' (utility 2/1/0): confirmed; (b,b) is stable and not best")


if __name__ == '__main__':
    main()
