"""Exact identity on one block and the cubic/quintic variance split."""
from itertools import product, combinations
from fractions import Fraction
from math import gcd, prod

vals = []
for X in product((-1, 1), repeat=5):
    s = sum(X)
    q = Fraction(4)**s
    v = (q-1)/(q+1)
    g = -289*sum(prod(t) for t in combinations(X, 3)) + 531*prod(X)
    assert 106600*v == 34017*s + 27*g
    vals.append((X, g))
assert all(sum(g*x[i] for x, g in vals) == 0 for i in range(5))
variance = sum(g*g for x, g in vals)//32
assert variance == 10*289**2 + 531**2
support = sorted({g for x, g in vals})
print("support", support)
print("lattice span", gcd(*(v-support[0] for v in support)))
print("variance", variance, "quintic share", round(531**2/variance, 6))
