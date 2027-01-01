"""Finite checks and illustrations for Learning a Boolean vote with shared inputs.

Python 3.10+ with NumPy. Not needed by the proof. Gate identities, lattice
spans, Hessian conditions and raw vote moments use exact arithmetic.
"""
from fractions import Fraction as F
from itertools import combinations, product
from math import gcd, prod, sqrt, pi

import numpy as np


X = tuple(product((-1, 1), repeat=5))


def gate(x):
    return -289*sum(prod(t) for t in combinations(x, 3)) + 531*prod(x)


def tanh_hs(s):
    z = F(4)**s
    return (z-1)/(z+1)


def mean(u):
    return sum(u, F(0))/len(X)


def test_gate():
    table = {sum(x): gate(x) for x in X}
    assert [table[s] for s in (1, 3, 5)] == [1109, 47, -2359]
    for x in X:
        assert 106600*tanh_hs(sum(x)) == 34017*sum(x)+27*gate(x)
    assert mean(gate(x) for x in X) == 0
    assert mean(gate(x)**2 for x in X) == 1117171
    print("Gate values, projected tanh coefficients and variance checked.")

    for n in [1, 2]:
        for prefix in product((-1, 1), repeat=n):
            values = [gate(x) for x in X if x[:n] == prefix]
            assert sum(values) == 0
            assert gcd(*(v-values[0] for v in values)) == 2
    print("For each setting of one or two shared bits, mean zero and span two.")

    h = [tanh_hs(sum(x)) for x in X]
    hp = [1-y*y for y in h]
    hpp = [-2*y*dy for y,dy in zip(h, hp)]
    V = mean(z*z for z in hp)-mean(hp)**2
    C2 = mean(x[0]*z for x,z in zip(X, hpp))
    C3 = mean(prod(x[:3])*z for x,z in zip(X, h))
    C4 = mean(prod(x[:4])*z for x,z in zip(X, hp))
    assert V > F(8, 100) and 3*abs(C2*C3) < F(3, 100) and C4 > F(5, 100)
    # Readout and common displacement derivatives in the cubic and
    # quintic basis. The determinant must be nonzero.
    C5 = mean(prod(x)*z for x,z in zip(X, h))
    D3 = mean(prod(x[:3])*sum(x)*z for x,z in zip(X, hp))
    D5 = mean(prod(x)*sum(x)*z for x,z in zip(X, hp))
    assert C3*D5-C5*D3 != 0
    print(f"V = {float(V):.7f}, 3|C2 C3| = {float(3*abs(C2*C3)):.7f}, C4 = {float(C4):.7f}")
    print(f"Internal symmetric determinant = {float(C3*D5-C5*D3):.7f}")


def test_cycle(q=4):
    # Input i is the shared bit between gates i-1 and i. The remaining
    # bits, in groups of three, are private to successive gates.
    x = 2*((np.arange(1 << (4*q))[:,None] >> np.arange(4*q)) & 1)-1
    values = []
    for i in range(q):
        bits = [i, (i+1) % q, *range(q+3*i, q+3*i+3)]
        z = x[:, bits]
        u = np.prod(z, axis=1)
        v = sum(np.prod(z[:, cols], axis=1)
                for cols in combinations(range(5), 3))
        values.append(-289*v+531*u)
    w = np.stack(values, axis=1)
    assert np.all(w.sum(axis=0) == 0)
    assert np.array_equal(w.T @ w, len(w)*1117171*np.eye(q,dtype=np.int64))
    total = w.sum(axis=1)
    assert np.all((total-q) % 2 == 0)
    z = total/sqrt(1117171*q)
    f = sqrt(2/pi)*z
    labels = np.where(total >= 0, 1, -1)
    assert np.all(np.where(f >= 0, 1, -1) == labels)
    print(f"Cycle with {q} votes, all {len(x)} inputs (finite illustration only)")
    print(f"Tie probability = {np.mean(total == 0):.7f}")
    print(f"Squared error of sqrt(2/pi) Z_q = {np.mean((f-labels)**2):.7f}")


def test_shared():
    # Half-increment from flipping a sign, for every outside assignment.
    half = sorted({(gate((1,*v))-gate((-1,*v)))//2
                   for v in product((-1,1), repeat=4)})
    assert half == [-1203,-531,1109]
    assert all(y % 8 == 5 for y in half)
    assert gcd(*(y-half[0] for y in half)) == 8
    for r in range(1,9):
        # Contributions of r-1 other gates on the same bit.
        for s in {sum(z) for z in product(half, repeat=r-1)}:
            assert gcd(*(y+s for y in half)) == gcd(8,r)
    print("Local half-increments checked at multiplicities 1 through 8.")

    # An all-shared example, the edges of K(5,5) are the 25 bits.
    # Fix outside rows of the bit matrix. Check the span over row 0.
    rows = np.array(X)
    for i in range(32):
        outer = [rows[(i+j*j) % 32] for j in range(4)]
        scores = []
        for first in X:
            z = np.vstack([first] + outer)
            scores.append(sum(int(gate(row)) for row in z)
                          + sum(int(gate(col)) for col in z.T))
        assert gcd(*(s-scores[0] for s in scores)) == 4
    print("Conditional span 4 checked for 32 outside assignments in K(5,5).")


if __name__ == "__main__":
    test_gate()
    test_cycle()
    test_shared()
