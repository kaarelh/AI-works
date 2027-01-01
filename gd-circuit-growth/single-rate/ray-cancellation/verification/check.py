"""Exact check for the completely balanced directions example.

The five independent triple parities can be enumerated by one uniform
integer in [1,32]. Separately check that every one or two signs in a
given triple are independent of its product.
"""

from collections import Counter
from fractions import Fraction
from itertools import combinations, product
from math import gcd, prod

signs = (-1, 1)
for degree in (1, 2):
    for indices in combinations(range(3), degree):
        counts = Counter((tuple(x[i] for i in indices), prod(x))
                         for x in product(signs, repeat=3))
        assert len(counts) == 2 ** (degree + 1)
        assert set(counts.values()) == {2 ** (2 - degree)}


def rule(x, j):
    y, z = sum(x[:3]), sum(x[3:])
    offset = {(1, 1): 1, (3, 3): -9}.get((abs(y), abs(z)), 0)
    threshold = 16 + (1 if y*z > 0 else -1) * offset
    return 1 if j <= threshold else -1


table = [(x, rule(x, j)) for x in product(signs, repeat=6)
         for j in range(1, 33)]
n = len(table)
assert sum(f for x, f in table) == 0
assert all(sum(f*x[i] for x, f in table) == 0 for i in range(6))
B = [[sum(f*x[i]*x[j] for x, f in table)
      for j in range(6)] for i in range(6)]
for i in range(6):
    for j in range(6):
        assert Fraction(B[i][j], n) == (0 if i//3 == j//3 else Fraction(-1, 32))

mass_rays = Counter()
mass_points = Counter()
for x, f in table:
    p = tuple(sum(row[j]*x[j] for j in range(6)) for row in B)
    g = gcd(*p)
    assert g > 0
    ray = tuple(v//g for v in p)
    mass_rays[ray] += f
    mass_points[ray, g] += f
assert set(mass_rays.values()) == {0}
active = {p for (p, length), mass in mass_points.items() if mass}
assert len(active) == 4
assert set(mass_points.values()) == {-18, 0, 18}
print("Number of reduced input states:", n)
print("Cross coefficient:", Fraction(B[0][3], n))
print("Nonzero directions:", len(mass_rays))
print("Signed counts on each direction:", sorted(set(mass_rays.values())))
print("Directions with nonzero signed counts at some length:", len(active))
print("Signed counts at exact vectors:", sorted(set(mass_points.values())))
