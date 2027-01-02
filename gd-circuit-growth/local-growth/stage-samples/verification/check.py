"""Finite identities for the sample threshold proofs. Python 3.10+."""

from fractions import Fraction as F
from itertools import product
from math import comb, factorial, prod


def gaussian(p):
    if p % 2:
        return F(0)
    return F(prod(range(1, p, 2)))


def hermite(j):
    # Probabilists' convention. A dict maps degree to coefficient.
    if j == 0:
        return {0: F(1)}
    c = hermite(j-1)
    out = {p+1: a for p, a in c.items()}
    for p, a in c.items():
        if p:
            out[p-1] = out.get(p-1, 0) - p*a
    return out


def hermite_identity():
    # Replace tanh' by monomials of degree <= 12. Then both sides
    # of the Gaussian integral identity are rational.
    for k in (3, 5, 7):
        c = hermite(k-1)
        for rho in (F(-3, 5), F(0), F(8, 17), F(1)):
            for l in range(13):
                a = sum(coef*comb(p, j)*rho**(p-j)*(1-rho*rho)**(j//2)
                        *gaussian(p+l-j)*gaussian(j)
                        for p, coef in c.items() for j in range(0, p+1, 2))
                b = F(0)
                if l >= k-1:
                    b = rho**(k-1)*F(factorial(l), factorial(l-k+1))*gaussian(l-k+1)
                assert a == b
    print("Gaussian Hermite identity holds for test polynomials of degree through 12.")


def odd_stencil():
    for k in (3, 5, 7):
        # Extract the constant coefficient of a polynomial in x^2
        # at positive nodes, then divide by x for odd functions.
        nodes = [F(2*i+1, k) for i in range((k+1)//2)]
        coeff = [prod((-y*y)/(x*x-y*y) for y in nodes if y != x)/x for x in nodes]
        total = sum(map(abs, coeff))
        law = [(abs(a)/total, x if a > 0 else -x) for x, a in zip(nodes, coeff)]
        assert sum(p for p, x in law) == 1
        for l in range(1, k+1, 2):
            expected = 1/total if l == 1 else 0
            assert sum(p*x**l for p, x in law) == expected
        print(f"Degree {k} shift multiplier mean {1/total} and higher odd moments zero.")


def row_bias():
    # Test the one-row bias formula and kernel for high parity labels.
    d = 7
    w = tuple(F(2*j-3, 11) for j in range(d))
    xlist = tuple(product((-1, 1), repeat=d))
    for k in (3, 5):
        coeff = hermite(k-1)
        ylist = {x: prod(x[:k]) + F(2, 5)*prod(x[:k+2]) + F(1, 3)
                 for x in xlist}
        h = {x: sum(a*sum(z*u for z, u in zip(w, x))**r for r, a in coeff.items())
             for x in xlist}
        for j in range(d):
            mu = sum(ylist[x]*h[x]*x[j] for x in xlist)/len(xlist)
            test = factorial(k-1)*prod(w[l] for l in range(k) if l != j)
            assert mu == (test if j < k else 0)
        for x in xlist[:12]:
            value = sum(ylist[z]*F(sum(i*j for i, j in zip(x, z)), d)**k
                        for z in xlist)/len(xlist)
            assert value == F(factorial(k), d**k)*prod(x[:k])
    print("Row bias and degree-k kernel tests agree on the seven-bit cube.")


def exponents():
    for k in (3, 5, 7, 9):
        m = k-1+F(1, 100)
        r = -m/(2*k)
        n = 1+m+2*r
        assert n == k-1+F(1, k)+(1-F(1, k))/100
        assert k-2 < m < n < k
        assert n < 1+m
        if k == 3:
            assert n == F(234, 100)
    print("Sample exponent 2.34 at cubic width exponent 2.01.")


if __name__ == "__main__":
    hermite_identity()
    odd_stencil()
    row_bias()
    exponents()
