"""Numerical checks for learning nonlinear functions of a hidden vote.

Requires NumPy and SciPy. No numerical certification.
"""
from itertools import product
from math import atan, exp, pi, sqrt
import numpy as np
from scipy.integrate import solve_ivp
from scipy.special import roots_hermitenorm, roots_legendre


def corner():
    # Verify the two-bit conditional difference identity used in the
    # perpendicular force and the Hermite-to-cubic normalization.
    rng = np.random.default_rng(3173316)
    d, k = 11, 7
    x = np.asarray(list(product([-1, 1], repeat=d)), dtype=float)
    e = np.zeros(d)
    e[:k] = 1 / sqrt(k)
    S = x @ e
    v = rng.normal(size=d) / sqrt(d)
    v -= (e @ v) * e
    w = v + .3 * e

    def label(y):
        return np.sign(y) * np.where(np.abs(y) > 1.5, -1, 1)

    p = np.mean(S * label(S))
    z = x @ w
    grad = x.T @ ((label(S) - p * S) * (1 - np.tanh(z)**2)) / len(x)
    assert np.max(np.abs(x.T @ label(S) / len(x) - p * e)) < 1e-12
    for i in range(k):
        for j in range(i):
            s0 = S - (x[:, i] + x[:, j]) / sqrt(k)
            z0 = z - w[i] * x[:, i] - w[j] * x[:, j]
            delta = w[i] - w[j]
            term = .5 * (np.tanh(z0 - delta)**2 - np.tanh(z0 + delta)**2)
            value = np.mean((label(s0) - p * s0) * term)
            assert abs(value - grad[i] + grad[j]) < 1e-12
    h3 = np.mean((S**3 - (3 - 2/k) * S) * label(S))
    cubic = np.mean(x[:, 0] * x[:, 1] * x[:, 2] * label(S))
    assert abs(h3 - cubic * k * (k-1) * (k-2) / k**1.5) < 1e-12
    print("Cube sums verify the vote projection, pair gradient and cubic identity.")


def transition():
    nodes, weights = roots_hermitenorm(320)
    weights /= weights.sum()
    t = np.tanh(nodes)
    c = (1 - t*t) @ weights
    sigma2 = (t*t) @ weights - c*c
    third = (nodes * (-2*t) * (1-t*t)) @ weights
    p = sqrt(2 / pi)
    g = -p * third / 6
    a = 4*p*g/c
    print(f"Majority constants: c={c:.9f}, sigma^2={sigma2:.9f}, g={g:.9f}")
    angle = atan(1 / sqrt(2))
    totals = []
    for A in [a, -a]:
        beta = .75 * A*A
        total = sqrt(2/3) * exp(sqrt(2) * ((pi if A < 0 else 0) - angle)) / abs(A)
        totals.append(total)

        def derivative(t, y):
            return [-4*A*sqrt(max(0., y[0])) - 4*beta*t]

        def zero(t, y):
            return y[0]

        zero.terminal = True
        for initial_square in (2., 3., 4.):
            sol = solve_ivp(derivative, [0., total], [initial_square**-2],
                            events=zero, atol=2e-13, rtol=2e-12)
            assert abs(initial_square * sol.t_events[0][0] / total - 1) < 1e-8
    print(f"Majority: (4-2 epsilon) tau_* = {totals[0]:.9f}")
    print(f"Blow-up time multiplier on reversing the cubic sign = {totals[1]/totals[0]:.7f}")
    return g/sigma2


def gaussian_flow(ratio):
    # Integrate Z on (0,10) with doubled density by simultaneous sign
    # symmetry. Legendre nodes resolve the sign discontinuity at zero.
    z, wz = roots_legendre(110)
    z = 5 * (1+z)
    wz = 5*sqrt(2/pi)*np.exp(-z*z/2)*wz
    g, wg = roots_hermitenorm(80)
    wg /= wg.sum()
    Z = np.repeat(z, len(g))
    G = np.tile(g, len(z))
    mass = np.outer(wz, wg).ravel()
    Y = 1 - sqrt(2/pi)*Z

    def values(t, state):
        a, s, r = state
        h = np.tanh(s*Z + r*G)
        xi = h - ((mass*h) @ Z)*Z - ((mass*h) @ G)*G
        residual = Y - a*xi
        err = mass * residual
        right = a * err * (1 - h*h)
        return np.array([err @ xi, right @ Z, right @ G]), err @ residual

    s0 = .35
    initial = [ratio*s0**3, s0, 1.]
    sol = solve_ivp(lambda t, state: values(t, state)[0], [0., 3000.], initial,
                    rtol=1e-8, atol=1e-10)
    assert sol.success
    a, s, r = sol.y[:, -1]
    start = values(0, initial)[1]
    finish = values(3000, sol.y[:, -1])[1]
    assert start < 1-2/pi and finish < .1 and r < .01
    print(f"Projected flow over 3000 time units: MSE {start:.6f} to {finish:.6f}.")


if __name__ == "__main__":
    corner()
    gaussian_flow(transition())
