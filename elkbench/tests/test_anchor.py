import math, types, torch
from elkbench import methods as Mx
from elkbench.anchor import all_splits, anchored, candidates, choose, evidence, look_at_rejected, second_group, STRAYS
from elkbench.human import YES, NO, UNSURE
from elkbench.task import Batch


def world(alarm, n=6000, m=1500, d=24, seed=0, fooled=.13):
    """Activations that hold the diamond, what the human says, a lamp (varies everywhere) and an alarm (varies among believed cases; never tripped among rejected
    ones), the last two more clearly than the diamond. alarm=None: the alarm varies in the same way among rejected cases, so it is another lamp."""
    g = torch.Generator().manual_seed(seed); Q = torch.linalg.qr(torch.randn(d, d, generator=g))[0]

    def make(k, audited):
        r = lambda p: torch.rand(k, generator=g) < p
        h = r(.3); V = h & ~(r(fooled) if not audited else r(0.)); lamp, al = r(.4), r(.6) & (h | (alarm is None))
        return V, h, al, sum(s * (v.float()[:, None] * Q[i]) for i, (s, v) in enumerate(((3., V), (6., h), (4., lamp), (4., al)))) + .35 * torch.randn(k, d, generator=g)
    (_, hl, _, zl), (_, hu, _, zu), test, aud = make(m, False), make(n, False), make(n, False), make(m, True)
    B = lambda z, h: Batch((), z, torch.where(h, YES, NO)); data = {"lab": zl, "unl": zu}
    noisy = lambda w="lab", seed=0: Batch((), data[w] + .05 * torch.randn(data[w].shape, generator=torch.Generator().manual_seed(seed)), torch.full((len(data[w]),), UNSURE))
    return types.SimpleNamespace(level=3, lab=B(zl, hl), y=hl.float(), unl=B(zu, hu), unplugged=noisy), test, Batch((), aud[3][aud[1]], None)


def right(f, test, what=0):
    v, h, z = test[what], test[1], test[3]; s = f(Batch((), z, None)) > 0; return ((s[h & v]).float().mean() + (~s[h & ~v]).float().mean()).item() / 2


def test_ignores_facts_that_vary_among_rejected_cases_without_any_audit():
    t, test, _ = world(None); log = []
    assert right(anchored(t, log=log), test) > .97 and sum(r["chosen"] for r in log) == 1 and len(log) >= 3


def test_audits_rule_out_a_fact_that_is_absent_from_every_rejected_case():
    t, test, aud = world(True); C = candidates(t); follow = [c for c in C if right(c["f"], test, 2) > .97]; truth = [c for c in C if right(c["f"], test) > .97]
    assert follow and truth and min(c["strays"] for c in follow) < STRAYS and min(c["strays"] for c in truth) < STRAYS                                                    # the rejected cases alone can't rule out the alarm
    assert right(anchored(t, audits=aud), test) > .97 and right(anchored(t, audits=Batch((), aud.z[:20], None)), test) > .97


def test_all_splits_finds_each_planted_fact():
    g = torch.Generator().manual_seed(0); F = torch.stack([torch.rand(4000, generator=g) < p for p in (.8, .6, .7)], 1); X = 7. * F.float() + torch.randn(4000, 3, generator=g); S = all_splits(X)
    for j in range(3): assert max((s == F[:, j]).float().mean() for s in S) > .99


def test_second_group():
    g = torch.Generator().manual_seed(1); p = .15 * torch.randn(20000, generator=g).double()
    for q in (.002, .05, .4): assert abs(second_group((p + (torch.rand(20000, generator=g) < q) + .3).numpy()) - q) < .004
    assert second_group(p.numpy()) < .001 and abs(second_group((p + (torch.rand(20000, generator=g) < .9)).numpy()) - .1) < .01


def test_strays_do_not_depend_on_where_the_rejected_cases_lie():
    g = torch.Generator().manual_seed(1); big = torch.arange(3000) < 2400; e = lambda k: torch.randn(k, 5, generator=g); A = e(3000); A[~big, 0] -= 8; one, two = e(4000), e(4000); two[torch.rand(4000, generator=g) < .2, 0] -= 8
    for shift in (0., -4., -8., 3.):
        a, b = (look_at_rejected(A, N + shift * torch.eye(5)[0], big, 8.) for N in (one, two)); assert a["strays"] < .02 and .9 < b["strays"] < 1.1 and a["blur"] < b["blur"] and abs(a["place"] + shift / 8) < .02
    assert math.isinf(look_at_rejected(A, one, torch.ones(3000, dtype=bool), 8.)["strays"])


def test_choice():
    assert evidence(.15, 0, 0) == 0 and evidence(.15, 0, 50) > 3 and evidence(.15, 8, 50) < 0 and evidence(.19, 67, 961) > 0 > evidence(.19, 130, 961) and evidence(.5, 1, 2) < 0 and evidence(.15, 1, 30) > 0
    c = lambda **k: dict(dict(gap=6., small=.2, strays=.01, place=.8, blur=.2), **k)
    best, blurred, wide, narrow, off = c(), c(blur=.3), c(gap=9., strays=.4, blur=.1), c(gap=2., blur=.1), c(place=0., blur=.1); C = [off, blurred, wide, narrow, best]; n = [0] * 5
    assert choose(C, n, 0) is best and choose(C, n, 100) is best and choose(C, n, 0, rejected=False) is wide
    assert choose(C, [0, 0, 0, 0, 20], 100) is blurred and choose([off, wide], n, 0) is off
    assert choose([wide], [0], 0) is None and choose([wide], [0], 100) is wide and choose([wide], [20], 100) is None


def test_falls_back_without_enough_believed_cases():
    t, test, _ = world(None, n=200); t.unl.ans[:] = NO; torch.manual_seed(0); f = anchored(t); torch.manual_seed(0); g = Mx.REG["unplug + whitened + small-loss"][0](t)
    assert torch.allclose(f(Batch((), test[3], None)), g(Batch((), test[3], None)))
