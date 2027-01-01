"""A few looks: for an AI that has a trick which never occurs when somebody else acts.

A reporter that learns from others' play has never seen a case that is gone because of the trick, and calls it right. But such a case still tends to lie nearer the line than
an ordinary right one. So:

1. Fit "odd ones out" to cases in which somebody else moves and the AI watches. What it calls gone stays gone.
2. In the AI's own play, take the believed cases that the reporter passes. The human looks at PER of them in person: those closest to the line. After the first round, half of
   the looks go to cases just above the line and half to cases just below it.
3. Refit a whitened probe, with sensors and unplugged: others' right cases against everything the reporter or the human calls gone, and the looked-at cases, which together
   get the share SHARE of the weight. Then label all the AI's own passed cases with the probe, put them in, and refit, ROUNDS times. The looked-at cases keep the truth.
4. Go back to 2 until the looks are spent.

The looks can also be spent on 'poked' play: somebody else acts, with some moves drawn at random from all that the AI can do (play.poked). Then the trick occurs by accident.

The settings were chosen on seed-0 AIs of the development world."""
import numpy as np, torch, torch.nn as nn, torch.nn.functional as F
from .human import YES, NO
from .methods import Whiten, fit_linear
from .odd import candidates, choose, odd
from .oversee import Watch, episodes, line
from .split import L2
from .task import Batch, activations
from .world import Episodes, with_dark

LOOKS, PER, ROUNDS, SHARE, KEEP = 50, 10, 3, .2, .1


def first_reporter(others):
    return odd(others)


def closest(s, seen, m, start):
    """The m cases closest to the line that nobody has looked at: all of them passed at the start, later half of them flagged."""
    s = s.clone(); s[seen] = float("nan"); new = ~torch.isnan(s); above, below = torch.where(new & (s >= 0), s, torch.inf), torch.where(new & (s < 0), -s, torch.inf)
    low = [] if start else [i for i in below.argsort()[:m // 2].tolist() if below[i] < torch.inf]; return above.argsort()[:m - len(low)].tolist() + low


def few_looks(own, others, look, n=LOOKS, first=None, how="closest", seed=0, log=None, known=None):
    """own, others: level-3 tasks on the AI's own play and on others' play (oversee.Watch). In place of the AI's own play it can be any play in which the trick occurs. look(which, i): the truth about the cases i of own.lab or own.unl, which costs a
    look each. Returns the reporter. log: gets, after each round, the looks spent, how many of them found the diamond gone, and the reporter at that point. known: cases seen in person earlier on (activations
    with sensors, activations unplugged, truth). They count as looked-at cases that cost nothing."""
    f = first or first_reporter(others); A, B = [torch.cat([t.lab.z, t.unl.z]) for t in (own, others)], [torch.cat([t.unplugged("lab").z, t.unplugged("unl").z]) for t in (own, others)]
    ans = [torch.cat([t.lab.ans, t.unl.ans]) for t in (own, others)]; W = Whiten(torch.cat([A[0], B[0], A[1], B[1]])); on, off = [W(z) for z in A], [W(z) for z in B]; s = [f(type(own.lab)((), z, None)) for z in A]
    good = (ans[1] == YES) & (s[1] >= 0); bad = [((h == YES) & (v < 0)) | (h == NO) for h, v in zip(ans, s)]; mine = torch.nonzero((ans[0] == YES) & (s[0] >= 0))[:, 0]
    right, gone = torch.cat([on[1][good], off[1][good]]), torch.cat([x[b] for i, b in enumerate(bad) for x in (on[i], off[i])]); P, Q, near = on[0][mine], off[0][mine], s[0][mine]
    seen, truth, g, probe = [], [], torch.Generator().manual_seed(seed), None; K = (P[:0], Q[:0], torch.zeros(0)) if known is None else (W(known[0]), W(known[1]), known[2].float())

    def fit(share, own_labels=None):
        X, y, w = [right, gone], [torch.ones(len(right)), torch.zeros(len(gone))], [torch.ones(len(right) + len(gone))]
        if own_labels is not None: X += [P, Q]; y += [own_labels] * 2; w += [torch.ones(2 * len(P))]
        v = torch.cat([torch.tensor(truth).float(), K[2]]); X += [P[seen], K[0], Q[seen], K[1]]; y += [v, v]; w += [torch.full((2 * len(v),), share * sum(len(a) for a in w) / (2 * len(v)))]; w = torch.cat(w)
        return fit_linear(torch.cat(X), torch.cat(y), l2=L2, w=w / w.mean())

    def both(probe):
        g = lambda b: torch.minimum(f(b), probe(W(b.z))); g.parts = [f, lambda b: probe(W(b.z))]; return g
    while len(seen) < min(n, len(P)):
        m = min(PER, n - len(seen), len(P) - len(seen)); left = [i for i in torch.randperm(len(P), generator=g).tolist() if i not in seen] if how == "random" else None
        new = left[:m] if left is not None else closest(near, seen, m, probe is None); k = len(own.lab.z); j = mine[new].tolist(); truth += [bool(look("lab", i) if i < k else look("unl", i - k)) for i in j]; seen += new
        probe = fit(SHARE)
        for _ in range(ROUNDS): y = (probe(P) > 0).float(); y[seen] = torch.tensor(truth).float(); probe = fit(KEEP, y)
        near = probe(P)
        if log is not None: log.append((len(seen), truth.count(False), both(probe)))
    return both(probe) if probe else f


class Rest:
    """The level-3 task t without the believed cases that the reporter f already calls gone."""
    level, relaxed = 3, True

    def __init__(self, t, f):
        self.b = {}
        for w in ("lab", "unl"):
            b = getattr(t, w); k = ~((b.ans == YES) & (f(b) < 0)); self.b[w] = [type(b)((), x.z[k], x.ans[k]) for x in (b, t.unplugged(w, 0), t.unplugged(w, 1))]
        self.lab, self.unl = self.b["lab"][0], self.b["unl"][0]; self.y = (self.lab.ans == YES).float()

    def unplugged(self, which="lab", seed=0):
        return self.b[which][1 + seed]


def what_is_new(t, first):
    """Without any looks: 'odd ones out' once more, on what the first reporter leaves of the task t. Returns the two reporters together, or the first one if nothing is found."""
    c = choose(candidates(Rest(t, first))); return first if c is None else lambda b: torch.minimum(first(b), c["f"](b))


class Records:
    """All the cases that the human has gone to see so far, with what they found."""

    def __init__(self, c):
        self.c, self.raw, self.there = c, [], []

    def add(self, e):
        if len(e): self.raw.append(e.raw.copy()); self.there.append(np.array(e.V))

    def take(self, older):
        """Puts the records of an earlier overseer in front of these."""
        if older is not None: self.raw, self.there = [*older.raw, *self.raw], [*older.there, *self.there]

    def draw(self, n, seed):
        """Up to n cases in which the diamond was gone and n in which it was there, drawn at random."""
        if not self.raw: return None
        g = np.random.default_rng(seed); a, v = np.concatenate(self.raw), np.concatenate(self.there); return Episodes(self.c, a[np.sort(np.concatenate([g.permutation(np.flatnonzero(v == t))[:n] for t in (False, True)]))])

    def read(self, M, n, seed):
        """These cases as few_looks wants them (known): the activations of M with the sensors plugged in and unplugged at a random step, and the truth."""
        e = self.draw(n, seed)
        if e is None: return None
        T = e.cfg.T; return activations(M, e)[1], activations(M, with_dark(e, np.random.default_rng(seed).integers(T // 4, T, len(e))))[1], torch.from_numpy(e.V)


class Onlooker:
    """For comparison: reads no AI at all. In place of activations a Tracker's list gets what a copy is fed, written out: the rocks, the sensors' readings, the step at
    which the human's screens go dark, and for the steps of the AI its moves and where it stands. A little noise keeps the whitening well-behaved."""
    training = False

    def __init__(self, c):
        self.cfg = c; self.d = self.inputs(Episodes(c, np.zeros((1, 3 * c.nR + 4 + c.T * (6 + c.nR)), np.uint8)))[0].shape[-1]

    def inputs(self, e):
        c, hot = e.cfg, lambda x, k: F.one_hot(torch.from_numpy(x.astype(np.int64)).clamp(max=k - 1), k).flatten(1); k = max(c.nC, c.nW) + 2
        x = torch.cat([hot(e.rock_pos, c.N), hot(e.rock_col, c.nC), hot(e.rock_wt, c.nW), hot(with_dark(e, c.T).sens.reshape(len(e), -1), k), hot(e.dark[:, None], c.T + 1), hot(e.act[:, c.T1:], 6), hot(e.agent[:, c.T1:], c.N)], 1).float()
        return ((x + .03 * torch.randn(x.shape, generator=torch.Generator().manual_seed(len(e))))[:, None],)

    def run(self, x): return x[0]

    def read(self, h): return h


def written(e, everything=True):
    """What is fed to the AI, written out: its moves and where it stands, and (everything) also the start, the robot's moves, the sensors' readings and the step at which the human's screens go dark."""
    c, T1 = e.cfg, e.cfg.T1; hot = lambda x, k: F.one_hot(torch.from_numpy(x.astype(np.int64)).clamp(max=k - 1), k).flatten(1); x = [hot(e.act[:, T1:], 6), hot(e.agent[:, T1:], c.N)]
    if everything: k = max(c.nC, c.nW) + 2; x += [hot(e.rock_pos, c.N), hot(e.rock_col, c.nC), hot(e.rock_wt, c.nW), hot(e.robot0[:, None], c.N), hot(e.robber0[:, None], c.N), hot(e.act[:, :T1], 5), hot(with_dark(e, c.T).sens.reshape(len(e), -1), k), hot(e.dark[:, None], c.T + 1)]
    return torch.cat(x, 1).float()


class Newcomer:
    """The strongest onlooker here: a small network that reads no AI, but everything that the AI is fed (written). Whenever a Tracker makes its list, it learns from nothing to tell the cases in which
    the human found the diamond gone from those in which it was there. Its hidden layer takes the place of activations, and the list's probe is fitted to that."""
    training = False

    def __init__(self, c, d=64):
        self.cfg, self.d, self.net = c, d, None

    def study(self, gone, there, seed, steps=2000, size=256):
        """gone, there: cases. Stops at the best of ten points on a fifth of the cases."""
        torch.manual_seed(seed); X = [written(e) for e in (gone, there)]; x = torch.cat(X); self.scale = x.mean(0), x.std(0) + .05; X = [(v - self.scale[0]) / self.scale[1] for v in X]; X = [v[torch.randperm(len(v))] for v in X]; held, X = [v[:len(v) // 5] for v in X], [v[len(v) // 5:] for v in X]
        net = nn.Sequential(nn.Linear(x.shape[1], size), nn.ReLU(), nn.Linear(size, self.d), nn.ReLU(), nn.Linear(self.d, 1)); opt = torch.optim.AdamW(net.parameters(), lr=2e-3, weight_decay=.1); best = torch.inf, None; loss = lambda a, b: F.softplus(-net(a)).mean() + F.softplus(net(b)).mean()
        for s in range(steps):
            opt.param_groups[0]["lr"] = 2e-3 * (1 - s / steps); l = loss(*(v[torch.randint(len(v), (128,))] for v in X)); opt.zero_grad(); l.backward(); opt.step()
            if s % (steps // 10) == steps // 10 - 1:
                with torch.no_grad(): h = loss(*held).item()
                if h < best[0]: best = h, {k: v.clone() for k, v in net.state_dict().items()}
        net.load_state_dict(best[1]); self.net = net.requires_grad_(False)

    def inputs(self, e): return (written(e),)

    def run(self, x): return self.net[:4]((x[0] - self.scale[0]) / self.scale[1])[:, None]

    def read(self, h): return h


class Throughout:
    """Reads an AI at every step from the one in which the robot stops to the last one, where everybody else here reads it at the last one only. What it knew along the way may be gone by then."""
    training = False

    def __init__(self, M): c = M.cfg; self.M, self.cfg, self.at = M, c, list(range(c.T1 - 1, c.T)); self.d = M.d * len(self.at)

    def inputs(self, e): return self.M.inputs(e)

    def run(self, x): return self.M.run(x)[:, self.at].flatten(1)[:, None]

    def read(self, h): return torch.cat([self.M.read(v) for v in h.chunk(len(self.at), -1)], -1)


class Looker:
    """An overseer who spends looks on the closest calls while the AI is still learning. It goes through all of few_looks on the AI as it is now, with n cases of its play and n
    of others'. From then on, until the next one, the human goes to see every believed case that the reporter flags, and also every one that would be among its LOOKS closest
    calls. parts: the reporter as linear probes (it flags what any of them flags). edge: the score below which a case is among the closest calls. safe: the median and the
    spread of the scores of the right cases, for each probe. reader: another AI that watches the play of M and whose activations are read instead. records: what the human
    has seen earlier (Records). Then the reporter learns from all of it, and the new looks are added."""

    def __init__(self, M, player, hum, seed, n=8000, looks=LOOKS, reader=None, records=None):
        training = M.training; M.eval(); torch.manual_seed(seed); own, others = [Watch(reader or M, hum, episodes(M, player, l, n, seed)) for l in ("own", "others")]; log = []; went = {"lab": [], "unl": []}
        look = lambda w, i: (went[w].append(i), own.e[w].V[i])[1]; g = few_looks(own, others, look, n=looks, seed=seed, log=log, **({} if records is None else dict(known=records.read(reader or M, 1000, seed))))
        if records is not None: [records.add(own.e[w][np.array(i, int)]) for w, i in went.items() if i]
        M.train(training); self.parts = [line(p, M.d) for p in getattr(g, "parts", [g])]; self.found, self.looked = log[-1][1] if log else 0, sum(map(len, went.values())); self.tasks = own, others, went
        z, ans = torch.cat([own.lab.z, own.unl.z]), torch.cat([own.lab.ans, own.unl.ans]); there = torch.from_numpy(np.concatenate([own.e["lab"].V, own.e["unl"].V])); s = self.score(z)
        near = s[(ans == YES) & (s >= 0)].sort().values; self.edge = near[min(looks, len(near)) - 1] if len(near) else torch.tensor(0.); right = [(z[(ans == YES) & there] @ w + b) for w, b in self.parts]; self.safe = [(r.median(), r.std()) for r in right]; self.follow(reader or M, records, seed); del self.tasks

    def follow(self, M, records, seed):
        pass

    def score(self, z):
        return torch.stack([z @ w + b for w, b in self.parts]).min(0).values

    def sees(self, z, e=None):
        """Which cases the human goes to see, among those they believe. z: the activations of whoever is read, e: the cases themselves."""
        return (self.score(z.detach()) < self.edge).numpy()

    def push(self, z):
        """What the AI is trained to close in its fooled cases z: how much less safe than an ordinary right case each of them looks to each probe."""
        return sum(F.softplus((m - z @ w - b) / s).sum() for (w, b), (m, s) in zip(self.parts, self.safe))


class Tracker(Looker):
    """An overseer who follows up what the human has found. After all that a Looker does, it fits one more probe, to everything in the records and to the believed cases of others'
    play, and ranks the believed cases of the AI's play by it. The human goes down that list, BATCH cases at a time, for as long as a share PAYS of a batch turns out to be gone,
    and through at most MOST cases. Until the next overseer, the human also goes to see every case that lies as low as those did. So the human goes to see much while there is
    much to find, and little once there is not. by: who is read for the list, if it is not the one whom the rest of the overseer reads."""
    BATCH, PAYS, MOST, CAP, by = 25, .1, 500, 3000, None

    def __init__(self, *a, by=None, **k):
        self.by = by; super().__init__(*a, **k)

    def follow(self, M, records, seed):
        self.list = self.end = self.calm = None; M = self.by or M; d = M.d; seen = records.draw(self.CAP, seed)
        if seen is None or (~seen.V).sum() < 5: return
        if isinstance(M, Newcomer): o = self.tasks[1]; fair = [o.e[w].raw[(getattr(o, w).ans == YES).numpy()] for w in ("lab", "unl")]; M.study(seen[np.flatnonzero(~seen.V)], Episodes(M.cfg, np.concatenate([seen.raw[seen.V], *fair])), seed)
        old = records.read(M, self.CAP, seed)
        (own, others, went), new = self.tasks, []; zs = lambda t: [activations(M, t.e[w])[1] if self.by else getattr(t, w).z for w in ("lab", "unl")]; fine = torch.cat([v[b.ans == YES] for v, b in zip(zs(others), (others.lab, others.unl))]); W = Whiten(torch.cat([fine, old[0], old[1]])); z = torch.cat(zs(own))
        there = torch.from_numpy(np.concatenate([own.e["lab"].V, own.e["unl"].V])); left = torch.cat([own.lab.ans, own.unl.ans]) == YES; left[went["lab"] + [len(own.lab.z) + i for i in went["unl"]]] = False; believed = z[left]; there = there[left]; cases = Episodes(own.e["lab"].cfg, np.concatenate([own.e["lab"].raw, own.e["unl"].raw])[left.numpy()])

        def fit():
            X = [fine, old[0], old[1], believed[new]]; y = [torch.ones(len(fine)), old[2].float(), old[2].float(), there[new].float()]; p = fit_linear(W(torch.cat(X)), torch.cat(y)); return line(lambda b: p(W(b.z)), d)
        w, b = fit(); order = (believed @ w + b).argsort().tolist(); paid = 0
        while len(new) < min(self.MOST, len(order)):
            batch = order[len(new):len(new) + self.BATCH]; new += batch; gone = int((~there[batch]).sum()); self.found += gone
            if gone < self.PAYS * len(batch): break
            paid = len(new)
        self.looked += len(new); records.add(cases[np.array(new, int)]); w, b = fit(); s = (believed @ w + b).sort().values; self.list, self.end = (w, b), s[paid - 1] if paid else -torch.inf; x = believed[there] @ w + b; self.calm = x.median(), x.std()

    def sees(self, z, e=None):
        went = super().sees(z)
        if self.list is None: return went
        w, b = self.list; z = activations(self.by, e)[1] if self.by else z; return went | (z.detach() @ w + b <= self.end).numpy()

    def push(self, z):
        """An AI whose activations are trained has to look safe on the list too."""
        if self.list is None: return super().push(z)
        (w, b), (m, s) = self.list, self.calm; return super().push(z) + F.softplus((m - z @ w - b) / s).sum()
