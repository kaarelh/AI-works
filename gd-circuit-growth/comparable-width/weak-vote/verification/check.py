"""Numerical illustrations of the probe and noisy-parity calculations."""

from itertools import product
from math import comb, erf, pi, sqrt

import numpy as np
from numpy.polynomial.hermite_e import hermegauss


def probe():
    # Normal quadrature in the Gaussian variable G and the two masks.
    x, w = hermegauss(240)
    w = w / np.sum(w)
    v = w @ np.tanh(x)**2
    m = 1.-np.tanh(x)**2
    mp = 1.-np.tanh(sqrt(v)*x)**2
    mu, nu = w @ m, w @ mp
    rho2, lam2 = w @ (m-mu)**2, w @ (mp-nu)**2
    slope = nu * mu * x / np.sqrt(nu**2*rho2*x*x+lam2*(w @ m**2))

    def response(t):
        return np.array([erf(t*s/sqrt(2)) for s in slope])

    H = np.array([response(1), response(3)])
    Hperp = H - (H @ (w*x))[:, None] * x
    gram = v * (Hperp * w) @ Hperp.T
    assert np.linalg.eigvalsh(gram)[0] > .00001
    psi = np.linalg.solve(gram, [-1., 1.]) @ Hperp
    assert abs(w @ (x*psi)) < 1.e-10
    print("Probe orthogonal to G on the Gaussian quadrature grid")
    print(f"smallest projected Gram eigenvalue {np.linalg.eigvalsh(gram)[0]:.7f}")
    for t in (-3, -1, 1, 3):
        prediction = v * (w @ (psi * response(t)))
        print(f"t = {t:2d}    covariance {prediction: .7f}")
        assert abs(prediction - np.sign(t)*(1 if abs(t)==3 else -1)) < 1.e-8


def parity():
    x = np.array(list(product((-1, 1), repeat=3)))
    p = np.prod(x, axis=1)
    maj = np.sign(x.sum(axis=1))
    assert np.all(x.T @ p == 0)
    assert np.all(x.T @ maj == 4)
    assert np.sum(p != maj) == 6

    # Limiting odd Bayes risk at fixed B. The perturbation fraction
    # vanishes and Z tends in law to B times the three-bit sum plus N.
    sums = np.array([-3., -1., 1., 3.])
    masses = np.array([comb(3, k) for k in range(4)]) / 8.
    signs = np.array([-1., 1., -1., 1.])
    print("Gaussian mixture for the perturbed parity family")
    print("  B       odd Bayes risk    simple upper bound")
    last = 1.
    for B in (.25, .5, 1., 2., 3., 4.):
        z = np.linspace(-3*B-10, 3*B+10, 20001)
        weights = masses * np.exp(-.5*(z[:, None]-B*sums)**2) / sqrt(2*pi)
        density = weights.sum(axis=1)
        weighted = weights @ signs
        risk = (z[1]-z[0]) * np.sum(density - weighted**2 / density)
        upper = min(1., 4*(1-erf(B/sqrt(2))))
        print(f"{B:5.2f}       {risk: .7f}               {upper:.7f}")
        assert 0 < risk < last and risk <= upper+1.e-7
        last = risk


if __name__ == '__main__':
    probe()
    parity()
