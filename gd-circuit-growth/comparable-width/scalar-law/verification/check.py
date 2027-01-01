"""Finite formula checks independent of network width. Uses NumPy and SciPy."""
from itertools import product

import numpy as np
from scipy.integrate import quad
from scipy.special import ndtr, roots_hermitenorm


def moments():
    x, weights = roots_hermitenorm(256)
    weights /= weights.sum()
    m = 1 - np.tanh(x)**2
    mu = weights @ m
    rho = np.sqrt(weights @ (m - mu)**2)
    v = 1 - mu
    M = 1 - np.tanh(np.sqrt(v) * x)**2
    nu = weights @ M
    lam = np.sqrt(weights @ (M - nu)**2)
    return mu, rho, v, nu, lam


def signs(rng):
    mu, rho, v, nu, lam = moments()
    print("constants", *(f"{a:.6f}" for a in (mu, rho, v, nu, lam)))
    # Compare formula for joint signs with independent noises and common g.
    s = np.array([-2., -1., 0., 1., 1.5, 2.])
    g, weights = roots_hermitenorm(400)
    weights /= weights.sum()
    a = nu * mu * g / np.sqrt((nu * rho * g)**2 + lam**2 * (mu**2 + rho**2))
    H = 2 * ndtr(np.outer(a, s)) - 1
    gram = H.T @ (weights[:, None] * H)
    q = 1 - np.diag(gram)
    assert np.all(q > 0)
    assert np.max(abs(H[:, 0] + H[:, -1])) < 1e-12
    g = rng.standard_normal((300000, 1))
    x, y = rng.standard_normal((2, len(g), len(s)))
    b = np.sign(nu * g * (mu * s + rho * x) + lam * np.sqrt(mu**2 + rho**2) * y)
    check = b.T @ b / len(g)
    # High-correlation quadrature near zero is approximate.
    assert np.max(abs(check - gram - np.diag(q))) < .016
    # A positive odd tilt against both signed votes.
    u = np.linspace(-1, 1, 4097)
    slope = nu * mu / (lam * np.sqrt(mu**2 + rho**2))
    A = 2 * ndtr(slope * np.outer([3., -1.], u)) - 1
    chi = A.T @ np.linalg.solve(A @ A.T, np.ones(2))
    assert np.max(abs(A @ chi - 1)) < 1e-10
    assert np.max(abs(chi + chi[::-1])) < 1e-10
    print("sign covariance and simultaneous positive tilt passed")


def spectral(rng):
    # Linear fit for a finite feature distribution, including a zero eigenvalue.
    F = rng.standard_normal((9, 6))
    F /= np.linalg.norm(F, axis=1, keepdims=True)
    B = F / np.sqrt(len(F))
    y = np.ones(len(F)) / np.sqrt(len(F))
    values, vectors = np.linalg.eigh(B @ B.T)
    weights = (vectors.T @ y)**2
    a = np.zeros(F.shape[1])
    for t in range(1, 128):
        assert abs(np.sum((B @ a - y)**2) - weights @ (1 - values)**(2*t-2)) < 1e-12
        opt = np.linalg.solve(B.T @ B + np.eye(F.shape[1]) / t, B.T @ y)
        ridge = np.sum((B @ opt - y)**2) + opt @ opt / t
        assert abs(ridge - weights @ (1 / (1 + t*values))) < 1e-12
        a += B.T @ (y - B @ a)
    print("spectral gradient descent and regularized objective passed")


def clipped_readout():
    """Integrate the tilted sign directly, then check the closed form."""
    # V has variance 1-b^2, Cov(V,W) = m. Regress W on V in the integral.
    for b in (-.73, -.03, .42, .99):
        sd = np.sqrt(1-b*b)
        m, M, c = .08, 3., -.81
        def inner(t):
            z = -(c+b*t)/sd
            return m / sd * np.exp(-z*z/2) / np.sqrt(2*np.pi)
        direct, err = quad(inner, -M, M)
        via_clip = m / abs(b) * (ndtr((M*abs(b)-c)/sd)-ndtr((-M*abs(b)-c)/sd))
        assert abs(direct - via_clip) < 1e-10
    print("integrated sign readout passed for both signs of the common coefficient")


def rules():
    x = np.array(list(product([-1, 1], repeat=3)))
    f = np.prod(x, axis=1)
    g = np.sign(np.sum(x, axis=1))
    assert np.all(x.T @ g == 4) and np.all(x.T @ f == 0)
    s, count = np.unique(f * x.sum(axis=1), return_counts=True)
    assert list(s) == [-1, 3] and list(count) == [6, 2]
    print("signed margins", s, "counts", count)
    print("large-sample limiting MSE", 1 - np.mean(g*f)**2)
    for k in (3, 5, 7):
        x = np.array(list(product([-1, 1], repeat=k)))
        vote = x @ (2**np.arange(k))
        signed = set(vote * x.prod(axis=1))
        assert len(signed) == 2**(k-1)
        assert not signed.intersection({-z for z in signed})
    print("separated signed votes passed")


if __name__ == "__main__":
    gen = np.random.default_rng(2027)
    signs(gen)
    spectral(gen)
    clipped_readout()
    rules()
