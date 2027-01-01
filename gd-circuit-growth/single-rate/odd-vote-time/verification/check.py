#!/usr/bin/env python3
"""Exact combinatorial checks for the parity proof, plus example MSEs.

Only uses the standard library. These checks do not verify asymptotic errors.
"""
from collections import Counter
from math import comb, factorial, pi


def odd_partitions(xs):
    if not xs:
        yield ()
        return
    first, rest = xs[0], xs[1:]
    for mask in range(1 << len(rest)):
        if mask.bit_count() % 2:
            continue
        block = (first,) + tuple(x for i, x in enumerate(rest) if mask >> i & 1)
        left = tuple(x for i, x in enumerate(rest) if not (mask >> i & 1))
        for tail in odd_partitions(left):
            yield (block,) + tail


def ordered_count(n, blocks):
    # Fourier expansion of the indicator that each of the blocks is odd.
    total = sum((-1)**j * comb(blocks, j) * (blocks - 2*j)**n
                for j in range(blocks+1))
    assert total % (2**blocks) == 0
    return total // (2**blocks)


def odd_subsets(mask):
    sub = mask
    while sub:
        if sub.bit_count() % 2 == 1:
            yield sub
        sub = (sub-1) & mask


def check_k(k):
    partitions = Counter()
    zeta_count = Counter()
    for p in odd_partitions(tuple(range(k-1))):
        assert all(len(b) % 2 == 1 for b in p)
        assert sorted(x for b in p for x in b) == list(range(k-1))
        partitions[len(p)] += 1
        for b in p:
            if len(b) == k-2:
                zeta_count[b] += 1
                assert len(p) == 2
    for s in range(1, k):
        assert partitions[s]*factorial(s) == ordered_count(k-1, s)
    assert len(zeta_count) == k-1 and set(zeta_count.values()) == {1}
    print(f"k={k}, partitions of the other k-1 bits by number of odd parts: {dict(sorted(partitions.items()))}")

    # Test the two-factor splits without repeated bits for the three
    # representative singleton variance cases in Section 4.
    g = (1 << k)-1
    h, l = g << k, g << (2*k)
    unions = {0, g, h, l, g|h, g|l, h|l, g|h|l}
    def pair_count(a, b):
        # A product of two Walsh terms, with left indices partitioning
        # a and right indices partitioning b. Each factor uses an odd
        # number of bits on either side, and its symmetric difference
        # is a union of whole gates.
        count = 0
        for x in odd_subsets(a):
            for u in unions:
                y = x ^ u
                if (y & b) != y or y.bit_count() % 2 != 1:
                    continue
                assert (a ^ x).bit_count() % 2 == (b ^ y).bit_count() % 2 == 1
                if (a ^ x ^ b ^ y) in unions:
                    count += 1
        return count
    counts = pair_count(g ^ 1, g ^ 1), pair_count(g ^ 1, 1 | h), pair_count(1 | h, 1 | l)
    assert counts == (2**(k-2), 0, 2)
    print("  Ordered two-factor counts at the three pairs:", counts)

    # The largest possible cost exponent is obtained when q_g=n_g.
    # Work in doubled exponents so all comparisons are integral.
    H = (k-3)//2
    for n in range(1, H*(k-2)+1):
        for a in range(n % 2, min(k, n)+1, 2):
            assert 2 - n - a <= 0
            assert 2 - n - (k-a) <= 2-k
    # Half of the normalized weights in ratio 1:2, before normalization.
    cosine2 = (1 + 2**(k+1))**2 / ((1 + 2**2)*(1 + 2**(2*k)))
    print(f"  Example majority with 1:2 weight groups, best limiting MSE {1-2*cosine2/pi:.9f}")


if __name__ == "__main__":
    for k in (5, 7, 9, 11):
        check_k(k)
    print(f"Equal-weight majority, best limiting MSE {1-2/pi:.9f}")
