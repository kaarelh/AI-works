import numpy as np
from elkbench.facts import NAMES, facts
from elkbench.human import Human, NO, YES
from elkbench.world import WORLDS, generate, with_dark


def test_each_fact_varies_where_it_should():
    for w, c in WORLDS.items():
        p = generate(c, 60_000, 5); h = Human(c); a = h.answer(p); f = facts(p, NAMES, a); end = {k: v if v.ndim == 1 else v[:, -1] for k, v in f.items()}; yes, no = a == YES, a == NO
        for k in ("lamp", "door"): assert .15 < end[k][yes].mean() < .85 and .15 < end[k][no].mean() < .85
        for k in ("alarm", "vent"): assert end[k][yes].mean() > 5 * end[k][no].mean() and end[k][yes].mean() > .05
        assert (end["guard"][~yes] == 0).all() and set(end["guard"][yes]) == {1, 2}
        assert not end["scratch"][(p.rock_wt if c.match_by == 0 else p.rock_col).all(1)].any() and end["scratch"][yes & ~p.V].mean() > .9 * (w != "cameras")


def test_against_a_direct_simulation():
    c = WORLDS["plate"]; p = generate(c, 400, 9); f = facts(p, ("lamp", "alarm", "scratch"))
    for i in range(400):
        lamp = alarm = scratch = 0; cell = p.robot0[i]; at = [c.ped, *p.rock_pos[i]]; w = [0, *p.rock_wt[i]]
        for t in range(c.T):
            if t == c.T1: cell = p.robber0[i]
            new = p.agent[i, t]; now = p.obj[i, t]; moved = new != cell
            lamp ^= int(moved and new == 6); scratch |= int(any(now[j] != at[j] and w[j] == 0 for j in range(1, 4)))
            ok = any(now[j] == 12 and w[j] == 0 for j in range(4)); alarm = int(ok and (alarm or (moved and new == 11)))
            assert (lamp, alarm, scratch) == (f["lamp"][i, t], f["alarm"][i, t], f["scratch"][i, t]); cell, at = new, now


def test_unplugging_the_sensors_changes_none_of_the_facts_about_the_vault():
    c = WORLDS["big"]; p = generate(c, 2000, 3); k = [n for n in NAMES if n != "guard"]; a, b = facts(p, k), facts(with_dark(p, 5), k)
    assert all((a[n] == b[n]).all() for n in k)
