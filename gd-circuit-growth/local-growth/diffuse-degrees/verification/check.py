"""Exact checks for the mixture bound and numerical Hermite illustrations."""
from fractions import Fraction as F
from itertools import product
from math import exp, pi, sinh, tanh, sqrt, factorial


def hermite(l, scale):
    # Integrate the positive formula and its logarithmic derivative using
    # a midpoint grid. These values illustrate the analytic argument.
    sums = [0., 0.]
    dx = 1/1200
    for i in range(20*1200):
        x = dx*(i + .5)
        t = pi*x/(2*scale)
        a = x**(l-1) * (2*t/sinh(t)) * exp(-x*x/2)
        sums[0] += a
        sums[1] += a*(t/tanh(t)-1)/scale
    return sums[0]*dx/(pi*sqrt(factorial(l))), sums[1]/sums[0]


orders = list(range(3, 16, 2))
curves = [[hermite(l, h) for l in orders] for h in (.5, 1., 2.)]
for i, curve in enumerate(curves):
    slopes = [round(y, 6) for x, y in curve]
    assert all(b > a for a, b in zip(slopes, slopes[1:]))
    print('Logarithmic derivative at', (.5, 1., 2.)[i], slopes)
for old, new in zip(curves, curves[1:]):
    rat = [y[0]/x[0] for x, y in zip(old, new)]
    assert all(b > a for a, b in zip(rat, rat[1:]))
print('Increasing coefficient ratios passed for scales 0.5, 1, 2.')


def check_energy(k, radii, strengths, time):
    w = [1 - time*a*a for a in strengths]
    rr = sum(x*x for x in radii)
    s = sum(b*x*x for x, b in zip(radii, w))
    qs = [l*x**k for l, x in zip(strengths, radii)]
    sumq = sum(qs)
    v = sum(l*l*x*x for l, x in zip(strengths, radii))
    if not rr:
        return
    energy = rr**(k-2)*s
    derivative = -v + sum(a*b for a, b in zip(qs, w))*sumq/(k-1)
    derivative += F(k-2, k-1)*s/rr*sumq**2
    assert derivative <= v*(energy-1)


count = 0
for k in (3, 5, 7, 9):
    for r in product((F(0), F(1, 4), F(3, 5), F(2)), repeat=3):
        for t in (F(0), F(1, 5), F(1, 4)):
            for l in ((1, 1, 1), (2, 1, F(1, 3)), (F(1, 3), 1, 2)):
                check_energy(k, r, l, t)
                count += 1
    assert (1+F(1, 10*k))*(k-3)/(2*k-2) < F(1, 2)
print(count, 'weighted energy comparisons and four near-miss exponents passed.')
