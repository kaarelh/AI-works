"""Finite algebra checks for sections 5 and 6. Run with Python 3.9+."""
from collections import defaultdict
from fractions import Fraction as F
from itertools import product
from math import comb, cosh, isclose, prod, sqrt
from random import Random


def cube(d):
    return list(product((-1, 1), repeat=d))


def overlap_law(k, d):
    """Law of Z.Z' for independent draws from S=1."""
    high = (k + 1) // 2
    low = k - high
    n = d - k
    counts = defaultdict(int)
    for i in range(low + 1):
        for h in range(n + 1):
            counts[d - 4 * i - 2 * h] += (
                comb(high, i) * comb(low, i) * comb(n, h)
            )
    den = comb(k, high) * (2 ** n)
    assert sum(counts.values()) == den
    return {v: F(c, den) for v, c in counts.items()}


def moments(k, d):
    law = overlap_law(k, d)
    den = d - F(1, k)
    out = [sum(p * ((a - F(1, k)) / den) ** r
               for a, p in law.items()) for r in range(9)]
    assert out[0] == 1 and out[1] == 0
    assert min(out) >= 0
    return out


def shell(k):
    level = [z for z in cube(k) if sum(z) == 1]
    for r in range(k + 1):
        measured = F(sum(prod(z[:r]) for z in level), len(level))
        theory = F((-1) ** (r // 2) * comb(k // 2, r // 2), comb(k, r))
        assert measured == theory
    y = level[0]
    observed = defaultdict(int)
    for z in level:
        observed[sum(i * j for i, j in zip(y, z))] += F(1, len(level))
    assert observed == overlap_law(k, k)


def profiles(k):
    levels = list(range(-k, k + 1, 2))
    thresholds = [s - 1 for s in levels[1:]]
    for r in levels:
        if r < 0:
            continue

        def z(s):
            return int(s == r) - int(s == -r)

        beta = [F(z(s) - z(s - 2), 2) for s in levels[1:]]
        for s in levels:
            output = sum(b if s > t else -b for b, t in zip(beta, thresholds))
            assert output == z(s)


def gradient(k, d):
    rng = Random(713 * d + k)
    points = cube(d)
    p = sum(abs(sum(x[:k])) == 1 for x in points) / len(points)
    shell = [z for z in points if sum(z[:k]) == 1]
    kappa = (-1) ** (k // 2)

    def dot(x, y):
        return sum(a * b for a, b in zip(x, y))

    w = [rng.gauss(0, 1) for _ in range(d)]
    b = rng.gauss(0, 1)

    def gate(x):
        return 1 / cosh(b + dot(w, x) / sqrt(d)) ** 2

    def chi(x):
        return prod(x[:k])

    def f(x):
        return -chi(x) if abs(sum(x[:k])) == 1 else chi(x)

    def vector(label):
        result = [0.0 for _ in range(d + 1)]
        for x in points:
            val = label(x) * gate(x) / len(points)
            for i in range(d):
                result[i] += val * x[i] / sqrt(d)
            result[-1] += val
        return result

    odd = 0.0
    even = 0.0
    perp = [0.0 for _ in range(d)]
    for z in shell:
        positive = gate(z)
        negative = gate(tuple(-a for a in z))
        avg = (positive + negative) / (2 * len(shell))
        even += avg
        odd += (positive - negative) / (2 * len(shell))
        for i in range(d):
            perp[i] += (z[i] - int(i < k) / k) * avg

    grad = vector(f)
    parity_grad = vector(chi)
    for x in points:
        u = [a / sqrt(d) for a in x] + [1]
        expected = dot(parity_grad, u) - 2 * kappa * p * (
            odd + even * sum(x[:k]) / (k * d) + dot(perp, x) / d
        )
        assert isclose(dot(grad, u), expected, abs_tol=1e-12)

    weights = [F(sum(x[:k]) ** 2 - 1, k - 1) for x in points]
    assert sum(weights) == len(points)
    assert sum(a * a for a in weights) == F(3 * k - 1, k - 1) * len(points)
    assert all(a * f(x) == a * chi(x) for a, x in zip(weights, points))


def walk(d):
    """Exact size-chain check of the Walsh eigenvalue upper bounds."""
    row = [F(1)] + [F(0)] * d
    for _ in range(2 * d + 1):
        assert sum(row) == 1
        nxt = [F(0) for _ in row]
        for j, weight in enumerate(row):
            assert weight * 2 ** j <= comb(d, j)
            nxt[j] += weight / 2
            if j > 0:
                nxt[j - 1] += weight * j / (2 * d)
            if j < d:
                nxt[j + 1] += weight * (d - j) / (2 * d)
        row = nxt


if __name__ == "__main__":
    for d in range(1, 25):
        walk(d)
    print("Exact Walsh walk bounds passed for 1 <= d <= 24, 0 <= steps <= 2d.")
    for k in range(3, 14, 2):
        shell(k)
    print("Exact shell moments and overlaps passed for odd 3 <= k <= 13.")
    for k in range(3, 32, 2):
        profiles(k)
    print("Exact odd profile reconstruction passed for odd 3 <= k <= 31.")
    for k in range(3, 10, 2):
        for d in (k, k + 2):
            gradient(k, d)
    print("Gradient and weight identities passed for odd 3 <= k <= 9, d=k and d=k+2.")
    pairs = [(k, d) for k in range(3, 32, 2) for d in (k, k + 1, 2 * k, 4 * k)]
    values = [(d, moments(k, d)) for k, d in pairs]
    for order, power in [(3, 3), (5, 4)]:
        largest = max(row[order] * d ** power for d, row in values)
        print(f"Max d^{power} E[rho^{order}] over {len(pairs)} (k,d) pairs: {float(largest):.6f}")
