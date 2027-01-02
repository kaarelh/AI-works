"""Exact checks of the angular powers and a product lifetime integral."""
from fractions import Fraction as F
from math import log

count = 0
for k in range(3, 22, 2):
    for l in range(k + 2, 36, 2):
        p = 2 * k * l
        h = 1 + F(k - 1, p - 1)
        nu, mu = 2*k-2, 2*l-2
        for s in range(2, l+1):
            gamma = F(1, 2) + h / nu
            rho = F(mu, nu) - (2*s-2)*gamma
            assert rho == (mu - (s-1)*(nu+2*h)) / nu
            assert (rho > 0) == (l-1 > k*(s-1))
            assert rho != 0
            assert F(mu, nu) - F((k+l)*(s-1), s) < 0
            if rho > 0:
                assert s*gamma < F(k+l, 2)
            count += 1
print(f"Checked {count} exponent cases.")
for s in (2, 3):
    h = 1 + F(2, 49)
    rho = F(8, 4) - F((s-1)*(4+2*h), 4)
    print(f"k=3 l=5 p=50 s={s} rho={rho}")
# Product x*y. Differentiate its lifetime along the velocity
# (x*y*y,x*x*y) with l*mu=C=1. The difference of squares is invariant.
for x, y in ((2, 3), (4, -9), (1, 20)):
    def lifetime(a, b):
        return 0.5*log(b*b/(a*a))/(b*b-a*a)
    h = 1.e-8
    u, v = x*y*y, x*x*y
    rate = (lifetime(x+h*u, y+h*v)-lifetime(x-h*u, y-h*v))/(2*h)
    assert abs(rate+1) < 1.e-7
    assert abs(9*lifetime(3*x, 3*y)-lifetime(x, y)) < 1.e-12
print("Quadratic product lifetime derivatives and homogeneity checked.")
