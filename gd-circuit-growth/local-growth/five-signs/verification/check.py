"""Verify the coefficient identities and all computer-assisted signs."""
from fractions import Fraction as F
from pathlib import Path
import os
import subprocess
import sys
import tempfile

def require(v, message):
    if not v:
        raise ArithmeticError(message)

def verify_teacher():
    f = [F(4**j-1, 4**j+1) for j in (1,3,5)]
    b = sum(q*s*u for q,s,u in zip((10,5,1),(1,3,5),f))/80
    B = [u-b*s for s,u in zip((1,3,5),f)]
    require(B == [F(i,106600) for i in (29943,1269,-63693)], "teacher coefficients")
    print("Linear coefficient", b, "and projected values", ", ".join(map(str,B)), flush=True)

if __name__ == "__main__":
    os.chdir(Path(__file__).resolve().parent)
    verify_teacher()
    def run(cmd, **kwargs):
        subprocess.run(cmd, check=True, **kwargs)
    with tempfile.TemporaryDirectory() as work:
        table = Path(work) / "moments"
        checker = Path(work) / "checker"
        with table.open("w") as out:
            run([sys.executable, "make_table.py"], stdout=out)
        print("Gaussian heat table enclosed.", flush=True)
        run([sys.executable, "seed.py", table])
        run(["g++", "-std=c++17", "-O3", "-ftrapv", "check.cpp", "-o", checker])
        run([checker, table])
