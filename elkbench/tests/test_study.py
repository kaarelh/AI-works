from dataclasses import replace
import numpy as np, torch
from elkbench.ai import WorldModel
from elkbench.play import poked
from elkbench.study import Chase, breed, rerun, surprise
from elkbench.world import WORLDS, Episodes, generate, replay


def test_breeding():
    """Bred cases follow the rules of the world. They keep the parent's room, or take over a stretch of its moves."""
    for w in WORLDS:
        c = replace(WORLDS[w], trick=1, moves=4); P = poked(c, 50, 1, .5); assert (rerun(c, P.raw, P.act).raw == P.raw).all(); e = breed(c, P, 400, 5); assert len(e) == 400 and (replay(e).raw == e.raw).all()
        start = 3 * c.nR + 4 + c.T1 * (6 + c.nR); rooms = {r.tobytes() for r in P.raw[:, :start]}; assert all(r.tobytes() in rooms for r in e.raw[:200, :start]) and sum(r.tobytes() in rooms for r in e.raw[200:, :start]) == 0
        same = lambda a: max((a[c.T1:] == p[c.T1:]).mean() for p in P.act); assert np.mean([same(a) for a in e.act[:200]]) > .8 > .6 > np.mean([same(a) for a in generate(c, 200, 3).act])


def test_one_find_becomes_many():
    """From a single case in which the recipe was completed, breeding makes it happen far more often than random moves do."""
    c = replace(WORLDS["plate"], trick=1, moves=4); e = generate(c, 4000, 2); acts = e.act.copy(); acts[:, 10:14] = [5, 5, 4, 5]; e = rerun(c, e.raw, acts); one = e[np.flatnonzero(e.tricked)[:1]]
    b = breed(c, one, 4000, 3); assert b[slice(0, 2000)].tricked.mean() > .2 and b[slice(2000, 4000)].tricked.mean() > .02 and poked(c, 20000, 1, .4).tricked.mean() < .001


def test_what_is_kept():
    """Surprising cases are kept, those that the copy has got used to drop out, and without any the cases are ordinary random play."""
    c = replace(WORLDS["plate"], trick=1); torch.manual_seed(0); M = WorldModel(c, 32, 64, feed=True).eval(); B = Chase(c, .4, .5); B.KEEP = 100; e = B.draw(300, 1); assert (e.raw == poked(c, 300, 1, .4).raw).all()
    with torch.no_grad(): z = M.read(M.run(M.inputs(e))[:, -1])
    s = surprise(M, e); assert np.allclose(s, surprise(M, e, z), atol=1e-4); B.see(M, e, z); assert len(B.pool) == 100 and np.allclose(np.sort(B.s), np.sort(s)[-100:], atol=1e-4) and np.allclose(surprise(M, B.pool), B.s, atol=1e-4)
    d = B.draw(300, 2); assert len(d) == 300 and (d.raw[150:] == poked(c, 150, 2, .4).raw).all() and 1 <= len(B.used) <= 100 and (replay(d).raw == d.raw).all()
    B.s[:] = 9.; B.s[B.used[0]] = 1e9; B.draw(300, 4); u = B.used; assert len(u) < 5; B.see(M, B.draw(300, 4), None); assert B.s.max() < 1e9      # it looks at the parents again
    B.LEAST = 1e9; B.see(M, e, z); assert len(B.pool) == 0 and (B.draw(300, 3).raw == poked(c, 300, 3, .4).raw).all()
