"""Tests for local_guys.py: the checks of preferences.md, run with fixed seeds."""
import random
from fractions import Fraction as Fr

import local_guys as L


def test_factorise_recovers_product():
    c = {0: Fr(1), 1: Fr(3), 2: Fr(1, 2)}
    lam = {"a": Fr(2), "b": Fr(5)}
    m = {(o, w): lam[o] * c[w] for o in lam for w in c}
    got = L.factorise(m)
    assert got is not None
    cc, ll = got
    assert all(m[(o, w)] == ll[o] * cc[w] for (o, w) in m)
    m[("a", 0)] *= 2
    assert L.factorise(m) is None
    assert L.bad_cycle(m) is not None


def test_theorem_C():
    rng = random.Random(1)
    assert L.check_theorem_C_sufficiency(rng, 15) > 0
    assert L.check_theorem_C_necessity(rng, 15) == 15


def test_theorem_E():
    rng = random.Random(2)
    assert L.check_theorem_E_identity(rng, 15) > 0
    assert L.check_theorem_E_necessity(rng, 15) == 15


def test_section_4_and_proposition_F():
    rng = random.Random(3)
    seen = L.check_section_4(rng, 120)
    assert seen["factorising"] > 10 and seen["not factorising"] > 10
    out = L.check_proposition_F(rng, 2)
    assert out[(3, 2)] == (False, False) and out[(2, 2)] == (True, False) and out[(3, 1)] == (True, True)


def test_sleeping_beauty_table():
    t = L.sleeping_beauty()
    pol, ins = t["shared among same observation"]
    assert pol is not None and ins is None
    pol, ins = t["SIA"]
    assert pol is None and ins is not None
    pol, ins = t["SSA, all instances"]
    assert pol is None and ins is not None
    assert ins[0]["H"] / ins[0]["T"] == Fr(3, 2)       # c = (1/4, 1/6) up to a factor


def test_examples():
    d = L.drivers()
    assert d[("driver", Fr(2, 3))] == (Fr(4, 3), 0)     # the best behavioural policy is stable
    assert d[("driver", Fr(1))][1] > 0                  # the best pure policy is not
    assert d[("coordination", Fr(1, 2))] == (Fr(1, 2), 0)   # stable, and the worst policy
    st = L.unstable_coordination()
    assert sorted(u for _, u in st) == [1, 2]           # a stable policy that is not best
    assert L.partial_past(Fr(1, 2), Fr(1, 8), Fr(1, 16)) == Fr(3, 2)
    assert L.lookahead_disagreement("omega", 1, 234 * 10 ** 9, 10 ** 24) > 10 ** 10
    lo, hi, lo20, hi20 = L.lookahead_range()
    assert 5.7e10 < lo < 6e10 and 1.4e14 < hi < 1.42e14 and 1.2e8 < lo20 < hi20 < 5.5e8
