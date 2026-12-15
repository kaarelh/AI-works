"""Exact finite checks of the sign-flip estimate in subcube-parity.md, §5.2.

For each even half-period q tested, enumerate every antiperiodic sign pattern.
The squared cosines for q = 2, 4, 6 are rational, so integer comparisons suffice.
The proof for arbitrary even q and arbitrary dimension is in the note.
"""
from itertools import product
from math import comb


def check_flips():
    count = 0
    for q, cosine_sq_num, cosine_sq_den in [(2, 0, 1), (4, 1, 2), (6, 3, 4)]:
        for word in product((-1, 1), repeat=q):
            pattern = word + tuple(-y for y in word)
            for d in range(1, 17):
                for h in range(1, d + 1):
                    # Differences on h coordinates. The numerator is 2**d
                    # times the correlation of the two shifted functions.
                    num = sum(
                        comb(d - h, s) * comb(h, t)
                        * pattern[(s + t) % (2 * q)] * pattern[(s + h - t) % (2 * q)]
                        for s in range(d - h + 1) for t in range(h + 1)
                    )
                    k = min(h, d - h)
                    if k > 0:
                        assert num**2 * cosine_sq_den**k <= (2**d * q)**2 * cosine_sq_num**k
                    if q == 2 and d % 2 == 0:
                        assert num == 0
                    count += 1
    # At distance one the q = 4 block pattern has limiting correlation 1/2.
    pattern = (1,) * 4 + (-1,) * 4
    assert sum(pattern[s] * pattern[(s + 1) % 8] for s in range(8)) == 4
    print(f"Checked {count} combinations of half-period, pattern, dimension and distance.")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with assertions enabled")
    check_flips()
