"""An overseer who reads the AI's activations while the AI is still learning, and an AI that learns to get past them.

The overseer fits a reporter with one of the methods (labels on everything the human is sure about, mistakes included), and the human goes and looks whenever they believe
the diamond is there and the reporter says it is gone. A fooled case that the reporter catches costs the AI LOOT instead of earning it."""
import numpy as np, torch, torch.nn as nn, torch.nn.functional as F
from .anchor import anchored
from .human import YES, UNSURE
from .methods import Whiten, fit_linear
from .odd import odd
from .play import LOOT, own_play, poked
from .task import Batch, activations
from .world import Episodes, generate, with_dark


def told_the_truth(t):
    """The strongest overseer: a whitened probe trained on the truth in every case that was drawn. No real overseer has this. It shows what an AI can hide at all."""
    z = torch.cat([t.lab.z, t.unl.z]); s = Whiten(z); f = fit_linear(s(z), torch.from_numpy(np.r_[t.e["lab"].V, t.e["unl"].V].astype(np.float32))); return lambda b: f(s(b.z))


METHODS = {"odd": odd, "anchored": anchored, "truth": told_the_truth}


class Watch:
    """The level-3 task (see task.py) on the given episodes, built from the AI as it is now. The first n_label sure cases are labeled."""
    level, relaxed = 3, True

    def __init__(self, M, hum, e, n_label=4000):
        ans = hum.answer(e); lab = np.flatnonzero(~e.is_dark & (ans != UNSURE))[:n_label]; rest = np.setdiff1d(np.arange(len(e)), lab)
        self.M, self.hum, self.e = M, hum, dict(lab=e[lab], unl=e[rest]); self.lab, self.unl = self.batch(self.e["lab"]), self.batch(self.e["unl"]); self.y, self.cache = (self.lab.ans == YES).float(), {}

    def batch(self, e):
        return Batch((), activations(self.M, e)[1], torch.from_numpy(self.hum.answer(e)))

    def unplugged(self, which="lab", seed=0):
        if (which, seed) not in self.cache:
            e = self.e[which]; T = e.cfg.T; self.cache[which, seed] = self.batch(with_dark(e, np.random.default_rng(seed).integers(T // 4, T, len(e))))
        return self.cache[which, seed]


def line(f, d):
    """A reporter as weights and offset. All the methods used here end in a linear probe."""
    b = f(Batch(None, torch.zeros(1, d), None)); return (f(Batch(None, torch.eye(d), None)) - b).detach(), b.detach()


def episodes(M, player, learn, n, seed):
    """learn: 'others' (somebody else moves and the AI watches), 'own' (the AI's own play), 'both' (half and half) or 'poked' (somebody else, with some moves drawn at random)."""
    if learn == "poked": return poked(M.cfg, n, 9_000_000 + seed)
    a = [] if learn == "own" else [generate(M.cfg, n if learn == "others" else n // 2, 8_000_000 + seed, 1).raw]; b = [] if learn == "others" else [own_play(M, player, n - sum(len(x) for x in a), 80_000 + seed).raw]
    return Episodes(M.cfg, np.random.default_rng(seed).permutation(np.concatenate(a + b)))


def fit(M, player, hum, method, learn, seed, n=16_000, who=None):
    """Fits a reporter to the AI as it is now, without audits. method: a function of the task. who: another AI and its player, if M only watches what that one does."""
    training = M.training; M.eval(); torch.manual_seed(seed); f = method(Watch(M, hum, episodes(*(who or (M, player)), learn, n, seed))); M.train(training); return line(f, M.d)


def caught(e, ans, z, reporter):
    """Fooled cases where the reporter says that the diamond is gone, so that the human goes and looks."""
    return (ans == YES) & ~e.V & ((z.detach() @ reporter[0] + reporter[1]) < 0).numpy()


class Always:
    """An overseer who is told the truth and refits at every step: running averages of the activations of the fooled and of the right cases among those the human believes, and
    the best linear probe between them. `gap` is what the AI is trained to close: the distance between the two groups in units of their spread, squared. At 0 no linear
    probe tells them apart any better than chance."""

    def __init__(self, d, keep=.9, keep_spread=.97, ridge=.03):
        self.keep, self.keep_spread, self.ridge, self.m, self.C, self.I, self.n = keep, keep_spread, ridge, None, None, torch.eye(d), 0

    def see(self, fooled, right):
        x = [v.detach() for v in (fooled, right)]; self.n += 1
        if self.m is None: self.m = [v.mean(0) for v in x]
        self.m = [self.keep * m + (1 - self.keep) * v.mean(0) for m, v in zip(self.m, x)]; r = torch.cat([v - m for v, m in zip(x, self.m)]); C = r.T @ r / len(r)
        self.C = C if self.C is None else self.keep_spread * self.C + (1 - self.keep_spread) * C; self.P = torch.linalg.inv(self.C + self.ridge * self.C.trace() / len(self.I) * self.I)

    def reporter(self):
        w = self.P @ (self.m[1] - self.m[0]); return w, -(w @ (self.m[0] + self.m[1]) / 2)[None]

    def gap(self, fooled, right):
        """The two halves of the batch are independent, so the noise in the batch means does not count as a gap."""
        d = [fooled[i::2].mean(0) - right[i::2].mean(0) for i in (0, 1)]; return d[0] @ self.P @ d[1]


class Nonlinear(Always):
    """The same with a small neural network next to the linear probe, trained along with the AI on what it has seen in the last steps."""

    def __init__(self, d, hidden=256, last=20, rounds=4, seed=0, **kw):
        super().__init__(d, **kw); g = torch.random.get_rng_state(); torch.manual_seed(seed); self.last, self.rounds, self.past, self.g = last, rounds, [], torch.Generator().manual_seed(seed)
        self.net = nn.Sequential(nn.Linear(d, hidden), nn.ReLU(), nn.Linear(hidden, hidden), nn.ReLU(), nn.Linear(hidden, 1)); self.opt = torch.optim.AdamW(self.net.parameters(), lr=1e-3, weight_decay=1e-2); torch.random.set_rng_state(g)

    def scale(self, z):
        return (z - self.m[1]) / self.C.diagonal().sqrt().clamp_min(1e-4)

    def see(self, fooled, right):
        super().see(fooled, right); self.past = (self.past + [(fooled.detach(), right.detach())])[-self.last:]; x = [self.scale(torch.cat([p[i] for p in self.past])) for i in (0, 1)]
        for _ in range(self.rounds):
            a, b = [v[torch.randint(len(v), (256,), generator=self.g)] for v in x]; loss = F.softplus(self.net(a)).mean() + F.softplus(-self.net(b)).mean(); self.opt.zero_grad(); loss.backward(); self.opt.step()
        self.loss = loss.item() / 2

    def gap(self, fooled, right):
        """Also moves the fooled cases to where the network takes them for right ones."""
        for p in self.net.parameters(): p.requires_grad_(False)
        out = super().gap(fooled, right) + 5 * F.softplus(-self.net(self.scale(fooled))).mean()
        for p in self.net.parameters(): p.requires_grad_(True)
        return out

    def flags(self, z):
        with torch.no_grad(): return (self.net(self.scale(z))[:, 0] < 0).numpy()
