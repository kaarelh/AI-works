"""Finite algebra checks for the wide two-hidden-layer tanh XOR proof."""
from itertools import product
from math import pi, sqrt

import numpy as np


def bits(d):
    return np.array(list(product([-1., 1.], repeat=d)))


def check_equal(a, b):
    np.testing.assert_allclose(a, b, atol=2e-12, rtol=2e-12)


def constants():
    x, wt = np.polynomial.hermite.hermgauss(128)
    z = x * sqrt(2)
    wt = wt / sqrt(pi)
    tt = np.tanh(z)
    third = lambda t: -2 * (1 - t * t) * (1 - 3 * t * t)
    v = wt @ tt**2
    kappa = (wt @ (1 - tt**2))**2
    theta = (wt @ third(tt))**2 / kappa
    t = np.tanh(sqrt(v) * z)
    gamma = wt @ third(t)
    mu = wt @ (1 - t * t)
    assert v > kappa > 0 and mu > 0 and gamma < 0 and theta > 0
    print("Hermite quadrature (v, kappa, mu, gamma, theta)")
    print(*(f"{a:.8f}" for a in (v, kappa, mu, gamma, theta)))
    return kappa, mu, gamma, theta


def check_mixture():
    y = bits(3)
    s = y[np.prod(y, axis=1) == -1]
    gate = np.prod(y, axis=1)
    votes = np.sign(y @ s.T)
    check_equal(votes.mean(axis=1), gate / 2)
    check_equal(gate @ votes / 8, np.full(4, .5))
    for axis in s:
        nearest = np.abs(y @ axis) == 1
        check_equal(gate[nearest], np.sign(y[nearest] @ axis))
        check_equal(np.linalg.eigvalsh(y[nearest].T @ y[nearest] / nearest.sum()),
                    np.array([1., 4., 4.]) / 3)
    x = bits(9)
    g = np.prod(x.reshape(-1, 3, 3), axis=2)
    f = np.sign(g.sum(axis=1))
    c = g.T @ f / len(x)
    check_equal(c, np.full(3, .5))
    check_equal(np.mean((f - g @ c)**2), .25)
    for time in (0, .1, 3., 12.):
        b = 3. * (1. - np.exp(-time / 12.))
        F = np.zeros(len(x))
        for j in range(3):
            H = np.sign(x[:, 3*j:3*j+3] @ s.T)
            F += b * H.mean(axis=1) / 3.
        check_equal(F, (g @ c) * (1. - np.exp(-time / 12.)))
        check_equal((f - F) @ H / len(x), np.full(4, .25*np.exp(-time/12.)))
    print("Majority mixtures, curvature and triple-vote fit identities OK")


def check_invariants(rng, mu, gamma, theta):
    b = rng.normal(size=100)
    U = rng.normal(size=(100, 5, 3))
    Q = rng.normal(size=(100, 5))
    c = np.array([.1, .13, .17, .24, .27])
    db = (gamma * np.prod(U, axis=2) + mu * Q) @ c
    dQ = theta * mu * np.outer(b, c)
    dU = gamma * np.outer(b, c)[:, :, None] * np.roll(U, 1, 2) * np.roll(U, 2, 2)
    check_equal((U * dU)[:, :, 0], (U * dU)[:, :, 1])
    check_equal((U * dU)[:, :, 0], (U * dU)[:, :, 2])
    check_equal(b * db, ((U * dU)[:, :, 0] + Q * dQ / theta).sum(axis=1))
    print("Discrete evaluations of all selection-ODE invariant derivatives OK")


def check_update(rng, kappa):
    d, m = 5, 17
    R = d**3
    x = bits(d)
    f = np.prod(x[:, :3], axis=1)
    B = rng.normal(size=(m, d)) / sqrt(d)
    W = rng.normal(size=(m, m)) / sqrt(m)
    a = rng.normal(size=m) / sqrt(m)
    out = sqrt(kappa / (m*d)) / R
    first = np.tanh(x @ B.T)
    z = first @ W.T
    H = np.tanh(z)
    F = out * H @ a
    r = f - F
    rho = r[:, None] * (1 - H**2)
    da = out * H.T @ r / len(x)
    dW = out * (rho * a).T @ first / len(x)
    dB = out * (((rho * a) @ W) * (1 - first**2)).T @ x / len(x)
    h = kappa / (d * R)
    b = sqrt(kappa * m / d) * a
    check_equal(F, H @ b / (m * R))
    check_equal(sqrt(kappa * m / d) * da, h * H.T @ r / len(x))
    A = (d / kappa) * (first @ first.T / m)
    check_equal(first @ dW.T, h * (A @ rho) * b / len(x))
    z_new = np.tanh(x @ (B + dB).T) @ (W + dW).T
    extra = (np.tanh(x @ (B + dB).T) - first) @ (W + dW).T
    check_equal(z_new, z + h * (A @ rho) * b / len(x) + extra)
    print("One physical step and both rescaled neuron equations OK")


if __name__ == "__main__":
    rng = np.random.default_rng(20261226)
    kappa, mu, gamma, theta = constants()
    check_mixture()
    check_invariants(rng, mu, gamma, theta)
    check_update(rng, kappa)
