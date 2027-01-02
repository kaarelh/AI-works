"""Finite checks of the readout formulas and proof identities. Python 3.10+."""

from fractions import Fraction as F
from itertools import combinations, product
from math import exp, fsum, pi, prod, sqrt, tanh


def clip_check():
    """The clipped constant solves the constrained quadratic problem."""
    lower = (0, 3, 1, 5, 0)
    upper = (2, 7, 5, 5, 1)
    grid = list(product(*(range(a, b+1) for a, b in zip(lower, upper))))
    for threshold in range(8):
        t = tuple(min(max(threshold, a), b) for a, b in zip(lower, upper))
        floor = sum(x*x for x in t)
        assert all(sum(x*x for x in y) >= floor for y in grid if sum(y) >= sum(t))
    print("Clipped thresholds attain the minimum on an integer grid.")


def signed_atoms():
    """Check the parity stencil and reflection with exact rational arithmetic."""
    atoms = list(product((-1, 1), repeat=3))
    positive = [x for x in atoms if prod(x) == 1]
    for level in (1, 3):
        for subset in combinations(range(3), level):
            def monomial(x):
                return prod(x[i] for i in subset)
            signed = sum(prod(x)*monomial(x) for x in atoms)/F(8)
            reflected = sum(monomial(x) for x in positive)/F(4)
            assert signed == reflected == int(level == 3)
    # A two-point correction on a line has zero third moment.
    pairs = [(F(8, 3), F(1, 2)), (F(-1, 3), F(1))]
    assert sum(a*t for a, t in pairs) == 1
    assert sum(a*t**3 for a, t in pairs) == 0
    print("Reflection and cubic moment identities agree exactly.")


def critical_powers():
    """Check the radius and lower-level budget exponents at several degrees."""
    alpha = F(1, 100)
    for k in (3, 5, 7, 9, 11):
        width = k-1+alpha
        s = (width-k)/2
        scalar = -width/(2*k)
        fixed = -(s+width/2)/k
        assert fixed-scalar == (1-alpha)/(2*k)
        assert s+width/2+k*fixed == 0
        assert s+width/2+fixed-F(k-3, 2) == (1+(k-1)*alpha)/k
    print("Radius and reserve exponents agree at odd degrees 3 through 11.")


def gauss(f, mesh):
    return fsum(f(x/mesh)*exp(-0.5*(x/mesh)**2)
                for x in range(-12*mesh, 12*mesh+1))/(mesh*sqrt(2*pi))


def constants(mesh):
    c1 = gauss(lambda t: t*tanh(t), mesh)
    c3 = gauss(lambda t: (t**3-3*t)*tanh(t), mesh)
    sig2 = gauss(lambda t: tanh(t)**2, mesh)-c1*c1
    kappa = c3*c3/sig2
    lam = 1/(3*sqrt(3))
    rho = (2/pi)**1.5
    a = kappa*lam**2*rho**2
    b = kappa*lam*rho
    assert b < 1
    scalar_gain = a/(1+a)
    fixed_gain = 1-(1-b)**2
    # Direct convex minimization for three-bit parity.
    z = abs(c3)*lam
    penalty = sig2/rho**2
    t = z/(z*z+penalty)
    assert abs(scalar_gain-(1-(1-z*t)**2-penalty*t*t)) < 1e-12
    T = abs(c3)*rho/sig2
    assert abs(fixed_gain-(1-(1-z*T)**2)) < 1e-12
    omega = 10*289**2/(10*289**2+531**2)
    peak = sqrt(2*omega/25)
    spread = sqrt(2/pi)
    vote_scalar = kappa*peak**2*spread**2
    vote_fixed = 2*kappa*peak*spread*sqrt(omega)
    assert abs(vote_scalar-0.184) < 0.0005
    return kappa, scalar_gain, fixed_gain, vote_scalar, vote_fixed


if __name__ == "__main__":
    clip_check()
    signed_atoms()
    critical_powers()
    approx = constants(256)
    assert max(abs(a-b) for a, b in zip(approx, constants(128))) < 1e-10
    print(f"Quadrature gives kappa ~ {approx[0]:.8f}.")
    print(f"Parity gains at respective unit radii, scalar ~ {approx[1]:.8f}, fixed ~ {approx[2]:.8f}.")
    print(f"Vote ratio, scalar ~ {approx[3]:.8f}.")
    print(f"Vote ratio with fixed readouts at u=J^(-1/6) ~ {approx[4]:.8f}.")
