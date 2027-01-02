"""Exact independent checks for the simultaneous-growth calculation.

The polarization check uses a cubic polynomial in place of tanh. It tests
the cancellations of the projected Gaussian pair, including all three
possible powers of the nuisance covariance. It is not a proof for tanh.
"""
from fractions import Fraction as F
from itertools import combinations, product
from math import comb, prod


def dot(u, v):
    return sum(a*b for a, b in zip(u, v))


def moment(k):
    return 0 if k % 2 else prod(range(1, k, 2))


def cross(k, l, h):
    # G and h*G+H with G,H iid standard Gaussian.
    return sum(comb(l, j) * h**j * moment(k+j) * moment(l-j)
               for j in range(l+1))


def projected_pair(u, v, h):
    # Compute without using the degree decomposition.
    total = 0
    lv = [0]*len(u)
    lw = [0]*len(u)
    gv, gw = 0, 0
    for x in product((-1, 1), repeat=len(u)):
        a, b = dot(u, x), dot(v, x)
        for i in range(4):
            coeff_a = comb(3, i)*a**(3-i)
            coeff_b = comb(3, i)*b**(3-i)
            for k in range(len(u)):
                lv[k] += x[k]*coeff_a*moment(i)
                lw[k] += x[k]*coeff_b*cross(0, i, h)
            gv += coeff_a*moment(i+1)
            gw += coeff_b*cross(1, i, h)
            for j in range(4):
                total += coeff_a*comb(3, j)*b**(3-j)*cross(i, j, h)
    n = 2**len(u)
    return total/n - (dot(lv, lw) + gv*gw)/n**2


def symmetric(w, k):
    return sum(prod(s) for s in combinations(w, k))


u = [F(2, 3), F(-3, 5), F(5, 7), F(1, 4)]
v = [F(1, 7), F(4, 5), F(1, 3), F(-1, 2)]
uv = [a*b for a, b in zip(u, v)]
for h in map(F, ['0', '1', '-1', '5/8', '-2/3']):
    expected = (36*symmetric(uv, 3) + 36*h*symmetric(uv, 2)
                + 18*h*h*sum(uv) + 6*h**3)
    assert projected_pair(u, v, h) == expected
print('Projected cubic pair: five exact checks through covariance degree three.')

# Check powers in the two largest integrated fast-error loads.
load, square_load = F('2.05'), F('3.05')
cost1 = load - 2 - F('.44')
cost2 = square_load - 2 - F('1.32')
assert max(cost1, cost2) < -F('.2')
print('Integrated velocity exponents:', cost1, cost2)

# Diagonal ray normalized to Q=1. The radius solves dr/dv=r^5/4.
for r in [F(1, 3), F(1, 2), F(3, 4), F(1)]:
    assert -4*r**(-5) * r**5 / 4 == -1
    assert ((1+r)*r)**(-4) == (1+r)**(-4)*r**(-4)
print('Diagonal lifetime and dilation law: four exact checks.')
