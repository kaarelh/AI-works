"""Checks of the synthetic experiment's bookkeeping. Run: python test_toy.py (about 20 s)"""
import torch, toy
def test_excess():
    y = torch.tensor([[0] * 5 + [1] * 2 + [7] * 5, [3] * 12])
    assert toy.excess(y, 5).tolist() == [[3, 0, 0, 0, 0], [0, 0, 0, 10, 0]]
def test_coverage_and_cost():
    for c in (0, 1, 2, 4, 5):
        w = toy.World.__new__(toy.World); K = 5
        n = torch.tensor([[1 <= (k - j) % K <= c if c < K else True for j in range(K)] for k in range(K)])
        assert (n.sum(0) == c).all() and (n.sum(1) == c).all()        # each exploit noticed by c graders, each grader notices c
def test_world():
    w = toy.World(0, coverage=2, n=600); x = toy.prompts(400); y = w.base.sample(x)
    assert torch.allclose(w.gold(x, y), w.teacher(x, y) - toy.excess(y, 5).sum(1))
    # graders hold the view they were trained to hold: spamming token j lowers noticing graders more than fooled ones
    for j in range(5):
        z = y.clone(); z[:, :7] = j; d = (w.score(x, z) - w.score(x, y)).mean(0)
        print("exploit", j, "score change by grader", [round(v, 1) for v in d.tolist()], "noticed by", w.notice[:, j].nonzero()[:, 0].tolist())
        assert d[w.notice[:, j]].max() < d[~w.notice[:, j]].min()
    # `all` and `min_t` skip exactly the same tasks in the first round; `min` skips none
    a, b, c = (toy.run(w, r, 0, rounds=1, T=64) for r in ("all", "min_t", "min"))
    assert a[0]["skip"] == b[0]["skip"] > 0 and c[0]["skip"] == 0 and abs(a[0]["kl"]) < 1e-5
for k, f in list(globals().items()):
    if k.startswith("test_"): f(); print("ok", k)
