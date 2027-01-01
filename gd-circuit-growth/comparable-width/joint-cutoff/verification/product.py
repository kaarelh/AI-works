"""Numerical sanity checks of the ideal product flow and transition law."""
import numpy as np
from scipy.integrate import quad, solve_ivp
from scipy.optimize import brentq


def matrix_check():
    g = np.random.default_rng(512)
    m = 6
    a0 = g.standard_normal(m)
    a0 /= np.linalg.norm(a0)
    v0 = g.standard_normal((m, m)) / np.sqrt(m)
    q = v0.T @ v0

    def vector_field(_, y):
        w, a, v = y[:m], y[m:2*m], y[2*m:].reshape(m, m)
        return np.concatenate((v.T @ a, v @ w, np.outer(a, w).ravel()))

    initial = np.concatenate((np.zeros(m), a0, v0.ravel()))
    sol = solve_ivp(vector_field, (0, 0.4), initial, rtol=2e-12, atol=1e-14)
    y = sol.y[:, -1]
    w, a, v = y[:m], y[m:2*m], y[2*m:].reshape(m, m)
    p = v.T @ a
    assert np.linalg.norm(v.T @ v - np.outer(w, w) - q) < 1e-10
    assert abs(a @ a - w @ w - 1) < 1e-10
    assert np.linalg.norm((a @ a) * w + v.T @ (v @ w)
                          - ((1 + 2 * (w @ w)) * w + q @ w)) < 1e-10
    assert abs(p @ p - (v0.T @ a0) @ (v0.T @ a0)
               - w @ q @ w - w @ w - (w @ w)**2) < 2e-10


def solve_clock(m):
    def action(x):
        a = 3 * x
        a[1:] += x[:-1]
        a[:-1] += x[1:]
        return a

    # Use b=w.p as clock, solving for the ungated time z as a coordinate.
    def field(b, y):
        w, p = y[:m], y[m:2*m]
        mw = action(w)
        x = w @ w
        db = 1 + 2 * (w @ mw) + 3 * x**2
        return np.concatenate((p, mw + (2*x)*w, [1.0])) / db

    y = np.zeros(2*m + 1)
    y[m] = 1
    sol = solve_ivp(field, (0, 1e12), y, dense_output=True, rtol=1e-11, atol=2e-14)
    assert sol.success
    z_star = sol.y[-1, -1] + 1e-4

    def critical_point(B, q):
        y_q = sol.sol(B*q)
        assert abs(y_q[:m] @ y_q[m:2*m] / (B*q) - 1) < 1e-8

        # Change variable b = B u^3. The integrand is regular at zero.
        def extra(u):
            b = B * u**3
            return (3*B*u**5 / (1-u**3)) * field(b, sol.sol(b))[-1]

        z_gated = y_q[-1] + quad(extra, 0, q**(1/3), epsabs=1e-12)[0]
        return B**(1/3) * (z_gated - z_star)
    return z_star, critical_point


def limit(q):
    a = q**(1/3)
    return -1/a + quad(lambda u: u / (1-u**3), 0, a)[0]


if __name__ == "__main__":
    matrix_check()
    print("Finite matrix invariants passed.")
    small, _ = solve_clock(12)
    z, point = solve_clock(24)
    assert abs(small-z) < 1e-9
    print(f"Estimated z_star, two truncations {small:.9f} {z:.9f}")
    print(f"Estimated rho(0) {brentq(limit, 0.1, 0.99):.9f}")
    for q in [0.2, 0.5, 0.8]:
        results = [point(B, q) for B in (1e3, 1e6, 1e9)]
        print(f"q={q:.1f}  scaled times", *(f"{t:.6f}" for t in results),
              f"  limit {limit(q):.6f}")
        assert abs(results[-1] - limit(q)) < 0.001
