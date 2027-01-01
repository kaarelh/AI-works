#!/usr/bin/env python3
"""Independent finite checks and numerical evaluation of the rate constant.

Only uses the Python standard library. Integer moments use exact arithmetic.
The Simpson integrations are numerical, with no rigorous enclosure.
"""
from collections import Counter
from itertools import combinations, product
from math import cosh, exp, fsum, pi, prod, sqrt


def gaussian_moment(n):
    return 0 if n % 2 else prod(range(1, n, 2))


def conditional_moment(indices):
    """Coefficients of E[prod V_i^* | lambda] in lambda, c^2, beta^2.

    Condition first on w and expand the Gaussian expectations in z by
    pairings with singletons for means. Integrate the remaining w moments.
    """
    gate = set(range(5))
    coeff = Counter()

    def visit(rows, exponents, powers):
        if not rows:
            coeff[powers] += prod(gaussian_moment(e) for e in exponents)
            return
        i, *others = rows
        a, b, c = powers

        def add(*factor_sets):
            return [p + sum(j in s for s in factor_sets)
                    for j, p in enumerate(exponents)]

        visit(others, add(gate - {i}), (a+1, b, c))
        for k, j in enumerate(others):
            rest = others[:k] + others[k+1:]
            if i == j:
                visit(rest, exponents, (a, b, c+1))
            for pair in combinations(gate - {i, j}, 2):
                e = add(gate - {i} - set(pair), gate - {j} - set(pair))
                visit(rest, e, (a, b+1, c))
    visit(indices, [0]*5, (0, 0, 0))
    return dict(sorted(coeff.items(), reverse=True))


def even_patterns():
    block = [x for x in product((-1, 1), repeat=5) if prod(x) == 1]
    for mask in range(32):
        count = sum(prod(x[i] for i in range(5) if mask >> i & 1)
                    for x in block)
        assert count == (16 if mask in (0, 31) else 0)
    for i, j in combinations(range(5), 2):
        assert set(range(5)) - {i, j} in [set(t) for t in combinations(range(5), 3)]
    print("All 32 even-flip character averages checked on the 16 patterns.")


def diagonal_counts():
    # Compute ordered product counts at a two-bit and a four-bit monomial.
    pairs = [1 << i for i in range(5)]
    triples = [sum(t) for t in combinations(pairs, 3)]
    assert sum(i ^ j == 3 for i, j in product(pairs, repeat=2)) == 2
    assert 2*sum(i ^ j == 15 for i, j in product(pairs, triples)) == 8
    assert sum(i ^ j ^ k ^ l == 15
               for i, j, k, l in product(pairs, repeat=4)) == 24
    print("Diagonal power counts on a single gate: 2, 8, 24.")


def mixed_counts(r):
    # The trace of the L1 J term for equal gate correlations, before weights.
    gates = [31 << (5*i) for i in range(r)]
    all_gate_sets = {sum(g for j, g in enumerate(gates) if mask >> j & 1)
                     for mask in range(2**r)}
    coords = [1 << i for i in range(5*r)]
    matched = unmatched = 0
    for g, h in combinations(gates, 2):
        union = g | h
        sub = union
        while sub:
            if sub.bit_count() % 2:
                for i, l in product(coords, repeat=2):
                    left = sub ^ i ^ l
                    right = left ^ union
                    if left in all_gate_sets and right in all_gate_sets:
                        assert {left, right} == {g, h}
                        if i == l:
                            matched += 1
                        else:
                            assert i & union and l & union
                            unmatched += 1
            sub = (sub - 1) & union
    assert matched == 5*r*r*(r-1)
    assert unmatched == 90*r*(r-1)
    print(f"r={r}, mixed-term trace counts: same bit {matched}, distinct bits {unmatched}.")


def numerical_constants(n, fifth, squared):
    # Composite Simpson quadrature on a fixed interval under the normal law.
    def E(fun):
        step = 22 / n
        def term(i):
            x = -11 + i*step
            weight = 1 if i in (0, n) else (4 if i % 2 else 2)
            return weight*exp(-x*x/2)*fun(x)
        return step/(3*sqrt(2*pi))*fsum(term(i) for i in range(n+1))

    def hermites(s):
        return [E(lambda x: poly(x)/cosh(s*x)**2)
                for poly in (lambda x: 1, lambda x: x*x-1,
                             lambda x: x**4-6*x*x+3)]

    m, q2, q4 = hermites(1)
    var = 1-m
    h0, h2, h4 = hermites(sqrt(var))
    u, v = m*m/var, q2*q2/(6*var)
    B0 = h0*h0
    B2 = h2*h2*u*u/2
    B4 = h4*h4*u**4/24 + h2*h2*u*v
    c2 = q2*q2*2*B2
    beta2 = m*m*24*B4
    kappa = 2/pi

    def ratio(x, coeff, exponent):
        lam = q4*sqrt(B0)*x
        moment = fsum(val*lam**a*c2**b*beta2**c
                      for (a, b, c), val in coeff.items())
        return moment**exponent / (5*(lam*lam + 6*c2 + beta2))**(
            5 if exponent == 2 else 3)

    b = kappa/5
    b3 = kappa*E(lambda x: ratio(x, squared, 1))
    a = 9*kappa*E(lambda x: ratio(x, fifth, 2))

    def sigma2(z):
        return 5*b*b*(q4*q4*b**4 + 4*q2*q2*b*b3 + q2*q2*a*b*z*z)

    rho = kappa*m*m*a*a*E(lambda x: 1/sigma2(x))
    return dict(q0=m, q2=q2, q4=q4, B0=B0, B2=B2, B4=B4, b=b, b3=b3, a=a, rho=rho)


if __name__ == "__main__":
    even_patterns()
    diagonal_counts()
    for count in (2, 3, 4):
        mixed_counts(count)
    fifth = conditional_moment([0, 1, 2, 3, 4])
    squared = conditional_moment([0, 0, 1, 1, 2, 2])
    assert fifth[5, 0, 0] == 3**5
    assert squared[6, 0, 0] == 3**3*15**2
    assert conditional_moment([0, 0]) == {(2, 0, 0):1, (0, 1, 0):6, (0, 0, 1):1}
    print("Exact moment coefficients indexed by powers of lambda, c^2, beta^2")
    print("Five distinct factors", fifth)
    print("Three squared factors", squared)
    low = numerical_constants(2000, fifth, squared)
    high = numerical_constants(4000, fifth, squared)
    assert max(abs(high[k]-low[k]) for k in high) < 1e-10
    print("Numerical Simpson estimates (two grid resolutions agree within 1e-10)")
    for k, v in high.items():
        print(f"{k:>4}  {v: .12g}")
