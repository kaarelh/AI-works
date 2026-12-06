"""Second-pass check of the numbers in Section 5 of preferences.md:

    "by a factor between 6*10^10 and 1.4*10^14, in the omega and delta codes, when
     the modes that use the total cost 1 to 11 bits more than counting ...
     At 20 bits more it is between 1.3*10^8 and 5.4*10^8."

for N1 = 2.34*10^11 and N2 "between 10^12 and 10^24".

The four-mode pointer language is re-implemented here from the description in
note.md, Section 8 (it is cross-checked against code/codes.py at the end, after
the numbers are produced).  code/local_guys.py takes N2 on a grid of 25 values
(10^12, 10^12.5, ..., 10^24); the weights are step functions of N2 with steps at
powers of two, so this script also scans every power of two in the range and its
neighbours, and random N2.

Run:  python3 check_lookahead.py > check_lookahead.out
"""
from fractions import Fraction as Fr
import random
import sys


def fl2(n):
    return n.bit_length() - 1


def len_delta(n):
    k = fl2(n)
    return k + 2 * fl2(k + 1) + 1


def len_omega(n):
    # Elias omega: recursively prefix the binary expansion with the code of its length - 1
    L = 1
    while n > 1:
        L += n.bit_length()
        n = n.bit_length() - 1
    return L


LEN = {"delta": len_delta, "omega": len_omega}


def wt(code, n):
    return Fr(1, 2 ** LEN[code](n))


def sigma(code, pen, n, N):
    """Pointer weight of rank n in a clock world of N beings with a visible end:
    forward (code word of n); uniform (ceil(log2 N) raw bits); backward (code word of
    N - n + 1); log-backward (code word of d + 1 and floor(log2 n) raw bits, d the number
    of doublings from the rank to the end).  The three modes that use N cost pen bits
    more than the forward mode, and the four mode weights sum to 1."""
    a = Fr(1) / (1 + 3 * Fr(1, 2 ** pen))
    o = a / 2 ** pen
    ceil_log = (N - 1).bit_length()
    k = fl2(n)
    return (a * wt(code, n) + o * Fr(1, 2 ** ceil_log) + o * wt(code, N - n + 1)
            + o * wt(code, fl2(N) - k + 1) * Fr(1, 2 ** k))


def factor(code, pen, N1, N2):
    """How much more heavily the being of rank N1 weighs the short world against the
    long one than the being of rank 1 does (the world prior cancels)."""
    t = lambda n, N: sigma(code, pen, n, N)
    return (t(N1, N1) / t(N1, N2)) / (t(1, N1) / t(1, N2))


N1 = 234 * 10 ** 9
LO, HI = 10 ** 12, 10 ** 24

# the twelve cells of results/local_guys.out
print("cells of results/local_guys.out, recomputed:")
for code in ("omega", "delta"):
    for pen in (1, 11):
        print("  %-6s %-3d" % (code, pen), " ".join("%.4g" % float(factor(code, pen, N1, N2))
                                                   for N2 in (10 ** 12, 10 ** 15, 10 ** 24)))

grid25 = [int(round(10 ** (12 + e / 2))) for e in range(25)]
special = {LO, HI}
for k in range(39, 81):
    for d in (-2, -1, 0, 1, 2):
        v = 2 ** k + d
        if LO <= v <= HI:
            special.add(v)
    # just above N1-related breakpoints of the backward mode: N2 - N1 + 1 at a power of two
    v = N1 - 1 + 2 ** k
    for d in (-1, 0, 1):
        if LO <= v + d <= HI:
            special.add(v + d)
rng = random.Random(4)
rand = set()
while len(rand) < 4000:
    e = rng.uniform(12, 24)
    v = int(10 ** e)
    if LO <= v <= HI:
        rand.add(v)
dense = sorted(special | rand | set(grid25))


def scan(pens, points):
    lo = hi = None
    for code in ("omega", "delta"):
        for pen in pens:
            for N2 in points:
                v = factor(code, pen, N1, N2)
                if lo is None or v < lo[0]:
                    lo = (v, code, pen, N2)
                if hi is None or v > hi[0]:
                    hi = (v, code, pen, N2)
    return lo, hi


for label, points in (("grid of 25 (as local_guys.py)", grid25), ("%d points incl. all powers of two" % len(dense), dense)):
    lo, hi = scan(range(1, 12), points)
    print("pen 1..11, %s:" % label)
    print("   min %.4g (%s, pen %d, N2 = %.6g)   max %.4g (%s, pen %d, N2 = %.6g)"
          % (float(lo[0]), lo[1], lo[2], lo[3], float(hi[0]), hi[1], hi[2], hi[3]))
    lo, hi = scan([20], points)
    print("pen 20, %s:" % label)
    print("   min %.4g (%s, N2 = %.6g)   max %.4g (%s, N2 = %.6g)"
          % (float(lo[0]), lo[1], lo[3], float(hi[0]), hi[1], hi[3]))

# monotone in pen?  (so that "1 to 11 bits" is covered by its two ends for each code and N2)
mono = all(factor(code, pen, N1, N2) >= factor(code, pen + 1, N1, N2)
           for code in ("omega", "delta") for pen in range(1, 20) for N2 in grid25)
print("factor decreasing in the number of extra bits (pen 1..20, grid of 25):", mono)

lo, hi = scan(range(1, 12), dense)
lo20, hi20 = scan([20], dense)
print("note says 6e10 .. 1.4e14 and, at 20 bits, 1.3e8 .. 5.4e8;  found %.3g .. %.3g and %.3g .. %.3g"
      % (float(lo[0]), float(hi[0]), float(lo20[0]), float(hi20[0])))
assert 5.5e10 <= float(lo[0]) and float(hi[0]) <= 1.45e14
assert 1.25e8 <= float(lo20[0]) and float(hi20[0]) <= 5.45e8

# cross-check against the author's code/codes.py, last
sys.path.insert(0, "../../../code")
sys.dont_write_bytecode = True
import codes  # noqa: E402
n = 0
for _ in range(3000):
    code = rng.choice(["omega", "delta"])
    pen = rng.randint(0, 25)
    N = rng.randint(1, 10 ** rng.randint(1, 26))
    r = rng.randint(1, N)
    assert codes.sigma_closed(code, r, N, codes.mode_weights(pen)) == sigma(code, pen, r, N)
    n += 1
print("my sigma equals code/codes.py sigma_closed exactly on", n, "random inputs")
