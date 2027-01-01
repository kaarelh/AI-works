"""Finite illustrations of identities used in the proof."""
from itertools import product
from math import cosh, sinh, tanh, exp

import numpy as np


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)), dtype=float)


def coefficients():
    X = cube(5)
    S = X.sum(axis=1)
    triple = X[:, :3].prod(axis=1)
    fifth = X.prod(axis=1)
    for h in (0.1, 0.5, 1, 2.1):
        y = np.tanh(h*S)
        b, v = -(y @ triple / len(y)), y @ fifth / len(y)
        a1, a3, a5 = [tanh(i*h) for i in (1, 3, 5)]
        assert 0 < v < 3*b
        assert abs(16*b - (2*a1 + a3 - a5)) < 1e-13
        assert abs(16*v - (10*a1 - 5*a3 + a5)) < 1e-13
        assert abs(v/b - 4*(1-(1+a1*a1)**(-2))) < 2e-13
        d = 1 - y*y
        J = np.column_stack((y, d[:, None]*X))
        J -= X @ (X.T @ J / len(y))
        assert np.linalg.eigvalsh(J.T @ J).min() > 0
    print("Triple and quintic coefficients and Hessian tests passed.")


def slope():
    for q in np.linspace(1/3, 3/7, 21):
        z = np.linspace(1/3, 1, 101)
        L = (55*z - 5)/(55*z*z - 10*z + 15) - q/(1 + q*z)
        assert 0 < L.min() and L.max() < .75
        x = np.linspace(.001, 10, 1001)
        F = (1 - np.exp(-3*x)) + q*(1 - np.exp(-x))
        Fp = 3*np.exp(-3*x) + q*np.exp(-x)
        assert (np.diff(x*Fp/F) < 0).all()
    print("Variance and monotone ratio tests passed.")


def saturation():
    X = cube(5)
    S = X.sum(axis=1)
    Y = np.sign(S)
    J1 = Y * (abs(S)==1)
    R = np.column_stack((X, Y))
    E = J1 - R @ np.linalg.lstsq(R, J1, rcond=None)[0]
    p, K = (J1**2).mean(), (E**2).mean()
    assert p == 5/8 and K > 0
    G, prob = np.polynomial.hermite_e.hermegauss(40)
    prob = prob/prob.sum()
    for r in (0, .5, 1):
        w = r*r
        B = exp(2*w)
        Z = J1[:, None]*np.exp(-2*Y[:, None]*r*G)
        Z -= B*J1[:, None]
        assert np.max(abs(Z @ prob)) < 5e-11
        z1 = (Z @ (G*prob)).mean()
        assert abs(z1 + 2*p*r*B) < 1e-10
        H = p*(exp(4*w)-1) - 4*p*p*w
        assert abs(((Z**2) @ prob).mean() - z1**2 - B**2*H) < 1e-8
    print("Gaussian projection at saturation passed.")


def mixed():
    for t, u, v in product((-3., -.5, .1, .9, 2.), repeat=3):
        lhs = sum(a*b*tanh(t+a*u+b*v) for a,b in product((-1, 1), repeat=2))/4
        rhs = -sinh(2*t)*sinh(2*u)*sinh(2*v)
        rhs /= (cosh(2*t)+cosh(2*(u+v)))*(cosh(2*t)+cosh(2*(u-v)))
        assert abs(lhs-rhs) < 1e-14
    print("Mixed derivative identity passed.")


if __name__ == "__main__":
    coefficients()
    slope()
    saturation()
    mixed()
