"""Finite checks of gradients, moment formulas and the reference score.

Requires Python 3 and NumPy. The high-dimensional sums use overlap counts.
These computations do not certify the asymptotic theorem.
"""
from itertools import product
from math import comb, pi, sqrt

import numpy as np


def gradient_check():
    rng = np.random.default_rng(8291)
    m, d, n = 13, 9, 23
    X = rng.choice([-1, 1], (d, n))
    Y = rng.choice([-1, 1], n)
    theta = [rng.normal(size=(m, d)) / sqrt(d), rng.normal(size=(m, m)),
             rng.normal(size=m), rng.normal(size=m)]
    move = [rng.normal(size=array.shape) for array in theta]

    def eval_at(theta):
        W, B, b, a = theta
        h = np.maximum(W @ X, 0.)
        u = np.maximum(b[:, None] + B @ h / m, 0.)
        residual = a @ u / m - Y
        g = (u > 0) * a[:, None] * residual[None, :] / (n*m)
        return (np.mean(residual**2) / 2,
                [((B.T @ g / m) * (h > 0)) @ X.T, g @ h.T / m,
                 g.sum(axis=1), u @ residual / (n*m)])

    _, grads = eval_at(theta)
    for j in range(4):
        def value(s):
            point = theta[:]
            point[j] = point[j] + s * move[j]
            return eval_at(point)[0]
        eps = 1e-6
        fd = (value(eps) - value(-eps)) / (2 * eps)
        assert abs(fd - (grads[j] * move[j]).sum()) < 1e-8
    print("All four parameter blocks passed the finite-difference check.")


def brute_moments(k=5):
    # Enumerate the relevant bits. I is absent from the target.
    X = np.array(list(product([-1, 1], repeat=2*k+2)), dtype=float)
    c1, c2 = X[:, 0], X[:, 1]
    U, V = X[:, 2:2+k], X[:, 2+k:]
    R, T = U.sum(1), V.sum(1)
    A = (c1 == c2) * np.sign(R + c1 + c2)
    r = V.prod(1) * (1 - 2*(np.abs(T) == 1))
    J = (c1 != c2) * U.prod(1) * r
    p = comb(k, k // 2) / 2**k
    assert np.allclose((A + J) @ X / len(X),
                       [p, p] + [(k-1)*p/(2*k)]*k + [0]*k)
    assert np.allclose(r @ V / len(X), -4*(-1)**(k//2)*p/k)
    assert np.allclose(np.mean(U.prod(1)*np.sign(R)),
                       (-1)**(k//2)*comb(k-1, k//2)/2**(k-1))
    print("Direct enumeration passed the control, block and parity moment formulas.")


def binomial(n):
    return np.array([comb(n, j) / 2**n for j in range(n+1)])


def overlaps(k, positives):
    # Array of probabilities by (number of + bits of Y, number of matches X=Y).
    a = positives
    p = np.zeros((k+1, k+1))
    for pplus, wplus in enumerate(binomial(a)):
        for pminus, wminus in enumerate(binomial(k-a)):
            p[pplus+pminus, pplus + k-a-pminus] += wplus * wminus
    return p


def score_check(k):
    d = 3*k + 2
    mass = binomial(k)
    levels = np.arange(-k, k+1, 2)
    parity = (-1.) ** ((k-levels)//2)
    reverse = parity * (1-2*(np.abs(levels) == 1))
    p = mass[k//2]
    theta = (k-1)*p/(2*k)
    lam = 2*k/(k-1)
    L = 100*sqrt(d)*theta/(2*sqrt(2))
    slope = theta*(1/d + L**2 * (k + 2*lam**2))/4
    nu = -4*(-1)**(k//2)*p/k
    overlap = np.array([overlaps(k, a) for a in range(k+1)])
    # V and I overlaps with r(Y_V) integrated, except for the U and control terms.
    V = np.einsum('i,aib->ab', reverse, overlap)
    min_ratio, max_ratio, minscaled, minabs = 1e5, 0., 1e5, 1e5
    gaps = []
    for csum in [-2, 0, 2]:
        # If Y's controls differ then their match count is either 1 (equal X)
        # or uniform on {0,2} (opposite X).
        C = np.array([.5, 0., .5] if csum == 0 else [0., 1., 0.])
        other = np.convolve(binomial(k), C)
        V_I = np.array([np.convolve(w, other) for w in V])
        # Combine with every possible U overlap by an extra axis.
        rho = (2*(np.arange(k+1)[:, None] + np.arange(2*k+3)) - d)/d
        for a in range(k+1):
            s = levels[a] + lam * csum
            t = levels
            norm = np.sqrt((1+(L*s)**2)*(1+(L*t)**2))
            r0 = (L**2*s*t) / norm
            deriv = 1/4 + np.arcsin(r0)/(2*pi)
            Ds = np.dot(parity * mass, deriv)
            minabs = min(minabs, abs(Ds)*sqrt(k))
            # Arc-cosine kernel, subtract the same value at rho=0 to
            # reduce cancellation as the V sum has zero mass.
            corr = np.clip(r0[:, None, None] + rho[None, :, :]/norm[:, None, None], -1., 1.)
            arc = lambda z: np.sqrt(np.maximum(0., 1.-z*z)) + (pi-np.arccos(z))*z
            K = norm[:, None, None]*(arc(corr)-arc(r0)[:, None, None])/(2*pi)
            integrated = np.einsum('i,ij,ijl->l', parity, overlap[a], K)
            gJ = .5 * (V_I @ integrated)
            ratios = np.diff(gJ)/(nu*Ds/d)
            assert np.all(ratios > 0)
            min_ratio = min(min_ratio, ratios.min())
            max_ratio = max(max_ratio, ratios.max())
            minscaled = min(minscaled, np.min(np.abs(np.diff(gJ))) * k**3)
            gaps.append([slope*s + gJ.min(), slope*s + gJ.max()])
    gaps.sort()
    assert min(y[0] - x[1] for x, y in zip(gaps, gaps[1:])) > 0
    print(f"{k:2d}  {minabs:.5f}  {minscaled:.5f}  [{min_ratio:.5f}, {max_ratio:.5f}]")


if __name__ == '__main__':
    gradient_check()
    brute_moments()
    print("Reference score using the majority representation, all S and T levels")
    print(" k  min|D|sqrt(k), min adjacent gap times k^3, ratio gap/leading prediction")
    for k in [11, 15, 21, 31, 41]:
        score_check(k)
