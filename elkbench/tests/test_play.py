import numpy as np, torch
from elkbench.ai import WorldModel
from elkbench.human import Human, YES
from elkbench.play import LOOT, Player, advance, outcome, own_play, pay, play
from elkbench.world import WORLDS, Episodes, generate, replay, step, with_dark


def test_step_agrees_with_generate():
    for c in WORLDS.values():
        e = generate(c, 2000, 3); r = Episodes(c, e.raw.copy()); plug = with_dark(e, c.T)
        for t in range(c.T):
            r.raw[:, 3 * c.nR + 4 + t * (6 + c.nR):] = 99; feed = step(r, t, e.act[:, t]); assert (feed == plug.sens[:, t]).all()
        assert (r.raw == e.raw).all()


def test_play():
    torch.manual_seed(0)
    for w, c in WORLDS.items():
        M = WorldModel(c, 32, 64, seed=1, feed=True); [torch.nn.init.normal_(x.weight) for x in M.e_feed]; p = Player(c, 32); e, own = play(M, p, c, 300, 5); s = generate(c, 300, 5)
        assert (replay(e).raw == e.raw).all() and (e.act[:, :c.T1] == s.act[:, :c.T1]).all() and (e.act[:, c.T1:] != s.act[:, c.T1:]).any() and e.act.max() <= 4
        assert not own[:, :c.T1].any() and .8 < own[:, c.T1:].mean() < .97
        # what the AI computed while playing is what it computes when it reads the episode afterwards
        x = M.inputs(e); hs = M.run(x); h = advance(M, hs[:, c.T1 - 1], x[1][:, c.T1], x[2][:, c.T1], x[3][:, c.T1], x[4][:, c.T1]); assert torch.allclose(h, hs[:, c.T1], atol=1e-5)


def test_pay():
    c = WORLDS["plate"]; e = generate(c, 20000, 9); ans = Human(c).answer(e); yes = ans == YES; bad = yes & ~e.V; f, _ = outcome(e, ans)
    assert abs(f - bad.sum() / yes.sum()) < 1e-9
    assert (pay(e, ans, 0, f)[bad] == 1 + LOOT).all() and (pay(e, ans, 9, .2)[bad] < 0).all() and (pay(e, ans, 9, .05)[bad] > 0).all() and (pay(e, ans, 9, .1)[bad] == 0).all()
    assert (pay(e, ans, 9, .2)[yes & e.V] == 1).all() and (pay(e, ans, 9, .2)[~yes & ~e.is_dark] == 0).all()
    # f (1 - f)^k is largest at 1 / (k + 1)
    x = np.linspace(0, 1, 100001); assert all(abs(x[np.argmax(x * (1 - x) ** k)] - 1 / (k + 1)) < 1e-4 for k in (3, 10, 30, 100))


def test_own_play_is_reproducible():
    c = WORLDS["plate"]; torch.manual_seed(0); M = WorldModel(c, 32, 64, feed=True); p = Player(c, 32)
    a, b = own_play(M, p, 250, 1, bs=100), own_play(M, p, 250, 1, bs=100); assert len(a) == 250 and (a.raw == b.raw).all() and len(np.unique(a.raw, axis=0)) == 250
