"""Numerical checks of the comparisons in shared-order.

Requires Python 3.10+ and NumPy. The examples are checks of finite identities.
They do not certify a threshold for the theorem or simulate the training limit.
"""

from itertools import combinations, product
from math import comb, sqrt

import numpy as np


def gaussian():
    # Gaussian quadrature for projected tanh profiles at perfect alignment.
    x, w = np.polynomial.hermite_e.hermegauss(160)
    w /= w.sum()

    def project(y):
        return y - x * ((x * w) @ y)

    count = 0
    for beta in (0.6, 1.0, 1.4):
        target = project(np.tanh(beta * x))
        for r in (0.25, 0.5, 0.9, 1.1, 1.5, 2.0):
            phi = np.tanh(r * x)
            feature, diff = project(phi), project(x * (1 - phi**2))
            norm = (feature * w) @ feature
            pair = (feature * w) @ target
            numerator = norm * ((diff * w) @ target) - pair * ((diff * w) @ feature)
            assert numerator * (beta - r) > 0
            count += 1
    print(f"Aligned Gaussian profile derivative sign checked at {count} pairs.")


def graph(p=10):
    # Input bits are the edges of K_{p+1}. Every bit occurs exactly twice.
    edges = tuple(combinations(range(p + 1), 2))
    sets = [[i for i, edge in enumerate(edges) if j in edge] for j in range(p + 1)]
    rows = np.zeros((p + 1, len(edges)))
    for j, support in enumerate(sets):
        rows[j, support] = 1 / sqrt(p)
    assert np.all(np.count_nonzero(rows, axis=0) == 2)
    assert np.isclose(np.linalg.norm(rows, ord=2) ** 2, 2.0)
    X = np.array(tuple(product((-1, 1), repeat=p)), dtype=float)
    signal = np.tanh(X.sum(axis=1) / sqrt(p))
    c3 = np.mean(signal * X[:, :3].prod(axis=1))
    d4 = np.mean((1 - signal**2) * X[:, :4].prod(axis=1))
    assert c3 < 0 < d4
    deriv = np.column_stack((signal, (1 - signal**2)[:, None] * X))
    deriv -= X @ (X.T @ deriv) / len(X)
    eigmin = np.linalg.eigvalsh(deriv.T @ deriv / len(X)).min()
    assert eigmin > 1e-6
    print(f"K_{p+1}, {len(edges)} bits, operator bound B=2, no private bits.")
    print(f"  Triple coefficient {c3:.8f}, fourth derivative-feature coefficient {d4:.8f}")
    print(f"  Least projected internal Gram eigenvalue {eigmin:.8f}")
    return sets, rows


def hessians(sets, axes, j=0):
    # Ambient second derivative of each normalized cubic at the axis of rule j.
    p = len(sets[0])
    q, d = axes.shape
    coef = p**1.5 / comb(p, 3)
    theta = axes[j]
    hess = np.zeros((q, d, d))
    for i, support in enumerate(sets):
        for a, b in combinations(support, 2):
            c = sum(theta[l] for l in support if l not in (a, b))
            hess[i, a, b] = hess[i, b, a] = coef * c
    # Euler's identity on each pure axis.
    assert np.allclose(hess[j] @ theta, 6 * theta)
    assert np.allclose(np.delete(hess, j, axis=0) @ theta, 0)
    external = [i for i in range(d) if i not in sets[j]]
    ratio = np.linalg.norm(hess.sum(axis=0)[np.ix_(external, external)], 2) / 3
    assert ratio < 0.505
    print(f"  External Hessian ratio at equal heights {ratio:.8f}")
    tangent = np.linalg.svd(theta[None, :], full_matrices=True)[2][1:]
    return tangent @ hess @ tangent.T


def clock(hess, heights):
    # Exact segment integration of the time-varying quadratic timing matrix,
    # in floating point. The reference rule has index 0.
    d = hess.shape[1]
    phi, M = np.eye(d), np.zeros((d, d))
    ratios = np.asarray(heights) / heights[0]
    cuts = np.full(len(ratios), np.inf)
    mask = ratios > 1
    cuts[mask] = -0.25 * np.log1p(-ratios[mask] ** -2)
    start = 0
    for end in np.unique(cuts):
        weights = ratios * (cuts >= end)
        H = 3 * np.eye(d) - np.sum(weights[:, None, None] * hess, axis=0)
        eig, eigvec = np.linalg.eigh(H)
        state = eigvec.T @ phi
        a = 4 + 2 * eig / 3
        if np.isinf(end):
            assert eig.min() > 0
            integral = 1 / a
        else:
            integral = np.full(d, end - start)
            nz = a != 0
            integral[nz] = -np.expm1(-a[nz] * (end - start)) / a[nz]
        factors = 4 * np.exp(-4 * start) * eig * integral
        M += state.T @ (factors[:, None] * state)
        if np.isfinite(end):
            phi = eigvec @ (np.exp(-eig * (end - start) / 3)[:, None] * state)
        start = end
    return M / 2


def timing():
    sets, axes = graph()
    hess = hessians(sets, axes)
    for powers in (0, 2, 6):
        heights = [1.0] + [float(x) for x in np.logspace(-powers, powers, len(hess) - 1)]
        M = clock(hess, heights)
        low = np.linalg.eigvalsh(M).min()
        assert low > 0
        print(f"  Height ratio 10^{2 * powers}, least eigenvalue of M/2 {low:.8f}")


def metric():
    # The exact two-direction inequality holds for every frame of unit
    # vectors with analysis norm at most one. Test the sharper inequality
    # used for the angular derivative, including already removed terms.
    rng = np.random.default_rng(309)
    counts = [0, 0]
    for dimension in (2, 6, 12):
        for mode in ("axis", "dense", "coincident"):
            for _ in range(500):
                if mode == "axis":
                    rows = np.eye(dimension)
                elif mode == "coincident":
                    rows = np.tile(np.eye(dimension)[0], (2 * dimension, 1))
                else:
                    rows = rng.random((2 * dimension, dimension))
                rows /= np.linalg.norm(rows, axis=1, keepdims=True)
                count = len(rows)
                coeff = rng.random(count)
                coeff /= np.linalg.norm(rows.T @ (coeff[:, None] * rows), ord=2)
                theta = rng.random(dimension) ** 4
                theta /= np.linalg.norm(theta)
                nu = 10 ** rng.uniform(-4, 0, count)
                # At least one near switch time, with a random set already removed.
                nu[0] = 1 - 10 ** rng.uniform(-11, -1)
                old = rng.random(count) < 0.4
                old[0] = False
                nu[old] = 0.0
                d = np.where(old, 1.0, nu**2)
                a = rows @ theta
                A = (coeff * (~old)) @ a**2
                K = (coeff * nu**2) @ a**4
                q = (coeff * nu) @ a**3
                e = 1 - (coeff * d) @ a**4
                F = (coeff * nu * a**2) @ rows
                D = (coeff * d * a**3) @ rows
                angular_term = -q * ((D - theta * (1 - e)) @ (F - theta * q))
                assert angular_term <= 0.98 * e * (K - q**2) + 1e-13
                counts[int(K >= 0.3 * A)] += 1
    print(f"Quartic energy inequality checked on {sum(counts)} states.")
    print(f"  Counts below and above the 0.3 threshold are {counts}.")


def mixed(p=7, r=3, bits=9):
    # Combinatorial examples where one direction beats every pure rule.
    assert p == 7 and r > sqrt(p)
    X = np.array(tuple(product((-1, 1), repeat=p)), dtype=float)
    signal = np.tanh(X.sum(axis=1) / sqrt(p))
    assert np.mean(signal * X[:, :3].prod(axis=1)) < 0
    lines = [
        {p * x + (a * x + b) % p for x in range(p)}
        for a in range(r)
        for b in range(p)
    ]
    assert all(len(i & j) <= 1 for i, j in combinations(lines, 2))
    assert all(sum(x in i for i in lines) == r for x in range(p * p))
    norm = p ** 1.5 / comb(p, 3)
    affine = norm * sum(comb(len(i), 3) / p**3 for i in lines)
    assert np.isclose(affine, r / sqrt(p)) and affine > 1
    print(f"Affine lines at p={p}, r={r}, mixed / pure = {affine:.8f}")

    n = 2**bits - 1
    triples = {
        tuple(sorted((x, y, x ^ y))) for x, y in combinations(range(1, n + 1), 2)
    }
    assert len(triples) == n * (n - 1) // 6
    pairs = {pair for triple in triples for pair in combinations(triple, 2)}
    assert len(pairs) == comb(n, 2) == 3 * len(triples)
    steiner = norm * len(triples) / n**1.5
    expected = (n - 1) * sqrt(p / n) / ((p - 1) * (p - 2))
    assert np.isclose(steiner, expected) and steiner > 1
    print(f"Three shared bits per rule at p={p}, {n} hubs, mixed / pure = {steiner:.8f}")


if __name__ == "__main__":
    gaussian()
    timing()
    metric()
    mixed()
