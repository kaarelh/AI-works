"""Finite checks for reuse-degrees. Python 3.10 and NumPy.

These check polynomial identities and example designs. They do not certify
a parameter threshold or simulate a high-dimensional training limit.
"""
from collections import Counter
from itertools import combinations, islice, product
from math import comb, expm1, floor, log1p, sqrt

import numpy as np


def graph(v, p, xs):
    """Graph of the polynomial with coefficients v on xs modulo prime p."""
    return tuple((x, sum(c * x**i for i, c in enumerate(v)) % p) for x in xs)


def confirm(lines, overlap):
    seen = set()
    for line in lines:
        for block in combinations(line, overlap + 1):
            assert block not in seen
            seen.add(block)


def designs():
    k, p, l = 5, 7, 2
    r = 1 + floor(p ** ((k - 2) / 2))
    lines = [
        graph((c,) + v, p, range(p))
        for v in islice(product(range(p), repeat=l), r)
        for c in range(p)
    ]
    confirm(lines, l)
    uses = Counter(a for line in lines for a in line)
    assert len(uses) == p**2 and set(uses.values()) == {r}
    ratio = len(lines) * p ** (-k / 2)
    assert ratio > 1 and abs(ratio - r * p ** (1 - k / 2)) < 1e-12
    print(f"Polynomial supports for k={k}, p={p}, r={r}")
    print(f"  {len(lines)} rules, shares at most {l}, mixed / pure = {ratio:.8f}")

    # A small incidence design and the polynomial root-bound count at larger field size.
    n = 11
    hubs = [graph(v, n, range(k)) for v in product(range(n), repeat=l + 1)]
    confirm(hubs, l)
    assert len(hubs) == n ** (l + 1)
    print(f"  Checked all {len(hubs)} shared {k}-subsets on {n*k} positions.")
    n = 1009
    assert all(n % a for a in range(2, int(sqrt(n)) + 1))
    ratio = n ** (l + 1) * (p / (k * n)) ** (k / 2) / comb(p, k)
    assert ratio > 1
    print(f"  Formula with {k} exemptions at field size {n}: mixed / pure = {ratio:.8f}")


def energy():
    # The two-dimensional bound is exact for any collection of unit vectors
    # with analysis norm at most one. Check the key angular inequality.
    rng = np.random.default_rng(457)
    for k in (5, 7, 11, 15):
        count = [0, 0]
        h = 2 * (k - 1)
        for dim in (2, 8, 14):
            for _ in range(400):
                rows = rng.random((dim * 2, dim)) ** 3
                rows /= np.linalg.norm(rows, axis=1, keepdims=True)
                weight = rng.random(len(rows))
                weight /= np.linalg.norm(rows.T @ (weight[:, None] * rows), 2)
                theta = rows[0] + rng.random(dim) * rng.random() ** 2
                theta /= np.linalg.norm(theta)
                nu = rng.random(len(rows))
                nu[0] = 1 - rng.random() ** 3
                old = rng.random(len(rows)) < 0.3
                old[0] = False
                nu[old] = 0.0
                d = np.where(old, 1, nu**2)
                a = rows @ theta
                A = (weight * (~old)) @ a**2
                q = (weight * nu) @ a**k
                K = (weight * nu**2) @ a**h
                F = (weight * nu * a ** (k - 1)) @ rows
                D = (weight * d * a ** (h - 1)) @ rows
                e = 1 - (weight * d) @ a**h
                cost = -q * ((D - (1 - e) * theta) @ (F - q * theta))
                assert cost <= 0.98 * e * (K - q**2) + 1e-13
                count[int(K >= 0.3 * A)] += 1
        print(f"Angular energy check at k={k}, cases below and above 0.3: {count}")


def contribution(k, p, ratio, sign):
    size = p - k + 2
    x = p / (k * comb(p, k))
    values = [sign * (size - 1) * x] + [-sign * x] * (size - 1)
    b = -log1p(-ratio ** -2) / (2 * (k - 1))
    total = 0.0
    for y in values:
        z = k - ratio * y
        partial = -expm1(-2 * z * b) / z if z else 2 * b
        total -= 0.5 * log1p(-(k - 1) * ratio * y * partial)
    return total


def preferences():
    for k, p in ((5, 9), (7, 11), (9, 13)):
        pos = contribution(k, p, 1.001, 1)
        neg = contribution(k, p, 1.001, -1)
        assert pos > neg > 0
        print(f"History factor at k={k}, p={p}, R=1.001")
        print(f"  Positive / negative log contributions {pos:.10f}, {neg:.10f}")


if __name__ == "__main__":
    designs()
    energy()
    preferences()
