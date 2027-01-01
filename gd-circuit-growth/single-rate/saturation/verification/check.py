"""Finite checks for the manuscript. Only NumPy and the standard library are used."""
import itertools
from fractions import Fraction

import numpy as np

rng = np.random.default_rng(402)
phi = np.tanh


def prime(t):
    return 1.0 - phi(t) ** 2


def second(t):
    return -2 * phi(t) * prime(t)


def split(x, y, rounds):
    c = np.zeros(len(y), dtype=int)
    out = []
    for _ in range(rounds):
        rows = []
        for cell in np.unique(c):
            ii = c == cell
            rows += [x[ii].sum(axis=0), y[ii] @ x[ii]]
        _, c = np.unique(x @ np.stack(rows).T, axis=0, return_inverse=True)
        c = c.reshape(-1)
        error = sum(Fraction(int(v) * (int(n) - int(v)), int(n))
                    for n, v in zip(np.bincount(c), np.bincount(c, y))) / len(y)
        out.append((int(c.max()) + 1, str(error)))
    return out


def examples():
    x = np.array(list(itertools.product((-1, 1), repeat=4)))
    y = np.isin(np.arange(16), [5, 6, 7, 8, 11, 14]).astype(int)
    rows = split(x, y, 3)
    assert rows == [(3, '3/16'), (12, '1/16'), (16, '0')]
    print('four-bit (number of groups, remaining MSE)', rows)
    x = np.array(list(itertools.product((-1, 1), repeat=9)))
    s, u = x[:, :-1].sum(axis=1), x[:, -1]
    f = np.where(abs(s) == 2, np.sign(s), np.where(np.isin(abs(s), [0, 8]), u, -u))
    assert np.array_equal(x.T @ f, np.array([56] * 8 + [0]))
    rows = split(x, (1 + f) // 2, 2)
    assert rows == [(9, '9/64'), (18, '0')]
    print('nine-bit (number of groups, remaining MSE)', rows)


def calculus():
    # Check the normalized parameter update against finite differences.
    m, M, d, n, L = 3, 5, 4, 7, 8.0
    beta = 0.032
    X = rng.choice([-1., 1.], size=(n, d))
    y = rng.integers(0, 2, n)
    W = rng.normal(size=(m, d)) / np.sqrt(d)
    b = rng.normal(size=m)
    U = rng.normal(size=(M, m))
    c = rng.normal(size=M)
    A = rng.normal(size=M)
    a = A / np.sqrt(L)
    eta = m * L * beta

    def forward():
        h = phi(X @ W.T + b)
        g = phi(h @ U.T / np.sqrt(m) + c)
        f = g @ a / np.sqrt(L * m * M)
        return h, g, y - f

    def loss():
        return np.mean(forward()[-1] ** 2) / 2

    h, g, r = forward()
    kappa = np.sqrt(m / M)
    delta_a = beta * L * kappa * (r @ g) / n / np.sqrt(L)
    delta_c_array = beta * kappa * r[:, None] * A * (1 - g ** 2)
    delta_U = delta_c_array.T @ h / n / np.sqrt(m)
    DG = ((1 - g ** 2) * A) @ U / np.sqrt(M)
    delta_b_array = beta * r[:, None] * (1 - h ** 2) * DG
    deltas = [(W, delta_b_array.T @ X / n), (b, delta_b_array.mean(axis=0)),
              (U, delta_U), (c, delta_c_array.mean(axis=0)), (a, delta_a)]
    eps = 1.e-5
    for arr, predicted in deltas:
        for ij in np.ndindex(arr.shape):
            val = arr[ij]
            arr[ij] = val + eps
            high = loss()
            arr[ij] = val - eps
            low = loss()
            arr[ij] = val
            measured = -eta * (high - low) / (2 * eps)
            assert abs(measured - predicted[ij]) < 1.e-9
    print('finite differences on W,b,U,c,a passed')


def quadrature():
    z, w = np.polynomial.hermite.hermgauss(110)
    z, w = np.sqrt(2) * z, w / np.sqrt(np.pi)
    b = z[:, None] + z
    H = phi(b) @ w
    A, C = w @ ((phi(b) ** 2) @ w), w @ (H ** 2)
    a, q = 1 + A, 1 + C
    G = np.sqrt(a) * z[:, None]
    Gp = q * G / a + np.sqrt(a - q ** 2 / a) * z
    E = lambda u: w @ u @ w
    k0 = E(prime(G) * prime(Gp))
    d0 = E(phi(G) * second(Gp))
    k2 = E(second(G) * second(Gp))
    assert min(k0, k2, k0 + d0) > 0
    assert abs(a * d0 + q * k0 - E(Gp * phi(G) * prime(Gp))) < 3.e-6
    print('Gaussian constants k0,d0,k2', *(f'{r:.5f}' for r in (k0, d0, k2)))
    values = np.array([0.2, 0.7, 1.9])
    vv = 0.8
    h = phi(values[:, None] + vv * z)
    lhs = (z * w) @ ((1 - h**2) * (k0 * 0.4 + d0 * h)).T
    rhs = vv * (k0 * 0.4 * (-2 * h * (1 - h**2))
                + d0 * ((1 - h**2)**2 - 2 * h**2 * (1 - h**2))) @ w
    assert np.max(abs(lhs - rhs)) < 1.e-7
    print('Gaussian first-moment identity passed')


if __name__ == '__main__':
    examples()
    calculus()
    quadrature()
