"""Order statistics in a scalar homogeneous model of a degree-five to cubic switch.

This is a numerical illustration of the mechanism in degree-return. There
are no training examples, changes of angle or finite-network errors here.
"""
from math import exp, expm1, log, log1p, sqrt

from scipy.integrate import quad
from scipy.optimize import brentq
from scipy.special import log_ndtr, ndtri_exp


def cdf(b, m):
    """Probability that sqrt(log(m) * (second lifetime - first lifetime)) <= b."""
    assert m >= 10**6 and b >= 0
    L = log(m)
    R = sqrt(2 * L)

    # For m independent standard normals G_i, U_i = 2 Phi(-|G_i|)
    # are uniform. Given second smallest U = p, the minimum is uniform
    # on [0,p]. The second smallest has law Beta(2,m-1). Use x = mp.
    def integrand(x):
        if x == 0:
            return 0.0
        density = (1 - 1/m) * x * exp((m-2) * log1p(-x/m))
        logp = log(x) - L
        r = -ndtri_exp(logp - log(2)) / R
        # A degree-five candidate at radius r has lifetime r**(-8).
        # The gap condition imposes a lower bound on the first lifetime.
        threshold = r**(-8) - b*b/L
        if threshold <= 0:
            return density
        # Invert the lower bound to get a minimum allowable uniform q.
        logq = log(2) + log_ndtr(-R * threshold**(-1/8))
        return density * (-expm1(min(0., logq - logp)))

    # Tail above x=100 has mass (1-100/m)**(m-1)*(1+100*(1-1/m)).
    # It is below 1e-40. The quadrature itself is floating point.
    mass, error = quad(integrand, 0, 100, epsabs=1e-10, epsrel=1e-10,
                       points=[.01, .1, 1, 5, 10, 20, 50], limit=300)
    assert error < 1e-8
    return mass


if __name__ == "__main__":
    print("Scalar model only. Quantiles of the normalized delay")
    print("width        25%       50%       75%")
    for exponent in (6, 12, 30, 100, 200):
        m = 10**exponent
        qs = [brentq(lambda b: cdf(b, m) - p, 0., 8.) for p in (.25, .5, .75)]
        print(f"{'10^'+str(exponent):8s}" + "".join(f"{q:10.4f}" for q in qs))
    qs = [2 * sqrt(-log1p(-p)) for p in (.25, .5, .75)]
    print("limit   " + "".join(f"{q:10.4f}" for q in qs))
