"""Finite checks for the swap and slice argument. NumPy only."""
from itertools import combinations
from math import comb

import numpy as np


def close(a, b):
    np.testing.assert_allclose(a, b, rtol=1e-10, atol=1e-10)


def signs(n):
    return 1 - 2 * ((np.arange(1 << n)[:, None] >> np.arange(n)) & 1)


def matchings(indices):
    if not indices:
        yield ()
        return
    a = indices[0]
    for i in range(1, len(indices)):
        for other in matchings(indices[1:i] + indices[i + 1:]):
            yield ((a, indices[i]),) + other


def check_slice():
    n, j = 6, 3
    all_x = signs(n)
    x = all_x[(all_x == 1).sum(axis=1) == j]
    m = len(x)
    lookup = {tuple(v): i for i, v in enumerate(x)}
    exchanges = {}
    laplacian = np.zeros((m, m))
    eye = np.eye(m)
    for a, b in combinations(range(n), 2):
        y = x.copy()
        y[:, [a, b]] = y[:, [b, a]]
        p = eye[[lookup[tuple(v)] for v in y]]
        laplacian += eye - p
        exchanges[a, b] = p
    vals = np.linalg.eigvalsh(laplacian)
    expected = []
    for l in range(min(j, n-j)+1):
        expected.extend([l*(n-l+1)]*(comb(n, l) - (comb(n, l-1) if l else 0)))
    close(vals, expected)
    for l in range(1, min(j, n-j)+1):
        h = np.prod(x[:, 0:2*l:2] - x[:, 1:2*l:2], axis=1)
        close(laplacian @ h, l*(n-l+1)*h)
        def falling(v, k):
            return np.prod(np.arange(v-k+1, v+1))
        close(np.mean(h**2)/2**l, 4**l*falling(j,l)*falling(n-j,l)/falling(n,2*l))
        sizes = []
        for matching in matchings(tuple(range(n))):
            masses = np.zeros(len(matching)+1)
            for s in signs(len(matching)):
                proj = h.copy()
                for factor, pair in zip(s, matching):
                    proj = (proj + factor * exchanges[pair] @ proj) / 2
                masses[(s == -1).sum()] += proj @ proj / (h @ h)
            close(masses.sum(), 1)
            close(masses[l+1:].sum(), 0)
            sizes.append(masses @ np.arange(len(masses)))
        close(np.mean(sizes), l*(n-l+1) / (2*(n-1)))
    print("Slice Laplacian, harmonic norms and swap degree under random matchings passed.")


def check_tree():
    for n in (3, 9):
        x = signs(n)
        y = x
        while y.shape[1] > 1:
            y = np.sign(y.reshape(len(x), -1, 3).sum(axis=2))
        y = y[:, 0]
        indices = np.arange(len(x))
        influences = np.array([(y != y[indices ^ (1 << i)]).mean() for i in range(n)])
        close(influences, np.mean(y[:, None] * x, axis=0))
        close(influences, influences.mean())
        z = x.sum(axis=1) / np.sqrt(n)
        close(np.mean(y*z), (np.sqrt(3)/2)**(1 if n == 3 else 2))
        close(np.mean(np.abs(z)) - np.mean(y*z), 2*np.mean(np.abs(z)*(y != np.sign(z))))
        j = (x == 1).sum(axis=1)
        means = np.array([y[j == k].mean() for k in range(n+1)])
        for a, b in combinations(range(n), 2):
            swapped = x.copy()
            swapped[:, [a,b]] = swapped[:, [b,a]]
            perm = ((1-swapped)//2) @ (1 << np.arange(n))
            errors = (y != y[perm])
            cond = np.array([errors[j == k].mean() for k in range(n+1)])
            assert np.all(np.abs(np.diff(cond)) <= np.diff(means)+1e-12)
    print("Recursive majority, total influence and monotone slice comparison passed.")


def check_slope():
    rng = np.random.default_rng(6123)
    d, n = 9, 5
    x = signs(d)
    e = np.r_[np.ones(n)/np.sqrt(n), np.zeros(d-n)]
    h = rng.normal(size=d)
    xz = (x @ e)*(x @ h) - e @ h
    close(np.mean(xz**2), h@h + (e@h)**2 - 2*np.sum((e*h)**2))
    print("Squared norm of the degree-two comparison slope passed.")


if __name__ == "__main__":
    check_slice()
    check_tree()
    check_slope()
