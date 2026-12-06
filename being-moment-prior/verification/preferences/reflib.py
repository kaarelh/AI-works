"""Referee's own implementation of the objects of preferences.md, Sections 1 and 3.

Written from the definitions in the note only (not from code/local_guys.py).
Exact rational arithmetic throughout.

A structure is: a number of worlds, and a list of instances (world, observation, mu).
Utilities are handled at the level of utility values: an "outcome" of world w is
identified with its utility level U_w (a Fraction).  This loses nothing for the
statements checked here, which only involve the U_w.
"""
from fractions import Fraction as Fr
from itertools import product
import random


class Structure:
    def __init__(self, n_worlds, instances):
        # instances: list of (world index, observation label, mu weight)
        self.nW = n_worlds
        self.inst = [(w, o, Fr(m)) for (w, o, m) in instances]
        self.obs = sorted({o for (_, o, _) in self.inst}, key=str)

    # --- basic quantities of Section 1 / 3.1 -------------------------------
    def m(self, o, w):
        return sum((mu for (ww, oo, mu) in self.inst if ww == w and oo == o), Fr(0))

    def count(self, o, w):
        return sum(1 for (ww, oo, _) in self.inst if ww == w and oo == o)

    def W(self, o):
        return sorted({w for (w, oo, _) in self.inst if oo == o})

    def obs_in(self, w):
        return sorted({o for (ww, o, _) in self.inst if ww == w}, key=str)

    def worlds_with_instance(self):
        return sorted({w for (w, _, _) in self.inst})

    def posterior(self, o):
        tot = sum(self.m(o, w) for w in range(self.nW))
        return {w: self.m(o, w) / tot for w in self.W(o)}

    def inst_in(self, w):
        return [idx for idx, (ww, _, _) in enumerate(self.inst) if ww == w]

    def inst_with(self, o):
        return [idx for idx, (_, oo, _) in enumerate(self.inst) if oo == o]


# --- the graph G and condition (c) of Theorem C ------------------------------

def simple_cycles(S):
    """All cycles w0,o1,w1,...,ok,w0 with k>=2, distinct worlds and distinct
    observations (each rotation / direction appears; that is harmless)."""
    out = []
    worlds = S.worlds_with_instance()

    def extend(path_w, path_o):
        w_last = path_w[-1]
        for o in S.obs_in(w_last):
            if o in path_o:
                continue
            for w_next in S.W(o):
                if w_next == path_w[0] and len(path_w) >= 2:
                    out.append((tuple(path_w), tuple(path_o + [o])))
                elif w_next not in path_w:
                    extend(path_w + [w_next], path_o + [o])

    for w0 in worlds:
        extend([w0], [])
    return out


def cycle_product(S, ws, os_):
    """Product of m_{o_j}(w_{j-1}) / m_{o_j}(w_j), j = 1..k, with w_k = w_0."""
    k = len(os_)
    p = Fr(1)
    for j in range(1, k + 1):
        o = os_[j - 1]
        p *= S.m(o, ws[j - 1]) / S.m(o, ws[j % k])
    return p


def closed_walks(S, maxk):
    """All closed walks w0,o1,w1,...,ok,wk=w0 in G with 1 <= k <= maxk
    (worlds and observations may repeat): the literal 'every cycle' of (c)."""
    out = []
    worlds = S.worlds_with_instance()

    def extend(path_w, path_o):
        if len(path_o) >= 1 and path_w[-1] == path_w[0]:
            out.append((tuple(path_w[:-1]), tuple(path_o)))
        if len(path_o) == maxk:
            return
        for o in S.obs_in(path_w[-1]):
            for w_next in S.W(o):
                extend(path_w + [w_next], path_o + [o])

    for w0 in worlds:
        extend([w0], [])
    return out


def condition_c_simple(S):
    return all(cycle_product(S, ws, os_) == 1 for ws, os_ in simple_cycles(S))


def condition_c_walks(S, maxk=4):
    return all(cycle_product(S, ws, os_) == 1 for ws, os_ in closed_walks(S, maxk))


# --- condition (b): factorisation, by propagation over a spanning forest ------

def factorise_table(table):
    """table: dict (o, w) -> positive Fraction, defined exactly on the pairs
    'o occurs in w'.  Returns (c, lam, components) with table[o,w] = lam[o]*c[w]
    for all pairs, or None if there is no such factorisation.
    components: list of sets of worlds (connected components of G)."""
    worlds = sorted({w for (_, w) in table})
    obs = sorted({o for (o, _) in table}, key=str)
    c, lam = {}, {}
    comps = []
    for w0 in worlds:
        if w0 in c:
            continue
        c[w0] = Fr(1)
        comp = {w0}
        stack = [('w', w0)]
        while stack:
            kind, v = stack.pop()
            if kind == 'w':
                for o in obs:
                    if (o, v) in table and o not in lam:
                        lam[o] = table[(o, v)] / c[v]
                        stack.append(('o', o))
            else:
                for w in worlds:
                    if (v, w) in table and w not in c:
                        c[w] = table[(v, w)] / lam[v]
                        comp.add(w)
                        stack.append(('w', w))
        comps.append(comp)
    for (o, w), val in table.items():
        if lam[o] * c[w] != val:
            return None
    return c, lam, comps


def m_table(S):
    return {(o, w): S.m(o, w) for o in S.obs for w in S.W(o)}


def count_table(S):
    return {(o, w): Fr(S.count(o, w)) for o in S.obs for w in S.W(o)}


def policy_coherent(S):
    """Condition (b) of Theorem C."""
    return factorise_table(m_table(S))


def instance_coherent(S):
    """mu(i) = lam(obs(i)) * c(w(i)) for all instances (definition after Theorem E)."""
    cell = {}
    for (w, o, mu) in S.inst:
        if (o, w) in cell and cell[(o, w)] != mu:
            return None
        cell[(o, w)] = mu
    return factorise_table(cell)


def proportional_on_components(c1, c2, comps):
    for comp in comps:
        ws = sorted(comp)
        r = c1[ws[0]] / c2[ws[0]]
        if any(c1[w] / c2[w] != r for w in ws):
            return False
    return True


# --- environments and the two readings -------------------------------------
# An environment gives, for each world w, a function from the tuple of actions
# of the instances of w (in the order of S.inst_in(w)) to the utility level.

def world_utility(S, F, w, assignment):
    """assignment: dict instance index -> action."""
    key = tuple(assignment[i] for i in S.inst_in(w))
    f = F[w]
    return f(key) if callable(f) else f[key]


def policy_assignment(S, pi):
    return {i: pi[o] for i, (_, o, _) in enumerate(S.inst)}


def E_policy(S, F, pi, o, a):
    """E_o(a; pi) of Section 3.1 (policy reading)."""
    pi2 = dict(pi)
    pi2[o] = a
    ass = policy_assignment(S, pi2)
    post = S.posterior(o)
    return sum(post[w] * world_utility(S, F, w, ass) for w in post)


def stable_policy(S, F, pi, actions):
    for o in S.obs:
        cur = E_policy(S, F, pi, o, pi[o])
        for a in actions:
            if E_policy(S, F, pi, o, a) > cur:
                return False
    return True


def all_policies(S, actions):
    for combo in product(actions, repeat=len(S.obs)):
        yield dict(zip(S.obs, combo))


# --- random structures ------------------------------------------------------

def random_structure(rng, coherent=None, max_w=4, max_o=4, max_per_cell=2):
    """Random structure with 2..max_w worlds and 2..max_o observations.
    coherent=True: masses m_o(w) = lam(o) c(w), split at random among instances.
    coherent=False/None: random weights."""
    nW = rng.randint(2, max_w)
    nO = rng.randint(2, max_o)
    obs = ['o%d' % j for j in range(nO)]
    while True:
        counts = {(o, w): rng.choice([0, 0, 1, 1, 2][:max_per_cell + 3]) for o in obs for w in range(nW)}
        if all(any(counts[(o, w)] for o in obs) for w in range(nW)) and \
           all(any(counts[(o, w)] for w in range(nW)) for o in obs):
            break
    inst = []
    if coherent:
        c = [Fr(rng.randint(1, 6), rng.randint(1, 4)) for _ in range(nW)]
        lam = {o: Fr(rng.randint(1, 6), rng.randint(1, 4)) for o in obs}
    for o in obs:
        for w in range(nW):
            n = counts[(o, w)]
            if n == 0:
                continue
            if coherent:
                total = lam[o] * c[w]
                parts = [Fr(rng.randint(1, 5)) for _ in range(n)]
                s = sum(parts)
                for p in parts:
                    inst.append((w, o, total * p / s))
            else:
                for _ in range(n):
                    inst.append((w, o, Fr(rng.randint(1, 6), rng.randint(1, 4))))
    return Structure(nW, inst)
