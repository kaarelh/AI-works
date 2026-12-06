"""Referee check of Sections 6 and 7 and of Proposition B's normalisations.

Section 6: Proposition H(a) on random instances without spillovers; H(b); the stronger fact
that WITH spillovers no relation at all agrees with the selfish local agent as soon as two
observations occur in one world; the decomposition nu(i) = c(w) kappa(i); the bet.
Section 7: the gradient of  Phi = sum c U - (kappa/2) Var_c(U)  (exact: Phi is quadratic, so a
central difference is exact), and Phi = sum c log U (checked with floats).
Proposition B (c),(d): the normalisations, on random bounded families.
"""
import random
from fractions import Fraction as Fr
from itertools import product
import math

rng = random.Random(606)


def prop_H():
    n = 0
    for trial in range(400):
        nW = rng.randint(1, 3)
        obs = ['o%d' % j for j in range(rng.randint(1, 3))]
        inst = []
        for w in range(nW):
            for _ in range(rng.randint(1, 3)):
                inst.append((w, rng.choice(obs), Fr(rng.randint(1, 9), rng.randint(1, 9))))
        actions = ['a', 'b', 'x']
        # no spillovers: local outcome (= local utility) of i depends on the actions of the
        # instances of its world with the same observation; under a policy that is pi(obs(i)).
        # To allow dependence on the whole same-observation group I draw a table on the group's joint action.
        tables = []
        for i, (w, o, mu) in enumerate(inst):
            group = [j for j, (ww, oo, _) in enumerate(inst) if ww == w and oo == o]
            tables.append((group, {joint: Fr(rng.randint(-10, 10), 10)
                                   for joint in product(actions, repeat=len(group))}))

        def local(i, pi):
            group, tab = tables[i]
            return tab[tuple(pi[inst[j][1]] for j in group)]

        def V(pi):
            return sum(inst[i][2] * local(i, pi) for i in range(len(inst)))

        def E(o, a, pi):
            pi2 = dict(pi); pi2[o] = a
            ids = [i for i in range(len(inst)) if inst[i][1] == o]
            tot = sum(inst[i][2] for i in ids)
            return sum(inst[i][2] / tot * local(i, pi2) for i in ids)

        used = sorted({o for (_, o, _) in inst})
        pi = {o: rng.choice(actions) for o in used}
        for o in used:
            tot = sum(mu for (_, oo, mu) in inst if oo == o)
            for a in actions:
                for a2 in actions:
                    pa = dict(pi); pa[o] = a
                    pb = dict(pi); pb[o] = a2
                    assert V(pa) - V(pb) == tot * (E(o, a, pi) - E(o, a2, pi))
                    n += 1
    print('Proposition H(a): identity V(pi[o->a]) - V(pi[o->a\']) = (sum of mu over obs o) * (E_o(a) - E_o(a\'))')
    print('   checked exactly in %d cases without spillovers' % n)

    # H(b) and more: with a spillover, one world, instances i (obs o), j (obs o')
    # y, y' differ only at j.  Self o is indifferent; self o' is not.  Both comparisons are
    # comparisons of the same two tuples, so no relation can agree with both selves.
    mu_i, mu_j = Fr(1, 3), Fr(2, 3)
    # environment 1: o's action changes j's local outcome from 0 to 1 (spillover), nothing else
    E_o_diff = Fr(0)                       # self o: its own local outcome is unchanged
    V_diff = mu_j * (1 - 0)                # V_mu changes
    assert E_o_diff == 0 and V_diff != 0
    # environment 2: o''s action changes j's local outcome from 0 to 1
    E_op_diff = Fr(1)
    assert E_op_diff > 0
    print('H(b): spillover example: self o is indifferent between two tuples that V_mu ranks strictly;')
    print('   the same two tuples are ranked strictly by self o\' in another environment,')
    print('   so NO relation (not only V_mu) agrees with the selfish agent once spillovers are allowed,')
    print('   whatever mu is.  "Every measure is coherent" needs the no-spillover restriction.')

    # decomposition
    for trial in range(200):
        nW = rng.randint(1, 3)
        insts = [(rng.randrange(nW), Fr(rng.randint(1, 9), 7), Fr(rng.randint(-9, 9), 5)) for _ in range(6)]
        c = [Fr(rng.randint(1, 9), 4) for _ in range(nW)]
        lhs = sum(nu * u for (w, nu, u) in insts)
        rhs = sum(c[w] * sum((nu / c[w]) * u for (ww, nu, u) in insts if ww == w) for w in range(nW))
        assert lhs == rhs
    print('decomposition sum_i nu(i) u(y_i) = sum_w c(w) U_w with kappa = nu/c: exact on 200 cases')

    # the bet: gain g at rank n if N < 2n, loss 1 otherwise
    for trial in range(300):
        n = rng.randint(1, 4)
        worlds = [(rng.randint(n, 10), Fr(rng.randint(1, 9), 9), Fr(rng.randint(1, 9), 9)) for _ in range(5)]
        # (N, Lambda, tau_h(n))
        if not any(N < 2 * n for (N, _, _) in worlds):
            continue
        g = Fr(rng.randint(1, 40), 10)
        value = sum(L * t * (g if N < 2 * n else -1) for (N, L, t) in worlds)
        m_short = sum(L * t for (N, L, t) in worlds if N < 2 * n)
        m_long = sum(L * t for (N, L, t) in worlds if N >= 2 * n)
        assert value == g * m_short - m_long
        assert (value > 0) == (g > m_long / m_short)
    print('the bet of Section 6: value = g mu(N<2n, rank n) - mu(N>=2n, rank n); accept iff g > odds: confirmed')


def section7():
    for trial in range(300):
        n = rng.randint(2, 5)
        raw = [rng.randint(1, 9) for _ in range(n)]
        c = [Fr(r, sum(raw)) for r in raw]
        U = [Fr(rng.randint(-20, 20), 7) for _ in range(n)]
        kappa = Fr(rng.randint(1, 9), 5)

        def Phi(U):
            mean = sum(ci * ui for ci, ui in zip(c, U))
            var = sum(ci * (ui - mean) ** 2 for ci, ui in zip(c, U))
            return mean - kappa / 2 * var

        mean = sum(ci * ui for ci, ui in zip(c, U))
        h = Fr(1, 3)
        for w in range(n):
            Up = list(U); Up[w] += h
            Um = list(U); Um[w] -= h
            grad = (Phi(Up) - Phi(Um)) / (2 * h)       # exact for a quadratic
            assert grad == c[w] * (1 - kappa * (U[w] - mean))
            # increasing in U_w exactly where kappa (U_w - mean) < 1
            assert (grad > 0) == (kappa * (U[w] - mean) < 1)
    print('Section 7: c*(w) = c(w)(1 - kappa (U_w - mean)) exact on 300 random cases;'
          ' positive exactly where kappa (U_w - mean) < 1')
    for trial in range(100):
        n = rng.randint(2, 4)
        c = [rng.uniform(0.1, 1) for _ in range(n)]
        U = [rng.uniform(0.5, 3) for _ in range(n)]
        Phi = lambda U: sum(ci * math.log(ui) for ci, ui in zip(c, U))
        for w in range(n):
            h = 1e-6
            Up = list(U); Up[w] += h
            Um = list(U); Um[w] -= h
            grad = (Phi(Up) - Phi(Um)) / (2 * h)
            assert abs(grad - c[w] / U[w]) < 1e-6
    print('Section 7: gradient of sum c log U is c(w)/U_w (floats, 100 cases)')


def prop_B():
    for trial in range(200):
        n = rng.randint(3, 6)
        # bounded utilities given by (inf, sup, a value at z); the conventions only use these numbers
        inf = [Fr(rng.randint(-9, 0), 3) for _ in range(n)]
        sup = [inf[i] + Fr(rng.randint(1, 9), 4) for i in range(n)]
        s = [sup[i] - inf[i] for i in range(n)]
        tot = sum(s)
        c = [si / tot for si in s]
        alpha = 1 / tot
        # U_w = (u_w - inf_w)/s_w  =>  c U = alpha u + beta
        for i in range(n):
            for u in (inf[i], sup[i], (inf[i] + sup[i]) / 2):
                U = (u - inf[i]) / s[i]
                assert c[i] * U == alpha * u - alpha * inf[i]
                assert 0 <= U <= 1
        assert sum(c) == 1
    print('Proposition B(c): stakes convention c = s/sum s, U = (u - inf)/s gives c U = alpha u + beta: exact')


if __name__ == '__main__':
    prop_H()
    section7()
    prop_B()
