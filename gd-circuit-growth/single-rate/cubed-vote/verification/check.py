#!/usr/bin/env python3
"""Finite arithmetic checks for the cubed-vote paper, using the standard library."""
from fractions import Fraction as F
from itertools import product
from math import asin, comb, pi


def choose(n, j):
    return comb(n, j) if 0 <= j <= n else 0


def pivot_probabilities(s):
    """Exact correlations for s light and s heavy votes of weights 1 and 2."""
    assert s % 2 == 1
    # A light vote is pivotal exactly when the remaining score vanishes.
    one = sum(comb(s, h) * choose(s - 1, (3*s - 1 - 4*h)//2)
              for h in range(s + 1))
    # A heavy vote is pivotal when the remaining score is -1 or 1.
    two = sum(comb(s - 1, h) * choose(s, (3*s - 2 - 4*h + t)//2)
              for h in range(s) for t in (-1, 1))
    return F(one, 2**(2*s - 1)), F(two, 2**(2*s - 1))


def brute_force(s):
    counts = [0, 0]
    for x in product((-1, 1), repeat=2*s):
        score = sum(x[:s]) + 2*sum(x[s:])
        assert score != 0
        label = 1 if score > 0 else -1
        counts[0] += label*x[0]
        counts[1] += label*x[s]
    return tuple(F(c, 2**(2*s)) for c in counts)


def trace_check(weights):
    """Evaluate the two leading quadratic trace identities in the Walsh basis.

    Use unnormalized p_g as first-kernel weights. For an arbitrary list
    of singleton coefficients these are algebraic identities, homogeneous
    separately in the leading kernel weights and the label.
    """
    r = len(weights)
    triples = [7 << (3*g) for g in range(r)]
    bits = [1 << i for i in range(3*r)]
    values = []
    for x in product((-1, 1), repeat=r):
        label = 1 if sum(w*u for w, u in zip(weights, x)) >= 0 else -1
        values.append((x, label))
    coeff = {}
    for mask in range(2**r):
        word = sum(triples[g] for g in range(r) if mask >> g & 1)
        total = 0
        for x, label in values:
            for g, u in enumerate(x):
                if mask >> g & 1:
                    label *= u
            total += label
        coeff[word] = F(total, 2**r)
    p = [coeff[g] for g in triples]
    b = [p[i//3]**2 for i in range(3*r)]

    def D(x, y):
        return sum(coeff.get(x ^ i, 0)*coeff.get(y ^ i, 0) for i in bits)

    idx = range(3*r)
    level2 = sum(b[i]*b[j]*D(bits[i] ^ bits[j], bits[i] ^ bits[j])
                 for i, j in product(idx, repeat=2))
    gate = sum(b[i]*p[g]**3*p[h]**3*D(bits[i] ^ triples[g], bits[i] ^ triples[h])
               for i, g, h in product(idx, range(r), range(r)))
    assert level2 == 6*sum(t**6 for t in p)
    assert gate == 3*sum(t**2 for t in p)*sum(t**4 for t in p)**2
    print("Weighted Walsh trace identities passed for weights", weights)


def cosine_squared(d):
    # Weight d on a fraction d^-4 and weight 1 on the rest.
    p = F(1, d**4)
    return (1 - p + p*d**4)**2 / ((1 - p + p*d**2)*(1 - p + p*d**6))


def error(c_squared):
    return 1 - 2*asin(float(c_squared))/pi


if __name__ == "__main__":
    for weights in [(1, 1, 2, 2, 2), (0, 1, 2, 3), (3, -2, 0, 1, 5)]:
        trace_check(weights)
    for size in (1, 3, 5, 7):
        assert brute_force(size) == pivot_probabilities(size)
    print("Brute-force correlations agree with pivotal counts at s = 1, 3, 5, 7.")
    print("Equal-sized groups with s gates of weight 1 and s gates of weight 2")
    print("     s  p_heavy / p_light   (p_heavy / p_light)^3")
    for size in (5, 21, 101, 501, 2001):
        p1, p2 = pivot_probabilities(size)
        print(f"{size:6} {float(p2/p1):18.9f} {float((p2/p1)**3):23.9f}")
    c2 = F((1 + 2**4)**2, (1 + 2**2)*(1 + 2**6))
    assert c2 == F(289, 325)
    print(f"Equal groups, squared cosine {c2}, asymptotic optimal MSE {error(c2):.9f}")
    print("Rare heavy votes (fraction D^-4 of weight D)")
    for d in (2, 5, 10, 100):
        print(f"D={d:3}, asymptotic optimal MSE {error(cosine_squared(d)):.9f}")
