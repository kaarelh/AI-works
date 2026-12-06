"""Fourth pass, check 1: code lengths quoted in Section 6.4 and in the brief.

Own implementation of the Elias gamma, delta and omega code lengths
(not imported from code/codes.py).
"""


def fl(n):
    return n.bit_length() - 1


def gamma(n):
    return 2 * fl(n) + 1


def delta(n):
    k = fl(n)
    return k + 2 * fl(k + 1) + 1


def omega(n):
    # length (k+1) + omega(k), omega(1) = 1
    if n == 1:
        return 1
    return (fl(n) + 1) + omega(fl(n))


codes = {"gamma": gamma, "delta": delta, "omega": omega}

print("length of 36 and of 96:")
for name, f in codes.items():
    print(f"  {name}: len(36) = {f(36)}, len(96) = {f(96)}, len(97) = {f(97)}")

print("largest d whose code word is shorter than that of 36, and range where it is equal:")
for name, f in codes.items():
    shorter = [d for d in range(1, 4000) if f(d) < f(36)]
    equal = [d for d in range(1, 4000) if f(d) == f(36)]
    print(f"  {name}: shorter for d in 1..{max(shorter)} (contiguous: {shorter == list(range(1, max(shorter) + 1))}),"
          f" equal for d in {min(equal)}..{max(equal)}")

import math
print("2^31 =", 2 ** 31, " log2(10^29) =", round(math.log2(10 ** 29), 2),
      " log2(10^40 / 2e11) =", round(math.log2(10 ** 40 / 2e11), 2))

n = 117_000_000_000
print("rank n = 1.17e11: floor(log2 n) =", fl(n), "; code length of n:",
      {name: f(n) for name, f in codes.items()})
