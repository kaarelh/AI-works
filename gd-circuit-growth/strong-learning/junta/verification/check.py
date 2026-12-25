"""Exact finite checks for the Boolean and eigenvalue calculations."""
from fractions import Fraction as F
from itertools import combinations, product
from math import comb, factorial


def cube(d):
    return list(product((-1, 1), repeat=d))


def character(x, mask):
    y = 1
    for i, u in enumerate(x):
        if mask >> i & 1:
            y *= u
    return y


def spectrum(values, d):
    x = cube(d)
    return [sum(F(a * character(v, mask), len(x)) for v, a in zip(x, values))
            for mask in range(1 << d)]


def all_three_bit_rules():
    d = 3
    x = cube(d)
    for labels in product((-1,1), repeat=len(x)):
        values = dict(zip(x,labels))
        a = spectrum(labels, d)
        odd = [u[-1] * values[tuple(t*u[-1] for t in u[:-1])]
               for u in cube(d+1)]
        b = spectrum(odd, d+1)
        for mask, v in enumerate(a):
            j = mask.bit_count()
            i = mask if j % 2 else mask + (1 << d)
            assert b[i] == v and b[i^(1 << d)] == 0
        influences = []
        for i in range(d):
            p = F(sum(values[x0] != values[x0[:i]+(-x0[i],)+x0[i+1:]]
                      for x0 in x),len(x))
            assert p == sum(z*z for mask,z in enumerate(a) if mask >> i & 1)
            influences.append(p)
        assert sum(influences) == sum(mask.bit_count()*z*z for mask,z in enumerate(a))
    print('odd extension and influence identities exact on all 256 rules on three bits')


def coordinate_walk():
    for d in range(2,8):
        walk = [F(1)] + [F(0)]*((1 << d)-1)
        for t in range(2*d+1):
            v = [F(sum(x),d)**t for x in cube(d)]
            assert spectrum(v, d) == walk
            if t <= d:
                assert walk[(1<<t)-1] == F(factorial(t),d**t)
            walk = [sum(walk[mask^(1<<i)] for i in range(d))/d
                    for mask in range(1<<d)]
    print('coordinate walk and leading monomial eigenvalues exact through dimension 7')


def rare_and():
    # The label differs from -1 only if all r relevant bits are positive.
    for r in (12, 24, 48):
        rho = F(1,2**r)
        high = 4*rho*rho*sum(comb(r,i) for i in range(r//4+1,r+1))
        assert high >= 3*rho
    print('AND exception bound checked at 12, 24 and 48 relevant bits')


all_three_bit_rules()
coordinate_walk()
rare_and()
