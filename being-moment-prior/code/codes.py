"""Explicit pointer languages built from the Elias codes for the positive integers.

The universal semimeasure m is not computable.  The note uses three computable
prefix codes as stand-ins for it.  Each is a complete code (Kraft sum exactly 1),
so w(n) = 2**(-len(n)) is a probability distribution on n = 1, 2, 3, ...

  gamma : len = 2k + 1                      w(n) ~ 1 / (2 n^2)
  delta : len = k + 2 floor(log2(k+1)) + 1  w(n) ~ 1 / (n log^2 n)
  omega : len = (k+1) + len_omega(k), len_omega(1) = 1
                                            w(n) ~ 1 / (n log n loglog n ...)
with k = floor(log2 n).  In all three the length depends on n only through k, so
sums over ranges of n reduce to sums over the dyadic blocks [2^k, 2^(k+1)), which
are done here exactly with Fractions.

Everything in this file is exact rational arithmetic except the harmonic sums
needed for the self-sampling (SSA) comparison, which use floats.
"""
from fractions import Fraction
import math


def bl(n):
    """floor(log2 n) for n >= 1."""
    return n.bit_length() - 1


def len_gamma(n):
    return 2 * bl(n) + 1


def len_delta(n):
    k = bl(n)
    return k + 2 * bl(k + 1) + 1


def len_omega(n):
    L = 1
    while n > 1:
        L += n.bit_length()
        n = n.bit_length() - 1
    return L


CODES = {"gamma": len_gamma, "delta": len_delta, "omega": len_omega}


def w(code, n):
    """Weight 2^-len(n) of the integer n >= 1."""
    return Fraction(1, 2 ** CODES[code](n))


def blocks(a, b):
    """Split the integer interval [a, b] (1 <= a <= b) into pieces on which
    floor(log2 n) is constant.  Yields (k, lo, hi)."""
    k = bl(a)
    while True:
        lo = max(a, 1 << k)
        hi = min(b, (1 << (k + 1)) - 1)
        if lo <= hi:
            yield k, lo, hi
        if hi >= b:
            return
        k += 1


def mass(code, a, b):
    """sum of w(n) for a <= n <= b (0 if the interval is empty)."""
    if b < a:
        return Fraction(0)
    f = CODES[code]
    return sum(Fraction(hi - lo + 1, 2 ** f(1 << k)) for k, lo, hi in blocks(a, b))


def cum(code, N):
    """S(N) = sum of w(n) for 1 <= n <= N."""
    return mass(code, 1, N)


def tail(code, a):
    """sum of w(n) for n >= a.  Exact because the codes are complete."""
    return 1 - mass(code, 1, a - 1)


def block_mass(code, k):
    """Mass of the k-th doubling, ranks 2^k .. 2^(k+1)-1."""
    return Fraction(2 ** k, 2 ** CODES[code](1 << k))


def quantile_rank(code, q, N=None):
    """Smallest n with (sum_{j<=n} w(j)) / S(N) >= q   (S(N) = 1 if N is None)."""
    total = Fraction(1) if N is None else cum(code, N)
    target = Fraction(q) * total
    acc = Fraction(0)
    k = 0
    f = CODES[code]
    while True:
        lo = 1 << k
        hi = (1 << (k + 1)) - 1
        if N is not None:
            hi = min(hi, N)
        per = Fraction(1, 2 ** f(lo))
        blockm = per * (hi - lo + 1)
        if acc + blockm >= target:
            need = target - acc
            j = -(-need // per)          # ceil(need / per)
            return lo + max(int(j), 1) - 1
        acc += blockm
        k += 1


# ---------------------------------------------------------------------------
# Pointers in a closed world: the pointer knows the total N.
#
# A three-mode pointer language.  The first bits choose the mode:
#   forward  : then the code word of n               (count from the start)
#   uniform  : then ceil(log2 N) raw bits giving n-1 (needs N)
#   backward : then the code word of N - n + 1       (count from the end)
# Mode weights (a_f, a_u, a_b) sum to at most 1.
# ---------------------------------------------------------------------------

def ceil_log2(N):
    return (N - 1).bit_length()


def sigma_closed(code, n, N, modes):
    a_f, a_u, a_b = modes
    return (a_f * w(code, n)
            + a_u * Fraction(1, 2 ** ceil_log2(N))
            + a_b * w(code, N - n + 1))


def uniform_sum(code, a, b):
    """sum over a <= N <= b of w(N) * 2^-ceil(log2 N)."""
    if b < a:
        return Fraction(0)
    f = CODES[code]
    s = Fraction(0)
    for k, lo, hi in blocks(a, b):
        per = Fraction(1, 2 ** f(1 << k))
        cnt = hi - lo + 1
        if lo == (1 << k):               # N = 2^k has ceil(log2 N) = k
            s += per * Fraction(1, 2 ** k)
            cnt -= 1
        s += per * cnt * Fraction(1, 2 ** (k + 1))
    return s


def backward_sum(code, n, a, b):
    """sum over a <= N <= b of w(N) * w(N - n + 1), for a >= n."""
    if b < a:
        return Fraction(0)
    f = CODES[code]
    s = Fraction(0)
    for m, lo, hi in blocks(a, b):
        perN = Fraction(1, 2 ** f(1 << m))
        dlo, dhi = lo - n + 1, hi - n + 1
        for j, l2, h2 in blocks(dlo, dhi):
            s += perN * Fraction(h2 - l2 + 1, 2 ** f(1 << j))
    return s


def closed_weight(code_world, code_ptr, n, a, b, modes):
    """sum over a <= N <= b of w_world(N) * sigma_closed(n, N).
    The world code and the pointer code may differ."""
    a_f, a_u, a_b = modes
    if code_world == code_ptr:
        back = backward_sum(code_ptr, n, a, b)
        unif = uniform_sum(code_world, a, b)
    else:
        fW, fP = CODES[code_world], CODES[code_ptr]
        back = Fraction(0)
        unif = Fraction(0)
        for m, lo, hi in blocks(a, b):
            perN = Fraction(1, 2 ** fW(1 << m))
            for j, l2, h2 in blocks(lo - n + 1, hi - n + 1):
                back += perN * Fraction(h2 - l2 + 1, 2 ** fP(1 << j))
            cnt = hi - lo + 1
            if lo == (1 << m):
                unif += perN * Fraction(1, 2 ** m)
                cnt -= 1
            unif += perN * cnt * Fraction(1, 2 ** (m + 1))
    return (a_f * w(code_ptr, n) * mass(code_world, a, b)
            + a_u * unif + a_b * back)


# ---------------------------------------------------------------------------
# Self-sampling comparison: each of the N beings has weight 1/N.
# ---------------------------------------------------------------------------

def harmonic(a, b):
    """sum of 1/N for a <= N <= b, as a float."""
    if b < a:
        return 0.0
    if b - a < 2000:
        return float(sum(Fraction(1, N) for N in range(a, b + 1)))
    if a < 1000:
        return float(sum(Fraction(1, N) for N in range(a, 1000))) + harmonic(1000, b)
    # midpoint Euler-Maclaurin form with its first correction; the next term is
    # of order 1e-14 for a >= 1000
    corr = float(Fraction(1, (2 * a - 1) ** 2) - Fraction(1, (2 * b + 1) ** 2)) / 6.0
    return math.log(2 * b + 1) - math.log(2 * a - 1) - corr


def ssa_weight(code_world, a, b):
    """sum over a <= N <= b of w_world(N) / N, as a float."""
    if b < a:
        return 0.0
    f = CODES[code_world]
    return sum(float(Fraction(1, 2 ** f(1 << k))) * harmonic(lo, hi) for k, lo, hi in blocks(a, b))
