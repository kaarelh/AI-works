#!/usr/bin/env python3
"""Finite checks for hidden triples. Requires only standard Python.

The sign-flip moments and the grouped-majority example use integers or
fractions. The Gaussian integrals are numerical, without error enclosures.
"""
from fractions import Fraction
from itertools import product
from math import comb, cosh, erf, exp, factorial, fsum, pi, prod, sqrt


def flip_check():
    """Check the cubic and quartic terms and the integrated cubic square."""
    allowed = [v for v in product((-1, 1), repeat=3) if prod(v) == 1]
    flips = [a+b for a, b in product(allowed, repeat=2)]
    weights = (1, -2, 3, 5, 7, -11)
    inputs = list(product((-1, 1), repeat=6))
    gates = ((0, 1, 2), (3, 4, 5))

    def A(x):
        return sum(prod(x[i]*weights[i] for i in g) for g in gates)

    def P(x, y):
        return sum(prod(weights[i] for i in g)
                   * sum(y[j]*prod(x[i] for i in g if i != j) for j in g)
                   for g in gates)

    scores = {x: [sum(a*b*c for a, b, c in zip(x, weights, e)) for e in flips]
              for x in inputs}
    for x, y in product(inputs, repeat=2):
        pairs = list(zip(scores[x], scores[y]))
        # E[(s S + t T)^3]/6 in increasing powers of t.
        L = [Fraction(comb(3, j)*sum(S**(3-j)*T**j for S, T in pairs),
                      6*len(flips)) for j in range(4)]
        ax, ay, pxy, pyx = A(x), A(y), P(x, y), P(y, x)
        assert L == [ax, pxy, pyx, ay]
        # Integrate (L^2)_odd/2 using E N^0=E N^2=1 and E N^4=3.
        total = sum(L[i]*L[j]*(1 if i+j == 3 else 3)/2
                    for i, j in product(range(4), repeat=2) if (i+j) % 2)
        assert total == ax*ay + pxy*pyx + 3*ax*pxy + 3*ay*pyx
        for s, t in ((1, 0), (1, -1), (1, 2), (-2, 3), (0, 1)):
            c = [w*(s*a+t*b) for w, a, b in zip(weights, x, y)]
            variance = sum(z*z for z in c)
            fourth = sum((s*S+t*T)**4 for S, T in pairs)
            assert fourth == len(flips)*(3*variance**2 - 2*sum(z**4 for z in c))
    print("Exact two-triple moments and cubic-square coefficients checked on 4096 input pairs.")


def quadrature(n):
    """Composite Simpson on [-11,11] against the standard normal."""
    h = 22/n
    return [(-11+i*h, (1 if i in (0, n) else 4 if i % 2 else 2) *
             exp(-(-11+i*h)**2/2)*h/(3*sqrt(2*pi))) for i in range(n+1)]


def constants(grid):
    def E(f):
        return fsum(p*f(x) for x, p in grid)
    m = E(lambda x: 1/cosh(x)**2)
    q = E(lambda x: (x*x-1)/cosh(x)**2)
    var = 1-m
    h0 = E(lambda x: 1/cosh(sqrt(var)*x)**2)
    h2 = E(lambda x: (x*x-1)/cosh(sqrt(var)*x)**2)
    B0 = h0**2
    B2 = h2**2/2 * (m**2/var)**2
    beta2 = 2*m**2*B2
    b = 2/(3*pi)

    def ratio(x):
        lam2 = q*q*B0*x*x
        return (lam2/(lam2+beta2))**3

    a = 2/(27*pi)*E(ratio)
    assert q < 0 < a < b and B0 > 0 and B2 > 0
    return dict(m0=m, q=q, B0=B0, B2=B2, beta=sqrt(beta2), b=b, a=a)


def probabilists(j, x):
    u, v = 1., x
    for i in range(1, j+1):
        u, v = v, x*v-i*u
    return u/sqrt(factorial(j))


def feature_check(grid, coeff):
    m, q, a, b = (coeff[k] for k in ("m0", "q", "a", "b"))

    def c(z):
        return m*a/(abs(q)*b*b*sqrt(6*(1+a/b*z*z)))

    worst = 0.
    for z in (0., 1., 2., 4.):
        rho = sqrt(2)*c(z)/sqrt(1+2*c(z)**2)
        for j in range(10):
            l = j//2
            pred = 0. if j % 2 == 0 else (
                2*(-1)**l*factorial(2*l)*rho**j /
                (sqrt(2*pi)*2**l*factorial(l)*sqrt(factorial(j))))
            direct = fsum(p*erf(c(z)*x)*probabilists(j, x) for x, p in grid)
            worst = max(worst, abs(direct - pred))
    assert worst < 1e-10
    print("Hermite coefficients through degree 9 agree to 1e-10 at four feature slopes.")

    def kernel(u, v):
        return fsum(p*erf(c(z)*u)*erf(c(z)*v) for z, p in grid)

    det = kernel(1, 1)*kernel(2, 2) - kernel(1, 2)**2
    assert det > 1e-12
    print(f"Shared-Z kernel determinant on u=1,2: {det:.10g}")
    # Integrate the binomial flow for majority, including its nonzero start.
    r = 9
    points = [(2*i-r)/sqrt(r) for i in range(r+1)]
    weights = [comb(r, i)/2**r for i in range(r+1)]
    labels = [1 if u > 0 else -1 for u in points]
    L = [[kernel(u, v)*p for v, p in zip(points, weights)] for u in points]
    h = [sqrt(2/pi)*fsum(p*erf(c(z)*u) for z, p in grid) for u in points]
    assert all(a*b > 0 for a, b in zip(labels, h))
    errors = []
    for step in range(101):
        residual = [a-b for a, b in zip(labels, h)]
        errors.append(fsum(w*z*z for w, z in zip(weights, residual)))
        h = [value + fsum(w*z for w, z in zip(row, residual))
             for value, row in zip(h, L)]  # unit Euler step
    assert all(x >= y for x, y in zip(errors, errors[1:]))
    print("Majority of nine triples, predicted MSE at Euler steps 0,10,100:",
          *(f"{errors[i]:.8f}" for i in (0, 10, 100)))


def grouped_majority(s):
    """Exact average conditional variance for three groups of s votes."""
    total = [comb(3*s, i) for i in range(3*s+1)]
    counts = [comb(s, i) for i in range(s+1)]
    signed = [0]*(3*s+1)
    for i, j, k in product(range(s+1), repeat=3):
        majority = 1 if sum(2*v>s for v in (i, j, k)) >= 2 else -1
        signed[i+j+k] += majority*counts[i]*counts[j]*counts[k]
    var = 1-sum(Fraction(m*m, n) for m, n in zip(signed, total))/2**(3*s)
    corr = Fraction(sum(m*(2*i-3*s) for i, m in enumerate(signed)),
                    3*s*2**(3*s))
    assert corr == Fraction(comb(s-1, (s-1)//2), 2**s)
    assert 0 < var < 1
    print(f"s={s:2d}   mu={sqrt(3*s)*float(corr):.8f}   E Var(f|U)={float(var):.8f}")


if __name__ == "__main__":
    flip_check()
    coarse, fine = quadrature(2000), quadrature(4000)
    first, second = constants(coarse), constants(fine)
    assert max(abs(second[k]-first[k]) for k in first) < 1e-10
    print("Numerical constants (Simpson estimates at two resolutions agree within 1e-10)")
    for key, val in second.items():
        print(f"{key:>5}  {val: .12g}")
    feature_check(fine, second)
    print("Majority of three group majorities, with s triple products per group")
    for s in (3, 9, 31, 99):
        grouped_majority(s)
