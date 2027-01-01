#!/usr/bin/env python3
"""Small tests of the two Gaussian kernels and the scalar filter.

Needs NumPy. These checks concern the formulas for a fixed sample. They
do not run gradient descent on the polynomial-width network.
"""
import os
for var in ("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "MKL_NUM_THREADS"):
    os.environ[var] = "1"

from itertools import product
import numpy as np
from numpy.polynomial.hermite import hermgauss


def pair_covariance(gram, function, order=96):
    """Gaussian pair integrals under a common marginal variance."""
    variance = gram[0, 0]
    assert np.max(np.abs(np.diag(gram) - variance)) < 1e-11
    nodes, weights = hermgauss(order)
    nodes *= np.sqrt(2 * variance)
    weights /= np.sqrt(np.pi)
    x = nodes[:, None]
    y = nodes[None, :]
    out = np.empty_like(gram)
    for entry in np.unique(gram):
        rho = np.clip(entry / variance, -1, 1)
        integral = function(x) * function(rho*x + np.sqrt(1-rho*rho)*y)
        out[gram == entry] = weights @ integral @ weights
    return out


def square_root(matrix):
    """Numerically stable for singular covariance matrices."""
    vals, vecs = np.linalg.eigh((matrix + matrix.T) / 2)
    assert np.min(vals) > -1e-9
    return (vecs * np.sqrt(np.maximum(0, vals))) @ vecs.T


def derivative(z):
    return 1 - np.tanh(z)**2


def first_kernel(x, f, delta1, delta2, rng):
    n, d, p = len(f), x.shape[1], len(x)
    gram = x[:n] @ x[:n].T / d + delta1
    C = pair_covariance(gram, np.tanh)
    B = pair_covariance(C + delta2, derivative)
    root = square_root(B)
    k = x @ x[:n].T + delta1
    average = np.zeros((p, p))
    direct = np.zeros_like(average)
    diag = np.arange(p)
    count = 0
    for _ in range(128):
        size = 256
        w = rng.normal(size=(size, d)) / np.sqrt(d)
        bias = delta1 * rng.normal(size=(size, 1))
        D = derivative(w @ x[:n].T + bias)
        # Rows of proj are the coefficients of iid normals conditional on w.
        proj = (k * (f*D/n)[:, None, :]) @ root
        z = rng.normal(size=(size, n))
        s = np.where(np.einsum("ijk,ik->ij", proj, z) >= 0, 1., -1.)
        direct += s.T @ s
        unit = proj / np.linalg.norm(proj, axis=2, keepdims=True)
        corr = unit @ unit.transpose(0, 2, 1)
        corr[:, diag, diag] = 1
        average += np.sum((2/np.pi)*np.arcsin(np.clip(corr, -1, 1)), axis=0)
        count += size
    K = average / count
    disagreement = np.max(np.abs(K - direct/count))
    assert disagreement < 0.035
    assert np.max(np.abs(np.diag(K)-1)) < 1e-12
    # Two repeated inputs and two antipodal pairs at the end of the list.
    assert np.max(np.abs(K[0] - K[n-1])) < 1e-7
    if not delta1:
        assert np.max(np.abs(K[-2:] + K[:2])) < 1e-7
    return K, disagreement


def second_kernel(K, f, delta2, rng):
    n = len(f)
    root = square_root(K + delta2)
    count = 2**15
    G = rng.normal(size=(count, len(K))) @ root
    A = (f*derivative(G[:, :n])) @ K[:, :n].T / n
    alpha = rng.normal(size=(count, 1))
    hard = np.where(A >= 0, 1., -1.)
    hard_start = np.sqrt(2/np.pi)*hard.mean(axis=0)
    hard_K = hard.T @ hard / count
    square_root(hard_K)
    # A common alpha supplies both the readout weight and the hidden gain.
    starts, kernels, errors = [], [], []
    for gain in (32., 1024., 65536.):
        feature = np.tanh(G + gain*alpha*A)
        b = (alpha*feature).mean(axis=0)
        L = feature.T @ feature / count
        square_root(L)
        assert np.max(np.abs(L)) <= 1 + 1e-12
        starts.append(b)
        kernels.append(L)
        errors.append(max(np.max(np.abs(L - hard_K)),
                          np.max(np.abs(b - hard_start))))
    assert errors[2] < 0.04 and errors[2] < errors[0]
    return starts[0], kernels[0], errors


def check_flow(b, L, f):
    n = len(f)
    u, V = np.linalg.eigh(L[:n, :n]/n)
    assert u[0] < 1e-10 and u[0] > -1e-9  # duplicate sample input
    u[np.abs(u) < 1e-10] = 0
    v = f-b[:n]
    Lv = L[:, :n]/n

    def prediction(tau):
        filt = np.full(len(u), tau, dtype=float)
        np.divide(-np.expm1(-tau*u), u, out=filt, where=u != 0)
        score = b + Lv @ (V @ (filt * (V.T @ v)))
        residual = V @ (np.exp(-tau*u) * (V.T @ v))
        assert np.max(np.abs(score[:n] - f + residual)) < 1e-10
        return score

    times = [0., 0.1, 0.5, 1., 2.]
    risks = [np.mean((prediction(t)[:n]-f)**2) for t in times]
    assert np.max(np.diff(risks)) <= 1e-12
    # Direct forward Euler on all inputs, including held-out evaluations.
    trajectory = b.copy()
    for _ in range(10000):
        trajectory += 0.0002*(Lv @ (f-trajectory[:n]))
    error = np.max(np.abs(trajectory - prediction(2)))
    assert error < 1e-4
    return error


def main():
    rng = np.random.default_rng(20270101)
    d = 5
    x = np.array([(1,)+s for s in product((-1, 1), repeat=d-1)], float)
    x = x[rng.permutation(len(x))]
    x = np.vstack((x[:9], x[:1], x[9:], -x[:2]))
    f = x[:10, 1]*x[:10, 2]*x[:10, 4]
    print("d=5, n=10 (one repeated example), 9 additional evaluations")
    print("Seeded draws per kernel: 32768. Gains: 32, 1024, 65536.")
    print("biases   first MC gap   second hard-limit gaps   Euler gap")
    for a, b in product((0, 1), repeat=2):
        K, gap = first_kernel(x, f, a, b, rng)
        start, L, errors = second_kernel(K, f, b, rng)
        euler = check_flow(start, L, f)
        errors = "  ".join(f"{v:.4f}" for v in errors)
        print(f"  {a}{b}        {gap:.4f}       {errors}     {euler:.2e}")
    print("PSD, repeated inputs, sign symmetry, score formula and sample contraction passed.")


if __name__ == "__main__":
    main()
