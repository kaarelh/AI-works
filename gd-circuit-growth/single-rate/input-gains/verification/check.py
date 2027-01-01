"""Exact checks of gain separation and the sign encoding, using Python 3.9+."""

from collections import defaultdict
from itertools import combinations, product
from math import gcd, prod


def cycle_rule(x):
    s = 1 if sum(x) > 0 else -1
    minority = [i for i in range(7) if x[i] != s]
    kind = min(tuple(sorted((i + j) % 7 for i in minority)) for j in range(7))
    if not kind:
        return s
    if len(kind) == 1:
        return 1
    if len(kind) == 2:
        return -1
    if kind == (0, 1, 2):
        return -s
    if kind == (0, 1, 3):
        return -1
    return 1


def ray(v):
    g = gcd(*v)
    return tuple(a // g for a in v) if g else None


def check(arity, label, k):
    bits = range(arity)
    cube = list(product((-1, 1), repeat=arity))
    level = {}
    for l in range(k+1):
        for s in combinations(bits, l):
            a = sum(label(x)*prod(x[i] for i in s) for x in cube)
            if a:
                assert l == k
                level[frozenset(s)] = a
    assert level
    marked = sorted(set.union(*map(set, level)))
    rows = [frozenset(s) for s in combinations(bits, k-1)]
    plain_groups = defaultdict(set)
    perturbed_groups = defaultdict(set)
    encoded = defaultdict(set)
    by_projection = defaultdict(set)
    for x in cube:
        def projection(a):
            return tuple(sum(a[i]*x[i]*level.get(s | {i}, 0)
                             for i in bits if i not in s) for s in rows)
        p = projection([1]*arity)
        plain_groups[ray(p)].add(label(x))
        q = projection([10**10+2**i for i in bits])
        assert ray(q) is not None
        perturbed_groups[ray(q)].add(tuple(x[i] for i in marked))
        by_projection[p].add(label(x))
        for sign in (-1, 1):
            new = p + tuple(sign*c for c in level.values())
            encoded[ray(new)].add((p, sign))
    if k >= 2:
        assert all(len(g) == 1 for g in perturbed_groups.values())
        assert len(perturbed_groups) == 2**len(marked)
    assert all(len(g) == 1 for g in encoded.values())
    assert len(encoded) == 2*len(by_projection)
    print(label.__name__, "least degree", k, "marked bits", marked)
    print("  Equal-gain rays including zero:", len(plain_groups))
    print("  A zero is present:", None in plain_groups)
    print("  Distinct directions with squared gains 1 + 2^i/10^10:",
          len(perturbed_groups))
    print("  Equal-gain directions with a sign encoding:", len(encoded))


def hidden_rule(x):
    return 1 if x[0]*x[1] + x[2]*x[3] + prod(x[4:8]) > 0 else -1


def majority(x):
    return 1 if sum(x) > 0 else -1


def encoded_majority(x):
    return x[-1]*majority(x[:-1])


check(7, cycle_rule, 2)
check(8, hidden_rule, 2)
check(5, majority, 1)
check(6, encoded_majority, 2)
