"""Small deterministic identities in the fourth-root analysis, not asymptotic tests."""
from math import comb, factorial
from itertools import product
import numpy as np


def check_slope():
    V = np.array([1., 0.6, 0.7, 0.8])
    U = np.array([0.7, 0.8, 1., -0.8])
    area = np.sqrt((V @ V) * (U @ U) - (V @ U)**2)
    h = np.sqrt(2 / np.pi)
    count = 0
    for d in [5, 100, 10000, 1000000]:
        for mu in [0., 0.1, -0.5, d**-0.25, -d**-0.5]:
            b = np.sqrt(mu**2 + 1 / d)
            s = 1 / (np.sqrt(d) * b**2)
            A = (mu*V + h*U/np.sqrt(d)) / b
            slope = h * V / b
            projected = slope - (A @ slope) * A / (A @ A)
            expected = h**2 * s * area / np.linalg.norm(A)
            np.testing.assert_allclose(np.linalg.norm(projected), expected, rtol=1e-11)
            count += 1
    print(f"Projected effective slope matches area identity in {count} cases")


def check_score():
    # Synthetic finite-dimensional coefficient map M and all inputs
    # for a biased majority on eight fair bits.
    d = 8
    X = np.array(list(product([-1., 1.], repeat=d)))
    Y = np.where(X.sum(1) >= 0, 1., -1.)
    mu = Y.mean()
    b = np.sqrt(mu**2 + 1/d)
    v = Y @ X / len(X)
    M = np.random.default_rng(9).normal(size=(len(X), 9)) / len(X)
    K = np.exp(X @ X.T / d)
    t0 = K[0].mean()
    t1 = K[0] @ (X[0, 0] * X[:, 0]) / len(X)
    f = (d / b) * K @ (Y[:, None] * M)
    A = Y @ M / b
    slope = (d*t1/b) * X.T @ (Y[:, None] * M)
    B = (d*t1/b) * (X - v/mu).T @ (Y[:, None] * M)
    R = f - d*t0*A - X @ slope
    omega = (t1/t0) * (X @ (v/mu))[:, None]
    assert (1+omega).min() > 0
    after = d*t0*A + X @ B + (R - omega * (X @ B)) / (1+omega)
    np.testing.assert_allclose(after, f / (1+omega), atol=3e-13, rtol=1e-13)
    print(f"Rescaled score agrees at all {len(X)} inputs of the biased majority")


def gaussian_coeff(i, j):
    if (i+j) % 2:
        return 0.
    m = (i+j) // 2
    coefficient = (-1)**j * comb(i+j, i) / factorial(m)
    mixture = [(0.6, 0.75, 0.9), (0.4, 0.3, 1.2)]
    return coefficient * sum(w * c1 * (-c2)**m for w, c1, c2 in mixture)


def normal_moment(j):
    return 0. if j % 2 else factorial(j) / (2**(j//2) * factorial(j//2))


def check_polynomial():
    count = 0
    for k in range(1, 6):
        A = np.array([[gaussian_coeff(i, j) for j in range(k+1)] for i in range(k+1)])
        assert np.linalg.eigvalsh(A).min() > 0
        G = np.array([[normal_moment(i+j) for j in range(2*k+1)] for i in range(2*k+1)])
        p = np.arange(k+1) + 1.
        for q in [0.9, 0.7, 0.5]:
            D = np.diag(q ** np.arange(k+1))
            m = np.linalg.solve(D @ A @ D, p)
            moments = np.r_[m, np.zeros(k)]
            weight = np.linalg.solve(G, moments)
            actual = G @ weight
            np.testing.assert_allclose(actual, moments, atol=1e-5, rtol=1e-8)
            np.testing.assert_allclose(D @ A @ D @ actual[:k+1], p, atol=1e-7, rtol=1e-8)
            count += 1
    print(f"Positive coefficient matrix and polynomial moment inversion verified in {count} cases")


if __name__ == "__main__":
    check_slope()
    check_score()
    check_polynomial()
