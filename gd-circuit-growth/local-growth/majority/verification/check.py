"""Finite identities and numerical diagnostics for the majority argument.

Python 3.10+, NumPy and SciPy. No fitting or sampling is used in the
transition constant, or in the symmetric reduced flow calculation.
"""
from itertools import product
from math import atan, exp, sqrt
import numpy as np
from scipy.integrate import solve_ivp
from scipy.special import roots_hermitenorm


def truth_tables():
    x = np.array(list(product([-1, 1], repeat=3)))
    functions = {
        tuple(sign * x[:, j])
        for j in range(3) for sign in [-1, 1]
    }
    assert len(functions) == 6
    for signs in x:
        y = np.sign(x @ signs)
        assert np.array_equal(2 * y, x @ signs - np.prod(x * signs, axis=1))
        functions.add(tuple(y))
    assert len(functions) == 14
    for sign in [-1, 1]:
        functions.add(tuple(sign * x.prod(axis=1)))
    assert len(functions) == 16
    for y in functions:
        assert np.array_equal(y, -np.array(y[::-1]))
    print("Odd truth tables on three bits: 6 signed bits, 8 majorities, 2 parities")


def finite_identities():
    rng = np.random.default_rng(370419)
    d, m = 9, 23
    x = np.array(list(product([-1, 1], repeat=d)))
    n = len(x)
    y = np.sign(x[:, :3].sum(axis=1))
    p = x.T @ y / n
    w = rng.normal(size=(m, d)) / sqrt(d)
    h = np.tanh(x @ w.T)
    c = h.T @ x / n
    xi = h - x @ c.T
    K = xi.T @ xi / n
    b = xi.T @ y / n
    a = rng.normal(size=m) / sqrt(m)
    q = p - c.T @ a
    e = y - h @ a
    assert abs(e @ e / n - (1 - p @ p + q @ q + a @ K @ a - 2 * a @ b)) < 1e-12
    assert np.allclose(c @ q + b - K @ a, h.T @ e / n, atol=1e-12, rtol=0)

    def dx(v):
        return (v[:, None] * (1 - h**2)).T @ x / n

    direct = dx(e)
    separated = dx(x @ q) + dx(y - x @ p) - dx(xi @ a)
    assert np.allclose(direct, separated, atol=1e-12, rtol=0)
    opt = np.linalg.solve(K + c @ c.T, c @ p + b)
    I = np.eye(d)
    opt_q = np.linalg.solve(I + c.T @ np.linalg.solve(K, c),
                            p - c.T @ np.linalg.solve(K, b))
    assert np.allclose(opt_q, p - c.T @ opt, atol=1e-12, rtol=0)
    assert np.allclose(opt, np.linalg.solve(K, c @ opt_q + b), atol=1e-12, rtol=0)
    cc, kk = c[1:], K[1:, 1:]
    deleted_q = p - cc.T @ np.linalg.solve(kk + cc @ cc.T, cc @ p + b[1:])
    jump = np.linalg.solve(I + cc.T @ np.linalg.solve(kk, cc),
                           c[0] - cc.T @ np.linalg.solve(kk, K[1:, 0]))
    assert np.allclose(deleted_q - opt_q, opt[0] * jump, atol=1e-12, rtol=0)

    t, s = .7, .85
    u, v = t * w[0], s * w[1]
    su, sv = np.sin(x @ u), np.sin(x @ v)
    lhs = su @ sv / n - ((x.T @ su) @ (x.T @ sv)) / n**2
    q1 = np.tan(u) * np.tan(v)
    rhs = np.prod(np.cos(u) * np.cos(v)) * (
        .5 * (np.prod(1 + q1) - np.prod(1 - q1)) - q1.sum()
    )
    assert abs(lhs - rhs) < 1e-13
    print("Exact cube sums: gradients, optimal readout, deletion, sine expansion verified")


def transition():
    nodes, weights = roots_hermitenorm(300)
    weights /= weights.sum()
    f = np.tanh(nodes)
    c = (1 - f**2) @ weights
    sigma2 = (f**2) @ weights - c**2
    g = (nodes * f * (1 - f**2)) @ weights / (3 * sqrt(3))
    p = sqrt(3) / 2
    H = p * sigma2 / c**2
    A = 4 * c * g * H / sigma2
    B = 12 * c**2 * g**2 * H**2 / sigma2**2
    assert abs(B - .75 * A**2) < 1e-12
    total = sqrt(2 / 3) * exp(-sqrt(2) * atan(1 / sqrt(2))) / A
    print(f"Gaussian integrals: c={c:.9f}, sigma^2={sigma2:.9f}, g={g:.9f}")
    print(f"Transition constant (4-2 epsilon) tau_* = {total:.8f}")
    for value in (2., 3., 4.):
        def derivative(t, y):
            return [-4 * A * sqrt(max(0., y[0])) - 4 * B * t]

        def zero(t, y):
            return y[0]

        zero.terminal = True
        sol = solve_ivp(derivative, [0., 10.], [value**-2], events=zero,
                        rtol=1e-11, atol=1e-13)
        assert abs(value * sol.t_events[0][0] - total) < 1e-8
    print("Scalar blow-up time agrees with integration of the inverse fourth power")
    return 3 * sqrt(3) * g / sigma2


def reduced(a0):
    # The squared error is for target -chi/2 after projecting off all linear terms.
    x = np.array(list(product([-1, 1], repeat=3)))
    nodes, weights = roots_hermitenorm(160)
    weights /= weights.sum()
    X = np.repeat(x, len(nodes), axis=0)
    G = np.tile(nodes, len(x))
    mass = np.tile(weights / len(x), len(x))
    num = X.sum(axis=1)
    directions = np.column_stack((X, G))
    y = -.5 * X.prod(axis=1)

    def values(t, z):
        a, s, r = z
        f = np.tanh(s * num + r * G)
        hidden = f - directions @ (directions.T @ (mass * f))
        err = y - a * hidden
        coeff = mass * err
        direction = a * coeff * (1 - f**2)
        return np.array([coeff @ hidden, direction @ num / 3, direction @ G]), coeff @ err

    s0 = .25
    start = [a0 * s0**3, s0, 1.]
    sol = solve_ivp(lambda t, z: values(t, z)[0], [0, 1200], start,
                    rtol=1e-9, atol=1e-11)
    assert sol.success
    begin, end = values(0, start)[1], values(1200, sol.y[:, -1])[1]
    assert begin < .25 and end < 1e-8
    print(f"Reduced flow example: starting MSE {begin:.8f}, final MSE below 1e-8")


if __name__ == "__main__":
    truth_tables()
    finite_identities()
    reduced(transition())
