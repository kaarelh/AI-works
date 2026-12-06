"""Exact checks of the statements of preferences.md on small instances.

Everything is rational arithmetic (fractions.Fraction); nothing is sampled except
the random choice of the instances that are checked.

A *structure* is a list of instances (world, observation, weight).  A world's
utility is a table from the actions of its instances to a number.  The functions
below compute the local agent's quantities straight from their definitions in
Section 3 of the note, and the checks compare them with what the theorems say.

Run:  python3 local_guys.py > ../results/local_guys.out
"""
from fractions import Fraction as Fr
import itertools
import random

import codes

ACTIONS = (0, 1)


# ----------------------------------------------------------------------------
# structures
# ----------------------------------------------------------------------------

class Structure:
    """instances: list of (world, obs, weight).  Instance ids are list positions."""

    def __init__(self, instances):
        self.inst = list(instances)
        self.worlds = sorted({w for w, _, _ in self.inst})
        self.obs = sorted({o for _, o, _ in self.inst})
        self.by_world = {w: [i for i, t in enumerate(self.inst) if t[0] == w] for w in self.worlds}
        self.by_obs = {o: [i for i, t in enumerate(self.inst) if t[1] == o] for o in self.obs}

    def world(self, i):
        return self.inst[i][0]

    def ob(self, i):
        return self.inst[i][1]

    def mu(self, i):
        return self.inst[i][2]

    def m(self):
        """m[(o, w)] = prior mass of the instances in w with observation o."""
        out = {}
        for w, o, x in self.inst:
            out[(o, w)] = out.get((o, w), Fr(0)) + x
        return out

    def count(self):
        out = {}
        for w, o, _ in self.inst:
            out[(o, w)] = out.get((o, w), 0) + 1
        return out


def factorise(m):
    """m: dict (o, w) -> positive number, defined on the edges of the graph G.
    Returns (c, lam) with m[(o, w)] == lam[o] * c[w] on every edge, or None.
    c is built along a spanning forest, as in the proof of Theorem C, (c) => (b)."""
    worlds = sorted({w for _, w in m})
    obs = sorted({o for o, _ in m})
    c, lam = {}, {}
    for root in worlds:
        if root in c:
            continue
        c[root] = Fr(1)
        todo = [("w", root)]
        while todo:
            kind, v = todo.pop()
            if kind == "w":
                for o in obs:
                    if (o, v) in m and o not in lam:
                        lam[o] = m[(o, v)] / c[v]
                        todo.append(("o", o))
            else:
                for w in worlds:
                    if (v, w) in m and w not in c:
                        c[w] = m[(v, w)] / lam[v]
                        todo.append(("w", w))
    if all(m[(o, w)] == lam[o] * c[w] for (o, w) in m):
        return c, lam
    return None


def bad_cycle(m):
    """A cycle w0, o1, w1, ..., ok, wk = w0 with distinct worlds and distinct
    observations whose product of m[o_j, w_{j-1}] / m[o_j, w_j] is larger than 1,
    or None.  Brute force; for small graphs only."""
    worlds = sorted({w for _, w in m})
    obs = sorted({o for o, _ in m})
    for k in range(2, min(len(worlds), len(obs)) + 1):
        for ws in itertools.permutations(worlds, k):
            for os_ in itertools.permutations(obs, k):
                wseq = list(ws) + [ws[0]]
                if not all((os_[j], wseq[j]) in m and (os_[j], wseq[j + 1]) in m for j in range(k)):
                    continue
                rho = Fr(1)
                for j in range(k):
                    rho *= m[(os_[j], wseq[j])] / m[(os_[j], wseq[j + 1])]
                if rho > 1:
                    return wseq, list(os_), rho
    return None


# ----------------------------------------------------------------------------
# the policy reading (Section 3.2)
# ----------------------------------------------------------------------------

def world_utility(S, util, w, pi):
    """Utility of world w under the policy pi (dict obs -> action)."""
    return util[w](tuple(pi[S.ob(i)] for i in S.by_world[w]))


def E_policy(S, util, o, a, pi):
    """E_o(a; pi): posterior expected utility of the self that observes o."""
    m = S.m()
    tot = sum(x for (oo, _), x in m.items() if oo == o)
    pi2 = dict(pi)
    pi2[o] = a
    return sum(m[(o, w)] / tot * world_utility(S, util, w, pi2) for w in S.worlds if (o, w) in m)


def V_policy(S, util, c, pi):
    return sum(c[w] * world_utility(S, util, w, pi) for w in S.worlds)


def stable_policies(S, util, obs_subset=None):
    """All policies in which no observation-self gains by changing his action."""
    out = []
    for acts in itertools.product(ACTIONS, repeat=len(S.obs)):
        pi = dict(zip(S.obs, acts))
        ok = True
        for o in (obs_subset or S.obs):
            here = E_policy(S, util, o, pi[o], pi)
            if any(E_policy(S, util, o, a, pi) > here for a in ACTIONS):
                ok = False
                break
        if ok:
            out.append(pi)
    return out


def table_utility(rng, n):
    """A random utility table on the actions of n instances."""
    tab = {acts: Fr(rng.randint(-9, 9), rng.randint(1, 4)) for acts in itertools.product(ACTIONS, repeat=n)}
    return lambda acts: tab[acts]


def random_layout(rng, nw=3, no=3, max_per=2):
    """Random (world, obs) pairs with multiplicities; every world and observation used."""
    while True:
        cells = []
        for w in range(nw):
            for o in range(no):
                cells += [(w, o)] * rng.choice([0, 0, 1, 1, 2][: max_per + 3])
        if len({w for w, _ in cells}) == nw and len({o for _, o in cells}) == no and len(cells) <= 9:
            return cells


def split(rng, total, n):
    """n positive fractions that sum to total."""
    parts = [Fr(rng.randint(1, 5)) for _ in range(n)]
    s = sum(parts)
    return [total * p / s for p in parts]


def coherent_structure(rng, reading):
    """A structure that satisfies the condition of Theorem C (reading 'policy')
    or of Theorem E (reading 'instance'), with the c and lam used."""
    cells = random_layout(rng)
    c = {w: Fr(rng.randint(1, 6), rng.randint(1, 3)) for w in {w for w, _ in cells}}
    lam = {o: Fr(rng.randint(1, 6), rng.randint(1, 3)) for o in {o for _, o in cells}}
    inst = []
    for (w, o) in sorted(set(cells)):
        n = cells.count((w, o))
        if reading == "policy":
            for x in split(rng, lam[o] * c[w], n):   # any split inside the world
                inst.append((w, o, x))
        else:
            inst += [(w, o, lam[o] * c[w])] * n     # full weight for every instance
    return Structure(inst), c, lam


def random_structure(rng):
    cells = random_layout(rng)
    return Structure([(w, o, Fr(rng.randint(1, 9), rng.randint(1, 4))) for (w, o) in cells])


def check_theorem_C_sufficiency(rng, trials):
    """(b) => agreement: E_o(a; pi) - E_o(a'; pi) is lam(o) / sum_v m_o(v) times the
    difference of sum_w c(w) U_w, for every environment, policy, observation, actions."""
    n = 0
    for _ in range(trials):
        S, c, lam = coherent_structure(rng, "policy")
        assert factorise(S.m()) is not None
        util = {w: table_utility(rng, len(S.by_world[w])) for w in S.worlds}
        m = S.m()
        for acts in itertools.product(ACTIONS, repeat=len(S.obs)):
            pi = dict(zip(S.obs, acts))
            for o in S.obs:
                tot = sum(x for (oo, _), x in m.items() if oo == o)
                dE = E_policy(S, util, o, 1, pi) - E_policy(S, util, o, 0, pi)
                p1, p0 = dict(pi), dict(pi)
                p1[o], p0[o] = 1, 0
                dV = V_policy(S, util, c, p1) - V_policy(S, util, c, p0)
                assert dE == lam[o] / tot * dV
                n += 1
    return n


def pump(S, rng=None):
    """For a structure whose masses do not factorise: the cycle and the numbers
    a_j, b_j of the proof of Theorem C, with rational theta_j < 1 of product 1/rho."""
    m = S.m()
    wseq, oseq, rho = bad_cycle(m)
    k = len(oseq)
    r = [m[(oseq[j], wseq[j])] / m[(oseq[j], wseq[j + 1])] for j in range(k)]
    t = 1 - (1 - 1 / rho) / (2 * k)
    theta = [t] * (k - 1) + [1 / (rho * t ** (k - 1))]
    assert all(0 < x < 1 for x in theta)
    a, b = [Fr(1)], []
    for j in range(k):
        b.append(theta[j] * r[j] * a[j])
        a.append(b[j])
    assert a[k] == a[0]                      # b_k = a_1: the cycle closes
    return m, wseq, oseq, rho, a[:k], b, theta, r


def check_theorem_C_necessity(rng, trials):
    """(a) => (c), and Proposition D.  For random structures whose masses do not
    factorise: (i) the tuples x^0, ..., x^k of the proof are built, x^k = x^0, and
    every step is a strict improvement for the self that makes it, by his own
    posterior expected utility, so no transitive relation agrees with him;
    (ii) in the trading environment the
    stable policies are exactly those in which every self of the cycle trades, and
    they leave every world of the cycle lower by 2 * fee than not trading."""
    done = 0
    while done < trials:
        S = random_structure(rng)
        if factorise(S.m()) is not None:
            continue
        m, wseq, oseq, rho, a, b, theta, r = pump(S)
        k = len(oseq)
        first = {(w, o): min(i for i in S.by_world[w] if S.ob(i) == o)
                 for w in S.worlds for o in S.obs if any(S.ob(i) == o for i in S.by_world[w])}
        # (i) the tuples x^0, ..., x^k as vectors of utility levels, one per world
        levels = [{w: Fr(0) for w in S.worlds}]
        for j in range(k):
            nxt = dict(levels[-1])
            nxt[wseq[j]] += a[j]
            nxt[wseq[j + 1]] -= b[j]
            levels.append(nxt)
        assert levels[k] == levels[0]            # x^k = x^0
        # step j as a decision of the self o_j: an environment in which his action
        # (through one chosen instance per world) decides between x^(j-1) and x^j.
        # He must strictly prefer x^j, by his own posterior expected utility.
        for j in range(k):
            o = oseq[j]

            def make_step(w, o=o, j=j):
                ids = S.by_world[w]
                if (w, o) not in first:
                    assert levels[j][w] == levels[j + 1][w]     # the step changes only W_o
                    return lambda acts, v=levels[j][w]: v
                pos = ids.index(first[(w, o)])
                return lambda acts, hi=levels[j + 1][w], lo=levels[j][w], pos=pos: hi if acts[pos] == 1 else lo
            util_step = {w: make_step(w) for w in S.worlds}
            for acts in itertools.product(ACTIONS, repeat=len(S.obs)):
                pi = dict(zip(S.obs, acts))
                assert E_policy(S, util_step, o, 1, pi) > E_policy(S, util_step, o, 0, pi)
        # (ii) the trading environment.  Action 1 is "trade".
        fee = min(m[(oseq[j], wseq[j + 1])] * a[j] * r[j] * (1 - theta[j])
                  / (m[(oseq[j], wseq[j])] + m[(oseq[j], wseq[j + 1])]) for j in range(k)) / 2

        def make(w):
            ids = S.by_world[w]

            def u(acts):
                val = Fr(0)
                for j in range(k):
                    if wseq[j] == w and acts[ids.index(first[(w, oseq[j])])] == 1:
                        val += a[j] - fee
                    if wseq[j + 1] == w and acts[ids.index(first[(w, oseq[j])])] == 1:
                        val -= b[j] + fee
                return val
            return u
        util = {w: make(w) for w in S.worlds}
        st = stable_policies(S, util)
        assert st, "no stable policy"
        for pi in st:
            assert all(pi[o] == 1 for o in oseq)
        every = {o: 0 for o in S.obs}
        every.update({o: 1 for o in oseq})
        assert every in st
        none = {o: 0 for o in S.obs}
        for w in S.worlds:
            lost = world_utility(S, util, w, none) - world_utility(S, util, w, every)
            assert lost == (2 * fee if w in wseq else 0)
        for o in oseq:    # each trading self expects to do better if nobody trades
            assert E_policy(S, util, o, 0, none) > E_policy(S, util, o, 1, every)
        done += 1
    return done


# ----------------------------------------------------------------------------
# the instance reading (Section 3.3)
# ----------------------------------------------------------------------------

def padd(p, q):
    n = max(len(p), len(q))
    return [(p[i] if i < len(p) else 0) + (q[i] if i < len(q) else 0) for i in range(n)]


def pmul(p, q):
    out = [Fr(0)] * (len(p) + len(q) - 1)
    for i, x in enumerate(p):
        for j, y in enumerate(q):
            out[i + j] += x * y
    return out


def expect(S, util, w, dist_of_instance):
    """E[U_w] when each instance i of w draws its action independently from
    dist_of_instance(i) (a dict action -> probability)."""
    ids = S.by_world[w]
    total = Fr(0)
    for acts in itertools.product(ACTIONS, repeat=len(ids)):
        p = Fr(1)
        for i, x in zip(ids, acts):
            p *= dist_of_instance(i)[x]
        if p:
            total += p * util[w](acts)
    return total


def V_beh(S, util, c, beta):
    return sum(c[w] * expect(S, util, w, lambda i: beta[S.ob(i)]) for w in S.worlds)


def C_instance(S, util, o, a, beta):
    """C_o(a; beta); with a = None it is C_o(beta; beta)."""
    ids = S.by_obs[o]
    tot = sum(S.mu(i) for i in ids)
    val = Fr(0)
    for i in ids:
        def dist(j, i=i):
            if j == i and a is not None:
                return {x: Fr(int(x == a)) for x in ACTIONS}
            return beta[S.ob(j)]
        val += S.mu(i) / tot * expect(S, util, S.world(i), dist)
    return val


def dV_poly(S, util, c, beta, o, a):
    """Derivative at 0 of eps -> V_c(beta^eps), where beta^eps(o) = (1 - eps) beta(o)
    + eps * (always a).  Computed by expanding V_c(beta^eps) as a polynomial in eps
    and reading off the coefficient of eps; the formula of the proof is not used."""
    coef1 = Fr(0)
    for w in S.worlds:
        ids = S.by_world[w]
        poly = [Fr(0)]
        for acts in itertools.product(ACTIONS, repeat=len(ids)):
            p = [Fr(1)]
            for i, x in zip(ids, acts):
                if S.ob(i) == o:
                    b0 = beta[o][x]
                    p = pmul(p, [b0, Fr(int(x == a)) - b0])
                else:
                    p = pmul(p, [beta[S.ob(i)][x]])
            poly = padd(poly, [q * util[w](acts) for q in p])
        if len(poly) > 1:
            coef1 += c[w] * poly[1]
    return coef1


def random_beta(rng, S):
    out = {}
    for o in S.obs:
        p = Fr(rng.randint(0, 6), 6)
        out[o] = {0: 1 - p, 1: p}
    return out


def check_theorem_E_identity(rng, trials):
    """(a): C_o(a; beta) - C_o(beta; beta) = kappa_o * d/d eps V_c(beta^eps) at 0,
    with kappa_o = 1 / sum_w c(w) N_o(w)."""
    n = 0
    for _ in range(trials):
        S, c, lam = coherent_structure(rng, "instance")
        util = {w: table_utility(rng, len(S.by_world[w])) for w in S.worlds}
        beta = random_beta(rng, S)
        cnt = S.count()
        for o in S.obs:
            kappa = 1 / sum(c[w] * cnt[(o, w)] for w in S.worlds if (o, w) in cnt)
            for a in ACTIONS:
                lhs = C_instance(S, util, o, a, beta) - C_instance(S, util, o, None, beta)
                assert lhs == kappa * dV_poly(S, util, c, beta, o, a)
                n += 1
    return n


def check_theorem_E_necessity(rng, trials):
    """(b): if mu(i) / c(world of i) differs between two instances with the same
    observation, the environment of the proof has a maximiser of V_c that is not stable."""
    done = 0
    while done < trials:
        S = random_structure(rng)
        c = {w: Fr(rng.randint(1, 6), rng.randint(1, 3)) for w in S.worlds}
        pair = None
        for o in S.obs:
            for i0, i1 in itertools.permutations(S.by_obs[o], 2):
                if S.mu(i0) / c[S.world(i0)] < S.mu(i1) / c[S.world(i1)]:
                    pair = (o, i0, i1)
                    break
            if pair:
                break
        if not pair:
            continue
        o, i0, i1 = pair
        w0, w1 = S.world(i0), S.world(i1)
        # i0 doing action 1 adds u0 to its world, i1 doing action 1 takes u1 from its world,
        # with c(w0) u0 > c(w1) u1 (so always doing 1 is best) but mu(i0) u0 < mu(i1) u1.
        u0 = Fr(1)
        lo, hi = S.mu(i0) / S.mu(i1), c[w0] / c[w1]
        assert lo < hi
        u1 = (lo + hi) / 2

        def make(w):
            ids = S.by_world[w]

            def u(acts):
                val = Fr(0)
                if w == w0 and acts[ids.index(i0)] == 1:
                    val += u0
                if w == w1 and acts[ids.index(i1)] == 1:
                    val -= u1
                return val
            return u
        util = {w: make(w) for w in S.worlds}
        # V_c is affine in beta(o)(1) with positive slope: check, then test stability at the top
        grid = [Fr(j, 4) for j in range(5)]
        vals = []
        for p in grid:
            beta = {oo: {0: Fr(1), 1: Fr(0)} for oo in S.obs}
            beta[o] = {0: 1 - p, 1: p}
            vals.append(V_beh(S, util, c, beta))
        assert all(vals[j + 1] - vals[j] == (c[w0] * u0 - c[w1] * u1) / 4 > 0 for j in range(4))
        beta = {oo: {0: Fr(1), 1: Fr(0)} for oo in S.obs}
        beta[o] = {0: Fr(0), 1: Fr(1)}
        assert C_instance(S, util, o, 0, beta) > C_instance(S, util, o, None, beta)
        done += 1
    return done


def instance_coherent(S):
    """Condition of Theorem E for some c and lam: equal weights for the instances of
    one world with one observation, and the common weights factorise."""
    per = {}
    for w, o, x in S.inst:
        if per.setdefault((o, w), x) != x:
            return None
    return factorise(per)


def policy_coherent(S):
    return factorise(S.m())


# ----------------------------------------------------------------------------
# examples and tables
# ----------------------------------------------------------------------------

def sleeping_beauty():
    """The table of the example in Section 3.2.  Worlds H, T; observations sun, wake."""
    half = Fr(1, 2)
    rows = {
        "shared among same observation": [("H", "sun", half), ("H", "wake", half),
                                          ("T", "sun", half), ("T", "wake", half / 2), ("T", "wake", half / 2)],
        "SIA": [("H", "sun", half), ("H", "wake", half),
                ("T", "sun", half), ("T", "wake", half), ("T", "wake", half)],
        "SSA, all instances": [("H", "sun", half / 2), ("H", "wake", half / 2),
                               ("T", "sun", half / 3), ("T", "wake", half / 3), ("T", "wake", half / 3)],
    }
    out = {}
    for name, inst in rows.items():
        S = Structure(inst)
        out[name] = (policy_coherent(S), instance_coherent(S))
    return out


def rules(P, layout):
    """The three rules of Section 4 for a world prior P and a list of (world, obs)."""
    N = {w: sum(1 for ww, _ in layout if ww == w) for w in P}
    No = {}
    for w, o in layout:
        No[(o, w)] = No.get((o, w), 0) + 1
    return {
        "FNC": Structure([(w, o, P[w] / No[(o, w)]) for w, o in layout]),
        "SIA": Structure([(w, o, P[w]) for w, o in layout]),
        "SSA": Structure([(w, o, P[w] / N[w]) for w, o in layout]),
    }, N, No


def check_section_4(rng, trials):
    """The table of Section 4: which rule is coherent on which reading, and with which c."""
    seen = {"factorising": 0, "not factorising": 0}
    for t in range(trials):
        nw, no = 3, 3
        if t % 2 == 0:     # counts of the form n(o) * k(w)
            nn = [rng.randint(1, 2) for _ in range(no)]
            kk = [rng.randint(1, 2) for _ in range(nw)]
            present = [[rng.random() < 0.8 for _ in range(no)] for _ in range(nw)]
            layout = [(w, o) for w in range(nw) for o in range(no) if present[w][o]
                      for _ in range(nn[o] * kk[w])]
        else:
            layout = random_layout(rng)
        if len({w for w, _ in layout}) < nw or len({o for _, o in layout}) < 2:
            continue
        P = {w: Fr(rng.randint(1, 9), rng.randint(1, 4)) for w in range(nw)}
        R, N, No = rules(P, layout)
        f = factorise({k: Fr(v) for k, v in No.items()})
        seen["factorising" if f else "not factorising"] += 1
        expected = {("FNC", "policy"): True, ("FNC", "instance"): bool(f),
                    ("SIA", "policy"): bool(f), ("SIA", "instance"): True,
                    ("SSA", "policy"): bool(f), ("SSA", "instance"): True}
        for name, S in R.items():
            assert bool(policy_coherent(S)) == expected[(name, "policy")]
            assert bool(instance_coherent(S)) == expected[(name, "instance")]
        # the c of the table: m_o(w) / c(w), resp. mu(i) / c(w), must not depend on w
        if f:
            k = f[0]
            claims = {("FNC", "policy"): P, ("FNC", "instance"): {w: P[w] / k[w] for w in P},
                      ("SIA", "policy"): {w: P[w] * k[w] for w in P}, ("SIA", "instance"): P,
                      ("SSA", "policy"): {w: P[w] * k[w] / N[w] for w in P},
                      ("SSA", "instance"): {w: P[w] / N[w] for w in P}}
        else:
            claims = {("FNC", "policy"): P, ("SIA", "instance"): P,
                      ("SSA", "instance"): {w: P[w] / N[w] for w in P}}
        for (name, reading), c in claims.items():
            S = R[name]
            if reading == "policy":
                table = S.m()
            else:
                table = {(S.ob(i), S.world(i)): S.mu(i) for i in range(len(S.inst))}
            for o in S.obs:
                assert len({table[(o, w)] / c[w] for w in S.worlds if (o, w) in table}) == 1
    return seen


def partitions(items):
    """All set partitions of a list."""
    if not items:
        yield []
        return
    first, rest = items[0], items[1:]
    for p in partitions(rest):
        for j in range(len(p)):
            yield p[:j] + [[first] + p[j]] + p[j + 1:]
        yield [[first]] + p


def all_obs_coherent(sizes, mu):
    """Is mu coherent for every assignment of observations?  Returns (policy, instance)."""
    worlds = [w for w, n in enumerate(sizes) for _ in range(n)]
    ok_pol = ok_inst = True
    for p in partitions(list(range(len(worlds)))):
        ob = {i: j for j, cell in enumerate(p) for i in cell}
        S = Structure([(worlds[i], ob[i], mu[i]) for i in range(len(worlds))])
        ok_pol &= policy_coherent(S) is not None
        ok_inst &= instance_coherent(S) is not None
    return ok_pol, ok_inst


def check_proposition_F(rng, trials):
    """World sizes are numbers of instances per world; all assignments of observations
    (set partitions of the instances) are enumerated.
    (a) instance reading: coherent for every assignment exactly when the weights are
        constant inside each world.
    (b) policy reading, sizes (3, 2) and (3, 2, 1): no weights are coherent for every
        assignment.  The hypothesis is sharp: with sizes (2, 2) and (2, 2, 1), weights
        that are constant inside each world are coherent for every assignment, and
        with sizes (3, 1) and (3, 1, 1) all weights are."""
    out = {}
    for sizes in ((3, 2), (3, 2, 1), (2, 2), (2, 2, 1), (3, 1), (3, 1, 1)):
        worlds = [w for w, n in enumerate(sizes) for _ in range(n)]
        res = set()
        for _ in range(trials):
            cw = [Fr(rng.randint(1, 9), rng.randint(1, 4)) for _ in sizes]
            const = [cw[w] for w in worlds]
            free = [Fr(rng.randint(1, 9), rng.randint(1, 4)) + Fr(i, 97) for i, _ in enumerate(worlds)]
            pol_c, inst_c = all_obs_coherent(sizes, const)
            pol_f, inst_f = all_obs_coherent(sizes, free)
            assert inst_c and not inst_f                      # (a)
            res.add((pol_c, pol_f))
        assert len(res) == 1
        out[sizes] = res.pop()
    assert out[(3, 2)] == out[(3, 2, 1)] == (False, False)    # (b)
    assert out[(2, 2)] == out[(2, 2, 1)] == (True, False)     # sharpness
    assert out[(3, 1)] == out[(3, 1, 1)] == (True, True)
    return out


def drivers():
    """Two examples for the instance reading, each with one world and two instances
    that share an observation and have equal weight."""
    S = Structure([("w", "o", Fr(1)), ("w", "o", Fr(1))])
    c = {"w": Fr(1)}
    out = {}
    # absent-minded driver: action 1 = continue; exit first: 0, exit second: 4, never: 1
    util = {"w": lambda acts: Fr(0) if acts[0] == 0 else (Fr(4) if acts[1] == 0 else Fr(1))}
    for p in (Fr(2, 3), Fr(1), Fr(0)):
        beta = {"o": {0: 1 - p, 1: p}}
        gains = [C_instance(S, util, "o", a, beta) - C_instance(S, util, "o", None, beta) for a in ACTIONS]
        out[("driver", p)] = (V_beh(S, util, c, beta), max(gains))
    # coordination: 1 if the two instances do the same, 0 otherwise
    util = {"w": lambda acts: Fr(int(acts[0] == acts[1]))}
    for p in (Fr(1, 2), Fr(1)):
        beta = {"o": {0: 1 - p, 1: p}}
        gains = [C_instance(S, util, "o", a, beta) - C_instance(S, util, "o", None, beta) for a in ACTIONS]
        out[("coordination", p)] = (V_beh(S, util, c, beta), max(gains))
    return out


def unstable_coordination():
    """Policy reading: a stable policy need not be best.  One world, two instances
    with different observations; 2 if both do 1, 1 if both do 0, 0 otherwise."""
    S = Structure([("w", "o1", Fr(1)), ("w", "o2", Fr(1))])
    util = {"w": lambda acts: Fr(2) if acts == (1, 1) else (Fr(1) if acts == (0, 0) else Fr(0))}
    return [(pi, world_utility(S, util, "w", pi)) for pi in stable_policies(S, util)]


def lookahead_disagreement(code, pen, N1, N2):
    """Section 5: clock worlds with visible ends and totals N1 < N2, in the four-mode
    pointer language of the first note (Section 8).  Returns the factor by which the
    being of rank N1 weighs the short world against the long one more than the being
    of rank 1 does: the reciprocal of the product around the cycle of Theorem C."""
    modes = codes.mode_weights(pen)
    t = lambda n, N: codes.sigma_closed(code, n, N, modes)
    return (t(N1, N1) / t(N1, N2)) / (t(1, N1) / t(1, N2))


def partial_past(sigma1, sigma2, sigma3, lam_h=Fr(1, 3), lam_h2=Fr(1, 5)):
    """Proposition G(b), smallest case.  Worlds h = <><>000... and h' = <><><>000...
    (with <> a being-moment), of prior weights lam_h and lam_h2; observation =
    min(rank, 2); stopping-pointer weights sigma1, sigma2, sigma3 of the three
    being-moments, the same in both worlds.  Builds the structure and returns the
    product around its cycle (None if the masses factorise)."""
    S = Structure([("h", 1, lam_h * sigma1), ("h", 2, lam_h * sigma2),
                   ("h2", 1, lam_h2 * sigma1), ("h2", 2, lam_h2 * sigma2), ("h2", 2, lam_h2 * sigma3)])
    cyc = bad_cycle(S.m())
    assert (cyc is None) == (policy_coherent(S) is not None)
    assert instance_coherent(S) is None or sigma2 == sigma3
    return None if cyc is None else cyc[2]


def lookahead_range():
    """Smallest and largest disagreement factor over the omega and delta codes,
    1 to 11 extra bits, and N2 = 10^12, 10^12.5, ..., 10^24; and the same at 20 extra bits."""
    N1 = 234 * 10 ** 9
    grid = [int(round(10 ** (12 + e / 2))) for e in range(25)]
    lo = hi = None
    for code in ("omega", "delta"):
        for pen in range(1, 12):
            for N2 in grid:
                v = lookahead_disagreement(code, pen, N1, N2)
                lo = v if lo is None else min(lo, v)
                hi = v if hi is None else max(hi, v)
    at20 = [lookahead_disagreement(code, 20, N1, N2) for code in ("omega", "delta") for N2 in grid]
    return float(lo), float(hi), float(min(at20)), float(max(at20))


def main():
    rng = random.Random(20261206)
    print("Checks of preferences.md (exact rational arithmetic)\n")
    print("Theorem C, (b) => agreement: identity checked in",
          check_theorem_C_sufficiency(rng, 60), "cases (structure, environment, policy, observation)")
    print("Theorem C, (a) => (c), and Proposition D: the cycle of strict improvements x^0, ..., x^k = x^0",
          "\n  and the trading environment built and checked for",
          check_theorem_C_necessity(rng, 60), "structures whose masses do not factorise")
    print("Theorem E(a): identity checked in", check_theorem_E_identity(rng, 60), "cases")
    print("Theorem E(b): unstable maximiser found for", check_theorem_E_necessity(rng, 60),
          "structures that violate the condition")
    print("Section 4 table: checked on", check_section_4(rng, 400))
    print("Proposition F, all assignments of observations enumerated, 8 random weightings each.")
    print("  Coherent for every assignment on the policy reading (weights constant in each world, other weights):")
    for sizes, (pc, pf) in check_proposition_F(rng, 8).items():
        print("   world sizes %-10s %-5s %s" % (sizes, pc, pf))
    print("  On the instance reading: constant weights always, other weights never.")

    print("\nSleeping Beauty (coherent: the c found, up to a factor; else 'no')")
    for name, (pol, ins) in sleeping_beauty().items():
        show = lambda r: "no" if r is None else "c = (%s, %s)" % (r[0]["H"], r[0]["T"])
        print("  %-32s policy reading: %-18s instance reading: %s" % (name, show(pol), show(ins)))

    print("\nInstance reading, one world, two instances with one observation")
    for (name, p), (v, gain) in drivers().items():
        print("  %-13s P(action 1) = %-4s V = %-5s largest gain from deviating = %s -> %s"
              % (name, p, v, gain, "stable" if gain <= 0 else "not stable"))

    print("\nPolicy reading: stable policies of the coordination problem and their utility")
    for pi, u in unstable_coordination():
        print("  ", pi, "utility", u)

    print("\nSection 5: look-ahead pointers, clock worlds with visible ends, N1 = 2.34e11.")
    print("Factor by which the last being of the short world favours it over the long")
    print("world, compared with the first being (four-mode language of the first note):")
    N1 = 234 * 10 ** 9
    print("  %-6s %-9s %12s %12s %12s" % ("code", "extra bits", "N2 = 1e12", "N2 = 1e15", "N2 = 1e24"))
    for code in ("omega", "delta"):
        for pen in (1, 11):
            vals = [float(lookahead_disagreement(code, pen, N1, N2)) for N2 in (10 ** 12, 10 ** 15, 10 ** 24)]
            print("  %-6s %-9d %12.4g %12.4g %12.4g" % (code, pen, *vals))

    lo, hi, lo20, hi20 = lookahead_range()
    print("  over both codes, 1 to 11 extra bits, N2 from 1e12 to 1e24: %.3g to %.3g" % (lo, hi))
    print("  at 20 extra bits: %.3g to %.3g" % (lo20, hi20))

    print("\nProposition G(b), smallest case (structure built, cycle found): product around the cycle =",
          partial_past(Fr(1, 2), Fr(1, 8), Fr(1, 16)), "(coherent would mean no such cycle)")


if __name__ == "__main__":
    main()
