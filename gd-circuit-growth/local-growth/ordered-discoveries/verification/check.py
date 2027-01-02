"""Finite identities and an exact example of the ordering coefficients."""
from fractions import Fraction as F
from itertools import combinations, permutations, product
from math import prod


def symmetric(xs, k):
    return sum(prod(ys) for ys in combinations(xs, k))


states = tuple(product((-1, 1), repeat=5))


def mean(function):
    return sum(map(function, states), F(0)) / len(states)


def teacher(xs):
    t = F(4)**sum(xs)
    return (t-1)/(t+1)


def tangent(xs):
    return 1 - teacher(xs)**2


d2, d4 = [mean(lambda x: prod(x[:k])*tangent(x)) for k in (2, 4)]
a = -d2/d4
beta = -mean(lambda x: teacher(x)*prod(x[:3]))
assert d4 == F(12230514, 177555625)
print("Second and fourth derivative Walsh coefficients:", d2, d4)
print("Correction coefficient:", a)
print("Negative third teacher coefficient:", beta)
assert beta > 0


def correction(xs):
    return F(1, 2)*symmetric(xs, 2) + a*symmetric(xs, 4)


assert mean(correction) == 0
assert mean(lambda x: correction(x)*tangent(x)) == 0
assert mean(lambda x: x[0]*x[1]*correction(x)) == F(1, 2)
for x in states:
    assert correction(x) == correction([-z for z in x])

strengths = (F(1, 6), F(1, 8), F(1, 64))
for order in permutations(range(3)):
    links = [0]*3
    for rank, j in enumerate(order):
        links[j] = (3-rank)/strengths[j]
    eta = [2*beta*strengths[j]*links[j] for j in order]
    assert eta[0] > eta[1] > eta[2] > 0
    print("Order", tuple(j+1 for j in order), "uses links", *links)
print("Passed.")
