"""Check the Hermite lift and the coefficient of the isolated clock shift."""
from fractions import Fraction as F
from itertools import product
from math import comb, exp, sqrt


def hermite(k, x):
    p, q = 1, x
    for n in range(1, k):
        p, q = q, x*q - n*p
    return q


for k in (3, 5, 7, 9):
    d = k + 1
    # Each aggregate is a signed sum, with repeated indices kept in the Wick polynomial.
    for z in product((-2, 1), repeat=d):
        s = sum(z)
        p, q = 1, s
        for j in range(1, k):
            p, q = q, s*q - d*j*p
        assert abs(q - hermite(k, s/sqrt(d))*sqrt(d)**k) < 1e-6 * max(1, abs(q))
    nu = 2*k - 2
    # First correction of 1/(P P') when P(r)=r^k-k(k-1)r^(k-2)/(4L)+...
    c = F(comb(k, 2), 2)
    rel = c*(1 + F(k - 2, k))
    shift = rel * F(nu, nu + 2)
    assert shift == F((k-1)**3, 2*k)
    print("k", k, "normalized scalar time shift", shift / (k-1))
w = exp(-2/3)
print("Cubic Gaussian arrival probability", round(w/(8/3+w), 6))
