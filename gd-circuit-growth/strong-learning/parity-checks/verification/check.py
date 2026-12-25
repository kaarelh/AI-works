"""Finite examples for the parity-check paper. Standard library only."""
from collections import Counter
from fractions import Fraction
from itertools import combinations, product
from math import comb, exp, prod

def sign(z):
    assert z
    return 1 if z > 0 else -1


def parity(x, mask):
    return prod(x[j] for j in mask)


def check_code():
    # Overlapping checks, with a short signal overlapping the first one.
    d = 12
    a = frozenset(range(1, 8))
    c = frozenset(range(5, 12))
    short = frozenset({0, 1})
    bits = list(product((-1, 1), repeat=d))
    support = {short, short ^ a, short ^ c, short ^ a ^ c}
    labels = [parity(x, short) *
              (-1 if parity(x, a) == parity(x, c) == -1 else 1)
              for x in bits]
    fourier = {s: Fraction(sum(y * parity(x, s)
                               for x, y in zip(bits, labels)), len(bits))
               for s in support}
    assert fourier[short] == Fraction(1, 2)
    assert sum(v*v for v in fourier.values()) == 1
    assert sum(y != parity(x, short) for x, y in zip(bits, labels)) == len(bits)//4
    lifted = {s | ({d} if len(s) % 2 == 0 else set()) for s in support}
    small = min(lifted, key=len)
    assert all(len(s) % 2 == 1 for s in lifted)
    # The deleted masks have disjoint sets of possible Fourier indices.
    seen = set()
    for s in lifted - {small}:
        chosen = sorted(s-small)[:2]
        assert len(chosen) == 2
        for r in range(3):
            for removed in combinations(chosen, r):
                key = s-set(removed)
                assert key not in seen
                seen.add(key)
    print("Overlapping checks, constant-bit extension, deletion, MSE 3/4: passed")


def check_divided_differences():
    for k in range(1, 24, 2):
        ell = (k-1)//2
        m = [2*j+1 for j in range(ell+1)]
        c = [Fraction((-1)**j * comb(k, ell-j), 2**(k-1)) for j in range(ell+1)]
        scales = {cj * z * prod(z*z-i*i for i in m if i != z)
                  for cj, z in zip(c, m)}
        assert len(scales) == 1 and scales.pop() * (-1)**ell > 0
        for i in range(ell):
            assert sum(cj*z**(2*i+1) for cj, z in zip(c, m)) == 0
        assert sum(c) == Fraction(comb(k-1, ell), 2**(k-1))
        for b in (0.05, 0.1, 0.5, 1, 10):
            assert sum(cj*z*exp(-b*z*z) for cj, z in zip(c, m)) > 0
    print("Divided differences and alternating binomial sums through k=23: passed")


def check_majority():
    for k in range(1, 10, 2):
        orientations = Counter()
        bits = list(product((-1, 1), repeat=k))
        for initial in bits:
            for smallest in range(k):
                s = list(initial)
                s[smallest] *= prod(initial)
                orientations[tuple(s)] += 1
        assert len(orientations) == 2**(k-1)
        assert all(prod(s) == 1 and v == 2*k for s, v in orientations.items())
        b = Fraction(comb(k-1, (k-1)//2), 2**(k-1))
        sigma = (-1)**((k-1)//2)
        for y in bits:
            total = sum(sign(sum(u*v for u, v in zip(s, y))) for s in orientations)
            assert total == len(orientations) * b * sigma * prod(y)
    print("Uniform orientations and majority mixtures through k=9: passed")


if __name__ == "__main__":
    check_code()
    check_divided_differences()
    check_majority()
