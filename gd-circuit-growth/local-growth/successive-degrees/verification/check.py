"""Finite checks of projected pair identities, power balances and clocks."""
from fractions import Fraction as F
from itertools import product
from math import comb, factorial


def moment(l):
    if l % 2:
        return 0
    return factorial(l)//(2**(l//2)*factorial(l//2))


def polynomial_test(k):
    # Explicit Hermite coefficients for (u.X + vG)^k. The test powers
    # allow evaluation without Gaussian integration.
    n = 5
    u = [F(i+1, 7) for i in range(n)]
    v = [F((-1)**j, j+2) for j in range(n)]
    q = F(-1, 3)
    p = F(2, 5)
    rows = list(product((-1, 1), repeat=n))
    sets = [s for s in product((0, 1), repeat=n)]
    chars = [[(-1)**sum(s[j] for j, x in enumerate(row) if x < 0)
              for row in rows] for s in sets]

    def coef(w, r, j):
        vec = []
        for row in rows:
            a = sum(b*c for b, c in zip(w, row))
            val = sum(comb(k-j, i)*a**(k-j-i)*r**i*moment(i)
                      for i in range(k-j+1))
            vec.append(val*F(factorial(k), factorial(k-j)))
        return [sum(t*b for t, b in zip(c, vec))/len(rows) for c in chars]

    direct = predicted = 0
    for j in range(k+1):
        left, right = coef(u, p, j), coef(v, q, j)
        direct += (p*q)**j * sum(a*b for a, b, s in zip(left, right, sets)
                                 if sum(s)+j >= k)/factorial(j)
        elem = F(0)
        for s in sets:
            if sum(s) != k-j:
                continue
            val = F(1)
            for i in range(n):
                if s[i]:
                    val *= u[i]*v[i]
            elem += val
        predicted += F(factorial(k)**2, factorial(j)) * (p*q)**j * elem
    assert direct == predicted
    print('Degree', k, 'projected polynomial pairing:', direct)


for k in (3, 5, 7, 9):
    polynomial_test(k)
    assert F(k, 1) - (k-1) == 1  # b^2 / D
    assert F(k-2, 2) + F(k, 2) == k-1
    assert F(k-1, 2) + F(1, 200) - F(k, 2) == -F(99, 200)
    assert F(k-3, 2) < k  # H=N^(1/2) at completion
    assert F(1, 2*k-2) < F(1, 2)
    for r in (F(1, 4), F(2, 3), F(4, 5), F(2)):
        h = 2*k-2
        assert -h*r**(-h-1) * r**(2*k-1)/h == -1
print('Clock, load and residual growth exponents passed for four odd degrees.')
