#!/usr/bin/env python3
"""Integer enclosures for the Gaussian tanh constants and the descent test."""
from fractions import Fraction as F
from decimal import Decimal, localcontext

Q = 1 << 144
N = 4096
K = 32


def ceil_div(a, b):
    return (a+b-1)//b


def minus_exp(a, b):
    """Enclose Q exp(-a/b) using outward-rounded iterated squaring."""
    assert 0 <= a <= 32*b
    b = b << K
    lo = Q*(b-a)//b
    hi = ceil_div(Q*b, b+a)
    for _ in range(K):
        lo = lo*lo//Q
        hi = ceil_div(hi*hi, Q)
    return lo, hi


def bounds(rate):
    """Rational bounds for E sech^2(rate*Z), Z a standard normal."""
    num_lo = num_hi = den_lo = den_hi = 0
    for i in range(8*N+1):
        e_lo, e_hi = minus_exp(i*i, 2*N*N)
        s_lo, s_hi = minus_exp(2*i*rate.numerator, N*rate.denominator)
        if i > 0:  # right endpoint, lower sum
            num_lo += (e_lo*4*s_lo*Q)//(Q+s_lo)**2
            den_lo += e_lo
        if i < 8*N:  # left endpoint, upper sum
            num_hi += ceil_div(e_hi*4*s_hi*Q, (Q+s_hi)**2)
            den_hi += e_hi
    tail = ceil_div(N*e_hi, 8)
    return F(num_lo, den_hi+tail), F(num_hi+tail, den_lo)


def show(x):
    with localcontext() as ctx:
        ctx.prec = 10
        return Decimal(x.numerator)/Decimal(x.denominator)


if __name__ == "__main__":
    c1 = bounds(F(1))
    c2 = bounds(F(630, 1000))[0], bounds(F(626, 1000))[1]
    print("Integer Gaussian enclosures (decimal display rounded)")
    print("c1", *map(show, c1))
    print("c2", *map(show, c2))
    l1, h1 = F(605, 1000), F(607, 1000)
    l2, h2 = F(761, 1000), F(766, 1000)
    assert l1 < c1[0] <= c1[1] < h1
    assert F(626, 1000)**2 < 1-h1 and 1-l1 < F(630, 1000)**2
    assert l2 < c2[0] <= c2[1] < h2
    noise1 = 1-l1-l1*l1
    noise2 = 1-l2-l2*l2*(1-h1)
    gap = F(4, 9) - 4*h2*h2*noise1 - noise2
    lhs = l1*l1*l2*l2*gap/5
    rhs = ((1-l2)/2)**2
    print("Lower bound on the gradient-flow gap", show(gap))
    print("Squared lower bound on required energy", show(lhs))
    print("Squared upper bound on available energy", show(rhs))
    assert lhs > rhs
