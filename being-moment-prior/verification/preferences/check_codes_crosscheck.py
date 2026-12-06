"""Cross-check, run only AFTER the referee's own computations: the referee's four-mode weight
(check_sec5.weight_closed) against code/codes.py (sigma_closed, mode_weights)."""
import random
import sys

sys.path.insert(0, '../../code')
import codes  # noqa: E402
from check_sec5 import weight_closed  # noqa: E402

rng = random.Random(1)
n_ok = 0
for _ in range(2000):
    code = rng.choice(['gamma', 'delta', 'omega'])
    pen = rng.randint(0, 25)
    N = rng.randint(1, 10 ** rng.randint(1, 30))
    n = rng.randint(1, N)
    assert weight_closed(code, pen, n, N) == codes.sigma_closed(code, n, N, codes.mode_weights(pen))
    n_ok += 1
print('cross-check (done only AFTER my own runs): my four-mode weight equals code/codes.py'
      ' sigma_closed exactly on %d random (code, pen, n, N)' % n_ok)
