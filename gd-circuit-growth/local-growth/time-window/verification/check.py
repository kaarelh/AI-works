"""Finite arithmetic checks for the time scales and majority projection."""
from fractions import Fraction as F
from itertools import product
from math import comb

for q in (1, 3, 5, 7, 9, 11):
    c = F(comb(q-1, (q-1)//2), 2**(q-1))
    moments = [0] * q
    errs = []
    p = F(1, 8)
    for bits in product((-1, 1), repeat=q):
        y = 1 if sum(bits) > 0 else -1
        for j, bit in enumerate(bits):
            moments[j] += y * bit
        fit = (1-2*p)*c*sum(bits)
        assert fit*y > 0
        errs.append((y-fit)**2)
    assert all(F(t, 2**q) == c for t in moments)
    err = sum(errs)/2**q
    assert err == 1-(1-4*p*p)*q*c*c
    print(f"q={q:2}  c_q={c}  clean MSE at p=1/8 is {err}")

n_cases = 0
for k in (3, 5, 7, 9):
    for j in range(1, 10):
        delta = F(j, 10)
        for z in range(j, 21-j):
            m = k + F(z, 10)
            for extra in (delta, 1, 3):
                n = m + extra
                b = min(n/2, m-F(k, 2), F(k+2, 2))
                D = min(n-1, 2*m-k-1, k+1)
                assert D == 2*b-1
                assert m/2-b <= -delta/2
                assert b-(m-k)/2 <= m/2
                assert m/2-D < 0 and 1-m/2 < 0
                n_cases += 1
print(f"Checked exponent identities on {n_cases} width/sample choices.")

# Logarithmic exponents in the sharp boundary proof.
for K in range(3, 102, 2):
    k = K - 2
    h = F(1, 2) + F(1, 100*K)
    small = F(1, 2) - F(1, 100*K)
    assert (h-small)*K == F(1, 50)
    assert F(1, 16) + h*k < h*(K-1)
    assert 1-K+F(1, 8)+h*(2*k-1) < -F(6, 5)
    assert 0 < h*(2*K-2)+1-K < F(1, 50)
    assert F(1, 4) < small
    # Along a maximizing parity ray Q(r theta) = r^K K^(-K/2).
    # The scalar radial ODE, with kappa=1, is
    # dr/ds = K * K^(-K) * r^(2 K - 1).
    rate = F(K, K**K)
    crossing = F(K**K, 2*K*(K-1))
    assert (2*K-2)*rate*crossing == 1
    if K <= 9:
        print(f"K={K}  parity u_* times kappa = {crossing}")
print("Sharp timing exponent checks passed for odd K through 101.")
