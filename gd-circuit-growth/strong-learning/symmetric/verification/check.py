"""Finite identities and illustrative numerical checks, not a proof of the theorem."""
import cmath
from fractions import Fraction as F
from itertools import combinations, product
from math import factorial, pi, prod

import mpmath as mp


def insertion():
    # The one-coordinate expansion is exact, with no remainder, on quadratics.
    omega = [F(1, 7), F(-2, 3), F(3, 5), F(-1, 11)]
    d = len(omega)
    bias = F(7, 19)
    coeffs = [2, 3, -1]

    def poly(t, order):
        return sum(
            F(c * factorial(i), factorial(i - order)) * t ** (i - order)
            for i, c in enumerate(coeffs) if i >= order
        )

    rows = [
        (x, bias + sum(w * z for w, z in zip(omega, x)))
        for x in product((-1, 1), repeat=d)
    ]

    def profile(j, x):
        return 0 if j < 0 else sum(prod(c) for c in combinations(x, j))

    def B(j, derivative):
        return sum(profile(j, x) * poly(t, derivative) for x, t in rows) / len(rows)

    for i, w in enumerate(omega):
        for j in range(d + 1):
            lhs = sum(x[i] * profile(j, x) * poly(t, 0) for x, t in rows) / len(rows)
            rhs = (B(j-1, 0) + w * (B(j, 1) - B(j-2, 1))
                   + w*w * (B(j-3, 2) - B(j-1, 2)))
            assert lhs == rhs
    print("One-coordinate identity verified on a quadratic for all levels of a 4-bit cube.")


def contour():
    # Compare direct integration, shifting the Gaussian by i*theta*sigma,
    # and the closed form. The added quadratic plays the role of a small
    # analytic error in a random threshold location.
    mp.mp.dps = 65
    theta, sigma, epsilon = map(mp.mpf, ["1.41", "5.2", "1e-6"])
    a, b = theta*sigma, theta*epsilon
    z = 1 - 2j*b
    exact = mp.exp(1j*b - a*a/(2*z)) / mp.sqrt(z)
    scale = mp.sqrt(2*mp.pi)

    def integrand(t):
        return mp.exp(-t*t/2 + 1j*a*t + 1j*b*(1+t*t)) / scale

    ends = list(range(-20, 21, 2))
    first = mp.quad(integrand, ends)
    shifted = mp.quad(lambda t: integrand(t + 1j*a), ends)
    assert abs(first/exact - 1) < mp.mpf("1e-45")
    assert abs(shifted/exact - 1) < mp.mpf("1e-45")
    damping = mp.exp(-a*a/2)
    print("Direct and shifted contours agree with the quadratic formula to 45 relative digits.")
    print("Gaussian attenuation =", mp.nstr(damping, 8))
    print("Relative change from the analytic perturbation =", mp.nstr(abs(exact/damping-1), 8))


def modes():
    for n in range(2, 41):
        levels = [2*i + 1 - n for i in range(n)]
        freqs = [pi * (i - n//2) / n for i in range(n)]
        for i in range(n):
            for j in range(n):
                value = sum(cmath.exp(1j * (freqs[i]-freqs[j]) * x) for x in levels) / n
                assert abs(value - int(i == j)) < 1e-13
    print("Hamming-level Fourier matrices are unitary to 1e-13 through 40 levels.")


def moments():
    for r in range(1, 13):
        shifts = [32**i for i in range(r)]
        h = [prod((F(j, j-i) for j in shifts if j != i), start=F(1)) for i in shifts]
        assert sum(map(abs, h)) <= F(3, 2)
        for k in range(r):
            assert sum(c*i**k for i, c in zip(shifts, h)) == int(k == 0)
    print("Rounding filter moments and norm verified exactly through order 12.")


if __name__ == "__main__":
    insertion()
    contour()
    modes()
    moments()
