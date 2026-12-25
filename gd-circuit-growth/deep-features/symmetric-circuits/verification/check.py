"""Finite exact identities for the hidden symmetric circuits proof."""
from itertools import product
from math import comb, cos, pi
from fractions import Fraction as F
from collections import Counter
import numpy as np


def p(k, s, j):
    a = (k+s)//2
    return sum((-1)**i * comb(a, j-i) * comb(k-a, i) for i in range(j+1))


def polytests():
    # Check orthogonal expansion and the specialized row combination.
    tests = 0
    for k in range(1, 20):
        vals = range(-k, k+1, 2)
        P = [[p(k, s, j) for j in range(k+1)] for s in vals]
        for j in range(1, min(k+1, 8)):
            assert max(Counter(row[j] for row in P).values()) <= j
        for i in range(k+1):
            for j in range(k+1):
                a = sum(F(x*y, comb(k, l)) for l, (x, y)
                        in enumerate(zip(P[i], P[j])))
                assert a == (F(2**k, comb(k, i)) if i == j else 0)
                tests += 1
    print("exact polynomial identities", tests)


def exampletest():
    for k in (51, 151, 501, 1501):
        f = []
        for j in range(k+1):
            s = k-2*j
            w = F(comb(k, j), 2**k)
            y = (-1)**j if s % 3 else 2*int(abs(s) == 3)-1
            f.append((w, s, F(1+y, 2)))
        a = [sum(w*y*p(k, s, l) for w, s, y in f)/comb(k, l)
             for l in range(4)]
        target = sum(w for w, s, _ in f if abs(s) == 3)*F(9-k, k*(k-1))
        diff = abs(a[2]-target)
        assert diff <= 2*cos(pi/6)**(k-2)
        evenrisk = sum(w for w, s, _ in f if s % 3)/4
        print(f"k={k} odd singleton={float(a[1]):.5g} "
              f"pair={float(a[2]):.5g} absolute-sum risk={float(evenrisk):.7f}")


def switchtest():
    raw = np.array(list(product([-1, 1], repeat=12)))
    v = raw.reshape(len(raw), 3, 4)
    a, b, c, d = v.transpose(2, 0, 1)
    votes = ((a+b)*c + (a-b)*d)//2
    assert np.all(np.abs(votes) == 1)
    assert set(Counter(map(tuple, votes)).values()) == {512}
    # Aggregate degree components by exact Walsh transform.
    s = votes.sum(axis=1)
    label = ((s == 3) | (s == -1) | (s == 1)).astype(int)

    def hadamard(x):
        x = x.copy()
        for i in range(12):
            chunks = x.reshape(-1, 2, 1 << i)
            a, b = chunks[:, 0].copy(), chunks[:, 1].copy()
            chunks[:, 0], chunks[:, 1] = a+b, a-b
        return x

    h = hadamard(label)
    degrees = np.array([bin(i).count('1') for i in range(len(h))])
    assert not np.any(h[degrees % 2 == 1])
    for l in range(4):
        coeff = np.sum(label*np.prod(votes[:, :l], axis=1))
        terms = hadamard(h*(degrees == 2*l))
        assert np.all(terms == coeff*np.array([p(3, int(t), l) for t in s]))
    print("all degree sums on three switches verified")


if __name__ == "__main__":
    polytests()
    switchtest()
    exampletest()
