"""Finite illustrations for the sparse-sums paper. Standard library only."""
from collections import Counter
from fractions import Fraction
from itertools import combinations, product
from math import prod


def cube(n):
    return product((-1, 1), repeat=n)


def character(x, block):
    return prod(x[i - 1] for i in block)


def lines_check():
    universe = set(range(1, 8))
    lines = [frozenset(map(int, code)) for code in
             ("123", "145", "246", "356", "167", "257", "347")]
    assert all(len(a & b) == 1 for a, b in combinations(lines, 2))
    complements = {frozenset(universe - line) for line in lines} | {frozenset()}
    assert all((a ^ b) in complements for a in complements for b in complements)
    print("Seven lines and their complements verified.")

    # Enumerate the balanced Boolean outputs on the eight possible profiles
    # of the seven complement characters. Transform back onto line parities.
    profiles = sorted({tuple(character(x, universe - line) for line in lines)
                       for x in cube(7)})
    assert len(profiles) == 8
    counts = Counter()
    for plus in combinations(range(8), 4):
        values = tuple(1 if i in plus else -1 for i in range(8))
        coeff = [Fraction(sum(v * z[i] for v, z in zip(values, profiles)), 8)
                 for i in range(7)]
        assert all(sum(c * t for c, t in zip(coeff, z)) == v
                   for v, z in zip(values, profiles))
        active = [line for line, c in zip(lines, coeff) if c]
        counts[len(active)] += 1
        if len(active) == 1:
            assert sum(map(abs, coeff)) == 1
        else:
            assert len(active) == 4
            assert all(abs(c) == Fraction(1, 2) for c in coeff if c)
            assert prod(c for c in coeff if c) == Fraction(-1, 16)
            assert len({a & b for a, b in combinations(active, 2)}) == 6
    assert counts == {1: 14, 4: 56}
    print("Exact balanced profiles:", dict(sorted(counts.items())),
          "(number of active triples -> count)")

    def tanh(k):
        # tanh(k * log 2), exactly
        p = Fraction(4) ** k
        return (p - 1) / (p + 1)

    linear = (tanh(3) + tanh(1)) / 4
    cubic = (tanh(3) - 3 * tanh(1)) / 4
    signs = (1, 1, 1, -1)
    for x in cube(6):
        sums = [sum(x[i - 1] for i in line) for line in lines[:4]]
        fitted = sum(s * (tanh(k) - linear * k)
                     for s, k in zip(signs, sums)) / (2 * cubic)
        target = Fraction(sum(s * character(x, line)
                              for s, line in zip(signs, lines)), 2)
        assert fitted == target and abs(fitted) == 1
    print("Exact four-tanh realization verified, cubic coefficient", cubic)


def sharpness_check():
    for k in range(2, 8):
        p = Fraction(1, 2 ** k)
        theory = 4 * (1 - p) ** 2 * (p - (k + 1) * p ** 2)
        err = 0
        cond = Counter()
        for x in cube(2 * k + 1):
            first, second = x[1:k+1], x[k+1:]
            y = x[0] * (-1 if (all(t == x[0] for t in first) or
                               all(t == x[0] for t in second)) else 1)
            pred = sum(1 if (k - 1) * x[0] > sum(block) else -1
                       for block in (first, second)) - x[0]
            err += (pred - y) ** 2
            cond[x[:k+1]] += y
        assert Fraction(err, 2 ** (2 * k + 1)) == 4 * p ** 2
        coeff = [sum(v * x[i] for x, v in cond.items()) * p * p / 2
                 for i in range(k + 1)]
        nonlinear = sum(v ** 2 for v in cond.values()) * p ** 3 / 2
        nonlinear -= sum(c ** 2 for c in coeff)
        assert nonlinear == theory
    print("Sharpness example checked on all inputs for k = 2 through 7.")


if __name__ == "__main__":
    lines_check()
    sharpness_check()
