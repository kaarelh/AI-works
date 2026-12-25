"""Finite shortest-schedule dual and exact Legendre generator calculations."""
from fractions import Fraction as F
from itertools import product, permutations
from math import prod


def check_schedule():
    # Two saturating counters must both be put in their goal states.
    # Advancing one may undo progress on the other.
    states = list(product(range(6), repeat=2))
    target = (5, 5)
    def succ(x):
        a, b = x
        yield min(5, a+1), b
        yield max(0, a-1), min(5, b+1)
        yield min(5, a+1), max(0, b-1)

    d = {target: 0}
    for l in range(1, len(states)):
        old = dict(d)
        for x in states:
            if x not in old and any(y in old for y in succ(x)):
                d[x] = l
    assert len(d) == len(states)
    t = d[(0, 0)]
    v = {x: min(F(1), F(d[x], t)) for x in states}
    gap = max(v[x]-v[y] for x in states for y in succ(x))
    assert v[target] == 0 and v[(0, 0)] == 1 and gap == F(1, t)
    print('joint finite-state budget', t, 'barrier drop', gap)


def check_polynomials():
    # Unnormalized Legendre polynomials, exact rational arithmetic.
    polys = [[F(1)], [F(0), F(1)]]
    for k in range(1, 10):
        a, b = [F(0)]+polys[k], polys[k-1]+[F(0)]*2
        polys.append([((2*k+1)*u-k*v)/(k+1) for u, v in zip(a,b)])

    def m(n):
        return F(1, n+1) if n % 2 == 0 else F(0)
    for i, p in enumerate(polys):
        for j, q in enumerate(polys):
            value = sum(a*b*r*s*(m(r+s-2)-m(r+s))
                        for r,a in enumerate(p) if r
                        for s,b in enumerate(q) if s)
            assert value == (F(i*(i+1), 2*i+1) if i == j else 0)
    print('weighted Legendre derivative Gram exact through degree 10')


def check_permutations():
    # Two row lists with matching moments through degree three.
    u, v = [0, 3, 5, 6, 9, 10, 12, 15], [1, 2, 4, 7, 8, 11, 13, 14]
    for powers in product(range(4), repeat=3):
        if sum(powers) > 3:
            continue
        def statistic(rows):
            return sum(prod(a**b for a,b in zip(values,powers))
                       for values in permutations(rows,3))
        assert statistic(u) == statistic(v)
    print('permuted mixed moments agree through order 3')


check_schedule()
check_polynomials()
check_permutations()
