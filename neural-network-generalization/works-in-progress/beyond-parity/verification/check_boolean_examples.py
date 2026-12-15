"""Integer checks for the Boolean examples and census in sections 4 and 5.

Run with Python 3.10+ and assertions enabled. No optimization packages are used.
A bit in a truth table indicates a positive label.
"""
from collections import Counter
from itertools import accumulate, combinations, permutations, product
from math import prod


def cube(n):
    return list(product((-1, 1), repeat=n))


def sign(x):
    assert x != 0
    return 1 if x > 0 else -1


def dot(a, b):
    return sum(x * y for x, y in zip(a, b, strict=True))


def degree_and_leap(values):
    """Integer Walsh transform. The overall transform sign is immaterial."""
    table = list(values)
    n = len(table).bit_length() - 1
    for j in range(n):
        step = 1 << j
        for i in range(len(table)):
            if i & step == 0:
                a, b = table[i], table[i + step]
                table[i], table[i + step] = a + b, a - b
    support = [i for i, c in enumerate(table) if c]
    relevant = 0
    for i in support:
        relevant |= i
    for leap in range(n + 1):
        used = 0
        while True:
            old = used
            for i in support:
                if (i & ~used).bit_count() <= leap:
                    used |= i
            if used == old:
                break
        if used == relevant:
            return max(i.bit_count() for i in support), leap, relevant.bit_count()
    raise AssertionError("Unreachable")


def ordered_conflicts(points):
    # For nonincreasing nonnegative weights, summation by parts implies
    # score(x) <= score(y) whenever all prefix sums of x are <= those of y.
    sums = [tuple(accumulate(x)) for x in points]
    return [[j for j, b in enumerate(sums) if all(u <= v for u, v in zip(a, b))]
            for a in sums]


def forced_errors(labels, order):
    """Find disjoint pairs. The lower bound needs only a valid matching."""
    pairs = {}

    def augment(i, visited):
        for j in order[i]:
            if labels[j] == 1 or j in visited:
                continue
            visited.add(j)
            if j not in pairs or augment(pairs[j], visited):
                pairs[j] = i
                return True
        return False

    for i, label in enumerate(labels):
        if label == 1:
            augment(i, set())
    assert len(set(pairs.values())) == len(pairs)
    for j, i in pairs.items():
        assert labels[i] == 1 and labels[j] == -1 and j in order[i]
    return len(pairs)


def check_halfspace(name, target, witness, mistakes, degree, leap):
    """All coordinate signs and orders reduce to nonnegative sorted weights."""
    n = len(witness) - 1
    points = cube(n)
    labels = [target(x) for x in points]
    assert degree_and_leap(labels) == (degree, leap, n)
    assert sum(y * dot(witness, (1,) + x) <= 0
               for x, y in zip(points, labels)) == mistakes
    order = ordered_conflicts(points)
    patterns = {tuple(target(tuple(x[i] * s for i, s in zip(perm, signs)))
                      for x in points)
                for perm in permutations(range(n)) for signs in points}
    for labels in patterns:
        assert forced_errors(labels, order) >= mistakes
    print(f"{name}: {mistakes}/{len(points)} affine errors, {len(patterns)} signed patterns")


def pairings(indices):
    if not indices:
        yield ()
    for j in range(1, len(indices)):
        for rest in pairings(indices[1:j] + indices[j + 1:]):
            yield ((indices[0], indices[j]),) + rest


def check_six_bits():
    points = cube(6)
    order = ordered_conflicts(points)
    # Under signed permutations the target becomes majority of three
    # products on a perfect matching, with one independent sign per pair.
    count = 0
    for pairs in pairings(tuple(range(6))):
        for signs in cube(3):
            labels = [sign(sum(s * x[i] * x[j] for (i, j), s in zip(pairs, signs)))
                      for x in points]
            assert forced_errors(labels, order) >= 22
            count += 1
    assert count == 120
    target = [sign(x[0]*x[1] + x[2]*x[3] + x[4]*x[5]) for x in points]
    witness = (3, 4, -4, 1, -1, 1, -1)
    assert sum(y * dot(witness, (1,) + x) <= 0 for x, y in zip(points, target)) == 22
    print("MAJ of pairs: 22/64 affine errors, all 120 signed pairings")


def check_table():
    # The lower bounds on affine error certify degree >= 2. For the
    # degree 3 and 4 examples restrict to the parity branch for that bound.
    check_halfspace("MAJ5", lambda x: sign(sum(x)), (0, 1, 1, 1, 1, 1), 0, 5, 1)
    check_halfspace("AND4", lambda x: 1 if max(x) == -1 else -1,
                    (-3, -1, -1, -1, -1), 0, 4, 1)
    weights = (4, 3, 2, 1, 1)
    check_halfspace("weighted", lambda x: sign(dot(weights, x)), (0,) + weights, 0, 5, 1)
    check_halfspace("XOR2", prod, (-1, -1, -1), 1, 2, 2)
    check_halfspace("MUX", lambda x: x[1] if x[0] == 1 else x[2],
                    (-2, -2, 2, 3), 1, 2, 1)
    check_halfspace("IP2", lambda x: sign((1 + sum(x[:2])) * (1 + sum(x[2:]))),
                    (1, 1, 1, 2, 2), 2, 4, 1)
    check_halfspace("XOR3", prod, (-2, -3, -3, -3), 2, 3, 3)
    check_halfspace("XOR3 or MAJ", lambda x: prod(x[:3]) if x[3] == 1 else sign(sum(x[:3])),
                    (-3, 1, 3, 3, -3), 3, 4, 1)
    for n in (4, 5):
        labels, predictions = [], []
        for x in cube(n):
            parity = prod(x[:4])
            # The degree-four terms cancel, leaving one error at (+,+,+,+).
            cubic = parity - prod(1 + t for t in x[:4])
            switch = x[4] if n == 5 else 1
            score = 2*x[0] + sum(x[1:4])
            labels.append(parity if switch == 1 else sign(score))
            predictions.append(sign(cubic + 8*(1 - switch)*score))
        assert degree_and_leap(labels) == (n, 4 if n == 4 else 1, n)
        assert sum(a != b for a, b in zip(labels, predictions)) == 1
        print(f"Parity restriction on {n} bits: 1/{2**n} cubic errors")


def det(rows):
    if not rows:
        return 1
    return sum((-1)**i * v * det([r[:i] + r[i+1:] for r in rows[1:]])
               for i, v in enumerate(rows[0]))


def census():
    # The pointed cone of weak affine separators has extreme rays where
    # four independent constraints are tight. Compute all such directions
    # by signed minors. For each label vector, collect the union of points
    # correctly classified with strictly positive margin by some weak ray.
    rows = [(1,) + x for x in cube(4)]
    full = (1 << len(rows)) - 1
    supports = [0] * (full + 1)
    for active in combinations(rows, 4):
        w = tuple((-1)**i * det([r[:i] + r[i+1:] for r in active]) for i in range(5))
        if not any(w):
            continue
        scores = [dot(w, x) for x in rows]
        pos = sum(1 << i for i, p in enumerate(scores) if p > 0)
        neg = sum(1 << i for i, p in enumerate(scores) if p < 0)
        support = pos | neg
        free = full ^ support
        sub = free
        while True:
            supports[pos | sub] |= support
            supports[neg | sub] |= support
            if not sub:
                break
            sub = (sub - 1) & free

    parity = sum(1 << i for i, x in enumerate(rows) if prod(x) == 1)
    counts = Counter()
    hist = Counter()
    for f in range(full + 1):
        if f in (0, full):
            t = 0
        elif supports[f] == full:
            t = 1
        elif supports[f ^ parity] == 0:
            # By strict separation, a degree-two representation fails
            # precisely if a nonzero weak affine separator of -f*parity exists.
            t = 2
        elif f in (parity, full ^ parity):
            t = 4
        else:
            t = 3
        degree, leap, relevant = degree_and_leap(1 if f >> i & 1 else -1 for i in range(16))
        assert leap <= t <= degree
        hist[leap, t] += 1
        if relevant == 4 and leap == 1:
            counts[t] += 1
    assert counts == {1: 1536, 2: 53856, 3: 6752}
    assert hist == {(0, 0): 2, (1, 1): 1880, (1, 2): 54304, (1, 3): 6752,
                    (2, 2): 1388, (2, 3): 1168, (3, 3): 40, (4, 4): 2}
    print("Four-bit census:", sorted(hist.items()))
    print("Leap-one targets depending on every bit:", sorted(counts.items()))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with assertions enabled")
    check_six_bits()
    check_table()
    census()
