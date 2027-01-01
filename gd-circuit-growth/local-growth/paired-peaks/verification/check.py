"""Finite illustrations of the paired-peaks theorems. Standard library only."""
from collections import Counter
from itertools import combinations, permutations, product
from math import prod


def cube(n):
    return tuple(product((-1, 1), repeat=n))


def complex_table(k, bits, offsets=0):
    result = []
    for x in cube(k):
        a, b = 1, 0
        for i, t in enumerate(x):
            a, b = a - b * bits[i] * t, b + a * bits[i] * t
        v = (a, b, -a, -b)[offsets]
        scale = 2 ** ((k - 1) // 2)
        assert abs(v) == scale
        result.append(v // scale)
    return tuple(result)


def paired_test():
    # Contract the first k-1 slots against unit vectors. The norm squared
    # after clearing powers of two must be a constant times their squared
    # lengths. Three probe vectors per slot determine the biquadratic.
    k = 3
    pairs = tuple(product((0, 1), repeat=k))
    pts = cube(k)
    fast, slow = set(), set()
    for h in cube(2 ** k):
        # Integer coefficients after scaling by 2^k.
        a = [sum(v * prod(x[j] ** u[j] for j in range(k))
                 for x, v in zip(pts, h)) for u in pairs]
        assert sum(c * c for c in a) == 4 ** k
        if max(map(abs, a)) == 2 ** k:
            fast.add(h)
        for v, w in product(((1, 0), (0, 1), (1, 1)), repeat=2):
            z = [sum(c * v[i] * w[j] for c, (i, j, l) in zip(a, pairs)
                     if l == t) for t in (0, 1)]
            if sum(x * x for x in z) != 16 * sum(v) * sum(w):
                break
        else:
            slow.add(h)
    complex_profiles = {complex_table(k, x, b)
                        for x in cube(k) for b in range(4)}
    assert slow == complex_profiles
    assert len(fast) == len(slow) == 16
    print("All 256 paired cubic profiles:", len(fast), "fastest,",
          len(slow), "slowest; slowest coincide with complex products.")
    for k in (5, 7):
        profile = complex_table(k, (1,) * k)
        assert len(profile) == 2 ** k
    print("Exact complex sign profiles verified for five and seven pairs.")


def edges(cycle):
    return {tuple(sorted((a, b))) for a, b in zip(cycle, cycle[1:] + cycle[:1])}


def six_cycle_test():
    # Name the two opposite vertices 6,7. Label one link cycle cyclically
    # 0,1,...,5. Enumerate all cycles for the other, then possible sets of
    # four remaining triangles. Retain only the necessary parity conditions.
    six = tuple(range(6))
    first = edges(six)
    candidates = set()
    for rest in permutations(six[1:]):
        if rest[0] > rest[-1]:
            continue
        second = edges((0,) + rest)
        used = Counter(first)
        used.update(second)
        choices = [t for t in combinations(six, 3)
                   if all(used[e] < 2 for e in combinations(t, 2))]
        for rem in combinations(choices, 4):
            if any(sum(x in t for t in rem) != 2 for x in six):
                continue
            freq = used.copy()
            freq.update(e for t in rem for e in combinations(t, 2))
            if any(v != 2 for v in freq.values()):
                continue
            triangles = tuple(e + (6,) for e in first) + tuple(
                e + (7,) for e in second) + rem
            links = [{tuple(y for y in t if y != x)
                      for t in triangles if x in t} for x in range(8)]
            if any(len(a & b) % 2 for a, b in combinations(links, 2)):
                continue
            if any(set(combinations(t, 2)) <= link for link in links
                   for t in combinations(range(8), 3)):
                continue
            candidates.add(frozenset(triangles))
    assert not candidates
    print("No eight-vertex all-six-cycle support survives the parity tests.")


if __name__ == "__main__":
    paired_test()
    six_cycle_test()
