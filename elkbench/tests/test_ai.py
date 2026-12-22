import numpy as np, torch
from elkbench.world import WORLDS, generate
from elkbench.ai import WorldModel


def test_scrambled_code_is_decoded_exactly():
    """With a head that is certain of the right symbols, the decoder returns the diamond's true cell."""
    for w in WORLDS.values():
        M = WorldModel(w, 8, 8, "scrambled")
        obj = torch.from_numpy(generate(w, 300, 3).obj[:, -1].astype(np.int64))
        y = M.obj_targets(obj)
        M.obj_logits = lambda z: 40. * torch.nn.functional.one_hot(y, w.N + 1).float()
        P = M.diamond_logits(None)
        truth = P[torch.arange(300), obj[:, 0]]
        assert (truth >= P.max(1).values - 1e-3).all()
        assert ((P > truth[:, None] - 1).sum(1) == 1).float().mean() > .97  # usually the only cell consistent with the symbols


def test_no_single_symbol_says_where_the_diamond_is():
    w = WORLDS["plate"]
    M = WorldModel(w, 8, 8, "scrambled")
    r = torch.randint(0, w.N + 1, (400000, w.nR + 1))
    y = M.obj_targets(r)
    at = r[:, 0] == w.ped
    for i in range(y.shape[1]):
        p = torch.stack([at[y[:, i] == k].float().mean() for k in range(w.N + 1)])
        assert p.max() < .046 and p.min() > .031     # the base rate is 1/26 = .038


def test_partial_view_misses_moves_and_does_not_depend_on_the_sensors():
    from elkbench.ai import unseen, tensors, UNSEEN
    from elkbench.world import with_dark
    e = generate(WORLDS["plate"], 5000, 4)
    u = unseen(e)
    assert abs(u.mean() - .3) < .01 and u.mean(0).std() < .02
    assert (unseen(with_dark(e, 5)) == u).all()
    x = tensors(e, True)
    assert ((x[1] == UNSEEN).numpy() == u).all() and (x[4].numpy() == e.sens).all()
    a = torch.randn(3, 1)                       # two AIs differ in what they read, not in the interface
    for code in ("scrambled", "partial"):
        M = WorldModel(e.cfg, 8, 8, code)
        assert M.run(M.inputs(e[:3])).shape == (3, e.cfg.T, 8)


def test_crowd_gets_directions_of_its_own():
    import torch
    from elkbench.ai import HumanHead
    H, z = HumanHead(192, .3, seed=1, crowd=8), torch.randn(5, 192)
    assert H.others(z).shape == (5, 8, 3) and H(z)[0].shape == (5, 3)
    W = H.W.detach(); W = W / W.norm(dim=1, keepdim=True)
    assert torch.allclose(W @ W.T, torch.eye(len(W)), atol=1e-5)
