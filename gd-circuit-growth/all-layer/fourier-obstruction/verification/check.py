"""Exact finite checks for the random walk, tangent filter and pair covariance."""
from fractions import Fraction as F
from math import comb
from random import Random


def check(d):
    rng = Random(434052 + d)
    choices = [comb(d, j) for j in range(d + 1)]
    # Probability of one specified subset at each size in the refresh walk.
    vals = [F(1)] + [F(0)] * d
    for step in range(2 * d + 3):
        assert sum(p * count for p, count in zip(vals, choices)) == 1
        for j, p in enumerate(vals):
            assert 0 <= p <= min(F(1, 2**j), F(1, choices[j]))
            if step >= j:
                assert p >= F(1, (2**step) * (d**j))
        toggle = [(j * vals[j - 1] + (d - j) * vals[(j + 1) % (d + 1)]) / d
                  for j in range(d + 1)]
        assert all(0 <= q <= F(1, d) for q in toggle)
        vals = [(p + q) / 2 for p, q in zip(vals, toggle)]
    # Arbitrary successive rates in each of the four kernel components.
    for j in range(d + 1):
        p = F(1)
        score = initial = F(7, 5)
        empirical = F(-8, 3)
        for _ in range(9):
            a, b, w, c = (F(rng.randrange(11), 20) for _ in range(4))
            eigenvalue = a * vals[j] + b * vals[j] + d*w*toggle[j] + c*(j == 0)
            assert 0 <= eigenvalue <= 2
            p *= 1 - eigenvalue
            score += eigenvalue * (empirical - score)
            assert score == p * initial + (1 - p) * empirical
    # Orthogonality gives E Gamma_j(X,Y)^2 = 1/binom(d,j).
    for j in range(1, d + 1):
        pair_mean = F(0)
        for dist, count in enumerate(choices):
            gamma = F(sum((-1)**r * comb(dist, r) * comb(d-dist, j-r)
                          for r in range(j+1)), choices[j])
            pair_mean += count * gamma**2 / (2**d)
        assert pair_mean == F(1, choices[j])


if __name__ == "__main__":
    for d in range(1, 25):
        check(d)
    print("Refresh walk bounds passed for 1 <= d <= 24, 0 <= steps <= 2d+2.")
    print("Tangent-filter and contraction identities passed at every degree.")
    print("Pair covariance second moment passed at every positive degree.")
