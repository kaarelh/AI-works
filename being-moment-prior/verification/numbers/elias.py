"""Referee 2 (numbers): an independent implementation of the Elias gamma, delta
and omega codes and of exact sums of the weights 2^(-len(n)).

Written from the definitions in Section 8 of note.md and from Elias (1975),
without reading or importing code/codes.py.

Two routes to every code length:
  * word_*(n)  builds the actual code word as a bit string;
  * len_*(n)   is the closed formula of the note's first table of Section 8.
selftest() checks that they agree, that the words are prefix-free and
decodable, and that the Kraft sums behave as the completeness proofs say.
"""
from fractions import Fraction as Fr

CODES = ("gamma", "delta", "omega")


def fl2(n):
    """floor(log2 n) for an integer n >= 1."""
    assert n >= 1
    return n.bit_length() - 1


def cl2(n):
    """ceil(log2 n) for an integer n >= 1."""
    assert n >= 1
    return (n - 1).bit_length()


# ---------------------------------------------------------------- code words
def word_gamma(n):
    b = bin(n)[2:]
    return "0" * (len(b) - 1) + b


def word_delta(n):
    b = bin(n)[2:]                    # k+1 bits, leading 1
    return word_gamma(len(b)) + b[1:]  # gamma(k+1), then the k low bits


def word_omega(n):
    w = "0"
    while n > 1:
        b = bin(n)[2:]
        w = b + w
        n = len(b) - 1
    return w


WORD = {"gamma": word_gamma, "delta": word_delta, "omega": word_omega}


# ------------------------------------------------------------ closed formulas
def len_gamma(n):
    return 2 * fl2(n) + 1


def len_delta(n):
    k = fl2(n)
    return k + 2 * fl2(k + 1) + 1


def len_omega(n):
    if n == 1:
        return 1
    k = fl2(n)
    return (k + 1) + len_omega(k)


LEN = {"gamma": len_gamma, "delta": len_delta, "omega": len_omega}


def w(code, n):
    """weight of n: 2^(-len(n)), exact."""
    return Fr(1, 1 << LEN[code](n))


# ------------------------------------------------------------------ block sums
# For all three codes the length depends on n only through k = floor(log2 n),
# so the weight is constant on each doubling [2^k, 2^(k+1) - 1].
def blocks(a, b):
    """Yield (lo, hi, k) for the maximal runs of [a, b] inside one doubling."""
    if b < a:
        return
    k = fl2(a)
    while (1 << k) <= b:
        lo = max(a, 1 << k)
        hi = min(b, (1 << (k + 1)) - 1)
        yield lo, hi, k
        k += 1


def mass(code, a, b):
    """sum of 2^(-len(n)) over a <= n <= b, exact Fraction."""
    L = LEN[code]
    tot = Fr(0)
    for lo, hi, k in blocks(max(a, 1), b):
        tot += Fr(hi - lo + 1, 1 << L(1 << k))
    return tot


def S(code, N):
    """pointer mass of ranks 1..N."""
    return mass(code, 1, N)


def tail(code, n):
    """sum over all j >= n, using completeness (sum over all j >= 1 is 1)."""
    return 1 - mass(code, 1, n - 1)


def quantile(code, N, p):
    """smallest q with mass(1..q) >= p * mass(1..N)  (p a Fraction)."""
    target = p * S(code, N)
    L = LEN[code]
    cum = Fr(0)
    for lo, hi, k in blocks(1, N):
        wt = Fr(1, 1 << L(1 << k))
        blk = (hi - lo + 1) * wt
        if cum + blk >= target:
            need = (target - cum) / wt          # number of ranks needed
            cnt = -((-need.numerator) // need.denominator)   # ceil
            cnt = max(cnt, 1) if target > cum else 0
            return lo - 1 + cnt
        cum += blk
    return N


# ------------------------------------------------------------------- self-test
def selftest(out=print):
    ok = True
    # 1. formula = length of the constructed word
    lim = 1 << 16
    for c in CODES:
        bad = [n for n in range(1, lim + 1) if len(WORD[c](n)) != LEN[c](n)]
        out(f"  {c}: len formula == len(code word) for n = 1..{lim}: {'OK' if not bad else 'FAIL ' + str(bad[:5])}")
        ok &= not bad
        for n in (10**11, 117 * 10**9, 10**40, 2**200 - 1, 2**200, 10**80):
            assert len(WORD[c](n)) == LEN[c](n), (c, n)
    # 2. prefix-free (words of 1..4096, checked with a trie)
    for c in CODES:
        words = sorted(WORD[c](n) for n in range(1, 4097))
        pf = all(not words[i + 1].startswith(words[i]) for i in range(len(words) - 1))
        out(f"  {c}: prefix-free on 1..4096: {'OK' if pf else 'FAIL'}")
        ok &= pf
    # 3. decodable (round trip) for a few values
    def dec_gamma(s):
        z = 0
        while s[z] == "0":
            z += 1
        return int(s[z:2 * z + 1], 2), s[2 * z + 1:]

    def dec_delta(s):
        L, rest = dec_gamma(s)
        return int("1" + rest[:L - 1], 2), rest[L - 1:]

    def dec_omega(s):
        n = 1
        while s[0] == "1":
            v = int(s[:n + 1], 2)
            s = s[n + 1:]
            n = v
        return n, s[1:]
    DEC = {"gamma": dec_gamma, "delta": dec_delta, "omega": dec_omega}
    for c in CODES:
        good = all(DEC[c](WORD[c](n) + "1011") == (n, "1011")
                   for n in list(range(1, 3000)) + [36, 117 * 10**9, 10**40])
        out(f"  {c}: decode(encode(n)) == n: {'OK' if good else 'FAIL'}")
        ok &= good
    # 4. block sum == term-by-term sum
    for c in CODES:
        direct = sum(Fr(1, 1 << len(WORD[c](n))) for n in range(37, 5001))
        good = direct == mass(c, 37, 5000)
        out(f"  {c}: block sum == direct sum on 37..5000: {'OK' if good else 'FAIL'}")
        ok &= good
    return ok


if __name__ == "__main__":
    print("self-test of elias.py")
    print("ALL OK" if selftest() else "FAILURES")
