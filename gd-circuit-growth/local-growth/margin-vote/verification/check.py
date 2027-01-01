"""Small exact checks for the Boolean vote paper. Standard library only."""
from fractions import Fraction
from itertools import combinations, permutations, product
from math import gcd, prod


def gate():
    rows = []
    for x in product((-1, 1), repeat=5):
        def K(j):
            return sum(prod(values) for values in combinations(x, j))

        s = K(1)
        w = -289 * K(3) + 531 * K(5)
        r = Fraction(4) ** s
        assert (r - 1) / (r + 1) == Fraction(34017 * s + 27 * w, 106600)
        rows.append((s, w, K(2)))
    assert gcd(*(w - rows[0][1] for s, w, r in rows)) == 2
    assert sum(w*w for s, w, r in rows) == 32 * 1117171
    assert sum(r*w*w for s, w, r in rows) == 32 * 1942080
    print("Exact tanh and lattice identities on all 32 inputs")
    print("E W^2 = 1117171, E K_2 W^2 = 1942080, span = 2")


def subcubes():
    # Fix two coordinates beyond each varied set to test all kinds of supersets.
    checks = 0
    for k in range(8):
        active = (1 << k) - 1
        for fixed in range(4):
            for test in range(1 << (k+2)):
                count = 0
                for a in range(1 << k):
                    x = (fixed << k) | a
                    if (x & test) == test:
                        count -= (-1) ** (k - a.bit_count())
                if (test & active) != active:
                    assert count == 0
                else:
                    assert count == (-1 if (test >> k) & fixed == test >> k else 0)
                checks += 1
    print(f"Conjunction-count changes on {checks} parity cube and test pairs")


def group():
    p = 7
    def apply(a, b, c, d, x):
        # p denotes the point at infinity.
        y, z = (a, c) if x == p else ((a*x+b) % p, (c*x+d) % p)
        return p if z == 0 else (y * pow(z, -1, p)) % p

    G = {tuple(apply(a,b,c,d,x) for x in range(p+1))
         for a,b,c,d in product(range(p), repeat=4)
         if (a*d-b*c) % p}
    assert len(G) == (p+1) * p * (p-1)
    assert {g[:3] for g in G} == set(permutations(range(p+1), 3))
    print(f"PGL(2,{p}) has {len(G)} distinct permutations, sharp triple transitivity")


if __name__ == '__main__':
    gate()
    subcubes()
    group()
