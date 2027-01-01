"""Finite exact checks for the margin and Gaussian-noise arguments."""

from collections import defaultdict
from fractions import Fraction
from itertools import combinations, product
from math import prod


d = 7
cube = list(product((-1, 1), repeat=d))
levels = [[frozenset(s) for s in combinations(range(d), r)] for r in range(d + 1)]


def character(s, x):
    return prod(x[i] for i in s)


def score(x):
    return x[0] * (x[1] * x[2] + x[3] * x[4] + x[5] * x[6])


def label(x):
    return 1 if score(x) > 0 else -1


def expectation(f):
    return Fraction(sum(f(x) for x in cube), len(cube))


assert min(label(x) * score(x) for x in cube) == 1
assert expectation(lambda x: score(x) ** 2) == 3
spectrum = [
    sum(expectation(lambda x: label(x) * character(s, x)) ** 2 for s in sets)
    for sets in levels
]
assert spectrum == [0, 0, 0, Fraction(3, 4), 0, 0, 0, Fraction(1, 4)]
print("Seven-bit example, nonzero squared weights:")
print([(i, str(v)) for i, v in enumerate(spectrum) if v])


def coeff(r):
    return {s: (17 * i + 7 * r) % 23 - 11 for i, s in enumerate(levels[r])}


def derivative(a, j, x):
    return sum(v * character(s - {j}, x) for s, v in a.items() if j in s)


# Check the common-index contraction formula for products of cube derivatives.
a = coeff(3)
for q in range(d + 1):
    b = coeff(q)
    direct = {
        x: sum(derivative(a, j, x) * derivative(b, j, x) for j in range(d))
        for x in cube
    }
    common = defaultdict(int)
    for r in range(1, min(q, 3) + 1):
        for i in levels[3 - r]:
            for j in levels[q - r]:
                if i & j:
                    continue
                common[i | j] += r * sum(
                    a[i | u] * b[j | u] for u in levels[r] if not u & (i | j)
                )
    assert all(direct[x] == sum(v * character(s, x) for s, v in common.items())
               for x in cube)
    expect = 3 * sum(v * b.get(s, 0) for s, v in a.items())
    assert expectation(direct.get) == expect
print("Derivative contractions checked exactly against every level from 0 to 7.")


# The cube integration-by-parts step works with any test.
def test(x):
    return label(x) * (score(x) + 2) * (1 + x[5])


def bit_difference(f, x, j):
    return Fraction(f(x[:j] + (1,) + x[j + 1:]) - f(x[:j] + (-1,) + x[j + 1:]), 2)


lhs = 3 * expectation(lambda x: test(x) * sum(v * character(s, x) for s, v in a.items()))
rhs = expectation(lambda x: sum(derivative(a, j, x) * bit_difference(test, x, j)
                                for j in range(d)))
assert lhs == rhs and lhs != 0
print("Integration by parts, both sides:", lhs)

for beta in (Fraction(1, 12), Fraction(1, 4), Fraction(2, 5)):
    print("beta = %s, margin and squared-error powers: %s, %s" %
          (beta, 6 * beta, 14 * beta))
