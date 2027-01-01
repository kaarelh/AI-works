#!/usr/bin/env python3
"""Finite checks for Faster learning through a trainable hidden matrix.
Uses Python 3 and NumPy.
"""
from itertools import product
from math import erf

import numpy as np


def gelu(z):
    return z * (1 + np.vectorize(erf)(z/np.sqrt(2))) / 2


def deriv(z):
    return ((1 + np.vectorize(erf)(z/np.sqrt(2))) / 2
            + z*np.exp(-z*z/2)/np.sqrt(2*np.pi))


def second(z):
    return (2-z*z)*np.exp(-z*z/2)/np.sqrt(2*np.pi)


def gradient():
    d, m = 5, 9
    rng = np.random.default_rng(21)
    x = np.asarray(list(product((-1., 1.), repeat=d)))
    y = np.sign(x[:, [0, 2, 4]].sum(1))
    b = rng.standard_normal((m, d))/np.sqrt(d)
    w = rng.standard_normal((m, m))/np.sqrt(m)
    a = rng.standard_normal(m)/np.sqrt(m)
    h = np.tanh(x @ b.T)
    u = h / np.sqrt(m)
    z = h @ w.T
    v = u.T @ y/len(x)
    da = gelu(z).T @ y/len(x)/np.sqrt(m)
    dw = (a*deriv(z)).T @ (y[:, None]*u)/len(x)
    np.testing.assert_allclose(da, w @ v / 2, atol=1e-13)
    np.testing.assert_allclose(dw, np.outer(a, v) / 2, atol=1e-13)
    for row in second(z).T:
        assert np.linalg.norm(u.T @ ((row*y)[:, None]*u)) < 1e-12

    # All arrays take one ordinary squared-loss step on a nonsymmetric sample.
    ids = rng.choice(len(x), 11, replace=False)
    xx, yy, hh, zz = x[ids], y[ids], h[ids], z[ids]
    r = yy - gelu(zz) @ a/np.sqrt(m)
    gradz = -r[:, None]*deriv(zz)*a/(len(ids)*np.sqrt(m))
    grads = [((gradz @ w)*(1-hh**2)).T @ xx,
             gradz.T @ hh, -gelu(zz).T @ r/(len(ids)*np.sqrt(m))]
    eps = 1e-5

    def loss():
        pred = gelu(np.tanh(xx @ b.T) @ w.T) @ a/np.sqrt(m)
        return np.mean((yy-pred)**2)/2

    for par, grad in zip((b, w, a), grads):
        for idx in np.ndindex(par.shape):
            val = par[idx]
            par[idx] = val + eps
            plus = loss()
            par[idx] = val - eps
            minus = loss()
            par[idx] = val
            assert abs((plus-minus)/(2*eps) - grad[idx]) < 1e-9
    print("GELU odd-part identities and all physical gradient coordinates passed.")


def matrix_identities():
    rng = np.random.default_rng(816)
    eta = .2
    q = eta/2
    levels = np.array([1., .1, .03, .004, .0003])
    y = rng.standard_normal(len(levels))
    y /= np.linalg.norm(y)
    diag = np.sqrt(levels)
    ident = np.eye(1+len(levels))
    a = ident[:, 0].copy()
    W = ident[:, 1:].copy()
    for _ in range(320):
        p = W.T @ a / 2
        r = y - p*diag
        v = r*diag
        D = (a @ a + 2*q*(p @ v))*np.eye(len(levels)) + W.T @ W
        aa, WW = a + q*(W @ v), W + q*np.outer(a, v)
        pp = WW.T @ aa / 2
        rr = y - pp*diag
        np.testing.assert_allclose(pp-p, q/2*(D @ v), atol=1e-13)
        np.testing.assert_allclose((WW @ WW.T-np.outer(aa, aa))
                                   -(W @ W.T-np.outer(a, a)),
                                   q*q*((v @ v)*np.outer(a, a)
                                        - np.outer(W @ v, W @ v)), atol=1e-13)
        step2 = np.sum((aa-a)**2)+np.sum((WW-W)**2)
        identity = 2*q*((r-rr) @ r)-2*q**3*(p @ v)*(v @ v)
        assert abs(step2-identity) < 1e-12
        assert rr @ rr <= r @ r + 1e-12
        W, a = WW, aa
    print("Product, balance, movement and descent identities passed for 320 steps.")


def parity():
    print("Single-character reference with eta=0.1")
    print("lambda    steps until error<0.1   readout^2   feature gain   tangent error")
    # For a parity, only the extra basis vector and its own feature are active.
    for lam in [.01, .001, .0001, .00001]:
        v1, v2 = 1., 0.
        q = .05
        root = np.sqrt(lam)
        for step in range(1000000):
            residual = 1 - v1*v2*root
            if residual < .1:
                break
            v = root*residual
            v1, v2 = v1 + q*v*v2, v2 + q*v*v1
        else:
            raise ValueError("Threshold not reached")
        norm = v1*v1+v2*v2
        tangent = (1-q*lam)**step
        assert 1.7 < norm*root < 2.1
        print(f"{lam:7g} {step:14d} {norm:19.4f} {norm:12.4f} {tangent:15.5f}")


if __name__ == "__main__":
    gradient()
    matrix_identities()
    parity()
