"""Finite checks of the circuit comparison, deletion formulas and selection bound."""
from collections import Counter
from fractions import Fraction
from itertools import product
from math import ceil, log, sqrt
from random import Random


def win_probability(high, low, truth):
    """Exact probability of a high win. Masses scaled by the tape count."""
    if len(high) == 1:
        vote = Fraction(truth[0] - low[0], high[0] - low[0])
        return max(0, min(1, vote))
    half = len(high) // 2
    children = (slice(0, half), slice(half, None))
    gaps = [max(0, sum(high[c]) - sum(low[c])) for c in children]
    assert sum(gaps) >= sum(high) - sum(low) > 0
    return sum(Fraction(gap, sum(gaps)) * win_probability(high[c], low[c], truth[c])
               for c, gap in zip(children, gaps) if gap)


def check_pairs():
    models = list(product((-1, 0, 1, 2), repeat=4))
    cases = 0
    for high, low in product(models, repeat=2):
        gap = sum(high) - sum(low)
        if gap <= 0:
            continue
        for truth in product((0, 1), repeat=4):
            w = win_probability(high, low, truth)
            assert (1 - w) * gap <= sum(max(0, h - t) for h, t in zip(high, truth))
            assert w * gap <= sum(max(0, t - l) for t, l in zip(truth, low))
            # Monotonicity lets us check just the endpoints of the error band.
            for estimate in (w + Fraction(1, 4), w - Fraction(1, 4)):
                point = sum(low) + gap * max(0, min(1, 2 * estimate - Fraction(1, 2)))
                for model in (high, low):
                    assert abs(point - sum(truth)) <= sum(
                        abs(x - y) for x, y in zip(truth, model))
            cases += 1
    assert cases == 459552
    print("Exact two-bit comparisons:", cases)


def check_deletions(trials=3000):
    rng = Random(3201)
    for _ in range(trials):
        n, k = rng.randrange(2, 7), rng.randrange(2, 5)

        def draw():
            return tuple(rng.randrange(k) for _ in range(n + 1))

        truth = draw()
        rules = Counter(draw() for _ in range(80))
        rules[truth] += 1
        # Ensure both the perfect fits and the true one-error class occur.
        for i in range(n):
            rule = list(truth)
            rule[i] = (rule[i] + 1) % k
            rules[tuple(rule)] += 2
        fits, near = Counter(), Counter()
        by_position = [Counter() for _ in range(n)]
        for rule, weight in rules.items():
            misses = [i for i in range(n) if rule[i] != truth[i]]
            y = rule[-1]
            if not misses:
                fits[y] += weight
            if len(misses) == 1:
                near[y] += weight
                by_position[misses[0]][y] += weight
        a = fits.total()
        recovery = [Fraction(a, a + row.total()) for row in by_position]
        assert sum((1 - w) / w for w in recovery) == Fraction(near.total(), a)
        for y in range(k):
            odds = sum(Fraction(row[y], a + row.total()) / w
                       for w, row in zip(recovery, by_position))
            assert odds == Fraction(near[y], a)
        z = truth[-1]
        kappa = max(1, Fraction(n * (a - fits[z]), near[z]))
        assert sum(Fraction(fits[y], a)**n for y in range(k) if y != z) <= (
            kappa * Fraction(near[z], n * a))
    print("Synthetic deletion experiments:", trials)


def check_selection():
    # Construct the sharp two-population example for rational error pairs.
    for m in range(1, 101):
        e = Fraction(m, 100)
        for j in range(1, m + 1):
            rho = Fraction(j, 100)
            p = rho / e
            budget = 1 - e + e / p
            assert e * p == rho
            assert e * e == rho * (budget - 1 + e)
    print("Sharp mean-budget examples:", 5050)
    print("Maximum error at 1% and mean budget 2:", (.01 + sqrt(.0001 + .04)) / 2)
    print("Rounds for two advocates at 1%:", ceil(8 * log(2 / .01)))


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Please enable Python assertions.")
    check_selection()
    check_deletions()
    check_pairs()
