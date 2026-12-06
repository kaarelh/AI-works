"""Tests for codes.py: the block sums against direct sums, and the code lengths
against explicitly constructed code words."""
from fractions import Fraction
import math
import random

import codes as C


def gamma_word(n):
    b = bin(n)[2:]
    return "0" * (len(b) - 1) + b


def delta_word(n):
    b = bin(n)[2:]
    return gamma_word(len(b)) + b[1:]


def omega_word(n):
    s = "0"
    while n > 1:
        b = bin(n)[2:]
        s = b + s
        n = len(b) - 1
    return s


def omega_decode(bits):
    """Decode one omega code word from the front of `bits`; return (n, rest)."""
    n = 1
    i = 0
    while bits[i] == "1":
        L = n + 1
        n = int(bits[i:i + L], 2)
        i += L
    return n, bits[i + 1:]


WORDS = {"gamma": gamma_word, "delta": delta_word, "omega": omega_word}


def test_lengths_match_words():
    for name, f in C.CODES.items():
        for n in list(range(1, 3000)) + [10 ** 11, 2 ** 64, 2 ** 64 - 1, 10 ** 40]:
            assert f(n) == len(WORDS[name](n)), (name, n)


def test_known_omega_words():
    assert omega_word(1) == "0"
    assert omega_word(2) == "100"
    assert omega_word(4) == "101000"
    assert omega_word(16) == "10100100000"
    assert C.len_omega(117 * 10 ** 9) == 49


def test_prefix_free_and_decodable():
    for name in C.CODES:
        ws = [WORDS[name](n) for n in range(1, 600)]
        s = sorted(ws)
        for a, b in zip(s, s[1:]):
            assert not b.startswith(a), (name, a, b)
    rng = random.Random(1)
    for _ in range(200):
        n = rng.randrange(1, 10 ** 30)
        assert omega_decode(omega_word(n) + "1011") == (n, "1011")


def test_kraft_complete():
    # sum over the first K blocks, plus the exact tail, is 1; and the tail goes to 0
    for name in C.CODES:
        assert C.cum(name, 2 ** 40 - 1) + C.tail(name, 2 ** 40) == 1
        direct = sum(C.w(name, n) for n in range(1, 2 ** 12))
        assert direct == C.cum(name, 2 ** 12 - 1)
    # completeness of gamma and delta in closed form; omega by self-similarity
    assert C.tail("gamma", 2 ** 30) == Fraction(1, 2 ** 30)
    for k in range(1, 40):
        assert C.block_mass("omega", k) == C.w("omega", k) / 2
        assert C.block_mass("gamma", k) == Fraction(1, 2 ** (k + 1))


def test_mass_against_direct():
    rng = random.Random(2)
    for name in C.CODES:
        for _ in range(200):
            a = rng.randrange(1, 3000)
            b = a + rng.randrange(0, 3000)
            assert C.mass(name, a, b) == sum(C.w(name, n) for n in range(a, b + 1))
        assert C.mass(name, 5, 4) == 0


def test_uniform_and_backward_sums():
    rng = random.Random(3)
    for name in C.CODES:
        for _ in range(60):
            n = rng.randrange(1, 400)
            a = n + rng.randrange(0, 300)
            b = a + rng.randrange(0, 600)
            u = sum(C.w(name, N) * Fraction(1, 2 ** C.ceil_log2(N)) for N in range(a, b + 1))
            assert C.uniform_sum(name, a, b) == u
            bk = sum(C.w(name, N) * C.w(name, N - n + 1) for N in range(a, b + 1))
            assert C.backward_sum(name, n, a, b) == bk
            modes = (Fraction(1, 2), Fraction(1, 4), Fraction(1, 4))
            tot = sum(C.w(name, N) * C.sigma_closed(name, n, N, modes) for N in range(a, b + 1))
            assert C.closed_weight(name, name, n, a, b, modes) == tot
    modes = (Fraction(1, 2), Fraction(1, 4), Fraction(1, 4))
    for n, a, b in [(7, 7, 300), (50, 60, 900)]:
        tot = sum(C.w("delta", N) * C.sigma_closed("omega", n, N, modes) for N in range(a, b + 1))
        assert C.closed_weight("delta", "omega", n, a, b, modes) == tot


def test_closed_pointer_is_a_semimeasure():
    # for every N the pointer weights sum to at most 1 over n <= N
    for modes in [(Fraction(1, 2), Fraction(1, 4), Fraction(1, 4)), C.mode_weights(0), C.mode_weights(1),
                  C.mode_weights(10), (0, 0, 0, 1)]:
        assert sum(modes) <= 1
        for name in C.CODES:
            for N in [1, 2, 3, 7, 8, 9, 100, 257]:
                s = sum(C.sigma_closed(name, n, N, modes) for n in range(1, N + 1))
                assert s <= 1, (name, N, s)
    assert sum(C.mode_weights(1)) == 1 and C.mode_weights(1)[0] == 2 * C.mode_weights(1)[1]


def test_log_backward_mode():
    # the weight is the code word of d + 1 and floor(log2 n) raw bits
    assert C.w_logback("omega", 5, 7) == C.w("omega", 1) * Fraction(1, 4)       # same doubling: d = 0
    assert C.w_logback("omega", 5, 100) == C.w("omega", 5) * Fraction(1, 4)     # 100 is in doubling 6, 5 in doubling 2
    assert C.w_logback("delta", 1, 1) == C.w("delta", 1)
    rng = random.Random(4)
    for name in C.CODES:
        for N in [1, 5, 64, 100]:
            # the mode alone is a semimeasure over the ranks of the world
            assert sum(C.w_logback(name, n, N) for n in range(1, N + 1)) <= 1
        for _ in range(40):
            n = rng.randrange(1, 400)
            a = n + rng.randrange(0, 300)
            b = a + rng.randrange(0, 600)
            direct = sum(C.w(name, N) * C.w_logback(name, n, N) for N in range(a, b + 1))
            assert C.logback_sum(name, n, a, b) == direct
            modes = C.mode_weights(rng.randrange(0, 6))
            tot = sum(C.w(name, N) * C.sigma_closed(name, n, N, modes) for N in range(a, b + 1))
            assert C.closed_weight(name, name, n, a, b, modes) == tot
    modes = C.mode_weights(2)
    for n, a, b in [(7, 7, 300), (50, 60, 900)]:
        tot = sum(C.w("delta", N) * C.sigma_closed("omega", n, N, modes) for N in range(a, b + 1))
        assert C.closed_weight("delta", "omega", n, a, b, modes) == tot


def test_quantile():
    # With N = None the 99% quantile of the omega code is astronomically large
    # (its tail decays more slowly than any iterated logarithm), so the unbounded
    # case is tested only for gamma and delta.
    for name in C.CODES:
        for N in [None, 10, 1000, 10 ** 6]:
            if N is None and name == "omega":
                continue
            for q in [Fraction(1, 2), Fraction(9, 10), Fraction(99, 100)]:
                n = C.quantile_rank(name, q, N)
                tot = Fraction(1) if N is None else C.cum(name, N)
                assert C.cum(name, n) >= q * tot
                assert n == 1 or C.cum(name, n - 1) < q * tot


def test_harmonic_and_ssa():
    assert abs(C.harmonic(1, 10) - 7381 / 2520) < 1e-12
    exact = float(sum(Fraction(1, N) for N in range(5000, 20001)))
    assert abs(C.harmonic(5000, 20000) - exact) < 1e-13
    exact = float(sum(Fraction(1, N) for N in range(1000, 3001)))
    assert abs(C.harmonic(1000, 3000) - exact) < 1e-13
    exact = sum(float(C.w("delta", N)) / N for N in range(300, 6001))
    assert abs(C.ssa_weight("delta", 300, 6000) - exact) / exact < 1e-10
    assert abs(C.harmonic(10 ** 40, 10 ** 41) - math.log(10)) < 1e-12


def test_block_mass_of_and_logback_tail():
    # the closed form of a doubling's mass agrees with the sum over its integers
    for code in ("gamma", "delta", "omega"):
        for m in list(range(0, 40)) + [63, 64, 65, 127, 128, 200]:
            assert C.block_mass_of(code, m) == C.mass(code, 1 << m, (1 << (m + 1)) - 1)
    # the run-length sum of logback_tail agrees with the doubling-by-doubling sum on a range
    # that crosses several of its steps
    n = 117 * 10 ** 9
    k = C.bl(n)
    for code in ("delta", "omega"):
        j0, j1 = 13, 15
        direct = C.logback_sum(code, n, 1 << (1 << j0), (1 << (1 << j1)) - 1)
        cuts = set()
        for j in range(j0, j1 + 1):
            cuts.update((2 ** j - 1, 2 ** j, 2 ** j + k - 1))
        cuts = sorted(c for c in cuts if (1 << j0) <= c <= (1 << j1))
        runs = sum((hi - lo) * C.block_mass_of(code, lo) * C.w(code, lo - k + 1) * Fraction(1, 2 ** k)
                   for lo, hi in zip(cuts, cuts[1:]))
        assert runs == direct
        # and the whole tail exceeds every finite cut, by little
        t = C.logback_tail(code, n, n)
        cut = C.logback_sum(code, n, n, 2 ** 20000)
        assert cut < t < cut * (1 + Fraction(1, 10 ** 4))


def test_harmonic_short_range_far_out():
    for a, L in ((10 ** 15, 5000), (117 * 10 ** 9, 2000), (10 ** 20, 3000), (1000, 2000), (5, 10 ** 4)):
        exact = sum(Fraction(1, N) for N in range(a, a + L + 1))
        assert abs(C.harmonic(a, a + L) / float(exact) - 1) < 1e-12
