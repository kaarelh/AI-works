"""Fourth pass, check 4: the parenthesis of the paragraph "How strong the shift is depends on a
price ratio" (Section 6.4).  The paragraph speaks of the evidence "my rank is in the k-th doubling";
the number 2.5 in its parenthesis is the factor for the single rank n = 1.17e11 in a world of 2n.
This prints both, in the four-mode stand-in language, omega and delta code, at pen = 11 and nearby."""
import math
from check_fourmode import closed, openw, doubling_closed, doubling_open, fl

n = 117_000_000_000
k = fl(n)
for code in ("omega", "delta"):
    for pen in (10, 11, 12, 13, 14):
        single = closed(code, pen, n, 2 * n) / openw(code, pen, n)
        whole_2n = doubling_closed(code, pen, k, 2 * n) / doubling_open(code, pen, k)   # world of 2n ends in doubling 37
        whole_full = doubling_closed(code, pen, k, (1 << (k + 1)) - 1) / doubling_open(code, pen, k)
        whole_n = doubling_closed(code, pen, k, n) / doubling_open(code, pen, k)
        print(f"{code} pen={pen:2d}: single rank n, world 2n: {float(single):6.3f};"
              f"  doubling {k}, world 2^{k+1}-1: {float(whole_full):7.3f};"
              f"  doubling {k}, world of exactly n: {float(whole_n):7.3f};"
              f"  doubling {k}, world 2n (ends one doubling later): {float(whole_2n):6.3f}")
