"""Finite identities for the symmetric-target Fourier criterion.

Run from the manuscript folder with python3 verification/check.py.
Only NumPy and the standard library are needed. Tests concern exact algebra
on small instances, not the asymptotic estimates or trajectory theorem.
"""
from math import comb, erf, sqrt

import numpy as np


def signs(dim):
    return 1 - 2 * ((np.arange(1 << dim)[:, None] >> np.arange(dim)) & 1)


def characters(dim):
    x = signs(dim)
    table = np.ones((len(x), len(x)))
    for j in range(dim):
        table[:, 1 << j : 2 << j] = table[:, : 1 << j] * x[:, j, None]
    return x, table


def close(a, b, tol=1e-10):
    np.testing.assert_allclose(a, b, atol=tol, rtol=tol)


def check_scores():
    rng = np.random.default_rng(1041)
    for d, n in [(5, 5), (7, 4), (8, 3), (9, 1)]:
        x, table = characters(d)
        deg = np.array([i.bit_count() for i in range(1 << d)])
        active = np.arange(1 << d) < 1 << n
        a_deg = np.array([i.bit_count() for i in range(1 << n)])
        z = x[:, :n].sum(axis=1) / sqrt(n)
        sym = np.column_stack(
            [table[:, active & (deg == j)].sum(axis=1) / sqrt(comb(n, j)) for j in range(n + 1)]
        )
        close(sym.T @ sym / len(x), np.eye(n + 1))
        for j in range(n + 1):
            p = np.zeros(len(x))
            if j:
                p += sqrt(j * (1 - (j - 1) / n)) * sym[:, j - 1]
            if j < n:
                p += sqrt((j + 1) * (1 - j / n)) * sym[:, j + 1]
            close(p, z * sym[:, j])
        theta = np.r_[0.0, rng.normal(size=n)]
        y = sym @ theta
        mask = rng.normal(size=len(x))
        t = np.exp(x @ x.T / d)
        t0, t1, t2 = (t[0] @ table[:, [0, 1, 3]]) / len(x)
        r = np.linalg.norm(theta * d ** (-np.arange(n + 1) / 2))
        coeff = table.T @ (mask * y) / len(x) / r
        score = d * t @ (mask * y) / len(x) / r
        lift = table.T @ score / len(x)
        close(lift[deg == 2], d * t2 * coeff[deg == 2])
        u = sqrt(d / n)
        l = mask @ (y * z) / len(x) / (r * sqrt(d))
        b = coeff[1 << np.arange(d)] / u
        b[:n] -= l
        close(b[:n].sum(), 0)
        linear = d * t0 * coeff[0] + d * t1 * u * (l * sqrt(n) * z + x @ b)
        close(linear, table[:, deg <= 1] @ lift[deg <= 1])
        if n >= 2:
            active_pairs = coeff[: 1 << n][a_deg == 2]
            q = n * d * t2 * active_pairs.mean() / 2
            close(
                q * (z**2 - 1),
                table[:, active & (deg == 2)].sum(axis=1) * d * t2 * active_pairs.mean(),
            )
    print("Symmetric recurrence and exact affine and quadratic score terms passed.")


def check_inverse():
    n = 257
    j = np.arange(-(n // 2), n // 2 + 1)
    target = (-1.0) ** j
    for t in (0, 0.15, 0.5, 1.0, 1.5):
        if t:
            w = np.array(
                [(erf((a + 0.5) / (t * sqrt(2))) - erf((a - 0.5) / (t * sqrt(2)))) / 2 for a in j]
            )
        else:
            w = 1.0 * (j == 0)
        W = np.fft.fft(np.fft.ifftshift(w))
        assert min(W.real) > 0 and max(abs(W.imag)) < 1e-14
        h = np.fft.ifft(1 / W)
        decoded = np.fft.ifft(np.fft.fft(target) * np.fft.fft(h) * W)
        close(decoded, target)
    print("Discrete Gaussian inverse recovered alternating labels on a periodic lattice.")


def check_edges():
    rng = np.random.default_rng(682)
    j = np.arange(-8, 9)
    c = rng.uniform(-1, 1, len(j))
    for x in rng.normal(size=200) * 8:
        signs_at_edges = np.sign(x - np.arange(-8.5, 9))
        weights = np.diff(np.r_[0.0, c, 0.0])
        close(
            c @ (signs_at_edges[:-1] - signs_at_edges[1:]) / 2,
            weights @ signs_at_edges / 2,
        )
        assert abs(weights @ signs_at_edges / 2) <= 1.0 + 1e-14
    print("Edge differencing and bounded telescoping passed.")


def check_parity():
    for n in (3, 5, 7, 9):
        x, table = characters(n)
        parity = np.prod(x, axis=1)
        z = x.sum(axis=1) / sqrt(n)
        y = np.where(abs(x.sum(axis=1)) == 1, -parity, parity)
        close(y.mean(), 0)
        close(abs(y @ z / len(x)), 4 * comb(n, (n + 1) // 2) / (sqrt(n) * 2**n))
        coeff = y @ table / len(x)
        deg = np.array([i.bit_count() for i in range(1 << n)])
        p = 0.17
        hamming = (n - x @ x.T) // 2
        kernel = p**hamming * (1 - p) ** (n - hamming)
        close(
            (kernel * (y[:, None] - y[None, :]) ** 2).sum() / len(x),
            2 * np.sum((1 - (1 - 2 * p) ** deg) * coeff**2),
        )
        flips = np.arange(len(x))[:, None] ^ (1 << np.arange(n))
        close(((y[:, None] - y[flips]) ** 2).sum() / len(x), 4 * np.sum(deg * coeff**2))
    print("Modified parity correlation, noise transform and squared jumps passed.")


if __name__ == "__main__":
    check_scores()
    check_inverse()
    check_edges()
    check_parity()
