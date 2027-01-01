"""Finite checks illustrating the two theorems, without asymptotic claims."""
from itertools import combinations, product
from math import atanh, comb

import numpy as np


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)))


def parity():
    X = cube(3)
    for w in (0.014, 0.3, 1, 10):
        f = np.tanh(w * X.sum(axis=1))
        h = f - X @ (X.T @ f / len(X))
        c = (np.tanh(3*w) - 3*np.tanh(w)) / 4
        assert c < 0
        assert np.max(np.abs(h - c*X.prod(axis=1))) < 1e-14
    # Characterize all odd, linearly orthogonal signs on four bits.
    X = cube(4)
    half = cube(8)
    signs = np.concatenate((half, -half[:, ::-1]), axis=1)
    signs = signs[((signs @ X) == 0).all(axis=1)]
    assert len(signs) == 8
    choices = [s * X[:, I].prod(axis=1) for s in (-1, 1)
               for I in combinations(range(4), 3)]
    for y in signs:
        assert any(np.array_equal(y, c) for c in choices)
    assert all(2*comb(n, n//2) < 2**n - 4 for n in range(5, 100))
    print("Three-bit tanh identity and complete four-bit sign enumeration passed.")


def one_sign():
    # Fourier square lower bound and counts by pairs, in exact integers.
    X = cube(7)
    sets = [I for k in range(8) for I in combinations(range(7), k)]
    chi = np.stack([X[:, I].prod(axis=1) for I in sets], axis=1)
    b = np.random.default_rng(109).integers(0, 10, len(sets), dtype=np.int64)
    f = chi @ b
    v = b @ b
    assert ((f*f - v)**2).sum() >= 2*len(X)*(v*v - (b**4).sum())
    s = sum(comb(len(I), 2)*c*c for I, c in zip(sets, b))
    t = 0
    for i, j in combinations(range(7), 2):
        def values(a, z):
            return f[(X[:, i] == a) & (X[:, j] == z)]
        deriv = values(1, 1)-values(-1, 1)-values(1, -1)+values(-1, -1)
        t += deriv @ deriv
    assert t == 4*len(X)*s
    print("One-sign square bound and pair counting passed.")


def saturation():
    X = cube(6)
    t = np.array([.91, .38, .27, .06, .016, .001])
    w = np.array([atanh(a)/2 for a in t])
    P = (1-t*X).prod(axis=1)
    def remove_low(u):
        return u - u.mean() - X @ (X.T @ u / len(X))
    for w0 in (2., 4., 6.):
        B = 2*np.exp(-2*w0)*np.cosh(2*w).prod()
        U = 1-np.tanh(w0 + X @ w)
        assert abs(U-B*P/(1+B*P/2)).max() < 1e-14
        V = remove_low(U/B-P)
        bound = sum((8*B*t[i]*t[j])**2 *
                    np.mean((P/(1-t[i]*X[:, i])/(1-t[j]*X[:, j]))**4)
                    for i, j in combinations(range(6), 2))
        assert np.mean(V**2) < bound
    print("Saturation expansion and relative error estimate passed.")


def maxima():
    h = 1 / np.sqrt(3)
    lam = h**3
    for a, b in product((-1, 1), repeat=2):
        e = np.array([a*h, b*h, a*b*h, 0., 0.])
        H = np.zeros((5, 5))
        for i, j in combinations(range(3), 2):
            H[i, j] = H[j, i] = e[3-i-j]
        assert np.linalg.norm(H @ e - 6*lam*e) < 1e-14
        P = np.eye(5) - np.outer(e, e)
        vals = np.linalg.eigvalsh(P @ H @ P - 3*lam*P)
        expected = lam * np.array([-6., -6., -3., -3., 0.])
        assert np.max(abs(vals - expected)) < 1e-14
    print("Spherical Hessians at all four positive parity maxima passed.")


if __name__ == "__main__":
    parity()
    one_sign()
    saturation()
    maxima()
