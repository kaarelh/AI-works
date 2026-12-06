"""Referee 2 (numbers): the high-precision harmonic sum used for the SSA columns,
used by recompute.py and by crosscheck_author.py."""
from decimal import Decimal, getcontext
from fractions import Fraction as Fr

getcontext().prec = 70


def hsum(a, b):
    """sum_{N=a}^{b} 1/N as a Decimal: exact for short ranges and small a, else Euler-Maclaurin."""
    if b < a:
        return Decimal(0)
    if b - a < 3000:
        s = sum(Fr(1, N) for N in range(a, b + 1))
        return Decimal(s.numerator) / Decimal(s.denominator)
    if a < 10**4:                      # sum the head exactly
        m = min(b, 10**4 - 1)
        s = Decimal(0)
        for N in range(a, m + 1):
            s += Decimal(1) / Decimal(N)
        return s + hsum(m + 1, b)
    A_, B_ = Decimal(a), Decimal(b)
    s = (B_ / A_).ln() + (1 / A_ + 1 / B_) / 2
    s += (1 / A_**2 - 1 / B_**2) / 12 - (1 / A_**4 - 1 / B_**4) / 120 + (1 / A_**6 - 1 / B_**6) / 252
    s -= (1 / A_**8 - 1 / B_**8) / 240
    return s


if __name__ == "__main__":
    e = sum(Fr(1, N) for N in range(10**4, 2 * 10**4 + 1))
    d = abs(hsum(10**4, 2 * 10**4) - Decimal(e.numerator) / Decimal(e.denominator))
    print("hsum(1e4, 2e4) against the exact sum: difference", d)
