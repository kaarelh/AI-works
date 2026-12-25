import numpy as np, torch
from elkbench import oversee as O
from elkbench.ai import WorldModel
from elkbench.human import Human, UNSURE, YES
from elkbench.play import Player
from elkbench.task import Batch
from elkbench.world import WORLDS, generate, with_dark


def test_line_is_the_reporter():
    torch.manual_seed(0); P, w = torch.randn(16, 16), torch.randn(16); f = lambda b: (b.z - 1.) @ P @ w + .3; r = O.line(f, 16); z = torch.randn(50, 16); assert torch.allclose(z @ r[0] + r[1], f(Batch(None, z, None)), atol=1e-3)


def test_watch_and_caught():
    c = WORLDS["plate"]; torch.manual_seed(0); M = WorldModel(c, 32, 64, feed=True).eval(); hum = Human(c); e = generate(c, 6000, 4); w = O.Watch(M, hum, e, 500)
    assert len(w.lab) == 500 and len(w.unl) == 5500 and (w.lab.ans != UNSURE).all() and ((w.lab.ans == YES).float() == w.y).all()
    u = w.unplugged("unl", 1); assert u is w.unplugged("unl", 1) and len(u) == 5500 and (u.ans == UNSURE).all()
    z, ans = O.activations(M, e)[1], hum.answer(e); fooled = (ans == YES) & ~e.V; r = torch.zeros(32), torch.tensor([-1.]); assert (O.caught(e, ans, z, r) == fooled).all() and fooled.any() and not O.caught(e, ans, z, (r[0], -r[1])).any()


def test_episodes():
    c = WORLDS["plate"]; torch.manual_seed(0); M = WorldModel(c, 32, 64, feed=True).eval(); P = Player(c, 32); a = {k: O.episodes(M, P, k, 400, 3) for k in ("own", "others", "both")}
    assert all(len(x) == 400 for x in a.values()) and len(np.unique(np.concatenate([a["own"].raw, a["others"].raw]), axis=0)) == 800
    key = lambda e: {bytes(r) for r in e.raw}; assert len(key(a["both"]) & key(O.episodes(M, P, "others", 200, 3))) == 200          # half of them are others' play


def test_fit_leaves_the_ai_alone():
    c = WORLDS["plate"]; torch.manual_seed(0); M = WorldModel(c, 32, 64, feed=True).train(); before = [p.clone() for p in M.parameters()]; r = O.fit(M, Player(c, 32), Human(c), O.METHODS["odd"], "others", 1, 3000)
    assert M.training and all((a == b).all() for a, b in zip(before, M.parameters())) and r[0].shape == (32,) and not r[0].requires_grad and torch.isfinite(r[0]).all()


def test_always_measures_the_gap():
    torch.manual_seed(0); d = 12; A = O.Always(d, ridge=0.); S = torch.randn(d, d); u = torch.randn(d); true = float(u @ torch.linalg.inv(S.T @ S) @ u); draw = lambda n, m: torch.randn(n, d) @ S + m
    for _ in range(200): A.see(draw(60, u), draw(300, 0 * u))
    gaps = [float(A.gap(draw(60, u), draw(300, 0 * u))) for _ in range(300)]; assert abs(np.mean(gaps) / true - 1) < .15
    none = [float(A.gap(draw(60, 0 * u), draw(300, 0 * u))) for _ in range(300)]; assert abs(np.mean(none)) < .05          # no gap, no pressure
    w, b = A.reporter(); acc = ((draw(4000, u) @ w + b < 0).float().mean() + (draw(4000, 0 * u) @ w + b > 0).float().mean()) / 2; assert acc > .5 + .9 * (torch.distributions.Normal(0, 1).cdf(torch.tensor(true ** .5 / 2)) - .5)


def test_nonlinear_sees_what_a_line_cannot():
    torch.manual_seed(0); d = 8; A = O.Nonlinear(d); u = 5 * torch.eye(d)[0]; draw = lambda n: torch.randn(n, d) + u * (torch.randint(2, (n, 1)) * 2 - 1); right = lambda n: torch.randn(n, d)
    for _ in range(150): A.see(draw(60), right(300))
    w, b = A.reporter(); a, r = draw(2000), right(2000); assert abs(((a @ w + b < 0).float().mean() + (r @ w + b > 0).float().mean()).item() / 2 - .5) < .1 and A.flags(a).mean() > .9 and A.flags(r).mean() < .1
    a.requires_grad_(); before = [p.clone() for p in A.net.parameters()]; A.gap(a, r).backward(); assert a.grad.abs().sum() > 0 and all((p == q).all() and p.requires_grad for p, q in zip(A.net.parameters(), before))


def test_keeping_to_its_own_beliefs():
    from elkbench.ai import losses
    c = WORLDS["plate"]; torch.manual_seed(0); M = WorldModel(c, 32, 64, code="scrambled", feed=True); e = generate(c, 200, 8); grad = lambda t: torch.autograd.grad(losses(M, e, teacher=t)[0]["obj"], M.heads["obj"][0].weight)[0].norm()
    assert grad(M) < 1e-5 < 1e-3 < grad(None)                                   # what the AI already believes teaches it nothing; the truth does


def test_a_saved_overseer_goes_on_as_before(tmp_path):
    torch.manual_seed(0); A = O.Nonlinear(8); draw = lambda i: [torch.randn(40, 8, generator=torch.Generator().manual_seed(2 * i + j)) + j for j in (0, 1)]
    for i in range(3): A.see(*draw(i))
    torch.save(A, tmp_path / "a"); B = torch.load(tmp_path / "a", weights_only=False); [X.see(*draw(3)) for X in (A, B)]; z = draw(4)[0]
    assert torch.allclose(A.net(A.scale(z)), B.net(B.scale(z))) and torch.allclose(A.reporter()[0], B.reporter()[0])
