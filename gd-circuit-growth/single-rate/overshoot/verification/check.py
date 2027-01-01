"""Check the rank expansion on a product cube with a known d-dependent remainder."""
from collections import defaultdict
from fractions import Fraction as F
from itertools import combinations


def subsets(d, k):
    return {frozenset(t) for t in combinations(range(d), k)}


def quick(d, k):
    """A tensor example with mutually orthogonal vector Walsh coefficients.

    q has coefficient e_A / d^(|A|/2) at every subset A. h uses
    independent orthogonal coordinates of the same norms. Returned
    quantities are squared Frobenius norms scaled by d^k.
    """
    S = frozenset(range(k))
    norms = defaultdict(F)
    for b in range(d+1):
        for A in subsets(d, b):
            B = S ^ A
            norms[len(A & B)] += F(d**k, d**(len(A)+len(B)))
    assert norms[0] == 2**k
    total = sum(norms.values())
    assert total == 2**k*(1 + F(1, d**2))**(d-k)
    return float((total-norms[0])/norms[0])


def check_product():
    # On each coordinate, X_i^2 = 1. A pair contributes precisely
    # to its symmetric difference, including shared irrelevant bits.
    d = 5
    for s in [1, 2, 3]:
        S = (1 << s)-1
        for a in range(2**d):
            for b in range(2**d):
                terms = [(-1)**((a & x).bit_count() + (b & x).bit_count()
                                 + (S & x).bit_count()) for x in range(2**d)]
                assert sum(terms) == (2**d if a ^ b == S else 0)
                if a ^ b == S and a & b == 0:
                    assert (a | b) == S


if __name__ == "__main__":
    check_product()
    print("Exact tensor Walsh identity verified on the five-bit cube.")
    for k in [0, 1, 3]:
        for d in [6, 9, 12, 15]:
            err = quick(d, k)
            print(f"k={k}, d={d}, d times relative squared error = {d*err:.6f}")
            assert err < 2/d
