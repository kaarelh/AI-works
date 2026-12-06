"""Second-pass referee: a small exact library for Section 3 of preferences.md.

Written from the definitions in the note, not from code/local_guys.py or from the
first referee's reflib.py.  Everything is fractions.Fraction.

A structure is a list of instances (world, observation, weight).  The utility of a
world is a function of the tuple of actions of its instances, in list order.
"""
from fractions import Fraction as Fr
import itertools


class St:
    def __init__(self, inst):
        self.inst = list(inst)
        self.worlds = sorted({w for w, _, _ in self.inst}, key=str)
        self.obs = sorted({o for _, o, _ in self.inst}, key=str)

    def ids(self, w=None, o=None):
        return [i for i, (ww, oo, _) in enumerate(self.inst)
                if (w is None or ww == w) and (o is None or oo == o)]

    def mu(self, i):
        return self.inst[i][2]

    def m(self):
        out = {}
        for w, o, x in self.inst:
            out[(o, w)] = out.get((o, w), Fr(0)) + x
        return out

    def counts(self):
        out = {}
        for w, o, _ in self.inst:
            out[(o, w)] = out.get((o, w), 0) + 1
        return out


def factorise(table):
    """table: dict (o, w) -> positive number on the edges of G.  Returns (c, lam)
    with table[o, w] == lam[o] * c[w] on every edge, or None.  c is 1 at the first
    world reached in each component."""
    c, lam = {}, {}
    edges = list(table)
    changed = True
    while len(c) < len({w for _, w in edges}):
        root = next(w for _, w in edges if w not in c)
        c[root] = Fr(1)
        changed = True
        while changed:
            changed = False
            for (o, w) in edges:
                if w in c and o not in lam:
                    lam[o] = table[(o, w)] / c[w]
                    changed = True
                if o in lam and w not in c:
                    c[w] = table[(o, w)] / lam[o]
                    changed = True
    if all(table[(o, w)] == lam[o] * c[w] for (o, w) in edges):
        return c, lam
    return None


def policy_coherent(S):
    """Theorem C(b): the masses m_o(w) factorise."""
    return factorise(S.m())


def instance_coherent(S):
    """mu(i) = lam(obs i) * c(world i): equal weights inside each (o, w), and they factorise."""
    per = {}
    for w, o, x in S.inst:
        if per.setdefault((o, w), x) != x:
            return None
    return factorise(per)


def instance_coherent_with(S, c):
    """mu(i) / c(world of i) is the same for all instances with one observation."""
    for o in S.obs:
        if len({S.mu(i) / c[S.inst[i][0]] for i in S.ids(o=o)}) != 1:
            return False
    return True


# ---- behavioural policies (Section 3.3) -------------------------------------

def expect_world(S, util, w, dist_of):
    """E[U_w] when instance i of w draws its action from dist_of(i) (dict action -> prob)."""
    ids = S.ids(w=w)
    acts_sets = [sorted(dist_of(i)) for i in ids]
    tot = Fr(0)
    for acts in itertools.product(*acts_sets):
        p = Fr(1)
        for i, a in zip(ids, acts):
            p *= dist_of(i)[a]
        if p:
            tot += p * util[w](acts)
    return tot


def V_c(S, util, c, beta):
    return sum(c[w] * expect_world(S, util, w, lambda i: beta[S.inst[i][1]]) for w in S.worlds)


def C_o(S, util, o, a, beta):
    """C_o(a; beta) of Section 3.3; a = None gives C_o(beta; beta)."""
    ids = S.ids(o=o)
    tot = sum(S.mu(i) for i in ids)
    val = Fr(0)
    for i in ids:
        def dist(j, i=i):
            if j == i and a is not None:
                return {a: Fr(1)}
            return beta[S.inst[j][1]]
        val += S.mu(i) / tot * expect_world(S, util, S.inst[i][0], dist)
    return val


def set_partitions(items):
    if not items:
        yield []
        return
    first, rest = items[0], items[1:]
    for p in set_partitions(rest):
        for j in range(len(p)):
            yield p[:j] + [[first] + p[j]] + p[j + 1:]
        yield [[first]] + p
