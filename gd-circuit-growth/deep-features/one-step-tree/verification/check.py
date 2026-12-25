#!/usr/bin/env python3
"""Finite mechanism checks. These are not simulations at the width thresholds."""
import os
for key in ('OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS', 'OMP_NUM_THREADS'):
    os.environ[key] = '1'

from itertools import product
import numpy as np


def cube(n):
    return np.array(list(product((-1., 1.), repeat=n)))


def odd_gates(q):
    x = cube(q)
    h = cube(len(x) // 2)
    return x, np.column_stack([h, -h[:, ::-1]])


def kernel():
    # Tensor Gauss-Hermite quadrature, with the hard-tanh kink left intact.
    x, gates = odd_gates(3)
    z, a = np.polynomial.hermite.hermgauss(180)
    z *= np.sqrt(2)
    a /= np.sqrt(np.pi)
    for activation in [np.tanh, lambda t: np.clip(t, -1., 1.)]:
        f = activation(z)
        one = np.dot(a, f**2)
        third = np.sum((a*f)[:, None]*a[None, :]*
                       activation((z[:, None] + np.sqrt(8)*z[None, :])/3))
        assert one - 3*third > 0.01
        gram = x @ x.T
        K = np.sign(gram)*np.where(abs(gram) == 3., one, third)
        signed = (gates @ K / 8)*gates
        np.testing.assert_allclose(signed.min(), (one - 3*third)/4, atol=1.e-12)
        assert signed.min() > 0.
    print('Both quadrature kernels recovered the signs of all 16 odd ternary gates.')


def fourier():
    for q in [3, 5]:
        x, gates = odd_gates(q)
        gates = gates[np.all(gates @ x != 0., axis=1)]
        first = gates @ x / len(x)
        singleton = np.sum(first**2, axis=1)
        assert np.all(singleton < 1)
        votes = np.sign(x @ x.T)
        best = np.max(np.abs(gates @ votes.T / len(x)), axis=1)
        assert (best == 1).sum() == 2**q
        assert np.all(best[best < 1] <= 1 - 2.**(1-q))
        print(f'Arity {q} has {len(gates)} odd gates with nonzero correlations, '
              f'of which {2**q} are signed majorities.')

    x = cube(5)
    sets = (x + 1.)/2
    chars = np.prod(x[:, None, :]**sets[None, :, :], axis=2)
    majority = np.sign(x.sum(axis=1))
    square = (majority @ chars / 32)**2
    np.testing.assert_allclose(square @ sets, np.full(5, 3/8))
    gate = x.prod(axis=1)*np.where(abs(x.sum(axis=1)) == 5, -1, 1)
    np.testing.assert_allclose(gate @ x / 32, np.full(5, -1/8))
    r = -np.mean(gate*majority)
    # Place a defective gate under any subset of five children. Enumerate the
    # joint pair law at the parent and compare with the spectral recursion.
    for mask in sets:
        ri = np.where(mask, r, 1.)
        joint = np.prod((1 + x[:, None, :]*x[None, :, :]*ri)/4, axis=2)
        direct = majority @ joint @ majority
        spectral = square @ np.prod(ri**sets, axis=1)
        hit = square @ ((sets @ mask) > 0)
        assert abs(direct - spectral) < 1.e-12
        assert hit/32 <= (1-direct)/2 <= hit
    print('The branching criterion passed all 32 choices of first defects below a five-bit vote.')


def gradient():
    # Root vote over three bottom triples. One full cube, common physical
    # parameterization, including the factor gamma in both derivatives.
    rng = np.random.default_rng(314)
    m = 11
    sigma = m**(-1/6)
    X = cube(9).reshape(-1, 3, 3)
    y = np.sign(X[:, 0, :].prod(axis=1)
                - np.sign(X[:, 1, :].sum(axis=1)) + X[:, 2, 1])
    for gamma in [sigma, 1.]:
        M = m*m if gamma == sigma else int(np.ceil(m**(5/3)))
        U = rng.normal(size=(3, M, 3))/np.sqrt(3)
        W = rng.normal(size=(3, m, M))*sigma/(gamma*np.sqrt(M))
        V = rng.normal(size=(3, m))/np.sqrt(3*m)
        params = [U, W, V]
        direction = [rng.normal(size=a.shape)/np.sqrt(a.size) for a in params]
        for smooth in [True, False]:
            act = np.tanh if smooth else lambda z: np.clip(z, -1, 1)
            slope = (lambda h: 1-h*h) if smooth else (lambda h: abs(h) < 1)

            def predict(u, w, v):
                b = act(np.einsum('trj,rij->tri', X, u))
                h = act(gamma*np.einsum('tri,rki->trk', b, w))
                f = act(np.einsum('trk,rk->t', h, v))
                return b, h, f

            b, h, f = predict(*params)
            root = (f - y)*slope(f)
            k = root[:, None, None]*V[None, :, :]*slope(h)
            back = gamma*np.einsum('trk,rki->tri', k, W)*slope(b)
            gradients = [np.einsum('tri,trj->rij', back, X)/len(y),
                         gamma*np.einsum('trk,tri->rki', k, b)/len(y),
                         np.einsum('t,trk->rk', root, h)/len(y)]

            def loss(step):
                values = [v + step*d for v, d in zip(params, direction)]
                return np.mean((predict(*values)[2] - y)**2)/2

            analytic = sum(np.sum(g*d) for g, d in zip(gradients, direction))
            eps = 1.e-7
            difference = (loss(eps) - loss(-eps))/(2*eps)
            assert abs(difference - analytic) < 1.e-7
            # Verify the exact bottom matrix update against an explicit
            # empirical kernel sum. This includes the true residual and masks.
            for i in range(3):
                gram = b[:, i] @ b[:, i].T / M
                lhs = -gamma/m*b[:, i] @ gradients[1][i].T
                rhs = -(gamma**2*M/m)*gram @ k[:, i] / len(y)
                np.testing.assert_allclose(lhs, rhs, atol=1.e-11)
    print('Four nine-bit finite gradients and all twelve bottom kernel increments passed.')


def reuse():
    # Isolated forward mechanism with ideal saturated signs in the children.
    # Matrices at all sites are independent. The same entries are then
    # used first in reverse and subsequently in the forward computation.
    rng = np.random.default_rng(719)
    m, k = 32, 8192
    root = rng.normal(size=(3, m))/np.sqrt(3*m)
    patterns = cube(3)
    expected = np.sign(patterns.sum(axis=1))
    sites = []
    for G in root:
        W = rng.normal(size=(3, m, k))/np.sqrt(3*k)
        child_G = np.einsum('ijk,j->ik', W, G)
        h = np.tanh(patterns @ np.einsum('ijk,ik->ij', W, np.sign(child_G)))
        assert np.all(np.sign(h @ G) == expected)
        sites.append(h @ G)
    scores = np.array(list(product(*sites))).sum(axis=1)
    truth = np.sign(np.array(list(product(expected, repeat=3))).sum(axis=1))
    assert np.all(truth*scores > 0)
    print('Reusing transpose directions gave the correct two-level vote on all 512 sign patterns.')


if __name__ == '__main__':
    kernel()
    fourier()
    gradient()
    reuse()
