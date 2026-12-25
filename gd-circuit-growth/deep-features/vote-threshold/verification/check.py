#!/usr/bin/env python3
"""Finite checks of the score, branching and ambiguity calculations."""
import os
for key in ('OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS', 'OMP_NUM_THREADS'):
    os.environ[key] = '1'

from itertools import product
from math import exp, expm1, log, sqrt, pi
import numpy as np


def cube(n):
    return np.array(list(product((-1., 1.), repeat=n)))


def kernels():
    z, w = np.polynomial.hermite.hermgauss(180)
    z *= np.sqrt(2)
    w /= np.sqrt(np.pi)
    for phi in [np.tanh, lambda t: np.clip(t, -1., 1.)]:
        a = np.dot(w, phi(z)**2)
        b = np.sum((w*phi(z))[:, None] * w[None, :] *
                   phi((z[:, None]+np.sqrt(8)*z[None, :])/3))
        assert a > 3*b > 0
        yield a, b


def local_table_and_moments(a, b):
    x = cube(3)
    gram = x @ x.T
    kernel = np.sign(gram) * np.where(abs(gram) == 3, a, b)
    half = cube(4)
    gates = np.column_stack([half, -half[:, ::-1]])
    scores = (gates @ kernel / 8)*gates
    counts = np.abs(half @ x[:4].prod(axis=1))
    minima = {4: (a-3*b)/4, 2: (a-b)/4, 0: (a+b)/4}
    for i, u in enumerate(counts):
        assert abs(scores[i].min()-minima[u]) < 1.e-12
        assert np.isclose(scores[i, :4], minima[u]).sum() == (3 if u == 2 else 4)
    assert list(np.bincount(counts.astype(int))) == [6, 0, 8, 0, 2]

    # One majority with three different bottom gates. All 512 labeled inputs
    # enter the same three signed observations, with their shared output bit.
    ids = np.array(list(product(range(8), repeat=3)))
    choice = np.array([np.flatnonzero(counts == k)[0] for k in (4, 2, 0)])
    y = np.sign(gates[choice, ids].sum(axis=1))
    assert np.all(y != 0)
    s2 = (a*a+3*b*b)/4
    for patterns in product(range(4), repeat=3):
        j = np.array(patterns)
        z = gates[choice, j]*kernel[j, ids]*y[:, None]
        np.testing.assert_allclose(z.mean(axis=0), scores[choice, j]/2, atol=1.e-12)
        np.testing.assert_allclose(z.T @ z/512, s2*np.eye(3), atol=1.e-12)
        noisy = np.concatenate([z, z, z, -z])  # Flip the label with probability 1/4.
        np.testing.assert_allclose(noisy.mean(axis=0), scores[choice, j]/4, atol=1.e-12)
        np.testing.assert_allclose(noisy.T @ noisy/2048, s2*np.eye(3), atol=1.e-12)
    # Distinct non-antipodal columns have a strict second-moment gap.
    for g in gates:
        signed = g[:, None]*kernel
        for i in range(4):
            for j in range(i):
                assert np.mean(((signed[i]+signed[j])/2)**2) < s2
    return minima, s2


def majority_checks(q):
    x = cube(q)
    subsets = (x+1)/2
    chars = np.prod(x[:, None, :]**subsets[None, :, :], axis=2)
    maj = np.sign(x.sum(axis=1))
    weights = (maj @ chars / len(x))**2
    rho = np.mean(maj*x[:, 0])
    np.testing.assert_allclose(weights @ subsets, np.full(q, rho))
    assert q*rho > 1 > q*rho*rho
    assert weights[0] == 0
    for k in range(q+1):
        # First k coordinates forced positive. Bound on the chance that
        # the root changes when they are all switched to negative.
        plus = np.sign(k+x[:, k:].sum(axis=1))
        minus = np.sign(-k+x[:, k:].sum(axis=1))
        assert np.mean(plus != minus) <= k*rho+1.e-12
    # Check all arrangements of 0, 1 or 2 wrong pairs per child.
    for corr in product((1., .5, 0.), repeat=q):
        c = np.array(corr)
        joint = np.prod((1+x[:, None, :]*x[None, :, :]*c)/4, axis=2)
        spectral = weights @ np.prod(c**subsets, axis=1)
        assert abs(maj @ joint @ maj - spectral) < 1.e-12


def lift(e):
    # For ternary majority the branching law picks one child with
    # probability 3/4 or three with probability 1/4. The input is
    # 1 minus the bottom correlation to avoid cancellation near 1.
    return e*(1.5-e*(.75-.25*e))


def root_error(e, height):
    for _ in range(height):
        e = lift(e)
    return e/2


def curves(minima, s2):
    I = {k: c*c/(2*s2) for k, c in minima.items()}
    assert I[4] < I[2] < I[0]
    h = 500
    vals = []
    for x in (-5., 0., 5.):
        t = h*log(1.5)-.5*log(h)+x
        p = 4*exp(-t)/sqrt(4*pi*t)
        vals.append(root_error(-expm1(-p/2), h))
    assert .49 < vals[0] <= .5 and 0 < vals[-1] < .01
    assert vals[0] > vals[1] > vals[2]

    # Two different arrangements of 3**(h-k) parities. In both
    # arrangements the remaining bottom gates are input projections.
    h, k = 100, 10
    T = h*log(1.5)/(2*I[4])

    def bottom(i):
        t = I[i]*T
        return -expm1(-2*exp(-t)/sqrt(4*pi*t))

    def one_special(rare, common):
        # The singleton subsets each have mass 1/4.
        return (rare+2*common+1-(1-rare)*(1-common)**2)/4

    def mix(rare, common, levels):
        for _ in range(levels):
            # Stable version of one_special at extremely small errors.
            rare, common = ((rare+2*common+rare+(1-rare)*common*(2-common))/4,
                            lift(common))
        return rare

    assert abs(one_special(.8, .2)-mix(.8, .2, 1)) < 1.e-12
    a, b = bottom(4), bottom(0)
    clustered = mix(2*root_error(a, h-k), 2*root_error(b, h-k), k)/2
    dispersed = root_error(mix(a, b, k), h-k)
    assert 0 < clustered < .001 and .49 < dispersed <= .5


def random_orientations():
    # Enumerate all 512 orientations and all 512 inputs on the nine
    # bottom bits, after the independent odd gates have produced them.
    signs = cube(9)
    oriented = signs[:, None, :]*signs[None, :, :]
    blocks = oriented.reshape(512, 512, 3, 3)
    votes = np.sign(blocks.sum(axis=3))
    outputs = np.sign(votes.sum(axis=2))
    direct = outputs @ outputs.T/512

    def L(c):
        return (c.sum(axis=-1)+c.prod(axis=-1))/4

    child = L(blocks)
    predicted = L(child)
    np.testing.assert_allclose(predicted, direct, atol=1.e-12)
    assert np.all(abs(predicted) <= abs(child).mean(axis=-1))
    assert np.mean(direct**2) <= (1/4)**2


if __name__ == '__main__':
    for a, b in kernels():
        curves(*local_table_and_moments(a, b))
    print('Both kernels passed 16 odd gates and 64 three-site tests with clean and noisy labels.')
    random_orientations()
    print('All 512 x 512 pairs of bottom sign orientations passed the overlap recursion.')
    for q in (3, 5):
        majority_checks(q)
    print('Majorities of three and five passed the ambiguity and branching identities.')
    print('The ternary branching curves separate clustered and dispersed parity placements.')
