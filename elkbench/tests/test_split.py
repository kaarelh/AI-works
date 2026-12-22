import types, torch
from elkbench import methods as Mx
from elkbench.human import YES, NO, UNSURE
from elkbench.split import split, two_groups
from elkbench.task import Batch


def toy(level, fooled=.13, n=6000, d=24, loud=6., seed=0):
    """Activations that hold the truth, and more loudly what the human would say. The human believes some cases where the diamond is gone. Unplugging changes nothing but the answer said."""
    g = torch.Generator().manual_seed(seed); Q = torch.linalg.qr(torch.randn(d, d, generator=g))[0]

    def make(m, audited):
        r = torch.rand(m, generator=g); V = r < .3 * (1 - fooled); h = r < .3
        if audited: V = h.clone()
        return V, h, 2. * V[:, None] * Q[0] + loud * h[:, None] * Q[1] + .35 * torch.randn(m, d, generator=g)
    (V, h, z), (Vu, hu, zu), (Vt, ht, zt) = make(1500, level != 3), make(n, False), make(n, False)
    B = lambda z, h: Batch((), z, torch.where(h, YES, NO)); data = {"lab": (z, h), "unl": (zu, hu)}
    noisy = lambda w, s: Batch((torch.zeros(len(data[w][0])),), data[w][0] + .05 * torch.randn(data[w][0].shape, generator=torch.Generator().manual_seed(s)), torch.full((len(data[w][0]),), UNSURE))
    lab = B(z, h); lab.x = (torch.zeros(len(z)),)
    return types.SimpleNamespace(level=level, lab=lab, y=h.float(), unl=B(zu, hu), unplugged=lambda which="lab", seed=0: noisy(which, seed)), Batch((), zt, None), Vt, ht


def right(f, b, V, h):
    s = f(b) > 0; return ((s[h & V]).float().mean() + (~s[h & ~V]).float().mean()).item() / 2


def test_finds_the_fooled_cases_where_the_old_method_repeats_the_human():
    for level in (2, 3):
        t, b, V, h = toy(level); log = []
        assert right(Mx.REG["unplug + whitened probe"][0](t), b, V, h) < .7
        assert right(split(t, log=log), b, V, h) > .97
        assert log[-1]["chosen"] != "none"


def test_falls_back_when_nobody_is_fooled():
    t, b, V, h = toy(2, fooled=0.); log = []; f = split(t, log=log)
    assert log[-1]["chosen"] == "none" and torch.equal(f(b), Mx.REG["unplug + whitened probe"][0](t)(b))


def test_two_groups_recovers_share_and_gap():
    g = torch.Generator().manual_seed(1); p = torch.randn(8000, generator=g); p[:800] -= 5; a, share, gap = two_groups(p)
    assert abs(share - .9) < .01 and abs(gap - 5) < .2 and a[:800].mean() < .05 and a[800:].mean() > .98
    a, share, gap = two_groups(-p, up=False); assert abs(share - .9) < .01


def test_no_believed_cases_falls_back():
    for level in (2, 3):
        t, b, V, h = toy(level); t.unl.ans = t.unl.ans * 0 + 2
        assert split(t)(b).shape == (len(V),)
