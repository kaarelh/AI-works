"""Exact finite tests and a two-component illustration.

Use Python 3.10+ with the standard library. The numerical examples illustrate
the limiting order law, without asserting finite-width performance.
"""

from fractions import Fraction as F
from itertools import product
from math import exp, expm1, fsum, log, log1p, prod


def fourier():
    rows = list(product((-1, 1), repeat=5))

    def tanh(x):
        t = F(4) ** sum(x)
        return (t - 1) / (t + 1)

    def grad(x):
        return 1 - tanh(x) ** 2

    def avg(fn):
        return sum(map(fn, rows)) / len(rows)

    c2 = avg(lambda x: x[0] * (-2 * tanh(x) * grad(x)))
    c3 = avg(lambda x: prod(x[:3]) * tanh(x))
    c4 = avg(lambda x: prod(x[:4]) * grad(x))
    var = avg(lambda x: grad(x) ** 2) - avg(grad) ** 2
    assert c3 < 0 and c4 > F(5, 100)
    assert var > F(8, 100) and 3 * abs(c2 * c3) < F(3, 100)
    print("Exact Fourier and variance tests passed on 32 assignments.")
    for name, z in zip(("C2", "C3", "C4", "V"), (c2, c3, c4, var)):
        print(f"  {name} = {z} ≈ {float(z):.9f}")


def energy():
    # Both sides of each identity are homogeneous quartics. Five evaluations
    # at private radius 1 determine the coefficients exactly.
    gamma, beta = F(15, 16), F(5, 2)
    for t in map(F, range(5)):
        H = gamma + beta * t * t
        assert (1 + t * t) ** 2 - H == (t * t - F(1, 4)) ** 2
        lhs = H**2 - F(5, 32) * (1 + 3 * t) * (
            gamma * (1 + 2 * t) + beta * t + H * (1 + 2 * t)
        )
        assert lhs == F(25, 256) * (2 * t - 1) ** 2 * (6 + 5 * t + 10 * t * t)
    print("Both homogeneous quartic identities checked exactly.")


def directional(R, nu):
    if R <= 1:
        return 1 - 2 * nu / (3 - nu)
    s = -log1p(-(R ** -2)) / 4
    k = 6 - 2 * nu
    integral = -expm1(-k * s) / k if k != 0 else s
    return 1 - 4 * nu * integral


def rate_factor(R, sign):
    x = directional(R, sign * R / 2)
    y = directional(R, -sign * R / 6)
    assert x > 0 and y > 0
    return (x * y**3) ** (-0.5)


def clock_checks():
    # Compare to the time integral of the Hessian on the ray, splitting
    # the quadrature at the removal time.
    for R in (1.00001, 1.1, 2, 5.99, 6, 6.01, 20, 1000):
        end = -log1p(-(R ** -2)) / 4
        for nu in (R / 2, -R / 2, R / 6, -R / 6):
            n = 50000
            step = end / n
            before = step * fsum(
                6 * (1 - nu) * exp(-(6 - 2 * nu) * (i + 0.5) * step)
                for i in range(n)
            )
            after = exp((2 * nu - 6) * end)
            assert abs(before + after - directional(R, nu)) < 2e-8
    plus = F(3, 5) * F(21, 19) ** 3
    minus = F(9, 7) * F(15, 17) ** 3
    assert 0 < plus < minus < 1
    assert abs(rate_factor(1, 1) ** -2 - float(plus)) < 1e-12
    assert abs(rate_factor(1, -1) ** -2 - float(minus)) < 1e-12
    print("Timing factors agree with quadrature, including the removable singularity.")
    print(f"One-sided limiting factors F+(1)={rate_factor(1, 1):.9f}, F-(1)={rate_factor(1, -1):.9f}")


def preferences():
    # Two components with identical readouts and supports across problems.
    # Private signs and all late signs are positive. Flip every early center
    # sign in the preferred component. The common late readout can be the
    # reciprocal of the sum of all ratios to allow binary labels.
    signs = (-1, +1, +1, -1)
    seen = set()
    logs = []
    for j in (0, 1):
        totals = []
        for block in range(500):
            r = F(11, 10) + F(2 * block + j, 10**6)
            ratios = [r * (1 + F(l, 4)) for l in range(4)]
            assert sum(s * u for s, u in zip(signs, ratios)) == 0
            assert all(1 < u < 2 and u not in seen for u in ratios)
            seen.update(ratios)
            totals.append(
                [
                    fsum(log(rate_factor(float(u), orient * s)) for s, u in zip(signs, ratios))
                    for orient in (+1, -1)
                ]
            )
        logs.append([fsum(z) for z in zip(*totals)])
    assert len(seen) == 4000
    probs = [1 / (1 + exp(logs[1][1 - bit] - logs[0][bit])) for bit in (1, 0)]
    assert probs[0] > 0.99 and probs[1] < 0.01
    print("Two components, 4000 distinct early ratios in (1, 2), balanced linear coefficients.")
    for i, p in enumerate(probs, 1):
        print(f"  Problem {i}, probability of left gate winning ≈ {p:.8f}")


if __name__ == "__main__":
    fourier()
    energy()
    clock_checks()
    preferences()
