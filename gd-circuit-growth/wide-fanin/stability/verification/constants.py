"""Rational enclosures for the two variance inequalities in the paper.

Only Python's unbounded integers and fractions are used for the proof.
All intervals use fixed-point endpoints in units of 1/B, then rational
arithmetic for integration. See Appendix A.
"""
from fractions import Fraction as Q

B = 10**24
M = 512
N = 10*M


def upward(x, y):
    return -((-x) // y)


def exponential(num, den):
    """Enclose B*exp(-num/den) by degree 19/20 Taylor and squaring."""
    den *= 256
    assert 0 <= num <= den
    lo = hi = term_lo = term_hi = B
    for k in range(1, 21):
        term_lo = term_lo*num//(den*k)
        term_hi = upward(term_hi*num, den*k)
        if k % 2:
            lo -= term_hi
            hi -= term_lo
        else:
            if k < 20:
                lo += term_lo
            hi += term_hi
    assert 0 <= lo <= hi
    for _ in range(8):
        lo = lo*lo//B
        hi = upward(hi*hi, B)
    return lo, hi


def tanh_square(i):
    lo, hi = exponential(2*i, M)
    return (B*(B-hi)**2//(B+hi)**2, upward(B*(B-lo)**2, (B+lo)**2))


tanh2 = [tanh_square(i) for i in range(N+1)]


def update(v):
    """Enclose E[tanh(sqrt(v)*Z)^2] by rational Simpson bounds."""
    assert Q(1, 5) <= v <= 1
    d0 = d1 = n0 = n1 = 0
    for i, (t0, t1) in enumerate(tanh2):
        f0, f1 = exponential(i*i*v.denominator, 2*M*M*v.numerator)
        weight = 1 if i in (0, N) else (4 if i % 2 else 2)
        d0 += weight*f0
        d1 += weight*f1
        n0 += weight*f0*t0
        n1 += weight*f1*t1
    error = Q(10*6000, 180*M**4) + Q(1, 10**20)
    d0, d1 = Q(d0, 3*M*B)-error, Q(d1, 3*M*B)+error
    n0, n1 = Q(n0, 3*M*B**2)-error, Q(n1, 3*M*B**2)+error
    assert d0 > 0 and n0 > 0
    return n0/d1, n1/d0


def rounded(lo, hi):
    """Exact outward rounding to 8 places after the decimal point."""
    scale = 10**8
    lower = lo.numerator*scale//lo.denominator
    upper = upward(hi.numerator*scale, hi.denominator)
    print(f"[{lower//scale}.{lower%scale:08d}, {upper//scale}.{upper%scale:08d}]")
    return Q(lower, scale), Q(upper, scale)


low = high = Q(1)
coeffs = []
for layer in (1, 2, 3):
    print(f"q{layer}", end=" ")
    left, right = rounded(update(low)[0], update(high)[1])
    mu0, mu1 = 1-right, 1-left
    coeffs = [(a*mu0**2, b*mu1**2) for a, b in coeffs]
    coeffs.append((left-high*mu1**2, right-low*mu0**2))
    low, high = left, right

(g0, g1), (b0, b1), (a0, a1) = coeffs
assert min(g0, b0, a0) > 0
print("alpha/beta", end=" ")
rounded(a0/b1, a1/b0)
print("gamma/beta", end=" ")
rounded(g0/b1, g1/b0)
assert a0/b1 > Q(1, 2) and g1/b0 < Q(5, 2)
print("Both strict inequalities verified.")
