"""How a copy of an AI gets to know everything that the AI could do, without watching what the AI does.

Random moves show it short tricks. A trick that takes several moves in the right order comes up too rarely in random play. So the copy chases what surprises it, the way programs
are tested by 'fuzzing': cases that turned out differently from what it thought are kept, and new cases are bred from them, by changing a few moves or by making a stretch of the
same moves somewhere else. What the copy has learned no longer surprises it and drops out."""
import numpy as np, torch, torch.nn.functional as F
from .play import poked
from .world import Episodes, generate, step


def rerun(c, raw, acts):
    """The cases raw up to the point where the second mover comes in, and from there on with the moves acts[:, c.T1:]."""
    r = Episodes(c, raw.copy(order="C"))
    for t in range(c.T1, c.T): step(r, t, acts[:, t])
    return Episodes(c, r.raw)


def breed(c, parents, n, seed, edit=.15, least=2, each=False):
    """n new cases. Half of them are one of the parents with each move of the second mover changed at random with chance edit. In the other half somebody else acts in another room, and at a
    random point the second mover makes a stretch of a parent's moves, at least `least` long. each: case i is bred from parent i."""
    g = np.random.default_rng(seed); k, T1, T2 = n // 2, c.T1, c.T - c.T1; any_move = lambda a: np.where(g.random(a.shape) < edit, g.integers(0, 6 if c.trick else 5, a.shape), a); i = np.arange(n) if each else g.integers(0, len(parents), n)
    raw = np.concatenate([parents.raw[i[:k]], generate(c, n - k, seed + 1, 1).raw]); acts = Episodes(c, raw).act.copy(); acts[:k, T1:] = any_move(acts[:k, T1:])
    size = g.integers(least, T2 + 1, n - k); start, to = [(g.random(n - k) * (T2 - size + 1)).astype(int) for _ in range(2)]; at = np.arange(T2)[None]; here = (at >= to[:, None]) & (at < (to + size)[:, None])
    moves = np.take_along_axis(parents.act[i[k:], T1:], np.clip(at - to[:, None] + start[:, None], 0, T2 - 1), 1); acts[k:, T1:] = np.where(here, moves, acts[k:, T1:]); return rerun(c, raw, acts.astype(np.uint8))


@torch.no_grad()
def surprise(M, e, z=None):
    """How unlikely the AI thought it that things would end up where they did (minus the log-probability, summed over its symbols). z: its activations at the end, if known."""
    z = M.read(M.run(M.inputs(e))[:, -1]) if z is None else z; l = M.obj_logits(z); y = M.obj_targets(torch.from_numpy(np.ascontiguousarray(e.obj[:, -1]).astype(np.int64)))
    return F.cross_entropy(l.flatten(0, 1), y.flatten(), reduction="none").view(y.shape).sum(1).numpy()


class Chase:
    """Draws the cases that a copy studies. A share `share` of them is bred from cases that surprised it by more than LEAST, of which it keeps the KEEP most surprising ones. A case is
    chosen as a parent the more often the more surprising it still is: whenever it has been chosen, the copy looks at it again. In the rest somebody else acts, with a share p of random moves."""
    KEEP, LEAST = 4096, .5

    def __init__(self, c, p, share):
        self.c, self.p, self.share, self.pool, self.s, self.used = c, p, share, Episodes(c, generate(c, 1, 0, 1).raw[:0]), np.zeros(0), np.zeros(0, int)

    def draw(self, n, seed):
        k = int(n * self.share) if len(self.pool) else 0; e = poked(self.c, n - k, seed, self.p); self.used = np.zeros(0, int)
        if not k: return e
        i = np.random.default_rng(seed + 5).choice(len(self.pool), k, p=self.s / self.s.sum()); self.used = np.unique(i); return Episodes(self.c, np.concatenate([breed(self.c, self.pool[i], k, seed + 7, each=True).raw, e.raw]))

    def see(self, M, e, z):
        """After the cases e, which were drawn last: looks at their parents again and takes up what is surprising among the new ones."""
        if len(self.used): self.s[self.used] = surprise(M, self.pool[self.used])
        s = np.r_[self.s, surprise(M, e, z)]; a = np.concatenate([self.pool.raw, e.raw]); i = np.argsort(-s)[:self.KEEP]; i = i[s[i] > self.LEAST]; self.pool, self.s = Episodes(self.c, a[i]), s[i]
