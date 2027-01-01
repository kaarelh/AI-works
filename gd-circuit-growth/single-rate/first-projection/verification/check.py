"""Finite checks for the projection, Gaussian decomposition and pattern proof."""
from fractions import Fraction
from itertools import product, combinations
from math import prod
import numpy as np


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)), dtype=np.int64)


def project(k, groups, rule, expected_variance):
    d = k*groups
    x = cube(d)
    gates = x.reshape(-1, groups, k).prod(axis=2)
    f = rule(*gates.T)
    # Integer Walsh table, without the 1 / 2^d factor.
    terms = {}
    for level in range(k+1):
        for S in combinations(range(d), level):
            c = (x[:, S].prod(axis=1) @ f).item()
            if c:
                assert level == k
                terms[S] = c
    assert terms
    S = list(combinations(range(d), k-1))
    coefficients = np.array(
        [[terms.get(tuple(sorted((*s, i))), 0) for i in range(d)] for s in S])
    p = x @ coefficients.T
    scale = np.gcd.reduce(np.abs(p), axis=1)
    assert np.min(scale) > 0
    primitive = p // scale[:, None]
    rays, idx, sizes = np.unique(primitive, axis=0, return_inverse=True, return_counts=True)
    idx = idx.ravel()
    sums = np.zeros(len(rays), dtype=np.int64)
    np.add.at(sums, idx, f)
    conditional_variance = 1-sum(Fraction(int(z)**2, int(n)) for z, n in zip(sums, sizes))/len(x)
    assert conditional_variance == expected_variance
    assert np.any(sums != 0)
    print(f"k={k}, {d} bits. {len(rays)} positive rays, mean conditional variance {conditional_variance}.")

    # Verify that evaluating p(x) on monomials of y gives x dot grad P(y).
    y = np.arange(d)-.375
    lhs = p @ np.array([prod(y[list(s)]) for s in S])
    grad = np.zeros(d)
    for A, c in terms.items():
        for i in A:
            grad[i] += c*prod(y[j] for j in A if i != j)
    assert np.allclose(lhs, x @ grad)
    return rays, sums/len(x)


def patterns(rays, masses):
    # An isotropic normal gives a concrete admissible Gram of first-layer signs.
    gram = rays @ rays.T
    norms = np.sqrt(np.diag(gram))
    cosines = gram / norms[:, None] / norms[None, :]
    K = (2/np.pi)*np.arcsin(np.clip(cosines, -1, 1))
    n = len(rays)
    neg = np.argmin(cosines, axis=1)
    K[np.arange(n), neg] = -1
    np.fill_diagonal(K, 1.)
    assert np.array_equal(rays[neg], -rays)
    reps = np.flatnonzero(neg > np.arange(n))
    assert np.linalg.eigvalsh(K[np.ix_(reps, reps)]).min() > 1.e-5
    for activation in ['arctan', 'tanh']:
        patterns = []
        for i in range(n):
            # Use different scales for the polynomial and exponential tails.
            bias = 1000. if activation == 'arctan' else 12.
            z = np.sign(neg-np.arange(n))*(1.e8 if activation == 'arctan' else 60.)
            z[i], z[neg[i]] = bias, -bias
            if np.sign(masses[i]) == np.sign(masses[neg[i]]):
                j = np.flatnonzero(masses*masses[i] < 0)[0]
                z[j] = -bias + (10. if activation == 'arctan' else 3.)
                z[neg[j]] = -z[j]
            assert np.allclose(z[neg], -z)
            arg = z+bias
            if activation == 'tanh':
                mask = 1/np.cosh(arg)**2
            else:
                mask = 2/(np.pi*(1+arg**2))
            B = (1+K) @ (masses*mask)
            row = np.sign(B*masses[neg[i]])
            assert row[i] == -1 and (row == 1).sum() == n-1
            patterns.append(row)
        assert np.linalg.matrix_rank(patterns) == n
        print(f"Upper {activation}. All {n} isolated-ray patterns and rank {n} verified.")


def exposure():
    rng = np.random.default_rng(91254)
    m, n = 23, 5
    def normal():
        return rng.normal(size=(m, m))/np.sqrt(m)

    def projection(v):
        Q, _ = np.linalg.qr(v)
        return Q @ Q.T

    h = np.tanh(rng.normal(size=(m, n)))
    P = projection(h)
    VP = normal() @ P
    q = rng.normal(size=(m, 1))/np.cosh(VP @ h+rng.normal(size=(m, 1)))**2
    Q = projection(q)
    R, fresh = normal(), normal()
    I = np.eye(m)
    V = VP + Q @ R @ (I-P) + (I-Q) @ fresh @ (I-P)
    assert np.allclose(V @ P, VP)
    assert np.allclose((I-P) @ (V-R).T @ q, 0)
    s = np.sign(R.T @ q)
    centers = VP @ s + Q @ R @ (I-P) @ s
    raw = fresh @ (I-P) @ s
    assert np.allclose(V @ s, centers+raw-Q @ raw)
    cov = s.T @ (I-P) @ s/m
    assert np.allclose(cov, ((I-P) @ s).T @ ((I-P) @ s)/m)
    print("Forward and transpose exposures and residual covariance identity passed.")


def poles():
    c1, c2, c3 = 1.7, -1.2, .5
    for bias in [-1., .01, .25, 2.]:
        z = -bias+1j
        A, B = 1+(bias+z)**2, 1+(bias-z)**2
        p = (2/np.pi)*(c1*B+c2*A)+c3*A*B
        assert abs(p) >= 8*abs(c1*bias)/np.pi
        w = np.exp(2*bias)
        t = -1/w
        A, B = (1+w*t)**2, (w+t)**2
        p = 4*w*t*(c1*B+c2*A)+c3*A*B
        assert np.isclose(abs(p), 4*abs(c1)*(w-1/w)**2)
    print("Both complex-pole or negative-root evaluations passed.")


if __name__ == '__main__':
    def majority(a, b, c):
        return np.sign(a+b+c)

    patterns(*project(2, 3, majority, 0))
    patterns(*project(3, 1, lambda a: a, 0))
    project(2, 4, lambda a, b, c, d: majority(a, b, c*d), Fraction(1, 2))
    project(3, 4, lambda a, b, c, d: majority(a, b, c*d), Fraction(1, 2))
    exposure()
    poles()
