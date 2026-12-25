#!/usr/bin/env python3
"""Small finite identities for What can a deep tanh network learn from one scalar label?."""
from itertools import product
from fractions import Fraction
import numpy as np


def exact_rank(rows, d):
    """Fraction-free elimination, with small integer matrices."""
    columns = []
    for raw in rows:
        row = list(raw)
        for pivot, base in columns:
            if row[pivot]:
                a, b = base[pivot], row[pivot]
                row = [a * u - b * v for u, v in zip(row, base)]
        if any(row):
            pivot = next(i for i, v in enumerate(row) if v)
            columns.append((pivot, row))
            if len(columns) == d:
                break
    return len(columns)


def atoms():
    # P has sorted nonnegative coefficients after flips and permutations.
    # Rank of V and the projected indicators of its cells with P != 0
    # must already suffice for the projected indicators with P = 0.
    from itertools import combinations_with_replacement
    d = 5
    bits = tuple(product((-1, 1), repeat=d))
    cases = 0
    for p in combinations_with_replacement(range(4), d):
        if not any(p):
            continue
        primary = [sum(u * v for u, v in zip(p, x)) for x in bits]
        if 0 not in primary:
            continue
        for w in product((-1, 0, 1), repeat=d):
            cells = {}
            for x, a in zip(bits, primary):
                b = sum(u * v for u, v in zip(w, x))
                vector = cells.setdefault((a, b), [0] * d)
                for i in range(d):
                    vector[i] += x[i]
            seen = [p, w] + [v for (a, b), v in cells.items() if a != 0]
            unseen = [v for (a, b), v in cells.items() if a == 0]
            assert exact_rank(seen, d) == exact_rank(seen + unseen, d)
            cases += 1
    print(f"{cases} exact zero-atom projection tests passed on five bits")


def partitions():
    # Compare two consecutive residual probes at first order with
    # projecting the ordinary and label-weighted moments separately.
    bits = tuple(product((-1, 1), repeat=3))
    balanced = 0
    for y in product((-1, 1), repeat=len(bits)):
        a = [sum(y[i] * x[j] for i, x in enumerate(bits)) for j in range(3)]
        p = [2 * sum(y) + sum(u * z for u, z in zip(a, x)) for x in bits]
        if any(p) and not sum(y):
            balanced += 1
        groups = {(0,): list(range(len(y)))}
        for _ in range(8):
            full, pair = [], []
            for subset in groups.values():
                for scores, probes in ((full, [y, [1] * 8]), (pair, [y, p])):
                    for probe in probes:
                        vec = [sum(probe[i] * bits[i][j] for i in subset)
                               for j in range(3)]
                        scores.append([sum(v * u for v, u in zip(vec, x)) for x in bits])
            def refine(scores):
                out = {}
                for group_id, subset in enumerate(groups.values()):
                    for i in subset:
                        key = (group_id,) + tuple(s[i] for s in scores)
                        out.setdefault(key, []).append(i)
                return out
            one, two = refine(full), refine(pair)
            assert sorted(one.values()) == sorted(two.values())
            if len(one) == len(groups):
                break
            groups = one
    print("residual versus separate moments agreed on all three-bit signed rules")
    print(f"including {balanced} balanced rules with nonzero affine predictor")


def derivatives():
    # Orthonormal coordinates have weights 1 and 2.
    z, p = np.polynomial.hermite_e.hermegauss(12)
    p /= p.sum()
    x, y = np.meshgrid(z, z)
    w = np.outer(p, p)
    u = 1 + x + 3 * y - x * y + x**3 + y**2
    du = [1 - y + 3 * x**2, 3 - x + 2 * y]
    m0 = np.sum(w * u)
    m1 = np.sum(w * u * x)
    p2 = u - m0 - x * m1
    for j, (coordinate, derivative) in enumerate(zip((x, y), du)):
        slope = np.sum(w * derivative) if j == 0 else 0.
        assert abs(np.sum(w * u * coordinate) - np.sum(w * derivative)) < 1e-12
        assert abs(np.sum(w * p2 * coordinate) - np.sum(w * (derivative - slope))) < 1e-12
    print("Gaussian derivatives through noise bands passed")


def control():
    z, p = np.polynomial.hermite_e.hermegauss(200)
    p /= p.sum()
    rng = np.random.default_rng(9)
    # Check the change of variables in the first-layer reverse update.
    for _ in range(100):
        v, xi, signal = rng.uniform(-1, 1, 3)
        h = np.tanh(v + xi * z)
        derivative = 1 - h**2
        mem = .5 * z + h + .2
        eta = .14
        A = p @ derivative
        B = p @ (derivative * mem)
        lam = p @ (-2 * h * derivative) / A
        C = eta * (signal * A + B)
        raw = eta * (p @ (z * derivative * (signal + mem)))
        controlled = eta * (p @ (z * derivative * mem)) + xi * lam * (C - eta * B)
        assert abs(raw - controlled) < 2e-12
        assert abs(lam) <= 2
    print("100 moving-noise update identities passed")


if __name__ == "__main__":
    atoms()
    partitions()
    derivatives()
    control()
