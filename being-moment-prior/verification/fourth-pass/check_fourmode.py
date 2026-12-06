"""Fourth pass, check 3: the four-mode stand-in language of Section 8, used to put numbers on
two findings.  Own implementation (not imported from code/codes.py).

  weight of rank n in a clock world of total N with a visible end
     = a * [ w(n) + 2^-pen * ( 2^-ceil(log2 N) + w(N - n + 1) + w(d + 1) * 2^-k ) ],
  k = floor(log2 n), d = floor(log2 N) - k, a = 1 / (1 + 3 * 2^-pen);
  weight of rank n in an open clock world = a * w(n).

(A) Evidence "exact rank" against evidence "the doubling of the rank": the factor by which a
    clock world with a visible end is favoured over an open clock world.
(B) Section 7: odds that generation g is the last, for every member of a generation; the
    two exceptional sets of the two-sided bound; the size of the odds as eps -> 1.
"""
from fractions import Fraction as F
import math


def fl(n):
    return n.bit_length() - 1


def omega_len(n):
    return 1 if n == 1 else (fl(n) + 1) + omega_len(fl(n))


def delta_len(n):
    k = fl(n)
    return k + 2 * fl(k + 1) + 1


LEN = {"omega": omega_len, "delta": delta_len}


def w(code, n):
    return F(1, 2 ** LEN[code](n))


def closed(code, pen, n, N):
    a = 1 / (1 + 3 * F(1, 2 ** pen))
    k = fl(n)
    d = fl(N) - k
    return a * (w(code, n) + F(1, 2 ** pen) * (F(1, 2 ** ((N - 1).bit_length()))
                                              + w(code, N - n + 1)
                                              + w(code, d + 1) * F(1, 2 ** k)))


def openw(code, pen, n):
    a = 1 / (1 + 3 * F(1, 2 ** pen))
    return a * w(code, n)


def block_sum_w(code, lo, hi):
    """sum of w(m) for lo <= m <= hi, by dyadic blocks"""
    s = F(0)
    k = fl(lo)
    while True:
        l2, h2 = max(lo, 1 << k), min(hi, (1 << (k + 1)) - 1)
        if l2 <= h2:
            s += (h2 - l2 + 1) * w(code, 1 << k)
        if h2 >= hi:
            return s
        k += 1


def doubling_closed(code, pen, k, N):
    """pointer mass of the ranks of the k-th doubling that exist, world of total N"""
    a = 1 / (1 + 3 * F(1, 2 ** pen))
    lo, hi = 1 << k, min(N, (1 << (k + 1)) - 1)
    cnt = hi - lo + 1
    d = fl(N) - k
    fwd = cnt * w(code, lo)
    uni = cnt * F(1, 2 ** ((N - 1).bit_length()))
    back = block_sum_w(code, N - hi + 1, N - lo + 1)
    logb = cnt * w(code, d + 1) * F(1, 2 ** k)
    return a * (fwd + F(1, 2 ** pen) * (uni + back + logb))


def doubling_open(code, pen, k):
    a = 1 / (1 + 3 * F(1, 2 ** pen))
    return a * (1 << k) * w(code, 1 << k)


def odds_table(code, pen, g, eps, D=4000):
    Ns = [(1 << (g + d + 1)) - 1 for d in range(0, D + 1)]
    out = []
    a0s = []
    dens = []
    for n in range(1 << g, 1 << (g + 1)):
        a0 = float(closed(code, pen, n, Ns[0]))
        den = 0.0
        q = 1.0
        for d in range(1, D + 1):
            q *= (1 - eps)
            if q < 1e-18:
                break
            den += q * float(closed(code, pen, n, Ns[d]))
        out.append(a0 / den)
        a0s.append(a0)
        dens.append(den)
    return out, a0s, dens


def main():
    print("(A) factor by which a clock world with a visible end is favoured over an open clock world")
    n = 117_000_000_000
    k = fl(n)
    for code in ("omega", "delta"):
        print(f"  {code}: code length of k = {k} is {LEN[code](k)} bits; of n is {LEN[code](n)} bits")
        for pen in (1, 5, 10):
            N1 = (1 << (k + 1)) - 1
            whole = doubling_closed(code, pen, k, N1) / doubling_open(code, pen, k)
            last = closed(code, pen, n, n) / openw(code, pen, n)           # the world ends at one's own rank
            mid = closed(code, pen, n, N1) / openw(code, pen, n)           # same rank, world fills the doubling
            print(f"    pen = {pen:2d}: evidence 'rank in doubling {k}', world of 2^{k+1}-1: factor {float(whole):.4g}"
                  f" = 2^{math.log2(whole):.1f};"
                  f"  evidence 'rank = n', world of exactly n: factor {float(last):.4g} = 2^{math.log2(last):.1f};"
                  f"  evidence 'rank = n', world of 2^{k+1}-1: factor {float(mid):.4g}")

    print()
    print("(B) Section 7, doubling world, look-ahead pointers in the stand-in language (omega code)")




    g = 10
    for pen in (1, 5):
        print(f"  generation g = {g} ({1 << g} members), pen = {pen}")
        for eps in (2.0 ** -8, 1 / 36, 0.5, 0.9, 0.99, 0.999):
            odds, a0s, dens = odds_table("omega", pen, g, eps)
            phys = eps / (1 - eps)
            srt = sorted(odds)
            med = srt[len(srt) // 2]
            line = (f"    eps = {eps:8.5f}: physical odds {phys:9.4g}; odds min {srt[0]:9.4g}, median {med:9.4g},"
                    f" max {srt[-1]:9.4g}; median*(1-eps) = {med * (1 - eps):7.4g}; max*(1-eps) = {srt[-1] * (1 - eps):7.4g}")
            print(line)
            for j in (2, 4):
                A = {i for i, x in enumerate(a0s) if x > 2.0 ** (j - g)}                   # exceptions of the cap
                B = {i for i, x in enumerate(dens) if x > 2.0 ** (j - g) * (1 - eps) / eps}  # exceptions of the lower bound
                print(f"        j = {j}: exceptions of the cap {len(A)}, of the lower bound {len(B)}, union {len(A | B)},"
                      f" allowed for each: fewer than {2 ** (g - j)}")


if __name__ == "__main__":
    main()
