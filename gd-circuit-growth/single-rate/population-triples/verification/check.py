#!/usr/bin/env python3
"""Exact checks of Gaussian cumulants and Walsh trace identities.

Uses the standard library only. These are finite algebra checks and do not
verify the analytic error terms in the paper.
"""
from fractions import Fraction as F
from itertools import product
from math import comb, prod


def moment(n):
    return 0 if n % 2 else prod(range(1, n, 2))


def raw(c, order):
    # Expand powers of c0*g1*g2 + c1*g0*g2 + c2*g0*g1 by ordered words.
    total = 0
    for word in product(range(3), repeat=order):
        total += prod(c[j] for j in word) * prod(
            moment(order - word.count(j)) for j in range(3))
    return total


def mul(a, b):
    p = [0] * (len(a) + len(b) - 1)
    for i, x in enumerate(a):
        for j, y in enumerate(b):
            p[i+j] += x*y
    return p


def add(a, b):
    return [x + y for x, y in zip(a, b, strict=True)]


def mixed_moment(x, y, order):
    # Coefficients of u^(order-i)*v^i in the moment.
    total = [0] * (order+1)
    for word in product(range(3), repeat=order):
        p = [prod(moment(order - word.count(j)) for j in range(3))]
        for j in word:
            p = mul(p, [x[j], y[j]])
        total = add(total, p)
    return total


def cumulants(x, y):
    h2 = mixed_moment(x, y, 2)
    h3 = mixed_moment(x, y, 3)
    h4 = add(mixed_moment(x, y, 4), [-3*a for a in mul(h2, h2)])
    return h3, h4


def signed_hermite(n):
    # E[sign(N) He_n(N)]/E|N|, using the explicit polynomial formula.
    from math import factorial
    if n % 2 == 0:
        return 0
    return sum((-1)**j * comb(n, 2*j) * moment(2*j)
               * 2**((n-2*j-1)//2) * factorial((n-2*j-1)//2)
               for j in range(n//2 + 1))


def integral(coeff, derivative=0):
    return sum(v*signed_hermite(i+derivative)
               * signed_hermite(len(coeff)-1-i+derivative)
               for i, v in enumerate(coeff))


def edgeworth():
    for c in product(range(-2, 3), repeat=3):
        assert raw(c, 3) == 6*prod(c)
        assert raw(c, 4) - 3*raw(c, 2)**2 == 6*sum(x*x for x in c)**2
    print("125 integer coefficient triples: exact third and fourth cumulants")
    signs = (-1, 1)
    triples = list(product(signs, repeat=3))
    data = {(x, y): cumulants(x, y) for x in triples for y in triples}
    for r in (1, 2):
        patterns = list(product(triples, repeat=r))
        for x, y in product(patterns, repeat=2):
            h3, h4 = [0]*4, [0]*5
            T = P = L = M = 0
            for u, v in zip(x, y):
                a, b = data[u, v]
                h3, h4 = add(h3, a), add(h4, b)
                c = sum(i*j for i, j in zip(u, v))
                T += F(c, r)
                P += F(c*prod(u)*prod(v), r)
                L += F(c*prod(v), r)
                M += F(c*prod(u), r)
            Ax = F(sum(map(prod, x)), r)
            Ay = F(sum(map(prod, y)), r)
            # Compare formal polynomial identities at t=1 after dividing by 2/pi.
            lhs4 = (integral(h4) + T/3*integral(h4, 1))/(24*9*r)
            lhs33 = F(integral(mul(h3, h3)), 2*6**2*27*r**2)
            assert lhs4 == (T + F(2, 3)*T*P)/9
            assert lhs33 == (Ax*Ay + L*M + 3*Ax*M + 3*L*Ay)/27
        print(f"r={r}, {len(patterns)**2} input pairs: exact integrated cumulant polynomials")


def traces(r, rule):
    # Walsh keys are bit masks over raw coordinates. Products use XOR.
    triples = [7 << (3*i) for i in range(r)]
    coordinates = [1 << i for i in range(3*r)]
    hats = [triples[i//3] ^ x for i, x in enumerate(coordinates)]
    f = [rule([parity(bits, 1 << i) for i in range(r)]) for bits in range(2**r)]
    coeff = {sum(x for i, x in enumerate(triples) if mask >> i & 1):
             F(sum(label*parity(bits, mask) for bits, label in enumerate(f)), len(f))
             for mask in range(2**r)}
    p = coeff[triples[0]]
    assert all(coeff[x] == p > 0 for x in triples)
    # Trace of each bivariate monomial under the family {f*chi_i}.
    def D(x, y):
        return sum(coeff.get(x ^ i, 0)*coeff.get(y ^ i, 0) for i in coordinates)

    n = range(3*r)
    T2 = sum(D(i ^ j, i ^ j) for i in coordinates for j in coordinates)
    TA = sum(D(i ^ g, i ^ h) for i in coordinates for g in triples for h in triples)
    TLA = sum(D(coordinates[j] ^ hats[k] ^ g, coordinates[j] ^ coordinates[k])
              for j, k, g in product(n, n, triples))
    assert T2 == 2*len(n)*p*p
    assert TA == len(n)*(r*p)**2
    assert TLA == 2*len(n)*r*p*p
    # The only nonzero T L12 L21 terms have at most two distinct triples.
    for j, k, l in product(n, repeat=3):
        val = D(coordinates[j] ^ coordinates[k] ^ hats[l],
                coordinates[j] ^ hats[k] ^ coordinates[l])
        assert val in (0, p*p)
        assert not val or len({j//3, k//3, l//3}) <= 2
    print(f"r={r}, p={p}: Walsh traces of T^2, T A_x A_y, T A_x L21, T L12 L21")


def parity(bits, mask):
    return (-1)**((bits & mask).bit_count())


if __name__ == "__main__":
    edgeworth()
    for count in (3, 4, 5, 7):
        traces(count, lambda v: 1 if sum(v) >= 0 else -1)
    traces(6, lambda v: 1 if any(v[i] == v[(i+1) % len(v)] == 1
                                  for i in range(len(v))) else -1)
