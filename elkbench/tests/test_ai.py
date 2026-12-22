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
