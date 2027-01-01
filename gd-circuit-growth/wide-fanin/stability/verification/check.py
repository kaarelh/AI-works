"""Run the rational certificate, then numerical checks of the dynamics.

The pulse calculation uses a finite Jacobi matrix with the first
few limiting moments exactly. It is a consistency check of the
asymptotic constants, not a simulation of the original neural network.
"""

from fractions import Fraction as Q
from math import comb
from pathlib import Path
import runpy

import numpy as np


def certify():
    print("Exact variance enclosures")
    runpy.run_path(str(Path(__file__).with_name("constants.py")))
    qa = Q(1107, 4) - Q(191, 12)**2
    qb, qc = Q(129, 2), Q(859, 16)
    assert qa > 0 and qb**2 < 4*qa*qc
    print("Barrier remainder is strictly positive.")


def pulse(delta):
    n = 8
    lower = np.eye(n) + np.eye(n, k=-1)
    u = np.zeros((2*n, 2*n))
    u[:n, :n] = lower
    u[n:, n:] = lower.T
    a, b = np.eye(2*n)[[0, n]]
    for k in range(7):
        catalan = comb(2*k, k)//(k + 1)
        assert a @ np.linalg.matrix_power(u @ u.T, k) @ a == catalan
        assert b @ np.linalg.matrix_power(u.T @ u, k) @ b == catalan
    init_u = u.copy()
    du = np.outer(u @ b, b) + np.outer(a, u.T @ a)
    a, b = a + 1e-9*(u @ b), b + 1e-9*(u.T @ a)
    kappa = (2 + delta)/3
    total = peak = 0.
    for _ in range(int(120/delta)):
        c, g = u.T @ a, u @ b
        x = a @ g
        total += x*x
        peak = max(peak, x*x)
        if abs(x) < 1e-11:
            break
        t = kappa*x
        a, b, u = a - t*g, b - t*c, u - t*np.outer(a, b)
    else:
        raise AssertionError("The excursion did not resolve.")
    A, D = a @ a, c @ c
    e = kappa*(2*D + A*A)-2
    assert np.linalg.norm(u - init_u + (delta/8)*du) < 2*delta**2
    return np.array((peak/delta**2, total/delta, (1-A)/delta,
                     (-delta-e)/delta**2,
                     (2-kappa*(1+D+A))/delta**2))


def check_pulse():
    print("\nLimiting recurrence, finite moment representation")
    print(" delta    peak/delta^2  sum/delta  dA/delta   excess/delta^2  gap/delta^2")
    def line(prefix, values):
        print((f"{prefix:>6}    "+"{:10.6f}   {:10.6f}  {:9.6f}      {:10.6f}     {:10.6f}").format(*values))
    for delta in (.064, .032, .016, .008, .004, .002, .001):
        actual = pulse(delta)
        line(f"{delta:.3f}", actual)
    target = (9/32, 9/16, .5, 19/36, 25/72)
    line("limit", target)
    assert max(abs(actual-target)) < .0004


def check_velocity():
    # Arbitrary positive penalties exercise the exact algebra.
    rng = np.random.default_rng(2027)
    m, d = 24, 3
    U, V = rng.normal(size=(2, m, m))/m**.5
    P = rng.normal(size=(m, d))/m**.5
    p = rng.normal(size=d)
    alpha, beta, gamma = .53, 1., 2.43
    def equilibrium(u, v):
        B = v @ P
        G = u @ B
        H = beta*np.eye(m) + gamma*v @ v.T
        M = alpha*np.eye(m) + u @ H @ u.T
        Amap = np.linalg.solve(M, G)
        ell = np.linalg.solve(G.T @ Amap, p)
        a = Amap @ ell
        w = u.T @ a
        du = np.outer(a, B @ ell - H @ w)
        dv = np.outer(w, P @ ell - gamma*v.T @ w)
        assert np.linalg.norm(G.T @ a - p) < 1e-11
        assert abs(np.sum(u*du) - alpha*(a @ a)) < 1e-10
        assert abs(np.sum(v*dv) - alpha*(a @ a) - beta*(w @ w)) < 1e-10
        return .5*(p @ ell), du, dv
    _, du, dv = equilibrium(U, V)
    for _ in range(32):
        x, y = rng.normal(size=(2, m, m))/m
        eps = 2e-5
        measured = (equilibrium(U+eps*x, V+eps*y)[0] -
                    equilibrium(U-eps*x, V-eps*y)[0])/(2*eps)
        predicted = -np.sum(x*du + y*dv)
        assert abs(measured-predicted) < 1e-7
    print("\nLate velocity and trace identities agree with finite differences.")
    L = V @ V.T
    H = beta*np.eye(m) + gamma*L
    R = U.T @ U
    D = U.T @ np.linalg.solve(alpha*np.eye(m) + U @ H @ U.T, U)
    eig, O = np.linalg.eigh(H)
    sqrtH = (O*eig**.5) @ O.T
    t, W = np.linalg.eigh(sqrtH @ R @ sqrtH)
    f = t/(alpha+t)
    Q = W.T @ np.linalg.solve(H*1./beta, W)
    lhs = beta*gamma*np.trace(L @ R @ D)
    rhs = np.sum(t*f*np.diag(Q)) - np.sum((Q**2)*np.outer(t, f))
    assert lhs > 0 and abs(lhs-rhs) < 1e-10
    print("Attenuation direction and price-of-instability trace identity checked.")


if __name__ == "__main__":
    certify()
    check_pulse()
    check_velocity()
