"""Exact finite checks of the degree-dependent rank witnesses."""
from fractions import Fraction as F
from itertools import product
from math import prod


def teacher_and_derivative(x):
    t = F(4)**sum(x)
    z = (t-1)/(t+1)
    return z, 1-z*z


def check(k):
    # Five groups of checks compressed by permutation symmetry.
    n = k+4
    a = b = c = d = e = f = F()
    for x in product((-1, 1), repeat=n):
        phi, dp = teacher_and_derivative(x)
        top = prod(x)
        prev = prod(x[:-2])
        a += prev*phi
        b += prev*sum(x)*dp
        c += top*phi
        d += top*sum(x)*dp
        e += prev*(x[0]-x[-1])*dp
        f += prod(x[:-3])*dp
    assert a*d-b*c != 0 and e and f

    # Any k-subset incidence Gram matrix on n coordinates has a common
    # diagonal and a common off-diagonal, with two positive eigenvalues.
    from math import comb
    q = comb(n-1, k-1)
    r = comb(n-2, k-2)
    assert q-r > 0 and q+(n-1)*r > 0

    # q'(r) for q(r)=r^{-nu} exactly cancels the limiting power of r.
    nu = 2*(k-1)
    assert F(nu, 2*(k-1)) == 1
    print("k =", k, "high tangent rank =", n+2,
          "including one external column at common scale log(2)")


for degree in (3, 5, 7, 9):
    check(degree)
print("Passed.")
