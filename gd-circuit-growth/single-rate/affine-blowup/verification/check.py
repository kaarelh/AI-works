"""Finite checks for the three-tanh-layer comparison path."""
from itertools import product
from math import pi, sqrt

import numpy as np


def close(x, y, tol=1e-11):
    np.testing.assert_allclose(x, y, rtol=tol, atol=tol)


def leading_constant():
    x, w = np.polynomial.hermite.hermgauss(196)
    z = sqrt(2) * x
    w = w / sqrt(pi)
    v = 1.
    mu = []
    for _ in range(3):
        v = w @ np.tanh(sqrt(v) * z)**2
        mu.append(1 - v)
    print("mu_1, mu_2, mu_3 by quadrature:", *(f"{s:.10f}" for s in mu))
    assert mu[1] * mu[2] > .59

    def solve(k, dt):
        # Independent left and right spaces each consist of two copies.
        a = np.zeros(2*k)
        y = np.zeros_like(a)
        a[0] = y[k] = 1.
        V = np.eye(2*k)
        V[np.arange(1, k), np.arange(k-1)] = 1.
        V[np.arange(k, 2*k-1), np.arange(k+1, 2*k)] = 1.
        # The new time has derivative ||a|| with respect to product time.
        # Divide a, V and y by ||a|| and set h=1/||a||.
        def rhs(state):
            A, M, Y, h, t = state
            q = A @ M @ Y
            return M @ Y - q*A, np.outer(A, Y) - q*M, M.T @ A - q*Y, -q*h, h

        def shift(base, delta, scale):
            return tuple(x + scale * dx for x, dx in zip(base, delta))

        state = (a, V, y, 1., 0.)
        for _ in range(round(22/dt)):
            k1 = rhs(state)
            k2 = rhs(shift(state, k1, dt/2))
            k3 = rhs(shift(state, k2, dt/2))
            k4 = rhs(shift(state, k3, dt))
            state = tuple(x + dt*(s1 + 2*s2 + 2*s3 + s4)/6
                          for x, s1, s2, s3, s4 in zip(state, k1, k2, k3, k4))
        A, M, Y, h, t = state
        close(A @ M @ Y, 1., 2e-7)
        assert 0 < h < 2e-8
        return t + h

    z1 = solve(10, .01)
    z2 = solve(17, .005)
    close(z1, z2, 1e-8)
    print(f"Product escape time z_inf (numerical) {z2:.9f}")
    print(f"Leading constant c_* (numerical) {z2 / np.prod(mu):.9f}")


def conserved(rng):
    a, V, y = rng.normal(size=7), rng.normal(size=(7, 7)), rng.normal(size=7)
    da, dV, dy = V @ y, np.outer(a, y), V.T @ a
    close(dV @ V.T + V @ dV.T, np.outer(da, a) + np.outer(a, da))
    close(dV.T @ V + V.T @ dV, np.outer(dy, y) + np.outer(y, dy))
    close(da @ a, dy @ y)
    close(da @ V @ y + a @ dV @ y + a @ V @ dy,
          da @ da + np.linalg.norm(dV)**2 + dy @ dy)
    print("Matrix invariants and product derivative OK")


def check_physical_update(rng):
    d, m = 5, 19
    X = np.array(list(product([-1., 1.], repeat=d)))
    f = np.sign(X[:, :3].sum(axis=1))
    B, W, V, a = [rng.normal(size=shape) / sqrt(fan) for shape, fan in
                  [((m, d), d), ((m, m), m), ((m, m), m), (m, m)]]

    def score(B, W, V, a):
        h1 = np.tanh(X @ B.T)
        h2 = np.tanh(h1 @ W.T)
        h3 = np.tanh(h2 @ V.T)
        return h1, h2, h3, h3 @ a / sqrt(m)

    h1, h2, h3, F = score(B, W, V, a)
    r = (f - F) / len(f)
    b3 = a * (1 - h3**2)
    b2 = (b3 @ V) * (1 - h2**2)
    b1 = (b2 @ W) * (1 - h1**2)
    grad = [(b1 * r[:, None]).T @ X / sqrt(m),
            (b2 * r[:, None]).T @ h1 / sqrt(m),
            (b3 * r[:, None]).T @ h2 / sqrt(m), r @ h3 / sqrt(m)]
    param = [B, W, V, a]
    step = [rng.normal(size=T.shape) for T in param]

    def loss(t):
        *_, out = score(*(T + t * D for T, D in zip(param, step)))
        return .5 * np.mean((f - out)**2)

    epsilon = 3e-6
    close(sum(np.sum(g * D) for g, D in zip(grad, step)),
          (loss(-epsilon) - loss(epsilon)) / (2*epsilon), 2e-8)
    print("Physical unit-rate descent direction on all four arrays OK")


if __name__ == "__main__":
    rng = np.random.default_rng(20261227)
    leading_constant()
    conserved(rng)
    check_physical_update(rng)
