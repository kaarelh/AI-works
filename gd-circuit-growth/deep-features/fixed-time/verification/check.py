#!/usr/bin/env python3
"""Finite consistency checks for the fixed-time manuscript. Python 3 and NumPy."""
from fractions import Fraction as F
from itertools import product

import numpy as np


def cube(k):
    return np.asarray(list(product((-1.0, 1.0), repeat=k)))


def projection(x):
    b = np.column_stack([np.ones(len(x)), x])
    return b @ b.T / len(b)


def variance_identity():
    # First two coefficients from the affine input displacement and its
    # weight-one noise scale. These rational values need no quadrature.
    count = 0
    for u1, u2, m1, m2 in product(map(F, [-2, -1, 0, 1, 2]), repeat=4):
        # The equation xi' = -2 xi m' integrates to xi = exp(-2m).
        xi1, xi2 = -2*m1, -2*m2 + 2*m1**2
        var1, var2 = 2*xi1, 2*xi2 + xi1**2
        log1, log2 = -2*u1 + 2*var1, -2*u2 + 2*var2
        d1, d2 = log1, log2 + log1**2 / 2
        j1, j2 = u1 + 4*m1, u2 + 4*m2
        assert d1 == -2*j1
        assert (d2 - 2*j1**2 + 2*j2) / 16 == m1**2
        count += 1
    print(f'Variance and scalar time identities passed {count} exact rational tests.')


def clock_and_chain():
    # The first projection vanishes on half of the inputs. The time function
    # uses the average over the cube, including this atom.
    x = cube(5)
    pi = projection(x)
    y = x[:, 0] + x[:, 1] + x[:, 1]*x[:, 2] + x[:, 2]*x[:, 3] + x[:, 3]*x[:, 4]
    p = pi @ y
    assert y.mean() == 0 and (p == 0).sum() == 16
    P = 0.4*p
    rng = np.random.default_rng(341)
    u, v = rng.normal(size=(2, len(x)))
    profile = np.zeros_like(p)
    m = 0.
    for t in np.arange(1, 301) * 1.e-4:
        # Arbitrary bounded quadratic corrections to residual and variance.
        rz = (y - t*P + t*t*u)*np.exp(0.5*t*t*v)
        delta = 1.e-4*(pi @ rz + 4*rz.mean())
        old = profile
        profile = profile + delta
        new_m = m + 1.e-4*np.mean(rz*(old + profile)/2)
        assert new_m**2 > m**2
        # Midpoint product gives exact telescoping on this grid.
        assert abs(new_m - (np.mean(profile**2) - 0.8*profile.mean()**2)/2) < 1.e-13
        m = new_m
    # The ordinary chain computes exactly one new coordinate per projection.
    for k in range(2, 7):
        x = cube(k)
        pi = projection(x)
        y = x[:, 0] + (x[:, :-1]*x[:, 1:]).sum(axis=1)
        cols = [np.ones(len(x))]
        for i in range(k):
            cols.append(pi @ (y*cols[-1]))
            assert np.max(np.abs(cols[-1] @ x[:, i:] / len(x) -
                                 np.eye(k-i)[0])) < 1.e-12
        assert np.linalg.matrix_rank(np.column_stack(cols)) == k+1
    print('Strict scalar time on a centered example with an atom and chain ranks 2 through 6 passed.')


def feedback_impulses():
    # Independent finite deterministic row equation. Check the causal
    # derivative recurrence at every impulse time, in both directions.
    rng = np.random.default_rng(81)
    steps, n, dt = 7, 5, 0.07
    V, g, A = rng.normal(size=(3, steps, n))
    S, R = rng.normal(size=(2, steps, steps, n, n)) / np.sqrt(n)
    w = rng.normal(size=n)

    def evaluate(F, G):
        z, d, h, k = np.zeros((4, steps, n))
        for t in range(steps):
            z[t] = F[t] + dt*sum(S[t, u] @ k[u] for u in range(t))
            h[t] = np.tanh(z[t])
            d[t] = G[t] + A[t]*h[t] + dt*sum(R[t, u] @ h[u] for u in range(t))
            k[t] = (1 - h[t]**2)*d[t]
        return h, k, d

    h, k, d = evaluate(V, g)
    a = 1 - h*h
    c = -2*h*a*d + a*a*A
    for s, forward in product(range(steps), [True, False]):
        H, K = np.zeros((2, steps, n))
        if forward:
            H[s], K[s] = a[s]*w, c[s]*w
        else:
            K[s] = a[s]*w
        for t in range(s+1, steps):
            Z = S[t, s] @ K[s] + dt*sum(S[t, u] @ K[u] for u in range(s+1, t))
            B = R[t, s] @ H[s] + dt*sum(R[t, u] @ H[u] for u in range(s+1, t))
            H[t], K[t] = a[t]*Z, c[t]*Z + a[t]*B
        expected = np.array([H, K])
        expected[:, s+1:] *= dt
        eps = 1.e-5
        impulse = np.zeros_like(V)
        impulse[s] = eps*w

        def shifted(sign):
            return np.array(evaluate(V + sign*forward*impulse,
                                     g + sign*(not forward)*impulse)[:2])

        fd = (shifted(1.) - shifted(-1.)) / (2*eps)
        assert np.max(np.abs(expected - fd)) < 1.e-8
    print('Forward and reverse memory derivatives agreed with 14 independent finite differences.')


def saturated_input():
    # First layer with a nontrivial deterministic reverse response.
    # In the infinite-bias limit the derivatives are independent of it.
    x = cube(3)
    pi = projection(x)
    y = x[:, 0] + x[:, 1]*x[:, 2] + 0.5
    f = 0.7 + 0.2*x[:, 0] - 0.1*x[:, 1]
    Z, weights = np.polynomial.hermite.hermgauss(80)
    Z, weights = np.sqrt(2)*Z, weights/np.sqrt(np.pi)
    eps = 0.001
    L = 0.08

    def solve(bias, theta, steps):
        # Evolve (v,xi) with constant scalar perturbation theta and
        # d = theta f/rho + 0.3 h + 0.4 integral_0^t h ds.
        v, xi = np.zeros(len(x)), 1.
        history = np.zeros((len(x), len(Z)))
        dt = L / steps
        rho = 4*np.exp(2-2*bias)
        for t in range(steps + 1):
            b = bias + v[:, None] + xi*Z
            q = np.exp(-2*b)
            h = (1-q)/(1+q)
            if t == steps:
                return 4/rho*((q/(1+q)) @ weights)
            d = theta*f[:, None]/rho + 0.3*h + 0.4*history
            k = d * (4*q/(1+q)**2)
            v += dt*(pi @ (y*(k @ weights)))
            xi += dt*np.mean(y*(k @ (weights*Z)))
            history += dt*h

    P = pi @ (y*f)
    J = P + 4*P.mean()
    # U_1(t)=tP, D_1=-2tJ, U_2=-t^2 Pi(y f J)
    U2 = -L**2*(pi @ (y*f*J))
    D1 = -2*L*J
    D2 = 2*(L*J)**2 + 16*(L*P.mean())**2 - 2*(U2+4*U2.mean())
    errors = []
    for n in [32, 64, 128, 256]:
        neg, zero, pos = (solve(16., a, n) for a in [-eps, 0., eps])
        assert np.max(np.abs((pos-neg)/(2*eps) - D1)) < 2.e-5
        errors.append(np.max(np.abs((pos+neg-2*zero)/(2*eps*eps) - D2)))
    assert all(0.4 < b/a < 0.6 for a, b in zip(errors, errors[1:]))
    print('Gaussian quadrature at large bias recovered the first variation and first-order mesh decay of the second.')



def polynomial_products():
    # Coefficients of square-free monomials in six independent variation
    # variables. A tuple of coefficients represents the square-free quotient.
    n = 6
    size = 1 << n
    unit = [F(1)] + [F(0)]*(size-1)

    def multiply(a, b):
        c = [F(0)]*size
        for i in range(size):
            for j in range(size):
                if i & j == 0:
                    c[i | j] += a[i]*b[j]
        return c

    def exp0(a):
        assert a[0] == 0
        term = unit
        ans = unit.copy()
        for degree in range(1, n+1):
            term = [x/degree for x in multiply(term, a)]
            ans = [x+y for x, y in zip(ans, term)]
        return ans

    U, M = [F(0)]*size, [F(0)]*size
    for i in range(n):
        U[1 << i], M[1 << i] = F(i+1, i+3), F(3-i, i+2)
    E = exp0([-4*x for x in M])
    correction = [2*(x-y) for x, y in zip(E, unit)]
    D = exp0([x-2*y for x, y in zip(correction, U)])
    isolated = multiply(D, exp0([-x for x in correction]))
    for mask in range(size):
        target = F(1)
        for i in range(n):
            if mask & (1 << i):
                target *= -2*U[1 << i]
        assert isolated[mask] == target
    for i in range(1, 129):
        # Normalized times differing by two orders, as used in the appendix.
        difference = F(i, i+1) - F(i+2, i+3)
        assert difference == F(-2, (i+1)*(i+3))
    print('Exact endpoint product isolation through six slots and 128 two-order shifts passed.')

if __name__ == '__main__':
    variance_identity()
    clock_and_chain()
    feedback_impulses()
    saturated_input()
    polynomial_products()