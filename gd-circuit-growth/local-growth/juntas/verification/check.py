"""Numerical diagnostics for the low-dimensional escape test.

Use Python 3.10+, NumPy, SciPy. The ODE integration only checks examples.
"""
from itertools import combinations, product
from math import atan, exp, pi, sqrt
import numpy as np
from scipy.integrate import solve_ivp
from scipy.special import roots_hermitenorm


def gaussian_constants():
    nodes, mass = roots_hermitenorm(300)
    mass /= mass.sum()
    hidden = np.tanh(nodes)
    derivative = 1 - hidden**2
    c = mass @ derivative
    cubic = mass @ (-2 * derivative * (1 - 3 * hidden**2))
    assert abs(cubic - mass @ ((nodes**2 - 1) * derivative)) < 1e-12
    print(f"Gaussian expectations of tanh derivatives: c={c:.10f}, c3={cubic:.10f}")
    return c, cubic


def example(name, r, label, c, cubic):
    x = np.array(list(product([-1, 1], repeat=r)))
    y = label(x)
    assert np.array_equal(y, -y[::-1])
    lin = y @ x / len(y)
    p = np.linalg.norm(lin)
    assert p > 0
    e = lin / p
    a = p / c
    triples = list(combinations(range(r), 3))
    coeff = [cubic * y @ x[:, j].prod(axis=1) / len(y) for j in triples]
    terms = [(v, *j) for j, v in zip(triples, coeff) if v != 0]

    def polynomial(u):
        grad = np.zeros(r)
        for v, i, j, k in terms:
            grad[i] += v * u[j] * u[k]
            grad[j] += v * u[i] * u[k]
            grad[k] += v * u[i] * u[j]
        return u @ grad / 3, grad

    value, grad = polynomial(e)
    if name == "selector":
        assert abs(value) < 1e-12 and np.linalg.norm(grad) < 1e-12
        print("Selector: P(e)=0 and grad P(e)=0, constant incoming direction")
        return
    if name == "turning selector":
        assert np.array_equal(lin, [.5, .25, 0, 0, 0, 0, 0])
        assert value == 0
        assert np.allclose(grad, [0, 0, cubic / 10, 0, 0, 0, 0], atol=1e-12)
    else:
        assert abs(value) > 1e-4
        assert np.linalg.norm(grad - 3 * e * value) < 1e-12

    # Independent variable is log radius. Integrate until radius exp(8).
    def slope(log_r, state):
        u = state[:-1] / np.linalg.norm(state[:-1])
        v, dp = polynomial(u)
        factor = 4 * a * exp(2 * log_r)
        g = e @ u + factor * v
        angular = e + factor * dp
        den = 1 + g * (3 * g - 2 * e @ u)
        assert den >= 2 / 3 - 1e-10
        return np.r_[g * (angular - u * (angular @ u)), 4.] / den

    def integrate(start):
        sol = solve_ivp(slope, [start, 8], np.r_[e, 2 * start],
                        method="DOP853", rtol=2e-12, atol=1e-13,
                        dense_output=True, max_step=.15)
        assert sol.success
        assert np.max(abs(np.linalg.norm(sol.y[:-1], axis=0) - 1)) < 2e-9
        return sol.sol

    trajectory = integrate(-15.)
    threshold = exp(trajectory(8)[-1])
    assert abs(exp(integrate(-12.)(8)[-1]) / threshold - 1) < 2e-9
    if name == "turning selector":
        early = trajectory(-2.5)
        u = early[:-1]
        g = e @ u + 4 * a * exp(-5) * polynomial(u)[0]
        correction = (72 / 25) * a**2 * (grad @ grad) * exp(2 * early[-1])
        assert (g - 1) > 0 and abs((g - 1) / correction - 1) < .01
        assert trajectory(8)[2] < -.2
    else:
        theta = -atan(1 / sqrt(2)) if value > 0 else pi - atan(1 / sqrt(2))
        closed = sqrt(2 / 3) * exp(sqrt(2) * theta) / (4 * a * abs(value))
        assert abs(threshold / closed - 1) < 2e-9
    print(f"{name}: p={p:.7f}, P(e)={value:.7f}, exp(t*) about {threshold:.7f}")


def overlap_threshold():
    # Rescale time by a factor of four. The first event classifies the branch.
    def escapes(a):
        def slope(t, state):
            x, g = state
            h = 1 - 3 * x**2
            return (x * (1 + h * g),
                    g - h * g**2 - a * x**2 * (2 + 3 * (1 + h) * g))

        def crossing(t, state):
            return state[1]

        def turn(t, state):
            return 1 + (1 - 3 * state[0]**2) * state[1]

        crossing.terminal = turn.terminal = True
        x = 1e-5
        result = solve_ivp(slope, [0., 12.], [x, 1 + (3 - 8 * a) * x**2 / 5],
                           events=[crossing, turn], method="DOP853",
                           max_step=.06, rtol=1e-11, atol=1e-13)
        assert result.status == 1
        return len(result.t_events[0]) != 0

    lo, hi = .5, 1.
    assert not escapes(lo) and escapes(hi)
    for _ in range(23):
        mid = (lo + hi) / 2
        if escapes(mid):
            hi = mid
        else:
            lo = mid
    print(f"Estimated overlap threshold {((hi + lo) / 2):.5f}")


if __name__ == "__main__":
    constants = gaussian_constants()
    example("majority", 3, lambda x: np.sign(x.sum(axis=1)), *constants)
    example("reversed inner layer", 5,
            lambda x: np.sign(x.sum(axis=1)) *
            np.where(abs(x.sum(axis=1)) == 1, -1, 1), *constants)
    example("selector", 5, lambda x: np.where(
        x[:, 3] == x[:, 4], x[:, 0], x[:, 1]), *constants)
    example("turning selector", 7, lambda x: np.where(
        x[:, 3] == x[:, 4], x[:, 0],
        np.where(x[:, 5] == x[:, 6], x[:, 1], x[:, :3].prod(axis=1))), *constants)
    overlap_threshold()
