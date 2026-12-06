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
# A four-mode pointer language.  The first bits choose the mode:
#   forward      : then the code word of n               (count from the start)
#   uniform      : then ceil(log2 N) raw bits giving n-1 (needs N)
#   backward     : then the code word of N - n + 1       (count from the end)
#   log-backward : then the code word of d + 1, where d is the number of doublings
#                  from the rank to the end, and floor(log2 n) raw bits for the
#                  place of n in its doubling        (needs N)
# Mode weights (a_f, a_u, a_b, a_l) sum to at most 1; a_l may be left out (then 0).
# ---------------------------------------------------------------------------

def ceil_log2(N):
    return (N - 1).bit_length()


def mode_weights(pen):
    """Weights of the four pointer modes (forward, uniform, backward, log-backward)
    when each of the three modes that use N costs `pen` bits more than counting
    from the start.  They sum to 1."""
    a = Fraction(1) / (1 + 3 * Fraction(1, 2 ** pen))
    o = a / 2 ** pen
    return (a, o, o, o)


def _four(modes):
    """accept (a_f, a_u, a_b) or (a_f, a_u, a_b, a_l)"""
    return tuple(modes) + (Fraction(0),) * (4 - len(modes))


def w_logback(code, n, N):
    """Weight of rank n in a world of N for the log-backward mode: the code word of
    d + 1, where d = floor(log2 N) - floor(log2 n) is the number of doublings from
    the rank to the end, and then the place of n in its doubling in floor(log2 n)
    raw bits."""
    k = bl(n)
    return w(code, bl(N) - k + 1) * Fraction(1, 2 ** k)


def sigma_closed(code, n, N, modes):
    a_f, a_u, a_b, a_l = _four(modes)
    return (a_f * w(code, n)
            + a_u * Fraction(1, 2 ** ceil_log2(N))
            + a_b * w(code, N - n + 1)
            + a_l * w_logback(code, n, N))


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


def backward_sum(code, n, a, b, code_ptr=None):
    """sum over a <= N <= b of w(N) * w_ptr(N - n + 1), for a >= n."""
    if b < a:
        return Fraction(0)
    f = CODES[code]
    fp = CODES[code_ptr or code]
    s = Fraction(0)
    for m, lo, hi in blocks(a, b):
        perN = Fraction(1, 2 ** f(1 << m))
        dlo, dhi = lo - n + 1, hi - n + 1
        for j, l2, h2 in blocks(dlo, dhi):
            s += perN * Fraction(h2 - l2 + 1, 2 ** fp(1 << j))
    return s


def logback_sum(code, n, a, b, code_ptr=None):
    """sum over a <= N <= b of w(N) * w_logback_ptr(n, N), for a >= n."""
    if b < a:
        return Fraction(0)
    f = CODES[code]
    k = bl(n)
    s = Fraction(0)
    for m, lo, hi in blocks(a, b):
        s += Fraction(hi - lo + 1, 2 ** f(1 << m)) * w(code_ptr or code, m - k + 1) * Fraction(1, 2 ** k)
    return s


def block_mass_of(code, m):
    """mass of the doubling m (the integers 2^m .. 2^(m+1) - 1) under the code, as a function of m
    alone, so that m may be astronomically large."""
    if code == "gamma":
        return Fraction(1, 2 ** (m + 1))
    if code == "delta":
        return Fraction(1, 2 ** (2 * bl(m + 1) + 1))
    if code == "omega":
        return w("omega", m) / 2 if m >= 1 else Fraction(1, 2)
    raise ValueError(code)


LOGBACK_J0 = 13          # doublings m < 2^13 are summed one by one
LOGBACK_J1 = 400         # doublings m >= 2^400 are neglected (see logback_tail)


def logback_tail(code, n, a, code_ptr=None):
    """sum over all N >= a of w(N) * w_logback_ptr(n, N), for a >= n.

    The term of a whole doubling m of N is block_mass_of(code, m) * w(ptr, m - k + 1) / 2^k, k = bl(n).
    Both factors are step functions of m, with steps only at m = 2^j - 1, 2^j and 2^j + k - 1, so the
    doublings from 2^13 on are summed in runs of equal terms.  What is neglected is the part with
    m >= 2^400, which is below 2^-390 of the sum for the delta and omega codes."""
    ptr = code_ptr or code
    k = bl(n)
    M0 = 1 << LOGBACK_J0
    assert bl(a) < M0
    s = logback_sum(code, n, a, (1 << M0) - 1, ptr)          # N < 2^(2^13): doublings m < 2^13
    cuts = set()
    for j in range(LOGBACK_J0, LOGBACK_J1 + 1):
        cuts.update((2 ** j - 1, 2 ** j, 2 ** j + k - 1))
    cuts = sorted(c for c in cuts if M0 <= c <= 1 << LOGBACK_J1)
    for lo, hi in zip(cuts, cuts[1:]):                        # doublings lo .. hi - 1 have equal terms
        s += (hi - lo) * block_mass_of(code, lo) * w(ptr, lo - k + 1) * Fraction(1, 2 ** k)
    return s


def closed_weight(code_world, code_ptr, n, a, b, modes):
    """sum over a <= N <= b of w_world(N) * sigma_closed(n, N).
    The world code and the pointer code may differ."""
    a_f, a_u, a_b, a_l = _four(modes)
    return (a_f * w(code_ptr, n) * mass(code_world, a, b)
            + a_u * uniform_sum(code_world, a, b)
            + a_b * backward_sum(code_world, n, a, b, code_ptr)
            + (a_l * logback_sum(code_world, n, a, b, code_ptr) if a_l else 0))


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
    r = Fraction(2 * (b - a + 1), 2 * a - 1)          # (2b+1)/(2a-1) = 1 + r
    if r < 1:                                         # a range that is short relative to its start
        return math.log1p(float(r)) - corr
    return math.log(2 * b + 1) - math.log(2 * a - 1) - corr


def ssa_weight(code_world, a, b):
    """sum over a <= N <= b of w_world(N) / N, as a float."""
    if b < a:
        return 0.0
    f = CODES[code_world]
    return sum(float(Fraction(1, 2 ** f(1 << k))) * harmonic(lo, hi) for k, lo, hi in blocks(a, b))
