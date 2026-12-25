"""Exact checks of the discrete identities for a range of small odd degrees."""

from fractions import Fraction as F
from itertools import product
from math import comb, factorial, prod


def check(k):
    half = k // 2
    sigma = (-1) ** half
    norm = F(comb(k - 1, half), 2 ** (k - 1))
    levels = [2 * j + 1 for j in range(half + 1)]
    for j, t in enumerate(levels):
        coefficient = F((-1) ** j * t * comb(k, half - j), 2 ** (k - 1))
        divisor = prod(t * t - u * u for u in levels if u != t)
        assert coefficient == F(sigma * factorial(k), divisor)

    bits = list(product((-1, 1), repeat=k))
    activation = [1 if sum(x) > 0 else -1 for x in bits]
    for j in range(half + 1):
        coefficient = F(
            sum(prod(x[: 2 * j + 1]) * a for x, a in zip(bits, activation)),
            2**k,
        )
        assert coefficient == norm * (-1) ** j * F(comb(half, j), comb(2 * half, 2 * j))

    marks = [x for x in bits if prod(x) == sigma]
    # By permutation symmetry it suffices to test one input at each level.
    for r in range(k + 1):
        x = (-1,) * r + (1,) * (k - r)
        score = sum(1 if sum(a * b for a, b in zip(x, s)) > 0 else -1 for s in marks)
        assert F(score, len(marks)) == norm * prod(x)
        if abs(sum(x)) == 1:
            assert sigma * prod(x) == sum(x)

    near = [x for x in bits if abs(sum(x)) == 1]
    assert F(sum(x[0] * x[1] for x in near), len(near)) == F(-1, k)
    print(f"k={k:2}   B={str(norm):>8}   minimum mass={str(1/norm):>8}   rows={len(marks):5}   OK")


if __name__ == "__main__":
    for degree in range(3, 16, 2):
        check(degree)
