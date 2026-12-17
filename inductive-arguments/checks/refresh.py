"""Exact checks for one or two fresh challenges over F_2. Python 3.10+.

Run with python3 refresh.py. No third-party packages, randomness or input files.
For observed (X, Xs+e), choose a single r != s before any challenges. Each
independent challenge uses (X', Xs+e+(X+X')r). The public test set H is fixed.
Matrices are encoded by the tuple of all their products Xr, including r=0.
"""
from fractions import Fraction as F
from itertools import combinations, product
from math import prod


def matrices(m, d):
    """List all linear maps using the images of the d standard basis vectors."""
    for columns in product(range(1 << m), repeat=d):
        values = [0]
        for column in columns:
            values += [a ^ column for a in values]
        yield tuple(values)


def fiber_counts(maps, q, H):
    """counts[r][u] = number of X' with (X', X'r + u) in H."""
    counts = [[0] * q for _ in maps[0]]
    for i, y in H:
        for r, z in enumerate(maps[i]):
            counts[r][y ^ z] += 1

    # Under the null each intercept Y + Xr is uniform on q values.
    # For different r these intercepts are pairwise independent.
    N = len(maps)
    gamma = F(len(H), N*q)
    energy = F(sum((q*c - len(H))**2 for row in counts for c in row),
               q*(N*q)**2)
    assert energy <= gamma * (1-gamma), "Bessel inequality"
    return gamma, counts


def optimal_risks(maps, counts, s, e):
    """Maximize the conditional success probability separately at each X."""
    wrong = [r for r in range(len(counts)) if r != s]
    total = squares = 0
    for x in maps:
        y = x[s] ^ e
        best = max(counts[r][y ^ x[r]] for r in wrong)
        # The same direction is used on both challenges. The independent
        # challenge matrices have exactly best**2 successful ordered pairs.
        total += best
        squares += best*best
    N = len(maps)
    return F(total, N*N), F(squares, N**3)


def direct_risks(maps, H, s, e):
    """Independent cross-check by enumerating fresh matrices and their pairs."""
    total = squares = 0
    for x in maps:
        y = x[s] ^ e
        outcomes = []
        for r in range(len(x)):
            if r != s:
                hits = [(i, y ^ x[r] ^ xp[r]) in H for i, xp in enumerate(maps)]
                outcomes.append((sum(hits), sum(a and b for a, b in product(hits, repeat=2))))
        total += max(a for a, b in outcomes)
        squares += max(b for a, b in outcomes)
    N = len(maps)
    return F(total, N*N), F(squares, N**3)


def exhaustive(m, d, small_only=False):
    maps = list(matrices(m, d))
    q = 1 << m
    universe = list(product(range(len(maps)), range(q)))
    sizes = range(len(universe)+1)
    if small_only:
        sizes = [k for k in sizes if min(k, len(universe)-k) <= 2]
    events = games = 0
    worst_two = F(0)
    for k in sizes:
        for points in combinations(universe, k):
            H = set(points)
            gamma, counts = fiber_counts(maps, q, H)
            events += 1
            # The Bessel argument gives ||max b_r||_2 <=
            # gamma + sqrt(gamma*(1-gamma)). Square using integers.
            D = len(maps)
            B = D*q
            for s, e in product(range(1 << d), range(q)):
                one, two = optimal_risks(maps, counts, s, e)
                if len(universe) <= 8:
                    assert (one, two) == direct_risks(maps, H, s, e)
                assert one**2 <= two <= one
                assert max(0, B*one.numerator - k*one.denominator)**2 <= (
                    k*(B-k)*one.denominator**2)
                assert (max(0, B*two.numerator - k*two.denominator)*B)**2 <= (
                    4*k**3*(B-k)*two.denominator**2)
                assert two <= 2*gamma
                if gamma:
                    worst_two = max(worst_two, two/gamma)
                games += 1
    print(f"{m}x{d}  {events} events  {games} games  max two/gamma = {worst_two}")


def rank_examples(n):
    """Use H = {corank(X')=t and Y' in im(X')}, with s=e=0."""
    maps = list(matrices(n, n))
    q = 1 << n
    images = [set(x) for x in maps]
    singular = 1 - prod(1-F(1, 1 << j) for j in range(1, n+1))
    assert singular == F(sum(len(im) < q for im in images), len(maps))
    for t in range(1, n+1):
        rank = n-t
        size = 1 << rank
        H = [(i, y) for i, im in enumerate(images) if len(im) == size for y in im]
        gamma, counts = fiber_counts(maps, q, H)
        one, two = optimal_risks(maps, counts, 0, 0)
        # Count factorizations through an ordered basis of the image.
        number = prod((q - (1 << j))**2 for j in range(rank)) // prod(
            size - (1 << j) for j in range(rank))
        mass = F(number, len(maps))
        assert gamma == mass / (1 << t)
        # A singular X admits a nonzero kernel vector. Otherwise the
        # intercept is nonzero and falls in a uniform rank-r image with
        # probability (2**rank - 1)/(2**n - 1).
        eta = F(size-1, q-1)
        assert one == mass * (singular + (1-singular)*eta)
        assert two == mass**2 * (singular + (1-singular)*eta**2)
        assert one >= singular * (1 << t) * gamma
        assert two <= 2*gamma
        print(f"n={n} t={t}  gamma={gamma}  one={one}  two={two}  one/gamma={one/gamma}")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Use Python without -O so the checks run.")
    exhaustive(1, 1)
    exhaustive(1, 2)
    exhaustive(2, 2, small_only=True)  # all events of size <= 2 and their complements
    for n in range(1, 5):
        rank_examples(n)
