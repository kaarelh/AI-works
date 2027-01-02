"""Exact ranks in the angular test on signs and Gaussian coordinates."""
from fractions import Fraction as F
from itertools import combinations, combinations_with_replacement
from math import prod


def rank(cols):
    pivots = {}
    for vector in cols:
        v = list(map(F, vector))
        for i in range(len(v)):
            if v[i] == 0:
                continue
            if i in pivots:
                v = [a - v[i] * b for a, b in zip(v, pivots[i])]
            else:
                pivots[i] = [a / v[i] for a in v]
                break
    return len(pivots)


def columns(p, q, k, z):
    for l in range(min(k, p) + 1):
        for s in combinations(range(p), l):
            for g in combinations_with_replacement(range(p, p+q), k-l):
                ind = s + g
                col = [0] * (p+q)
                for i, j in enumerate(ind):
                    col[j] += prod(z[u] for u in ind[:i] + ind[i+1:])
                yield col


for k in (3, 5, 7, 9):
    cases = 0
    for p, q in [(k+2, 0), (k+1, 1), (k-1, 2), (0, 3)]:
        for s in range(p+1):
            for g in range(q+1):
                if not (s > k or g):
                    continue
                z = [i-2*p for i in range(s)]+[0]*(p-s)+[3]*g+[0]*(q-g)
                assert rank(columns(p, q, k, z)) == p + q
                cases += 1
    print("degree", k, "full gradient rank in", cases, "support examples")
