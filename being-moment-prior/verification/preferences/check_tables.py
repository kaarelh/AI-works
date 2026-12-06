"""Referee check of the Sleeping Beauty table (Section 3.2), the table of Section 4,
the Doomsday paragraph of Section 4, and Proposition F.

Coherence on the policy reading  = condition (b) of Theorem C on the masses m_o(w).
Coherence on the instance reading = mu(i) = lambda(obs(i)) c(w(i))   (definition after Thm E).
'The counts factorise'            = N_o(w) = n(o) k(w) wherever o occurs in w.
Each is computed by its own call; the table's claims are then compared with the outcome.
"""
import random
from fractions import Fraction as Fr
from itertools import product

from reflib import (Structure, policy_coherent, instance_coherent, factorise_table,
                    count_table, proportional_on_components, condition_c_simple,
                    simple_cycles, cycle_product)

rng = random.Random(777)


# ----------------------------- Sleeping Beauty --------------------------------

def sleeping_beauty():
    print('Sleeping Beauty (worlds H=0, T=1; prior 1/2 each)')
    rows = {
        'shared among same observation': [(0, 'sun', Fr(1, 2)), (0, 'wake', Fr(1, 2)),
                                          (1, 'sun', Fr(1, 2)), (1, 'wake', Fr(1, 4)), (1, 'wake', Fr(1, 4))],
        'SIA': [(0, 'sun', Fr(1, 2)), (0, 'wake', Fr(1, 2)),
                (1, 'sun', Fr(1, 2)), (1, 'wake', Fr(1, 2)), (1, 'wake', Fr(1, 2))],
        'SSA': [(0, 'sun', Fr(1, 4)), (0, 'wake', Fr(1, 4)),
                (1, 'sun', Fr(1, 6)), (1, 'wake', Fr(1, 6)), (1, 'wake', Fr(1, 6))],
    }
    claimed = {
        'shared among same observation': (True, (Fr(1, 2), Fr(1, 2)), False, None),
        'SIA': (False, None, True, (Fr(1, 2), Fr(1, 2))),
        'SSA': (False, None, True, (Fr(1, 4), Fr(1, 6))),
    }
    for name, inst in rows.items():
        # derive the weights independently from the rule, and compare with the table's numbers
        P = [Fr(1, 2), Fr(1, 2)]
        struct = [(0, 'sun'), (0, 'wake'), (1, 'sun'), (1, 'wake'), (1, 'wake')]
        derived = []
        for (w, o) in struct:
            n_o = sum(1 for (ww, oo) in struct if ww == w and oo == o)
            n_all = sum(1 for (ww, oo) in struct if ww == w)
            if name == 'SIA':
                derived.append((w, o, P[w]))
            elif name == 'SSA':
                derived.append((w, o, P[w] / n_all))
            else:
                derived.append((w, o, P[w] / n_o))
        assert derived == inst, name
        S = Structure(2, inst)
        pc = policy_coherent(S)
        ic = instance_coherent(S)
        prod = cycle_product(S, (0, 1), ('sun', 'wake'))
        pol_claim, pol_c, ins_claim, ins_c = claimed[name]
        assert (pc is not None) == pol_claim
        assert (ic is not None) == ins_claim
        if pc is not None:
            assert pc[0][0] / pc[0][1] == pol_c[0] / pol_c[1]
        if ic is not None:
            assert ic[0][0] / ic[0][1] == ins_c[0] / ins_c[1]
            # with lambda = 1 the claimed c is exactly mu
            assert all(mu == ins_c[w] for (w, o, mu) in S.inst)
        print('  %-30s m_sun=(%s,%s) m_wake=(%s,%s) cycle product=%s  policy: %s  instance: %s'
              % (name, S.m('sun', 0), S.m('sun', 1), S.m('wake', 0), S.m('wake', 1), prod,
                 'coherent' if pc else 'not coherent', 'coherent' if ic else 'not coherent'))
    print('  all six cells and the three stated c agree with the table')


# ----------------------------- Section 4 table --------------------------------

def random_counts(factorising):
    nW = rng.randint(2, 4)
    nO = rng.randint(2, 4)
    obs = ['o%d' % j for j in range(nO)]
    while True:
        occ = {(o, w): rng.random() < 0.7 for o in obs for w in range(nW)}
        if all(any(occ[(o, w)] for o in obs) for w in range(nW)) and \
           all(any(occ[(o, w)] for w in range(nW)) for o in obs):
            break
    if factorising:
        n = {o: rng.randint(1, 3) for o in obs}
        k = [rng.randint(1, 3) for _ in range(nW)]
        N = {(o, w): n[o] * k[w] for (o, w) in occ if occ[(o, w)]}
    else:
        N = {(o, w): rng.randint(1, 4) for (o, w) in occ if occ[(o, w)]}
    return nW, obs, N


def section4():
    stats = {True: 0, False: 0}
    for trial in range(3000):
        nW, obs, N = random_counts(rng.random() < 0.5)
        P = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in range(nW)]
        Ntot = [sum(v for (o, w), v in N.items() if w == ww) for ww in range(nW)]
        fac = factorise_table({key: Fr(v) for key, v in N.items()})
        factorises = fac is not None
        stats[factorises] += 1
        rules = {
            'FNC': lambda w, o: P[w] / N[(o, w)],
            'SIA': lambda w, o: P[w],
            'SSA': lambda w, o: P[w] / Ntot[w],
        }
        for name, rule in rules.items():
            inst = []
            for (o, w), cnt in N.items():
                inst += [(w, o, rule(w, o))] * cnt
            S = Structure(nW, inst)
            # the stated m_o(w)
            for (o, w), cnt in N.items():
                want = {'FNC': P[w], 'SIA': P[w] * cnt, 'SSA': P[w] * cnt / Ntot[w]}[name]
                assert S.m(o, w) == want
            pc = policy_coherent(S)
            ic = instance_coherent(S)
            assert (pc is not None) == condition_c_simple(S)
            if factorises:
                k = fac[0]      # k(w), up to a factor per component of G
                comps = fac[2]
            Pd = dict(enumerate(P))
            if name == 'FNC':
                assert pc is not None
                assert proportional_on_components(pc[0], Pd, pc[2])
                assert (ic is not None) == factorises
                if ic is not None:
                    assert proportional_on_components(ic[0], {w: P[w] / k[w] for w in range(nW)}, comps)
            if name == 'SIA':
                assert ic is not None
                assert proportional_on_components(ic[0], Pd, ic[2])
                assert all(mu == P[w] for (w, o, mu) in S.inst)      # lambda = 1 exactly
                assert (pc is not None) == factorises
                if pc is not None:
                    assert proportional_on_components(pc[0], {w: P[w] * k[w] for w in range(nW)}, comps)
            if name == 'SSA':
                assert ic is not None
                assert proportional_on_components(ic[0], {w: P[w] / Ntot[w] for w in range(nW)}, ic[2])
                assert (pc is not None) == factorises
                if pc is not None:
                    assert proportional_on_components(pc[0], {w: P[w] * k[w] / Ntot[w] for w in range(nW)}, comps)
    print('Section 4 table: 3000 random instances (2-4 worlds, 2-4 observations, counts 1..9),')
    print('  %d with factorising counts, %d without; every cell (coherent / coherent iff the counts'
          % (stats[True], stats[False]))
    print('  factorise) and every stated c (up to a factor per component of G) agrees.')
    # no observation twice in a world
    for trial in range(300):
        nW, obs, N = random_counts(False)
        N = {key: 1 for key in N}
        P = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in range(nW)]
        Ntot = [sum(v for (o, w), v in N.items() if w == ww) for ww in range(nW)]
        for name, rule, cc in [('FNC', lambda w, o: P[w], lambda w: P[w]),
                               ('SIA', lambda w, o: P[w], lambda w: P[w]),
                               ('SSA', lambda w, o: P[w] / Ntot[w], lambda w: P[w] / Ntot[w])]:
            S = Structure(nW, [(w, o, rule(w, o)) for (o, w) in N])
            pc = policy_coherent(S); ic = instance_coherent(S)
            assert pc is not None and ic is not None
            assert proportional_on_components(pc[0], {w: cc(w) for w in range(nW)}, pc[2])
    print('  no observation twice in a world (300 instances): all three rules coherent on both'
          ' readings with c = P, P, P/N.')


def doomsday():
    # S and L, the being of rank n exists in both and knows its rank.
    for trial in range(500):
        NS = rng.randint(1, 5); NL = NS + rng.randint(1, 6)
        P = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in range(2)]
        N = [NS, NL]
        n = rng.randint(1, NS)
        g = Fr(rng.randint(1, 20), 100); l = Fr(rng.randint(1, 20), 100)
        for name in ('FNC', 'SIA', 'SSA'):
            inst = []
            for w in range(2):
                for rank in range(1, N[w] + 1):
                    mu = P[w] if name != 'SSA' else P[w] / N[w]
                    inst.append((w, 'rank%d' % rank, mu))
            S = Structure(2, inst)
            post = S.posterior('rank%d' % n)
            gain = post[0] * g - post[1] * l
            if name == 'SSA':
                assert (gain > 0) == (P[0] * g * NL / NS > P[1] * l)
                c = {0: P[0] / NS, 1: P[1] / NL}
            else:
                assert (gain > 0) == (P[0] * g > P[1] * l)
                c = {0: P[0], 1: P[1]}
            pc = policy_coherent(S); ic = instance_coherent(S)
            assert pc is not None and ic is not None
            assert pc[0][0] / pc[0][1] == c[0] / c[1]
    print('Doomsday paragraph: 500 random (P, N(S), N(L), n, g, l): the two acting conditions and'
          ' c = P, P/N confirmed.')


# ----------------------------- Proposition F -----------------------------------

def set_partitions(items):
    if not items:
        yield []
        return
    first, rest = items[0], items[1:]
    for part in set_partitions(rest):
        for i in range(len(part)):
            yield part[:i] + [[first] + part[i]] + part[i + 1:]
        yield [[first]] + part


def structure_for(worlds_of, mu, partition):
    inst = [None] * len(worlds_of)
    for j, block in enumerate(partition):
        for i in block:
            inst[i] = (worlds_of[i], 'c%d' % j, mu[i])
    return Structure(max(worlds_of) + 1, inst)


def coherent_for_all_obs(worlds_of, mu, reading):
    for part in set_partitions(list(range(len(worlds_of)))):
        S = structure_for(worlds_of, mu, part)
        ok = policy_coherent(S) if reading == 'policy' else instance_coherent(S)
        if ok is None:
            return False, part
    return True, None


def prop_F():
    print('Proposition F')
    # (a)
    for sizes in [(2, 1), (2, 2), (3, 2), (3, 1, 2)]:
        worlds_of = [w for w, s in enumerate(sizes) for _ in range(s)]
        for trial in range(20):
            const = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in sizes]
            mu = [const[w] for w in worlds_of]
            ok, _ = coherent_for_all_obs(worlds_of, mu, 'instance')
            assert ok
            mu2 = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in worlds_of]
            is_const = all(mu2[i] == mu2[j] for i in range(len(mu2)) for j in range(len(mu2))
                           if worlds_of[i] == worlds_of[j])
            ok2, _ = coherent_for_all_obs(worlds_of, mu2, 'instance')
            assert ok2 == is_const
    print('  (a) instance reading: coherent for every obs <=> mu constant on each world:'
          ' confirmed for world sizes (2,1),(2,2),(3,2),(3,1,2), all set partitions as obs')
    # (b) worlds of sizes (3,2): no mu is coherent for every obs
    worlds_of = [0, 0, 0, 1, 1]
    fails = 0
    for trial in range(300):
        if trial % 3 == 0:   # constant on worlds: the only candidates left by the first two steps of the proof
            const = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in range(2)]
            mu = [const[w] for w in worlds_of]
        else:
            mu = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in worlds_of]
        ok, part = coherent_for_all_obs(worlds_of, mu, 'policy')
        assert not ok
        fails += 1
    print('  (b) policy reading, world sizes (3,2): %d random mu (a third of them constant on each'
          ' world), each fails for some obs' % fails)
    # the three partitions of the proof, with symbolic reasoning replaced by the two exact cases
    mu = [Fr(5), Fr(5), Fr(5), Fr(2), Fr(2)]
    S = structure_for(worlds_of, mu, [[0, 1, 3], [2, 4]])
    assert policy_coherent(S) is None
    print('      proof\'s third obs {i1,i2,j1},{i3,j2} with mu constant on worlds: cycle product = %s'
          % cycle_product(S, (0, 1), ('c0', 'c1')))
    # outside the hypothesis of (b): priors that ARE coherent for every obs on the policy reading
    for sizes in [(2, 2), (2, 2, 2), (2, 1, 2), (1, 1, 1)]:
        worlds_of = [w for w, s in enumerate(sizes) for _ in range(s)]
        for trial in range(5):
            const = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in sizes]
            mu = [const[w] for w in worlds_of]
            ok, part = coherent_for_all_obs(worlds_of, mu, 'policy')
            assert ok, (sizes, part)
    print('  outside (b)\'s hypothesis: world sizes (2,2), (2,2,2), (2,1,2), (1,1,1): mu constant on'
          ' each world IS coherent')
    print('      on the policy reading for every obs (all set partitions enumerated).')
    for sizes in [(3, 1), (3, 1, 1), (4, 1, 1)]:
        worlds_of = [w for w, s in enumerate(sizes) for _ in range(s)]
        for trial in range(5):
            mu = [Fr(rng.randint(1, 9), rng.randint(1, 9)) for _ in worlds_of]
            ok, part = coherent_for_all_obs(worlds_of, mu, 'policy')
            assert ok, (sizes, part)
    print('  world sizes (3,1), (3,1,1), (4,1,1): EVERY mu (random, not constant) is coherent on the'
          ' policy reading for every obs.')
    # is the hypothesis of (b) sharp?  sizes (3,2) fail (above); (2,2,...) pass; so yes.


if __name__ == '__main__':
    sleeping_beauty()
    section4()
    doomsday()
    prop_F()
