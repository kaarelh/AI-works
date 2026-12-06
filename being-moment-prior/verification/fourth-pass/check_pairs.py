"""Fourth pass, check 2: the count behind "for most pairs" with k fixed (Section 6.4).

Setting: k has a binary digits (2^(a-1) <= k < 2^a), d has b+1 binary digits
(2^b <= d < 2^(b+1)), s = k + d, and for each s one total N2(s) is fixed.
A pair (k, d) is an exception if m(k | N2(s)) > 2^(j-b).  For each s fewer than
2^(b-j) values of k can be exceptions, because the m(k | N2(s)) sum to at most 1.

The worst case over all semimeasures is: for each s, as many exceptions as the
count allows, all placed on valid pairs.  This script computes that worst case
exactly and compares it with the note's claim "fewer than a fraction 2^(1-j)".
"""
from fractions import Fraction
import math


def worst_fraction(a, b, j):
    klo, khi = 2 ** (a - 1), 2 ** a - 1
    dlo, dhi = 2 ** b, 2 ** (b + 1) - 1
    cap = Fraction(2 ** b, 2 ** j)                 # fewer than this many exceptions per s
    per_s_max = math.ceil(cap) - 1                 # largest integer < cap
    total = 0
    n_s = 0
    for s in range(klo + dlo, khi + dhi + 1):
        valid = min(khi, s - dlo) - max(klo, s - dhi) + 1
        if valid > 0:
            n_s += 1
            total += min(valid, per_s_max)
    pairs = (khi - klo + 1) * (dhi - dlo + 1)
    return n_s, total, pairs


print("a  b  j   #s   2^a   worst #exceptions   pairs   worst fraction   claim 2^(1-j)   ok")
bad = 0
for a in range(1, 11):
    for b in range(0, a + 3):
        for j in range(1, 8):
            n_s, total, pairs = worst_fraction(a, b, j)
            frac = Fraction(total, pairs)
            ok = frac < Fraction(2, 2 ** j)
            in_range = b <= a - 1
            if in_range and not ok:
                bad += 1
            if (a in (6, 10) and j in (2, 4)) or (in_range and not ok):
                print(f"{a:2d} {b:2d} {j:2d} {n_s:5d} {2**a:5d} {total:10d} {pairs:10d} "
                      f"{float(frac):10.4f} {2.0**(1-j):10.4f}   {ok}   "
                      f"{'(d not longer than k)' if in_range else '(d longer than k: outside the claim)'}")
print("violations of the claim inside its range (d of length not above that of k):", bad)

# number of s is below 2^a exactly when b <= a - 1
for a in range(1, 12):
    for b in range(0, a):
        n_s = 2 ** (a - 1) + 2 ** b - 1
        assert n_s < 2 ** a
print("number of s values is 2^(a-1) + 2^b - 1 < 2^a for all b <= a - 1: checked for a <= 11")
