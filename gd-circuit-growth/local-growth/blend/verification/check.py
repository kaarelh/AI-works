"""Finite examples for hidden votes across Fourier degrees."""
from itertools import combinations, product
from math import erf, pi, sqrt

import numpy as np


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)))


def gate():
    x = cube(7)
    y = np.sign(x[:, 0]*x[:, 1]*x[:, 2] + x[:, 0]*x[:, 3]*x[:, 4]
                + x[:, 1]*x[:, 5]*x[:, 6])
    mass = np.zeros(8)
    terms = []
    for j in range(8):
        for I in combinations(range(7), j):
            b = y @ x[:, I].prod(axis=1) / len(x)
            if b:
                mass[j] += b*b
                terms.append((I, b))
    assert np.array_equal(mass, [0, 0, 0, .75, 0, .25, 0, 0])
    assert len(terms) == 4 and terms[-1][1] == -.5
    print("Seven-bit gate: degree-three mass 3/4, degree-five mass 1/4.")
    # Every truth table on 3 bits, masking by an odd parity on 7 fresh bits.
    X = cube(3)
    chars = np.stack([X[:, J].prod(axis=1) for i in range(4)
                      for J in combinations(range(3), i)], axis=1)
    inputs = cube(13)
    inner = (inputs[:, :6:2] * inputs[:, 1:6:2] + 1)//2
    row = inner @ np.array([4, 2, 1])
    mask = inputs[:, 6:].prod(axis=1)
    polys = mask[:, None]*chars[row]
    for y in cube(8):
        coeff = chars.T @ y
        assert np.array_equal(polys @ coeff, 8*mask*y[row])
    print("All 256 examples of masked three-bit gates passed.")


def dependence():
    X = cube(8)
    A = (X[:, :3].prod(axis=1)+X[:, 3:6].prod(axis=1))/sqrt(2)
    V = X[:, 6]*X[:, 7]
    U = A*V
    assert abs(A @ U) < 1e-12
    assert np.array_equal(A**2, U**2)
    def discrete(z, i):
        return (z - z[np.arange(len(X)) ^ (1 << (7-i))])*X[:, i]/2
    contraction = lambda z: sum(discrete(A, i)*discrete(z, i) for i in range(8))/3
    assert np.max(np.abs(contraction(U)-V)) < 1e-14
    assert np.max(np.abs(contraction(V))) == 0
    print("Orthogonal perturbation with the same magnitude: contraction recovered its factor.")


def curvature():
    # Prefix weight x and fixed slower coefficient .55, independent noise .45.
    nodes, weights = np.polynomial.hermite.hermgauss(120)
    Z = sqrt(2)*nodes
    mu = weights / sqrt(pi)
    b, c = sqrt(.75), .5
    n = sqrt(.55**2 + .45**2)
    N = n*Z[None, :]
    Z0 = Z[:, None]
    # Conditional expectation of sign(b Z0 + .5 Z1) given Z0 and N.
    slope = .55*c/n**2
    noise = .45*c/n
    sign_mean = np.vectorize(erf)((b*Z0+slope*N)/(sqrt(2)*noise))
    def derivatives(x):
        Y = np.tanh(x*Z0 + N)
        T = (1 - Y**2)*Z0
        dB = mu @ (T*sign_mean) @ mu
        dD = 2*mu @ (T*Y) @ mu
        return dB, dD
    def ratio(x):
        b1, d1 = derivatives(x)
        return 2*b1/d1
    points = (.4, .55, .7, .85, 1., 1.15)
    values = [ratio(x) for x in points]
    assert np.all(np.diff(values) < 0) and min(values) > 0
    # Tune the readout so the derivative vanishes, then test local curvature.
    a = ratio(.7)
    def grad(x):
        b1, d1 = derivatives(x)
        return b1-a*d1/2
    assert abs(grad(.7)) < 1e-12 and grad(.69) > 0 and grad(.71) < 0
    print("Partial-gradient ratio 2B'/D':", *(f"{r:.5f}" for r in values))
    print("Partial curvature is negative at the example stationary point.")


if __name__ == "__main__":
    gate()
    dependence()
    curvature()
