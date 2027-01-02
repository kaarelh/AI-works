"""Finite checks for the displacement split and the Gaussian score identity."""
from fractions import Fraction as F
from math import comb, isclose, sqrt


def optimum(k, a):
    y = F(1, 2*k - 1)
    t = 1 - y*y
    cut = (1-y) / t**k
    assert 2*k*cut*t**(k-1)*y == 1
    if a < float(cut):
        return 0.0
    lo, hi = float(t), 1.0
    for _ in range(64):
        x = (lo+hi)/2
        if 2*k*a*x**(k-1)*sqrt(1-x) > 1:
            lo = x
        else:
            hi = x
    return (lo+hi)/2


def gain(k, a, t):
    return sqrt(1-t)+a*t**k


def check_score(k, blocks):
    # Q = coefficient * sum_j product_{i in block j} X_i
    # The independent standard normals in each block have fourth moment 3.
    if blocks % 2 == 0:
        raise ValueError("odd number of blocks required")
    coeff = F(comb(blocks-1, (blocks-1)//2), 2**(blocks-1))
    fourth = coeff**4 * (blocks * 3**k + 3*blocks*(blocks-1))
    squared_grad = coeff**4 * blocks*k * (3**(k-1) + blocks-1)
    assert 3*squared_grad == k*fourth
    return sqrt(float(squared_grad)), float(coeff)*k**(-k/2)


for k in (3, 5, 7, 9):
    y = F(1, 2*k - 1)
    t = 1-y**2
    cut = (1-y)/t**k
    print(f"k = {k}: critical squared fraction {t}, ratio {float(cut):.8f}")
    for a in (0.1, float(cut)*0.999, float(cut), float(cut)*1.001, 2., 10.):
        t0 = optimum(k, a)
        best = gain(k, a, t0)
        grid = max(gain(k, a, j/100_000) for j in range(100_001))
        assert best >= grid-1e-12 and isclose(best, grid, rel_tol=3e-5)
    for blocks in (1, 11, 101):
        g, lam = check_score(k, blocks)
        print(f"  majority of {blocks:3d} parities: g/kappa {g:.8f}, lambda {lam:.9g}")
