"""Referee 2 (numbers): differential test of the author's code/codes.py against
my elias.py and recompute.py on random inputs.  This is part of the code review
(task 4); the recomputation of the tables (recompute.py) does not use codes.py.
"""
import os
import random
import sys
from decimal import Decimal
from fractions import Fraction as Fr

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
# directory that holds the author's codes.py: first argument, default ../../code
CODE_DIR = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "code")
sys.path.insert(0, CODE_DIR)
import codes as A          # the author's module  # noqa: E402
import elias as M          # mine                 # noqa: E402

rng = random.Random(7)
bad = 0
print("author's module:", os.path.abspath(A.__file__))


def check(name, cond, detail=""):
    global bad
    if not cond:
        bad += 1
        print("  FAIL", name, detail)


# 1. lengths, on random integers of up to 400 bits, and around powers of two
cnt = 0
for c in M.CODES:
    xs = [rng.getrandbits(rng.randrange(1, 400)) + 1 for _ in range(4000)]
    xs += [2**k + d for k in range(1, 300) for d in (-1, 0, 1) if 2**k + d >= 1]
    for x in xs:
        cnt += 1
        check(f"len {c}", A.CODES[c](x) == len(M.WORD[c](x)), str(x))
print(f"1. code lengths against constructed code words: {cnt} cases")

# 2. mass, cum, tail, block_mass on random ranges (large and small)
cnt = 0
for c in M.CODES:
    for _ in range(300):
        a = rng.getrandbits(rng.randrange(1, 200)) + 1
        b = a + rng.getrandbits(rng.randrange(1, 220))
        cnt += 1
        check(f"mass {c}", A.mass(c, a, b) == M.mass(c, a, b), f"{a} {b}")
        check(f"tail {c}", A.tail(c, a) == M.tail(c, a), f"{a}")
    for k in range(0, 300, 7):
        check(f"block {c}", A.block_mass(c, k) == M.mass(c, 2**k, 2**(k + 1) - 1), str(k))
    check(f"empty {c}", A.mass(c, 10, 9) == 0)
    check(f"single {c}", A.mass(c, 2**40, 2**40) == M.w(c, 2**40))
print(f"2. mass / tail / block_mass: {cnt} random ranges per function")

# 3. quantile_rank against a term-by-term search (small N) and against mine (large N)
cnt = 0
for c in M.CODES:
    for N in (1, 2, 3, 7, 8, 9, 100, 1000, 4097):
        cumw = [Fr(0)]
        for i in range(1, N + 1):
            cumw.append(cumw[-1] + M.w(c, i))
        for q in (Fr(1, 2), Fr(9, 10), Fr(99, 100), Fr(999, 1000), Fr(1)):
            want = next(i for i in range(1, N + 1) if cumw[i] >= q * cumw[N])
            cnt += 1
            check(f"quantile {c} N={N} q={q}", A.quantile_rank(c, q, N) == want, f"{A.quantile_rank(c, q, N)} vs {want}")
    for N in (10**11, 10**20, 10**40, 10**80, 2**100, 2**100 - 1):
        for q in (Fr(99, 100), Fr(999, 1000)):
            cnt += 1
            check(f"quantile {c} N={N}", A.quantile_rank(c, q, N) == M.quantile(c, N, q))
print(f"3. quantile_rank: {cnt} cases")

# 4. uniform_sum, backward_sum, closed_weight, sigma_closed against term-by-term sums
cnt = 0
for c in M.CODES:
    for _ in range(40):
        nn = rng.randrange(1, 2000)
        a = nn + rng.randrange(0, 1500)
        b = a + rng.randrange(0, 1500)
        modes = (Fr(1, 2), Fr(1, 8), Fr(1, 8))
        u = sum(M.w(c, N) * Fr(1, 2**M.cl2(N)) for N in range(a, b + 1))
        bk = sum(M.w(c, N) * M.w(c, N - nn + 1) for N in range(a, b + 1))
        fw = sum(M.w(c, N) for N in range(a, b + 1)) * M.w(c, nn)
        cnt += 1
        check(f"uniform {c}", A.uniform_sum(c, a, b) == u)
        check(f"backward {c}", A.backward_sum(c, nn, a, b) == bk)
        check(f"closed {c}", A.closed_weight(c, c, nn, a, b, modes) == modes[0] * fw + modes[1] * u + modes[2] * bk)
    for N in (1, 2, 3, 4, 5, 8, 9, 1023, 1024, 1025, 10**40):
        check("ceil_log2", A.ceil_log2(N) == M.cl2(N), str(N))
print(f"4. uniform_sum / backward_sum / closed_weight: {cnt} random cases per code")

# 5. harmonic(): float against my 70-digit Euler-Maclaurin, on the ranges the tables use and on awkward ones
from recompute_helpers import hsum      # noqa: E402
n = 117 * 10**9


def show(x):
    return str(x) if x < 10**15 else f"~2^{x.bit_length() - 1}"


print("5. harmonic(a, b): the author's float against my 70-digit value")
wide, narrow = [(n, 2 * n - 1), (n, 2**37 - 1), (2**37, 2**38 - 1), (2**40, 10 * n - 1), (2**46, 1000 * n - 1),
                (2**73, n * n - 1), (1000, 3000), (999, 3000), (1, 2500), (5, 10**6), (2**1000, 2**1001 - 1),
                (2**1199, 2**1200), (10**40, 10**41)], \
               [(n, n + 999), (n, n + 1999), (n, n + 2000), (n, n + 2001), (n, n + 10**5), (2**37, 2**37 + 5000),
                (10**15, 10**15 + 2500), (10**20, 10**20 + 2500), (10**40, 10**40 + 5000)]
worst_wide = 0.0
for a, b in wide:
    got, want = A.harmonic(a, b), hsum(a, b)
    rel = float(abs(Decimal(got) - want) / want)
    worst_wide = max(worst_wide, rel)
    check(f"harmonic({show(a)}, {show(b)})", rel < 1e-12, f"rel {rel:.2e}")
print(f"   {len(wide)} wide ranges (every block that Table E uses is among them): largest relative error {worst_wide:.2e}")
print("   short ranges at large a (not used by any table):")
for a, b in narrow:
    got, want = A.harmonic(a, b), hsum(a, b)
    rel = float(abs(Decimal(got) - want) / want)
    print(f"     harmonic({show(a)}, a + {b - a}): author {got:.17g}   70-digit {float(want):.17g}   relative error {rel:.2e}"
          + ("   <-- cancellation in log(2b+1) - log(2a-1)" if rel > 1e-12 else ""))

print("ALL OK" if bad == 0 else f"{bad} FAILURES")
