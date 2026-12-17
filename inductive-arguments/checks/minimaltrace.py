"""Check exact maximum minimal binary RM(k,2k+1) words for k=3,5,6,7.

Python 3.10+, no dependencies. The proof of the rank test is in release/source/09-circuits.tex.
"""
from math import gcd


def nullity(rows):
    """Input is a square binary matrix with rows packed as Python integers."""
    basis = {}
    dependent = 0
    for x in rows:
        while x:
            i = x.bit_length()
            if i not in basis:
                basis[i] = x
                break
            x ^= basis[i]
        else:
            dependent += 1
    return dependent


def monomials(k):
    return [a for a in range(1 << (2 * k + 1)) if a.bit_count() <= k]


def cubic_rows():
    """Boolean monomial basis, subsets of seven coordinates encoded as masks."""
    terms = (8, 9, 14, 20, 28, 36, 48, 67, 72, 82, 96, 104, 112)
    basis = monomials(3)
    assert all(t in basis for t in terms)
    for a in basis:
        yield sum((sum((a | b | t) == 127 for t in terms) % 2) << i
                  for i, b in enumerate(basis))


def trace_rows(k, e):
    """Multiplicative exponent basis for f(x) = Tr(x**e)."""
    n = 2 * k + 1
    N = (1 << n) - 1
    assert e.bit_count() == k and gcd(e, N) == 1
    sums = {-(e << t) % N for t in range(n)}
    assert len(sums) == n
    index = {a: i for i, a in enumerate(monomials(k))}
    for a in index:
        row = 0
        for s in sums:
            b = (s - a) % N
            if b in index:
                row |= 1 << index[b]
        yield row


if __name__ == "__main__":
    for k, e in [(3, None), (5, 47), (6, 175), (7, 471)]:
        c = nullity(cubic_rows() if e is None else trace_rows(k, e))
        print(f"k={k}, matrix size {4**k}, nullity {c}", flush=True)
        assert c == 2
