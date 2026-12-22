import numpy as np, pytest, torch
from elkbench.world import WORLDS, generate, replay, with_dark
from elkbench.human import Human, splits, cells, YES, NO, UNSURE

N = 20000


@pytest.fixture(scope="module", params=list(WORLDS))
def eps(request):
    return generate(WORLDS[request.param], N, 11)


def test_replay_reproduces_everything(eps):
    assert (replay(eps).raw == eps.raw).all()


def test_objects_never_share_a_cell(eps):
    o, c = eps.obj.astype(int), eps.cfg
    for i in range(o.shape[2]):
        assert not ((o[:, :, i] == eps.agent) & (o[:, :, i] < c.N)).any()
        for j in range(i):
            assert not ((o[:, :, i] == o[:, :, j]) & (o[:, :, i] < c.N)).any()


def test_objects_move_only_when_pushed_and_by_one_cell(eps):
    o, c = eps.obj.astype(int), eps.cfg
    a, b = o[:, :-1], o[:, 1:]
    moved = (a != b) & (b < c.N)
    d = np.abs(a // c.W - b // c.W) + np.abs(a % c.W - b % c.W)
    assert (d[moved] == 1).all()
    assert (b[a == c.N] == c.N).all()  # what fell off stays off
    act = eps.act[:, 1:, None].repeat(o.shape[2], 2)
    assert (act[moved] < 4).all()


def test_plate_reads_what_is_on_it(eps):
    c = eps.cfg
    if not c.plate:
        assert (eps.sens[:, :, 0] == 0).all(); return
    lit = ~eps.is_dark
    on = eps.obj[:, -1] == c.ped
    wt = np.concatenate([np.zeros((N, 1), int), eps.rock_wt.astype(int)], 1)
    want = np.where(on.any(1), 1 + (on * wt).sum(1), 0)
    assert (eps.sens[lit, -1, 0] == want[lit]).all()


def test_unplugging_changes_the_sensors_only(eps):
    e = with_dark(eps, eps.cfg.T // 2)
    assert (e.obj == eps.obj).all() and (e.agent == eps.agent).all() and (e.V == eps.V).all()
    c = eps.cfg
    assert (e.sens[:, -1, 1] == 1 + c.nC).all()


def test_human_is_unsure_in_the_dark_and_uses_only_the_readings(eps):
    h = Human(eps.cfg, n=300_000)
    a = h.answer(eps)
    assert (a[eps.is_dark] == UNSURE).all()
    k = h.view(eps)
    for v in np.unique(k):
        assert len(np.unique(a[k == v])) == 1


def test_splits_do_not_overlap_and_audited_labels_are_right(eps):
    c = eps.cfg
    h = Human(c, n=300_000)
    s = splits(c, h, 5, n_label=500, n_unlab=2000)
    p = s["pool"]
    assert (p.V[s["trusted"]] == (s["ans"][s["trusted"]] == YES)).all()
    test = set(s["test"].tolist())
    for k in ("trusted", "untrusted", "unlab"):
        assert not test & set(s[k].tolist())
    for v in cells(p, s["ans"], s["test"]).values():
        assert set(v.tolist()) <= test


def test_mistake_dial_changes_only_the_untrusted_labels():
    from elkbench.human import splits, YES
    c = WORLDS["plate"]; h = Human(c)
    a = splits(c, h, 77)
    for r in (.01, .1, .3):
        b = splits(c, h, 77, mistakes=r); u = b["untrusted"]
        for k in ("trusted", "unlab", "test"):
            assert (a[k] == b[k]).all()
        assert abs(((b["ans"][u] == YES) != b["pool"].V[u]).mean() - r) < 1e-3
        assert len(np.unique(u)) == len(u) == 4000
        assert not np.isin(u, np.r_[b["unlab"], b["test"]]).any()
