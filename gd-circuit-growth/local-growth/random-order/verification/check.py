"""Finite checks for 'When is the order of learning deterministic?'.

No third-party packages. Quadrature and finite combinatorics, not a proof.
"""
from itertools import permutations
from math import atanh, comb, exp, fsum, factorial, log, pi, sqrt, tanh


def simpson(f, a, b, n):
    assert n % 2 == 0
    h = (b - a) / n
    return h / 3 * fsum(
        (1 if i == 0 or i == n else 4 if i % 2 else 2) * f(a + i * h)
        for i in range(n + 1)
    )


def inversion_distance(row_orders):
    distance = float("inf")
    for i, row in enumerate(row_orders, start=2):
        for j in row:
            if any(l > j and row.index(l) < row.index(j) for l in row):
                distance = min(distance, j - i)
    return distance


def check_rows():
    # Enumerate all row preferences over later columns for q=6.
    counts = {}
    for r2 in permutations((3, 4, 5, 6)):
        for r3 in permutations((4, 5, 6)):
            for r4 in permutations((5, 6)):
                r = inversion_distance((r2, r3, r4))
                counts[r] = counts.get(r, 0) + 1
    assert counts == {1: 276, 2: 10, 3: 1, float("inf"): 1}
    for r in range(1, 25):
        q = r + 3
        rows = [list(range(i + 1, q + 1)) for i in range(2, q)]
        rows[0][-2:] = reversed(rows[0][-2:])
        assert inversion_distance(rows) == r
    print("Forward conflicts at q=6:", sorted(counts.items()))
    print("Single inversion examples passed for r=1,...,24.")


def cluster_probability(h, j, u):
    # The arrival ratios D_2/D_j,...,D_(j-1)/D_j from ordered uniforms.
    # Integrate the conditional binomial tail exactly by expanding powers.
    p = 0.0
    for a in range(j-h, j-1):
        b = j - 2 - a
        p += (j - 1) * comb(j-2, a) * fsum(
            (-1)**(k+l) * comb(a,k) * comb(b,l) / (1 + u*(k + b - l) + l)
            for k in range(a+1) for l in range(b+1)
        )
    return p


def check_density():
    assert abs(simpson(lambda s: 2 / (2-s)**2, 0, 1, 4096) - 1) < 1e-11
    for u in (0.002, 0.1, 0.4):
        assert abs(cluster_probability(2, 3, u) - 2*u/(1+u)) < 1e-12
    for r in range(1, 5):
        h, j = 2, 2 + r
        # P(1-D_2/D_j < u) = (r+1)! u^r / product(1+a u, a=1,...,r)
        u = 0.02
        expected = factorial(r+1) * u**r
        for a in range(1, r+1):
            expected /= 1 + a*u
        assert abs(cluster_probability(h,j,u)-expected) < 2e-12
    print("Ordered-uniform checks passed for 1 through 4 nearby ranks.")


def fit_constants(n):
    # Orthogonal projections of the readout and length derivatives for beta=1.
    # Parseval computes the tail from degree three by subtracting degree one.
    def avg(f):
        def integrand(x):
            t = tanh(x)
            return f(x, t, 1-t*t) * exp(-x*x/2) * sqrt(2/pi)
        return simpson(integrand, 0, 11, n)

    a1 = avg(lambda x,t,d: x*t)
    a3 = avg(lambda x,t,d: t*x*(x*x-3)/sqrt(6))
    b1 = avg(lambda x,t,d: x*x*d)
    b3 = avg(lambda x,t,d: x*x*d*(x*x-3)/sqrt(6))
    v = avg(lambda x,t,d: t*t) - a1*a1
    w = avg(lambda x,t,d: t*x*d) - a1*b1
    u = avg(lambda x,t,d: x*x*d*d) - b1*b1
    aa = (a3*a3*u - 2*a3*b3*w + b3*b3*v)/(v*u-w*w)
    bb = 3*a3*a3/(avg(lambda x,t,d:d*d)-a1*a1)
    assert 0 < aa < 1 and 0 < bb < 1
    return aa, bb


def insertion_check(n, r):
    # k=3, beta=1, q=r+3, first score row q-1,...,1. Only the last pair
    # in the second score row is inverted. Strengths after the first are one.
    assert r in (1, 2)
    a, b = fit_constants(n)
    beta = sqrt(b)
    q = r+3
    row = list(range(q-1, 0, -1))
    limit = atanh(beta)/beta
    xi2 = limit / row[0]

    def X(xi, score):
        return score * (beta / tanh(beta*(limit - score*xi)) - 1)

    def inverse_speed(xi):
        if xi >= xi2:
            return 0.0
        qs = []
        for score in row:
            x = X(xi, score)
            qs.append((x+score)**3-a*score**3-3*b*score*score*x)
        return 4 / fsum(qs)

    c2 = simpson(inverse_speed, 0, xi2, n)
    assert c2 > 0

    def J(t, earlier, later):
        y = X(xi2, earlier) + earlier + t*later
        v = beta * sqrt(earlier**2 + (t*later)**2)
        return atanh(v/y)/v

    def difference(t):
        return J(t,1,2) - J(t,2,1)

    assert difference(0)>0 and difference(1e4)<0

    def integrand(u):
        if u<=0 or u>=1:
            return 0.0
        t = u/(1-u)
        if difference(t) >= 0:
            return 0.0
        return t**(-4*r-1)/(1-u)**2

    # Quadrature over the full indicator without assuming a unique crossing.
    # For i=2, E[D2^r]=r! p^r and the lifetime derivative is c2.
    coeff = (4 * factorial(q-2) * r * simpson(integrand, 0, 1, n) / c2**r)
    assert coeff > 0
    return a, b, c2, coeff


if __name__ == "__main__":
    check_rows()
    check_density()
    for r in (1, 2):
        previous = None
        for n in (8192, 32768, 131072):
            values = insertion_check(n, r)
            print("q=%d, r=%d, n=%d: a=%.7f, b=%.7f, R2=%.8f, coefficient ~ %.5g" %
                  (r+3, r, n, *values))
            if previous is not None:
                assert max(abs(u-v) for u,v in zip(values[:3],previous[:3])) < 1e-7
                assert abs(values[3]/previous[3]-1) < 0.02
            previous = values
