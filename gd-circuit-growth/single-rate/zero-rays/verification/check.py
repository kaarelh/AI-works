"""Exact enumeration of the cyclic example. Python 3.9+ standard library."""

from fractions import Fraction
from itertools import product
from math import gcd

BITS = range(7)


def rule(x):
    majority = 1 if sum(x) > 0 else -1
    minority = [i for i in BITS if x[i] != majority]
    kind = min(tuple(sorted((i + j) % 7 for i in minority)) for j in BITS)
    if not kind:
        return majority
    if len(kind) == 1:
        return 1
    if len(kind) == 2:
        return -1
    if kind == (0, 1, 2):
        return -majority
    if kind == (0, 1, 3):
        return -1
    return 1


def ray(v):
    g = gcd(*v)
    return tuple(a // g for a in v) if g else None


cube = list(product([-1, 1], repeat=7))
size = len(cube)
f = {x: rule(x) for x in cube}
assert sum(f.values()) == 0
assert all(sum(y * x[i] for x, y in f.items()) == 0 for i in BITS)
B = [[sum(y * x[i] * x[j] for x, y in f.items()) for j in BITS] for i in BITS]
for i in BITS:
    for j in BITS:
        assert B[i][j] == [0, -8, 0, 8][min(abs(i - j), 7 - abs(i - j))]
groups = {}
for x in cube:
    p = [sum(B[i][j] * x[j] for j in BITS) for i in BITS]
    groups.setdefault(ray(p), []).append(x)
ties = groups[None]
assert ties == [(-1,) * 7, (1,) * 7] and sum(f[x] for x in ties) == 0
assert all(len(g) == 1 for p, g in groups.items() if p)
beta = [Fraction(sum(f[x] * x[i] for x in ties), size) for i in BITS]
assert beta == [Fraction(1, 64)] * 7
rho = Fraction(sum(y * (1 if sum(x) > 0 else -1) for x, y in f.items()), size)
assert rho == Fraction(-3, 32)
loss = 1 - sum(Fraction(sum(f[x] for x in g) ** 2, size * len(g))
               for g in groups.values())
assert loss == Fraction(1, 64)
print("Least Fourier degree 2. First row of the pair matrix times 128:", B[0])
print("Number of nonzero rays:", len(groups) - 1)
print("Tied inputs:", ties)
print("Every beta entry:", beta[0])
print("Correlation with the vote:", rho)
print("Best squared loss given the ray or tie:", loss)
