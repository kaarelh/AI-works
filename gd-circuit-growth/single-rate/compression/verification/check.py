"""Finite identities for the compression paper. Run with Python 3 and NumPy."""
from itertools import product
from math import comb
import numpy as np

rng = np.random.default_rng(937)


def cube(d):
    return np.array(list(product([-1, 1], repeat=d)))


def majority_features():
    for d in range(2, 12, 2):
        xs = cube(d)
        M = np.sign(1 + xs.sum(axis=1))
        h = np.tanh(2 * (d + 1) * (1 + xs.sum(axis=1)))
        for k in range(d + 1):
            parity = xs[:, :k].prod(axis=1)
            r = k // 2
            expected = ((-1) ** r * comb(d, d // 2) / 2**d
                        * comb(d // 2, r) / comb(d, 2 * r))
            assert abs((parity * M).mean() - expected) < 1e-12
            assert abs((parity * h).mean()) >= 1 / (2 * (d + 1)**2 * 2**(d / 2))
    print("Majority Walsh formula and tanh lower bound for even d through 10: pass")


def universal_matrix():
    d = 2
    n = 2**d
    xs = cube(d)
    G = (cube(n) + 1) // 2
    Q = ((xs[:, None, :] ** ((xs[None, :, :] + 1) // 2)).prod(axis=2))
    H = np.tanh(2 * (d + 1) * (1 + xs @ xs.T))
    W = np.tile(H, (4, 1))
    Z = np.vstack((Q, -Q, 0 * Q, 0 * Q))
    eta = 1 / (2 * (d + 1)**2)
    A = np.zeros((len(G) * len(W),) * 2)
    inverse = np.linalg.pinv(W)
    for i in range(n):
        pairs = np.arange(len(G)) ^ (1 << (n - 1 - i))
        I = np.eye(len(G))
        P = (I + I[pairs]) / 2
        A += eta * np.kron(P, np.outer(Z[:, i], inverse[i]))
    assert np.linalg.norm(A, 2) < 1
    u = np.tanh(1)
    v = (np.tanh(1 + eta) + np.tanh(1 - eta)) / 2
    for f in cube(n):
        t = (f[None, :]**G).prod(axis=1)
        h1 = np.kron(t[:, None], W)
        z2 = (A @ h1).reshape(len(G), 4 * n, n)
        assert np.max(abs(z2[:, :, f < 0]), initial=0) < 1e-12
        h2 = np.tanh(z2 + 1)
        active = h2[:, :2*n, :].mean(axis=(0, 1))
        fixed = h2[:, 2*n:, :].mean(axis=(0, 1))
        recovered = 2 / (v - u) * (active - fixed) - fixed / u
        assert np.max(abs(recovered - f)) < 1e-9
    print("One fixed 256 by 256 matrix realizes all sixteen tables at d=2: pass")


def residual_kernel():
    m, n, r = 25, 17, 4
    p = rng.dirichlet(np.ones(n))
    h = np.tanh(rng.normal(size=(m, n)))
    eigenvalues, vectors = np.linalg.eigh((h * p) @ h.T / m)
    U = np.sqrt(m) * vectors[:, -r:]
    c = U.T @ h / m
    w = h - U @ c
    assert eigenvalues[-r-1] <= 1 / (r + 1)
    assert np.allclose(w.T @ w / m, h.T @ h / m - c.T @ c)
    G = rng.normal(size=(m, m))
    D = rng.normal(size=(m, m)) / m
    A = G / np.sqrt(m)
    q = m * D + (A @ U) @ U.T
    assert np.allclose((A + D) @ h, q @ h / m + A @ w)
    E = rng.normal(size=G.shape)
    assert np.sum((E @ w / m)**2 * p) <= np.sum(E**2) / (m * (r + 1))
    print("Kernel decomposition, conditional mean identity and tail Lipschitz bound: pass")


def gd_scaling():
    d, m, n = 4, 8, 9
    X = rng.choice([-1, 1], size=(d, n))
    y = rng.choice([-1, 1], size=n)
    params = [rng.normal(size=(m, d)) / np.sqrt(d), rng.normal(size=(m, 1)),
              rng.normal(size=(m, m)), rng.normal(size=(m, 1)), rng.normal(size=m)]

    def layers(ps):
        W, b, U, c, a = ps
        h = np.tanh(W @ X + b)
        g = np.tanh(U @ h / np.sqrt(m) + c)
        return h, g, y - a @ g / m

    def loss(ps):
        return np.mean(layers(ps)[-1]**2) / 2

    h, g, r = layers(params)
    W, b, U, c, a = params
    p = (1 - g**2) * a[:, None]
    q = (1 - h**2) * (U.T @ p / np.sqrt(m))
    delta = [(q * r) @ X.T / n, (q * r).mean(axis=1, keepdims=True),
             (p * r) @ h.T / n / np.sqrt(m), (p * r).mean(axis=1, keepdims=True),
             (g * r).mean(axis=1)]
    for _ in range(10):
        D = [rng.normal(size=v.shape) for v in params]
        t = 1e-6
        approx = (loss([x + t * u for x, u in zip(params, D)]) -
                  loss([x - t * u for x, u in zip(params, D)])) / (2 * t)
        expected = -sum((u * v).sum() for u, v in zip(D, delta)) / m
        assert abs(approx - expected) < 1e-8
    print("Common-rate all-array derivative identity in ten random directions: pass")


if __name__ == "__main__":
    majority_features()
    universal_matrix()
    residual_kernel()
    gd_scaling()
