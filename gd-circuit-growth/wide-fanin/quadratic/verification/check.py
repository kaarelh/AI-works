"""Finite algebra checks. Run from the paper directory with Python 3 and NumPy."""
from fractions import Fraction as Q
from math import factorial, comb
from itertools import combinations

import numpy as np

rng = np.random.default_rng(28973)
alpha = beta = 1 / np.sqrt(3)


def square_kernel(poly):
    """Coefficients of k(poly) in the monomial basis."""
    result = [Q(0)] * (2 * len(poly) - 1)
    for i, x in enumerate(poly):
        result[i] += x / 3
        for j, y in enumerate(poly):
            result[i + j] += Q(2, 3) * x * y
    return result


def eigenvalues(poly, d):
    """Exact eigenvalues on a Walsh character of each degree."""
    degree = len(poly) - 1
    values = [Q(1)] + [Q(0)] * degree
    result = [Q(0)] * len(values)
    for c in poly:
        result = [x + c * y for x, y in zip(result, values)]
        values = [
            ((k * values[k - 1] if k else 0)
             + ((d - k) * values[k + 1] if k < degree else 0)) / d
            for k in range(degree + 1)
        ]
    return result


def index_set(d, k):
    return np.array([sum(1 << j for j in subset)
                     for r in range(k + 1)
                     for subset in combinations(range(d), r)])


def check(a, b):
    np.testing.assert_allclose(a, b, rtol=1e-7, atol=1e-7)


d = 8
m = 32
n = 2 ** d
indices = np.arange(n)
X = 1 - 2 * ((indices[:, None] >> np.arange(d)) & 1)
basis = np.array([[(-1) ** (int(i & j).bit_count()) for j in indices]
                  for i in indices], dtype=float)
I2 = index_set(d, 2)
I4 = index_set(d, 4)
kernel = X @ X.T / d
poly = [Q(0), Q(1)]
for layer in (1, 2, 3):
    kernel = (2 * kernel**2 + kernel) / 3
    poly = square_kernel(poly)
    exact = eigenvalues(poly, d)
    assert sum(comb(d, j) * c for j, c in enumerate(exact)) == 1
    diagonal = [float(exact[i.bit_count()]) if i.bit_count() < len(exact) else 0.
                for i in range(n)]
    check(basis.T @ kernel @ basis / n**2, np.diag(diagonal))
    if layer == 2:
        D = np.array(diagonal)[I4]
assert exact[8] == factorial(8) * Q(2, 3)**7 / d**8
for dimension in (100, 1000, 10000):
    values = eigenvalues(poly, dimension)
    assert min(values[:8]) >= 2 * values[8]
print("PASS  Three Fourier covariance recursions and eighth-degree constant")


def phi(z):
    return alpha * (z * z - 1) + beta * z


def derivative(z):
    return 2 * alpha * z + beta


W = rng.normal(size=(m, d)) / np.sqrt(d)
U = rng.normal(size=(m, m)) / np.sqrt(m)
V = rng.normal(size=(m, m)) / np.sqrt(m)
a = rng.normal(size=m) / np.sqrt(m)
z1 = W @ X.T
h1 = phi(z1)
z2 = U @ h1
h2 = phi(z2)
z3 = V @ h2
h3 = phi(z3)
P = h1 @ basis[:, I2] / n
Q2 = h2 @ basis[:, I4] / n
B = V @ Q2
check(h1, P @ basis[:, I2].T)
check(h2, Q2 @ basis[:, I4].T)
r = rng.normal(size=n)
rhat = r @ basis / n
R = rhat[I4[:, None] ^ I4]
u = rhat[I4]
check(h3 @ r / n, alpha * ((B @ R * B).sum(1) - r.mean()) + beta * (B @ u))
gradient = (a[:, None] * (2 * alpha * B @ R + beta * u)) @ Q2.T
check(gradient, (a[:, None] * derivative(z3) * r) @ h2.T / n)
check((rhat * rhat) @ diagonal,
      2 * alpha**2 * D @ (R * R) @ D + beta**2 * D @ (u * u))
highest = ((I4[:, None] ^ I4) == n - 1).astype(float)
check(4 * alpha**2 * D @ highest @ D, 2 * diagonal[-1])
print("PASS  Polynomial coefficient map, V gradient, covariance and derivative factors")

theta = [W, U, V, a]
direction = [rng.normal(size=t.shape) for t in theta]
p = phi(z1) @ X[:, 0] / n
q = phi(z2) @ X[:, 0] / n
check(P[:, np.flatnonzero(I2 == 1)[0]], p)
check(Q2[:, np.flatnonzero(I4 == 1)[0]], q)
for y in (r, X[:, 0], X.prod(axis=1)):
    d3 = a[:, None] * derivative(z3) * y / n
    d2 = (V.T @ d3) * derivative(z2)
    d1 = (U.T @ d2) * derivative(z1)
    gradients = [d1 @ X, d2 @ h1.T, d3 @ h2.T, h3 @ y / n]
    if np.array_equal(y, X[:, 0]):
        # Isolate the two mask terms used in the singleton estimate.
        leading = beta**2 * np.outer(V.T @ a, p)
        lower = 2 * alpha * beta * (V.T @ a)[:, None] * ((z2 * y) @ h1.T) / n
        upper = 2 * alpha * ((V.T @ (a[:, None] * z3)) * derivative(z2) * y) @ h1.T / n
        check(gradients[1], leading + lower + upper)
    def corr(step):
        w, u, v, c = [t + step * dt for t, dt in zip(theta, direction)]
        return c @ phi(v @ phi(u @ phi(w @ X.T))) @ y / n
    finite = (corr(1e-6) - corr(-1e-6)) / 2e-6
    check(finite, sum(np.sum(g * dt) for g, dt in zip(gradients, direction)))
print("PASS  Simultaneous raw-parameter gradients and singleton derivative decomposition")
