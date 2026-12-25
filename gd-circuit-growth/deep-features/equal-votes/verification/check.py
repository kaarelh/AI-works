#!/usr/bin/env python3
"""Finite checks for the deterministic message recursion and Fourier argument."""
import os
for key in ('OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS', 'OMP_NUM_THREADS'):
    os.environ[key] = '1'

from math import sqrt, exp, pi, erf
from itertools import product
import numpy as np

BETA = sqrt(2/pi)


def cube(n):
    return np.array(list(product((-1., 1.), repeat=n)))


def functions():
    # Gauss-Hermite quadrature for tanh.
    x, w = np.polynomial.hermite.hermgauss(200)
    x *= sqrt(2)
    w /= sqrt(pi)

    def smooth(v):
        h = np.tanh(sqrt(v)*x)
        f = np.dot(w, 1-h*h)
        g = np.dot(w, h*h)
        if v:
            # Gaussian integration by parts.
            assert abs(np.dot(w, x*h)-sqrt(v)*f) < 1.e-6
        return f, g

    def clipped(v):
        if v == 0:
            return 1., 0.
        z = 1/sqrt(v)
        f = erf(z/sqrt(2))
        g = v*(f-BETA*z*exp(-z*z/2)) + 1-f
        return f, g

    return smooth, clipped


def recursion(fn):
    grid = np.linspace(0., 4., 4001)
    f, g = np.array([fn(v) for v in grid]).T
    assert min(f[grid <= .75])**2 > 2/5
    assert np.all(f > 0)
    assert np.all((g >= 0) & (g < 1))

    # Two complete ternary levels. Every triple of child messages
    # occurs with product probability exactly 1/8 or 1/512 here.
    D = BETA*cube(1).ravel()
    U = np.ones_like(D)
    for _ in range(2):
        idx = np.array(list(product(range(len(D)), repeat=3)))
        A = D[idx].sum(axis=1)/sqrt(3)
        R = U[idx].mean(axis=1)
        V = A*A + R
        v = np.mean(D**2)
        np.testing.assert_allclose(np.mean(A**2), v)
        np.testing.assert_allclose(np.mean(A**4), np.mean(D**4)/3+2*v*v)
        D = A*np.interp(V, grid, f)
        U = np.interp(V, grid, g)
        assert 0 < np.mean(D**2) < v

    # Large width ratios turn the least favorable ternary margin
    # into a signal close to the fully saturated magnitude. Use the
    # integration-by-parts form without differentiating a steep tanh.
    eps = BETA / 8
    A = sqrt(1000/3)*(BETA-3*eps)
    w = A*A + 1
    if fn.__name__ == 'smooth':
        x = np.linspace(0., 9., 40001)
        val = x*np.tanh(sqrt(w)*x)*np.exp(-x*x/2)
        signed = A/sqrt(w)*BETA*np.sum((val[1:]+val[:-1])/2)*(x[1]-x[0])
    else:
        signed = A*fn(w)[0]
    assert BETA-eps < signed < BETA


def spectrum():
    # For two ternary votes above independent bits, the spectral sizes
    # have probability generating function F(F(z)), F(z)=(3z+z^3)/4.
    X = cube(9)
    label = np.sign(np.sign(X.reshape(-1, 3, 3).sum(axis=2)).sum(axis=1))
    sets = (X+1)/2
    chars = np.prod(X[:, None, :]**sets[None, :, :], axis=2)
    coef = label @ chars/len(label)
    size = sets.sum(axis=1)
    for z in (0., .1, .3, .5, 1.):
        F = lambda u: (3*u+u**3)/4
        assert abs(coef**2 @ z**size-F(F(z))) < 1.e-12

    # Direct test of the characteristic function decomposition, with
    # sign inputs playing the role of the normalized signal at the cut.
    for t in (.1, 1., 2., 3.4):
        alpha, delta = np.cos(t/3), 1j*np.sin(t/3)
        direct = np.mean(label*np.exp(1j*t*X.sum(axis=1)/3))
        fourier = coef @ (alpha**(9-size)*delta**size)
        assert abs(direct-fourier) < 1.e-12


if __name__ == '__main__':
    for fn in functions():
        recursion(fn)
    print('Both activations passed the variance, fourth-moment and margin checks.')
    spectrum()
    print('All 512 inputs passed the spectral size and characteristic function checks.')
