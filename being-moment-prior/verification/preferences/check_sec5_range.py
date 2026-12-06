"""Range of the look-ahead disagreement factor of Section 5 (preferences.md), recomputed with the
referee's own implementation of the four-mode pointer language (check_sec5.weight_closed)."""
from check_sec5 import weight_closed

N1 = 234 * 10 ** 9


def f(code, pen, N2):
    return float((weight_closed(code, pen, N1, N1) / weight_closed(code, pen, N1, N2)) /
                 (weight_closed(code, pen, 1, N1) / weight_closed(code, pen, 1, N2)))


print("my implementation, same cells as results/local_guys.out:")
for code in ('omega', 'delta'):
    for pen in (1, 11):
        print('  %-5s pen=%-2d' % (code, pen), ' '.join('%.4g' % f(code, pen, 10 ** e) for e in (12, 15, 24)))
lo = None
hi = None
for code in ('omega', 'delta'):
    for pen in range(1, 12):
        for e10 in range(120, 241):
            N2 = int(round(10 ** (e10 / 10)))
            v = f(code, pen, N2)
            if lo is None or v < lo[0]:
                lo = (v, code, pen, e10 / 10)
            if hi is None or v > hi[0]:
                hi = (v, code, pen, e10 / 10)
print('range over omega/delta, pen = 1..11, N2 = 10^12.0 .. 10^24.0 in steps of 10^0.1:')
print('  min %.4g (%s, pen %d, N2 = 1e%.1f)   max %.4g (%s, pen %d, N2 = 1e%.1f)' % (lo + hi))
print('preferences.md says: "between 6e10 and 4e14".  The largest value is 1.4e14, not 4e14.')
for pen in (0, 12, 15, 20, 30):
    print('  pen=%2d: omega %.3g .. %.3g ; delta %.3g .. %.3g'
          % (pen, f('omega', pen, 10 ** 12), f('omega', pen, 10 ** 24),
             f('delta', pen, 10 ** 12), f('delta', pen, 10 ** 24)))
