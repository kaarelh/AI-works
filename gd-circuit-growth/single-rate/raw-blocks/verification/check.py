"""Finite checks for hidden block counts. Standard library and NumPy.

These tests verify exact identities and finite examples, not the asymptotic
error estimates or the companion theorem on the training dynamics.
"""
from itertools import product
from math import comb, pi, sqrt

import numpy as np


def close(a, b, tol=1e-10):
    np.testing.assert_allclose(a, b, rtol=tol, atol=tol)


def check_rank_and_recurrence():
    for r, n in [(1, 5), (2, 3), (3, 3), (4, 1)]:
        d = r * n
        x = 1 - 2 * ((np.arange(1 << d)[:, None] >> np.arange(d)) & 1)
        blocks = x.reshape(-1, r, n)
        z = blocks.sum(axis=2) / sqrt(n)
        basis = []
        for i in range(r):
            q = np.ones((len(x), 1))
            for bit in blocks[:, i].T:
                q = np.pad(q, ((0, 0), (0, 1))) + np.pad(q * bit[:, None], ((0, 0), (1, 0)))
            q /= np.sqrt([comb(n, a) for a in range(n + 1)])
            basis.append(q)
        idx = list(product(range(n + 1), repeat=r))
        sym = np.column_stack([np.prod([basis[i][:, a[i]] for i in range(r)], axis=0) for a in idx])
        close(sym.T @ sym / len(x), np.eye(len(idx)))
        parity = blocks.prod(axis=2)
        reversed_parity = np.where(abs(blocks.sum(axis=2)) == 1, -parity, parity)
        y = reversed_parity.prod(axis=1)
        theta = sym.T @ y / len(x)
        v = theta * d ** (-0.5 * np.array([sum(a) for a in idx]))
        v /= np.linalg.norm(v)
        cols = [v]
        for i in range(r):
            j = np.zeros((len(idx), len(idx)))
            for a, nu in enumerate(idx):
                if nu[i]:
                    prev = list(nu)
                    prev[i] -= 1
                    j[idx.index(tuple(prev)), a] = sqrt(nu[i] * (1 - (nu[i] - 1) / n))
            close(z[:, i, None] * sym, sym @ (j + j.T))
            cols.append(j @ v)
        assert min(np.linalg.svd(np.column_stack(cols), compute_uv=False)) > 1e-3
        if n >= 3:
            close(abs(y @ z.prod(axis=1) / len(x)), (4 * comb(n, n // 2) / (sqrt(n) * 2**n)) ** r)
    print("Blockwise recurrence, product rank and modified parity correlation passed.")


def check_angles():
    rng = np.random.default_rng(711)
    y = rng.normal(size=(40, 11))
    y /= np.linalg.norm(y, axis=1)[:, None]
    gram = y @ y.T
    np.fill_diagonal(gram, 1.0)
    residue = (2 / pi) * np.arcsin(gram)
    for k in range(80):
        m = 2 * k + 1
        residue -= (2 / pi) * comb(2 * k, k) / (4**k * m) * gram**m
    assert min(np.linalg.eigvalsh(residue)) > -1e-11
    print("Positive-semidefinite remainder of the Gaussian sign expansion passed.")


def check_integral():
    rng = np.random.default_rng(94)
    b = rng.normal(size=(4, 2)) / 6
    l = rng.normal(size=(4, 2))
    k = np.array([0.3, -0.7])
    rho, lam = 0.72, 1.11
    u = np.eye(4) + 2 * lam**2 * rho**2 * b @ b.T
    exact = np.exp(-2 * lam**2 * rho**2 * (l @ k) @ np.linalg.solve(u, l @ k)) / sqrt(np.linalg.det(u))
    nodes, weights = np.polynomial.hermite.hermgauss(40)
    values = 0.0
    for i, xi in enumerate(nodes):
        for j, xj in enumerate(nodes):
            # A difference of iid standard normals has variance two.
            score = lam * rho * (2 * l @ k + 2 * b @ np.array([xi, xj]))
            values += weights[i] * weights[j] * np.exp(-0.5 * score @ score) / pi
    close(exact, values)
    print("Integrated Gaussian blur agrees with tensor Gauss-Hermite quadrature.")


def check_lattice():
    m = 91
    grid = np.stack(np.meshgrid(np.arange(-(m // 2), m // 2 + 1), np.arange(-(m // 2), m // 2 + 1)), axis=-1)
    kernel = np.zeros((m, m))
    for q in (np.array([[0.8, 0.45], [0.45, 1.3]]), np.array([[1.4, -0.3], [-0.3, 0.9]])):
        kernel += 0.5 * np.exp(-np.einsum("...i,ij,...j->...", grid, q, grid))
    symbol = np.fft.fft2(np.fft.ifftshift(kernel))
    assert min(symbol.real.flat) > 0
    close(symbol.imag, 0.0)
    target = (-1.0) ** grid.sum(axis=-1)
    inv = np.fft.ifft2(1 / symbol)
    close(np.fft.ifft2(np.fft.fft2(target) * np.fft.fft2(inv) * symbol), target)
    print("Elliptic Gaussian mixture on a two-dimensional periodic lattice inverted.")


if __name__ == "__main__":
    check_rank_and_recurrence()
    check_angles()
    check_integral()
    check_lattice()
