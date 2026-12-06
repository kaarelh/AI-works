"""Referee check of the sketch in Section 3.4 (policy reading), on random sequential worlds.

A world is a finite decision tree.  Every inner node is an instance with an observation;
which later instances exist depends on the actions of earlier ones.  Observations can repeat
along a path (absent-mindedness) and across worlds.  Under a policy pi the world follows one
path; its instances are the inner nodes on the path; its utility is the leaf's value.

Claims checked:
 (i)  whether o occurs in w under pi[o->a] does not depend on a;
 (ii) with the belief 'c(w) on the worlds where o occurs under pi, normalised',
      E_o(a;pi) - E_o(a';pi) = (V_c(pi[o->a]) - V_c(pi[o->a'])) / sum of c over those worlds.
Also: the NUMBER of instances with observation o in w can depend on the action on o
(so N_o(w) is policy-dependent, as the section says), and the claim does not need it.
"""
import random
from fractions import Fraction as Fr

rng = random.Random(34)
ACTIONS = ['a', 'b']
OBS = ['o0', 'o1', 'o2']


def random_tree(depth):
    if depth == 0 or rng.random() < 0.25:
        return ('leaf', Fr(rng.randint(-10, 10), 10))
    return ('node', rng.choice(OBS), {act: random_tree(depth - 1) for act in ACTIONS})


def run(tree, pi):
    """returns (list of observations of the instances met, utility)."""
    seen = []
    while tree[0] == 'node':
        seen.append(tree[1])
        tree = tree[2][pi[tree[1]]]
    return seen, tree[1]


def main():
    n = 0
    count_dep = 0
    for trial in range(2000):
        nW = rng.randint(1, 4)
        worlds = [random_tree(4) for _ in range(nW)]
        c = [Fr(rng.randint(1, 9), rng.randint(1, 5)) for _ in range(nW)]
        pi = {o: rng.choice(ACTIONS) for o in OBS}
        for o in OBS:
            res = {}
            for a in ACTIONS:
                p2 = dict(pi); p2[o] = a
                res[a] = [run(t, p2) for t in worlds]
            occ = {a: [o in seen for (seen, _) in res[a]] for a in ACTIONS}
            assert occ['a'] == occ['b']                                   # (i)
            if any(res['a'][w][0].count(o) != res['b'][w][0].count(o) for w in range(nW)):
                count_dep += 1
            Wo = [w for w in range(nW) if occ['a'][w]]
            if not Wo:
                continue
            tot = sum(c[w] for w in Wo)
            E = {a: sum(c[w] / tot * res[a][w][1] for w in Wo) for a in ACTIONS}
            V = {a: sum(c[w] * res[a][w][1] for w in range(nW)) for a in ACTIONS}
            assert E['a'] - E['b'] == (V['a'] - V['b']) / tot              # (ii)
            n += 1
    print('Section 3.4, policy reading: %d (worlds, policy, observation) cases on random decision trees;' % n)
    print('  occurrence of o never depends on the action on o; E-difference = V_c-difference / sum c: exact.')
    print('  (in %d cases the number of instances with observation o did depend on the action on o)' % count_dep)


if __name__ == '__main__':
    main()
