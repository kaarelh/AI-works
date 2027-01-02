"""Exact checks of finite identities in the rank arguments."""
from fractions import Fraction as F
from itertools import product, combinations
from math import prod


def dot(u, x):
    return sum(v*w for v, w in zip(u, x))


def rank(rows):
    rows = [list(map(F, row)) for row in rows]
    h = 0
    for col in range(len(rows[0])):
        j = next((j for j in range(h, len(rows)) if rows[j][col]), None)
        if j is None:
            continue
        rows[h], rows[j] = rows[j], rows[h]
        for j in range(h+1, len(rows)):
            c = rows[j][col]/rows[h][col]
            rows[j] = [a-c*b for a, b in zip(rows[j], rows[h])]
        h += 1
    return h


def projection(rows, n):
    labels = tuple(product((-1, 1), repeat=n))
    return [[sum(prod(x[j] for j in I)*row for x, row in zip(labels, col))
             for col in rows] for k in (5, 7)
            for I in combinations(range(n), k)]


# Check the exponential identity after clearing denominators on a toy cube.
weights = ((1, -2, 0), (3, 2, 1), (-1, 1, -2))
b = (2, 1, -3)
a = (-1, 5, 2)
U = ((1, 0, 3), (-1, 2, 1), (7, -2, 2))
v = (2, -1, 0)
for x in product((-1, 1), repeat=3):
    expw = [F(4)**dot(w, x) for w in weights]
    phi = [(r-1)/(r+1) for r in expw]
    D = prod(1+(r+1/r)/2 for r in expw)
    lhs = D*(sum(c*t + r*dot(u, x)*(1-t*t)
                 for c, r, u, t in zip(b, a, U, phi))-dot(v, x))
    rhs = F()
    for alpha in product((-1, 0, 1), repeat=3):
        zero = [j for j, s in enumerate(alpha) if s == 0]
        E = prod(z**c for z, c in zip(expw, alpha))
        rhs += E/F(2)**(3-len(zero)) * (
            dot(alpha, b) + 2*sum(a[j]*dot(U[j], x) for j in zero)
            - dot(v, x))
    assert lhs == rhs
print("Clearing denominators: all 8 patterns passed.")

# Project a symmetric seven-bit neuron and its derivatives, including one
# external derivative, on the levels five and seven of the eight-bit cube.
cols = [[] for _ in range(9)]
for x in product((-1, 1), repeat=8):
    t = F(4)**sum(x[:7])
    y = (t-1)/(t+1)
    cols[0].append(y)
    for j in range(8):
        cols[j+1].append(x[j]*(1-y*y))
r = rank(projection(cols, 8))
print("High Fourier tangent rank at seven weights log(2), one zero:", r)
assert r == 9
for n in range(4, 10):
    assert rank([[int(i in I) for i in range(n)]
                 for I in combinations(range(n), 3)]) == n
print("Triple incidence matrices on 4 through 9 coordinates have full column rank.")
print("Passed.")
