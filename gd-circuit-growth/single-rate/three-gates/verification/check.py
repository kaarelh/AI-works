"""Exact triangle identities and a bounded Boolean example."""
from collections import Counter
from fractions import Fraction as F
from itertools import product
from math import prod


def sign(t):
    assert t
    return 1 if t > 0 else -1


signs = list(product((-1, 1), repeat=3))
tested = 0
for lengths in product(range(1, 15), repeat=3):
    if 2*max(lengths) == sum(lengths):
        continue
    target = -4 if 2*max(lengths) < sum(lengths) else 0
    values = {s: sign(sum(x*y for x, y in zip(s, lengths))) for s in signs}
    assert sum(prod(s)*values[s] for s in signs) == target
    for s in signs:
        value = sum(prod(t)*values[tuple(x*y for x, y in zip(s, t))] for t in signs)
        assert value == prod(s)*target
    tested += 1
print("Exact positive-length triples tested:", tested)


def label(x):
    return x[0]*sign(sum(x[1:4]))*sign(sum(x[4:]))


xs = list(product((-1, 1), repeat=9))
ys = [label(x) for x in xs]
assert sum(ys) == 0
by_level = Counter()
for mask in range(1 << 9):
    coeff = sum(y*prod(x[i] for i in range(9) if (mask >> i) & 1)
                for x, y in zip(xs, ys))
    if coeff:
        by_level[mask.bit_count()] += 1
    if mask.bit_count() == 3 and coeff:
        assert mask & 1
        assert (mask & 14).bit_count() == 1
        assert (mask & 496).bit_count() == 1
        assert F(coeff, len(xs)) == F(3, 16)
assert min(by_level) == 3
assert by_level[3] == 15
print("Parity of majority gates of sizes 1, 3 and 5")
print("Nonzero Fourier coefficient counts:", dict(sorted(by_level.items())))
print("Every degree-three coefficient is 3/16.")
