"""Tests of the small machine: the Python reference on named programs, and the C
program bfworld.c against the Python reference.

Run:  python3 -m pytest -q test_machine.py     (needs gcc for the C tests)
"""
import math
import os
import shutil
import subprocess

import pytest

import bfref

HERE = os.path.dirname(os.path.abspath(__file__))


# ------------------------------------------------------------------ named programs
def world(src):
    st, n, _ = bfref.run(bfref.parse(src))
    return st, n


def pointer(src, N):
    return bfref.run(bfref.parse(src), N)


def test_worlds():
    assert world("H") == ("halt", 0)
    assert world("!!!H") == ("halt", 3)
    assert world("+[!-]H") == ("halt", 1)          # do-while: the body runs once
    assert world("[!]H") == ("halt", 1)            # the cell is zero: one pass, then on
    assert world("+[!]")[0] == "inf"
    assert world("+[]") == ("silent", 0)
    assert world("!+[]") == ("silent", 1)
    assert world("!!") == ("more", 2)
    # an unmatched ']' jumps to command 0; cells count modulo 16
    assert world("+!]H") == ("halt", 16)
    assert world("!+]H") == ("halt", 16)
    assert world("++!]H") == ("halt", 8)
    assert world("+!!]H") == ("halt", 32)
    assert world("!+!]H") == ("halt", 32)


def test_completed_history_pointer():
    for N in (1, 2, 7, 16, 40):
        # "advance until the history ends": stops at the last being-moment
        assert pointer("+[!]H", N) == ("halt", N, True)
        # a stopping pointer that counts to 3 does not notice the end if N >= 3
        if N >= 3:
            assert pointer("!!!H", N) == ("halt", 3, False)
    # counting past the end: the failed advance does not move the pointer
    assert pointer("!!!H", 2) == ("halt", 2, True)
    # a loop that advances for ever on an infinite history ends when a finite one does
    assert bfref.run(bfref.parse("+[!]H"))[0] == "inf"
    # a loop that advances 16 times stops at being-moment 16 only if there are 16
    assert pointer("+!]H", 16) == ("halt", 16, False)
    assert pointer("+!]H", 20) == ("halt", 16, False)
    # on a shorter history the failed advance zeroes the cell and the loop ends there
    assert pointer("+!]H", 5) == ("halt", 5, True)


# ------------------------------------------------------------------ C against Python
@pytest.fixture(scope="module")
def binaries(tmp_path_factory):
    if shutil.which("gcc") is None:
        pytest.skip("gcc not available")
    d = tmp_path_factory.mktemp("bf")
    out = {}
    for tag, flags in (("small", []),
                       ("big", ["-DTS=16", "-DCELLMOD=256", "-DCAP_MAIN=4000000L", "-DCAP_FORK=400000L"])):
        exe = str(d / ("bf_" + tag))
        subprocess.run(["gcc", "-O2", "-fopenmp", "-o", exe, os.path.join(HERE, "bfworld.c")] + flags,
                       check=True)
        out[tag] = exe
    out["dir"] = str(d)
    return out


def compare_exact(exe, d, L, NG, cellmod, ts):
    path = os.path.join(d, f"exact{L}_{cellmod}_{ts}.txt")
    subprocess.run([exe, "exact", str(L), path], check=True)
    c = bfref.load(path)
    a, b, inf, more, g = bfref.brute(L, NG=NG, cellmod=cellmod, ts=ts)
    tot = 8 ** L
    assert c["samples"] == tot and c["cap"] == 0 and c["over"] == 0
    assert {n: v for n, v in c["a"].items() if v} == {n: int(v * tot) for n, v in a.items()}
    assert {n: v for n, v in c["b"].items() if v} == {n: int(v * tot) for n, v in b.items()}
    assert c["inf"] == int(inf * tot)
    assert c["more"] == int(more * tot)
    for N in range(1, NG + 1):
        assert c["g"].get(N, 0) == int(g.get(N, 0) * tot), N
    # every tape is in exactly one class
    assert sum(c["a"].values()) + sum(c["b"].values()) + c["inf"] + c["more"] == tot


def test_c_exact_small(binaries):
    compare_exact(binaries["small"], binaries["dir"], 4, 40, 16, 4)
    compare_exact(binaries["small"], binaries["dir"], 5, 12, 16, 4)


def test_c_exact_big(binaries):
    compare_exact(binaries["big"], binaries["dir"], 4, 8, 256, 16)


def test_c_monte_carlo_against_exact(binaries):
    """Tallies of outcomes reached within L commands against the exact masses."""
    L, n = 5, 400000
    d = binaries["dir"]
    pe, pm = os.path.join(d, "e.txt"), os.path.join(d, "m.txt")
    subprocess.run([binaries["small"], "exact", str(L), pe], check=True)
    subprocess.run([binaries["small"], "mc", str(n), "12345", str(L), pm], check=True)
    ex, mc = bfref.load(pe), bfref.load(pm)
    tot = 8 ** L
    assert mc["samples"] == n and mc["cap"] == 0 and mc["over"] == 0
    checked = 0
    for key_e, key_m in (("a", "aL"), ("b", "bL"), ("g", "gL")):
        for k, v in ex[key_e].items():
            p = v / tot
            if n * p < 25:
                continue
            z = (mc[key_m].get(k, 0) - n * p) / math.sqrt(n * p * (1 - p))
            assert abs(z) < 5, (key_e, k, z)
            checked += 1
    p = ex["inf"] / tot
    assert abs(mc["infL"] - n * p) / math.sqrt(n * p * (1 - p)) < 5
    assert checked >= 15
    # the full tallies contain the restricted ones
    for k, v in mc["aL"].items():
        assert mc["a"].get(k, 0) >= v
