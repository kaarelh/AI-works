"""Reproduce the discrete claims and all computer-assisted inequalities."""
from fractions import Fraction as F
from itertools import product, combinations
from math import prod
from pathlib import Path
import os
import subprocess
import sys
import tempfile

def require(v, message):
    if not v:
        raise ArithmeticError(message)

def verify_bits():
    points = list(product([-1, 1], repeat=9))
    def label(x):
        return 1 if 4 * sum(x[:4]) + 3 * sum(x[4:]) > 0 else -1
    def walsh(x, I):
        return prod(x[i] for i in I)
    y = [label(x) for x in points]
    pred = [F(0)] * 512
    for k in (1, 3, 5, 7, 9):
        mass = F(0)
        for I in combinations(range(9), k):
            vals = [walsh(x, I) for x in points]
            t = sum(i < 4 for i in I)
            c = F(sum(a*b for a,b in zip(vals, y)), 512)
            if k == 1:
                require(c == F(17+t, 64), "linear")
            if k == 3:
                require(c == F(-3+t%2, 64), "cubic")
            pred = [a + c*b for a,b in zip(pred, vals)]
            mass += c*c
        margins = [a*b for a,b in zip(y, pred)]
        errors = [x for x,a in zip(points,margins) if a <= 0]
        mse = sum((1-a)**2 for a in margins) / 512
        if k in (1,3):
            expected = [x for x in points if x[:4] == 4*(x[0],) and x[4:] == 5*((-1 if k==1 else 1)*x[0],)]
            require(errors == expected and min(margins) < 0, "wrong examples")
            require(mse == F(1355 if k == 1 else 819, 4096), "MSE")
        print(f"degree {k}: mass {mass}, cumulative MSE {mse}, minimum margin {min(margins)}, errors {len(errors)}/512", flush=True)
    require(mse == 0, "full expansion")

if __name__ == "__main__":
    os.chdir(Path(__file__).resolve().parent)
    verify_bits()
    run = lambda cmd, **kwargs: subprocess.run(cmd, check=True, **kwargs)
    with tempfile.TemporaryDirectory() as work:
        table = Path(work) / "moments"
        checker = Path(work) / "tube"
        with table.open("w") as out:
            run([sys.executable, "make_table.py"], stdout=out)
        print("Gaussian heat table enclosed.", flush=True)
        run(["g++", "-std=c++17", "-O3", "-ftrapv", "tube.cpp", "-o", checker])
        run([checker, table])
        run([sys.executable, "ends.py", table])
