"""Finite numerical checks. The mathematical proof does not use these tests."""
from itertools import product
from math import comb, sqrt

import numpy as np

rng = np.random.default_rng(190736)
np.set_printoptions(precision=4, suppress=True)


def gradient():
    # Check the actual trainable parameters, explicitly retaining m and L.
    n, m, d, depth = 7, 9, 5, 4
    L = 1.7
    x = rng.choice([-1., 1.], size=(d, n))
    y = np.prod(x[:3], axis=0)
    params = [rng.normal(size=(m, d)) / sqrt(d)]
    params.extend(rng.normal(size=(m, m)) for _ in range(depth - 1))
    params.append(rng.normal(size=m))
    delta = [rng.normal(size=p.shape) for p in params]

    def forward(p):
        h = [np.tanh(p[0] @ x)]
        for v in p[1:depth]:
            h.append(np.tanh(v @ h[-1] / sqrt(m)))
        e = y - p[-1] @ h[-1] / (L*m)
        return h, e, .5 * np.mean(e*e)

    h, e, _ = forward(params)
    # Increments at eta = 1, in W,U,a coordinates.
    updates = [None] * (depth + 1)
    updates[-1] = L * h[-1] @ e / n
    incoming = params[-1][:, None]
    for layer in reversed(range(depth)):
        q = (1. - h[layer]**2) * incoming
        if layer:
            updates[layer] = L * (q*e) @ h[layer-1].T / (sqrt(m)*n)
            incoming = params[layer].T @ q / sqrt(m)
        else:
            updates[0] = L * (q*e) @ x.T / n
    numeric = []
    analytical = []
    for j in range(depth + 1):
        def evaluate(eps):
            p = params.copy()
            p[j] = p[j] + eps * delta[j]
            return forward(p)[2]
        step = 1.e-5
        numeric.append((evaluate(step)-evaluate(-step))/(2*step))
        analytical.append(-np.sum(updates[j]*delta[j])/(m*L*L))
    assert np.max(np.abs(np.subtract(numeric, analytical))) < 3.e-9
    print("Four hidden layers, directional derivatives in W, U2, U3, U4, a")
    print("finite differences ", np.array(numeric))
    print("gradient formulas  ", np.array(analytical))


def fluctuations():
    # Independent Monte Carlo evaluation of the two-layer correction.
    x = np.array([[1, 1, 1, 1, 1], [1, 1, -1, -1, -1],
                  [1, -1, 1, 1, -1]], dtype=float)
    n, d = x.shape
    c0 = x @ x.T / d
    b = np.array([1., -1., .3])
    draws = 250000
    z = rng.standard_normal((draws, n)) @ np.linalg.cholesky(c0).T
    h = np.tanh(z)
    c = h.T @ h / draws
    top = rng.standard_normal((draws, n)) @ np.linalg.cholesky(c).T
    mask = 1. - np.tanh(top)**2
    B = mask.T @ mask / draws
    g = rng.standard_normal((draws, n)) @ np.linalg.cholesky(B).T
    v = (1.-h*h) * b
    signed = h * np.sign(np.sum(g*v, axis=1))[:, None]
    sigma = np.sqrt(np.sum((v @ B)*v, axis=1))
    J = sqrt(2/np.pi) * np.einsum("ij,ik,il->jkl", h, h, v/sigma[:, None]) / draws
    proj = np.einsum("ijk,jl->ilk", J, np.linalg.inv(c))
    residual = signed - np.einsum("ijk,sj,sk->si", proj, h, g)
    # The scalar Gaussian readout in T has second moment one.
    response = np.einsum("ijk,sj,sk->si", proj, top, mask)
    covariance = (residual.T @ residual + response.T @ response) / draws
    naive = signed.T @ signed / draws
    assert np.linalg.eigvalsh(covariance - (1.-2/np.pi)*c)[0] > -.01

    # Generate independent, exact finite-width runs by Gaussian conditioning.
    reps, width = 4000, 1024
    finite = []
    for _ in range(reps):
        z = rng.standard_normal((width, n)) @ np.linalg.cholesky(c0).T
        h = np.tanh(z)
        cm = h.T @ h / width
        top = rng.standard_normal((width, n)) @ np.linalg.cholesky(cm).T
        q2 = rng.standard_normal((width, 1)) * (1.-np.tanh(top)**2)
        bm = q2.T @ q2 / width
        g0 = rng.standard_normal((width, n)) @ np.linalg.cholesky(bm).T
        g = g0 + h @ np.linalg.solve(cm, top.T @ q2 - h.T @ g0) / width
        assert np.max(np.abs(h.T @ g - top.T @ q2)) < 1.e-8
        signs = np.sign(((1.-h*h)*g) @ b)
        finite.append(h.T @ signs / sqrt(width))
    empirical = np.cov(finite, rowvar=False)
    relative = lambda m: np.linalg.norm(m-covariance)/np.linalg.norm(covariance)
    print("Two-layer overlap, coordinate variances")
    print("independent reverse rows", naive.diagonal())
    print("Gaussian correction     ", covariance.diagonal())
    print("exact finite simulation ", empirical.diagonal())
    print(f"Relative covariance difference, finite versus corrected: {relative(empirical):.3f}")
    assert relative(empirical) < .13


def examples():
    for k in (3, 5, 9):
        x = np.array(list(product((-1, 1), repeat=k)))
        y = np.sign(x.sum(axis=1))
        assert np.all(x.T @ y == 2*comb(k-1, (k-1)//2))
        assert np.all(x.T @ np.prod(x, axis=1) == 0)
    print("Full-majority fraction with scaled margin <= 2 at n = d^2")
    for d in (11, 101, 1001, 10001):
        # sqrt(d) * abs(sum_i x_i) * p_1 <= 2, tested by squaring.
        mass = 0
        p = comb(d-1, (d-1)//2)
        for j in range((d-1)//2, -1, -1):
            if d * (d-2*j)**2 * p**2 > 2**(2*d):
                break
            mass += 2*comb(d, j)
        print(f"d = {d:5d}    {mass/(2**d):.6f}")
        assert mass > 0


if __name__ == "__main__":
    gradient()
    fluctuations()
    examples()
