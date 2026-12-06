#!/usr/bin/env python3
"""check_figure.py -- re-run the author's code/figure.py, unchanged except for
the output folder (this folder's figure_regenerated/), and compare the two
files it writes with the saved results/doubling_shares.txt and .png.
Also compare the machine column of the data file with the doubling shares that
the referee computes from results/bf_mc.txt.

Run with PYTHONDONTWRITEBYTECODE=1 so that nothing is written into code/.
"""
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
code_dir = os.path.join(ROOT, "code")
res = os.path.join(ROOT, "results")
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "figure_regenerated")
os.makedirs(out, exist_ok=True)
sys.path.insert(0, code_dir)
src = open(os.path.join(code_dir, "figure.py")).read()
old = 'RES = os.path.join(HERE, "..", "results")'
assert old in src
src = src.replace(old, "RES = %r" % out)
old = 'mc_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RES, "bf_mc.txt")'
assert old in src
src = src.replace(old, "mc_path = %r" % os.path.join(res, "bf_mc.txt"))
sys.argv = ["figure.py"]
exec(compile(src, "figure.py", "exec"), {"__file__": os.path.join(code_dir, "figure.py"), "__name__": "__main__"})
for f in ("doubling_shares.txt", "doubling_shares.png"):
    a = open(os.path.join(out, f), "rb").read()
    b = open(os.path.join(res, f), "rb").read()
    print("%s: regenerated file equals the saved one byte for byte: %s (%d bytes)" % (f, a == b, len(b)))

# the machine column against the referee's own doubling shares
a = {}
for line in open(os.path.join(res, "bf_mc.txt")):
    p = line.split()
    if p[0] == "a":
        a[int(p[1])] = int(p[2])
tot = sum(v for k, v in a.items() if k >= 1)
worst = 0.0
rows = 0
for line in open(os.path.join(res, "doubling_shares.txt")):
    if line.startswith("#"):
        continue
    p = line.split()
    k = int(p[0])
    if p[4] == "-":
        continue
    mine = sum(v for n, v in a.items() if 2 ** k <= n < 2 ** (k + 1)) / tot
    worst = max(worst, abs(float(p[4]) / mine - 1))
    rows += 1
    ssa = 2 ** k / (2 ** 37 - 1)
    assert abs(float(p[1]) / ssa - 1) < 1e-6
print("machine column: %d doublings, largest relative difference from the referee's shares %.1e; SSA column equals 2^k/(2^37-1)" % (rows, worst))
