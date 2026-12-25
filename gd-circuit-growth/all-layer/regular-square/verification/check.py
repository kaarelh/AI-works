"""Deterministic numerical checks of the identities in the scalar proof."""
import numpy as np
from scipy.special import erf
from scipy.integrate import quad

c = np.sqrt(2/np.pi)
p = lambda s: c * np.exp(-s*s/2)
phi = lambda s: erf(s / np.sqrt(2))
rng = np.random.default_rng(118)
for repetition in range(4):
    h = rng.uniform(0.1, 0.95, 9)
    z = rng.choice([-1, 1], len(h))*np.sqrt(1-h*h-2*np.log(h))
    a = rng.normal(size=len(h))
    slope = z / np.sqrt(1+h*h)
    kappa = 1/(1+h*h)+z*z*h*h/(1+h*h)**3
    score = lambda s: np.mean(a * phi(slope*s))
    derivative = lambda s: np.mean(a * slope * p(slope*s))
    average = lambda func: quad(lambda s: p(s)*func(s), 0, np.inf,
                               epsabs=1e-12)[0]
    grad = np.array([average(lambda s: (1-score(s))*s*p(l*s))
                     for l in slope])
    dz = a*grad/np.sqrt(1+h*h)
    dh = -a*grad*z*h/(1+h*h)**1.5
    dslope = dz/np.sqrt(1+h*h)-dh*z*h/(1+h*h)**1.5
    assert np.max(abs(z*dz+(h+1/h)*dh)) < 1e-12
    assert np.max(abs(dslope - a*kappa*grad)) < 1e-12
    slope_moment_rate = np.mean((slope**3+slope)*dslope/kappa)
    spatial_energy = average(lambda s: derivative(s)**2)
    assert abs(slope_moment_rate + spatial_energy - p(0)*derivative(0)) < 2e-10
print("Slope invariant and reduced velocity on four systems of nine rows: OK")
print("Gaussian integration by parts and slope-moment identity: OK")
