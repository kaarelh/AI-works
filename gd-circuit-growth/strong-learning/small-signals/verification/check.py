"""Exact small checks of intermediate identities from the paper (standard library)."""
from fractions import Fraction as F
from itertools import combinations, product
from math import comb, factorial, prod


def sign(x):
    return 1 if x >= 0 else -1


def verify_walk():
    # A Walsh coefficient of rho^l equals a lazy bit-toggle probability.
    for d in range(1, 7):
        for degree in range(d + 1):
            p = {0: F(1)}
            for steps in range(8):
                coeff = sum(
                    (F(d + sum(x), 2 * d) ** steps) * prod(x[:degree])
                    for x in product((-1, 1), repeat=d)
                ) / (2**d)
                assert coeff == p.get((1 << degree) - 1, 0)
                assert 0 <= coeff <= min(F(1, comb(d, degree)), F(1, 2**degree))
                p_next = {}
                for state, weight in p.items():
                    p_next[state] = p_next.get(state, F(0)) + weight / 2
                    for i in range(d):
                        target = state ^ (1 << i)
                        p_next[target] = p_next.get(target, F(0)) + weight / (2 * d)
                p = p_next
    print("Lazy hypercube walk and Walsh coefficients agree through d=6, l=7.")


def verify_differences():
    # The second-order extension of the one-coordinate expansion is exact for quadratics.
    omega = [F(1, 7), F(-2, 3), F(3, 5), F(-1, 11)]
    d = len(omega)
    bias = F(7, 19)
    coeffs = [2, 3, -1]

    def poly(t, order):
        return sum(
            F(c * factorial(i), factorial(i - order)) * t ** (i - order)
            for i, c in enumerate(coeffs) if i >= order
        )

    rows = [
        (x, bias + sum(w * z for w, z in zip(omega, x)))
        for x in product((-1, 1), repeat=d)
    ]

    def profile(j, x):
        return 0 if j < 0 else sum(prod(c) for c in combinations(x, j))

    def B(j, derivative):
        return sum(profile(j, x) * poly(t, derivative) for x, t in rows) / len(rows)

    for i, w in enumerate(omega):
        for j in range(d + 1):
            lhs = sum(x[i] * profile(j, x) * poly(t, 0) for x, t in rows) / len(rows)
            rhs = (B(j-1, 0) + w * (B(j, 1) - B(j-2, 1))
                   + w*w * (B(j-3, 2) - B(j-1, 2)))
            assert lhs == rhs
    print("One-coordinate expansion through second order agrees for a quadratic test.")


def verify_quantizer():
    for r in range(1, 11):
        shifts = [32**i for i in range(r)]
        h = [prod((F(j, j - i) for j in shifts if j != i), start=F(1))
             for i in shifts]
        assert sum(map(abs, h)) <= F(3, 2)
        for k in range(r):
            assert sum(c * i**k for i, c in zip(shifts, h)) == int(k == 0)
    print("Delayed filter has the claimed moments and l1 bound for orders 1 through 10.")

    # Test a finite variant with more delays than required by the asymptotic construction.
    d, p, m0, r = 513, 2, 5, 3
    shifts = [32**i for i in range(r)]
    h = [prod(F(j, j - i) for j in shifts if j != i) for i in shifts]
    e, b, q = {}, {}, {}
    for k in range(1 + d // m0):
        b[k] = F(m0 * (d - 2 * m0 * k), d**p)
        u = b[k] + sum(c * e.get(k - i, 0) for i, c in zip(shifts, h))
        q[k] = sign(u)
        e[k] = u - q[k]
        assert abs(u) <= 2 and abs(e[k]) <= 1

    for j in range(9):
        def w(k):
            # Unnormalized level mass at N=m_0 k in the jth Walsh test.
            return sum(
                (-1)**i * comb(j, i) * comb(d-j, m0*k-i)
                for i in range(j + 1) if 0 <= m0*k-i <= d-j
            )
        lhs = sum((q[k] - b[k]) * w(k) for k in e)
        rhs = sum(e[k] * (sum(c * w(k+i) for i, c in zip(shifts, h)) - w(k))
                  for k in e)
        assert lhs == rhs
    print("Stability and summation by parts agree for d=513, m_0=5, j=0,...,8.")


def verify_profiles():
    for d in range(1, 9):
        for values in product((-1, 1), repeat=d + 1):
            coeffs = [F(values[0] + values[-1], 2)]
            coeffs.extend(F(values[k] - values[k-1], 2) for k in range(1, d+1))
            thresholds = [-d - 1 + 2*k for k in range(d+1)]
            for i, h in enumerate(values):
                s = -d + 2*i
                assert h == sum(c * sign(s - r) for c, r in zip(coeffs, thresholds))
    print("Threshold decomposition matches every Boolean level table through d=8.")


if __name__ == "__main__":
    verify_walk()
    verify_differences()
    verify_quantizer()
    verify_profiles()
