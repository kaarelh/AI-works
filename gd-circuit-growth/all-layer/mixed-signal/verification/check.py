"""Exact truth table and Fourier identities, plus small numerical derivative checks."""
from fractions import Fraction as F
from itertools import combinations, product
from math import comb, isclose, sqrt, tanh
from random import Random


def walsh(values):
    a = list(values)
    step = 1
    while step < len(a):
        for start in range(0, len(a), 2 * step):
            for i in range(start, start + step):
                x, y = a[i], a[i + step]
                a[i] = (x + y) * F(1, 2)
                a[i + step] = (x - y) * F(1, 2)
        step *= 2
    return a


def parity(mask, x):
    return (-1) ** (bin(mask & x).count("1"))


def verify_target(d):
    a = (1 << (d // 2 + 1)) - 2
    b = ((1 << d) - 2) ^ a
    assert a and b and not (a & b)
    f = [parity(1, x) * (-1 if parity(a, x) == parity(b, x) == -1 else 1)
         for x in range(1 << d)]
    table = walsh(f)
    assert {i: c for i, c in enumerate(table) if c} == {
        1: F(1, 2), 1 | a: F(1, 2), 1 | b: F(1, 2), 1 | a | b: F(-1, 2)
    }
    errors = sum(y != parity(1, i) for i, y in enumerate(f))
    assert 4 * errors == len(f)
    for score in [F(0), F(1, 4), F(1, 2), F(1)]:
        loss = sum((y - score * parity(1, i))**2 for i, y in enumerate(f)) / len(f)
        assert loss == F(3, 4) + (score - F(1, 2))**2


def derivative_identity(d):
    rng = Random(10 * d)
    a = [rng.randrange(-15, 16) for _ in range(1 << d)]
    coeff = walsh(a)
    for r in range(1, min(3, d) + 1):
        total = F(0)
        for index in combinations(range(d), r):
            df = a[:]
            for j in index:
                df = [(df[i] - df[i ^ (1 << j)]) * F(1, 2)
                      for i in range(len(a))]
            total += sum(x*x for x in df) / len(a)
        spectral = sum(comb(bin(i).count("1"), r) * c*c for i, c in enumerate(coeff))
        assert total == spectral


def check_reference(d):
    # Compare direct one-row correlation derivatives with finite differences.
    rng = Random(711 + d)
    xs = [x + (1,) for x in product((-1, 1), repeat=d)]
    D = d + 1
    w = [rng.gauss(0, 1) for _ in range(D)]
    for j in [0, d]:
        for sigma in [1, 1 / sqrt(D)]:
            def inner(v):
                return sum(x[j] * tanh(sigma * sum(t*u for t, u in zip(v, x)))
                           for x in xs) / len(xs)

            def shifted(delta):
                return w[:j] + [w[j] + delta] + w[j+1:]

            assert abs(inner(shifted(-w[j]))) < 1e-12
            derivative = sigma * sum(
                1 - tanh(sigma * sum(t*u for t, u in zip(w, x)))**2
                for x in xs
            ) / len(xs)
            estimate = (inner(shifted(1e-5)) - inner(shifted(-1e-5))) / 2e-5
            assert isclose(derivative, estimate, abs_tol=1e-9)


if __name__ == "__main__":
    for d in range(3, 13):
        verify_target(d)
    print("Exact target expansion, sign error and squared error passed for 3 <= d <= 12.")
    for d in range(1, 8):
        derivative_identity(d)
    print("Exact discrete derivative Parseval identity passed for 1 <= d <= 7.")
    for d in range(2, 10):
        check_reference(d)
    print("Numerical reference derivative checks passed for 2 <= d <= 9 in both conventions.")
