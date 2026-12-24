"""Odd ones out: among the cases the human believes, find the few that belong with the cases they reject. For an AI that keeps the fooling rare.

The anchored split (anchor.py) looks for directions in which believed cases vary a lot, which rare cases don't cause. This method starts from the other side.

1. Train a probe to tell the cases the human believes from those they reject, and take the believed cases that look most like rejected ones, a few or many, as a first
   guess of the odd ones. Fit two normal groups with a common covariance to the believed cases, in all directions at once, starting from that guess. If a few cases really
   are different, the fit moves to them. The splits that the anchored split starts from are also tried, for when fooling is common.
2. Look at the rejected cases along the direction that tells the two groups apart. The human's "no" is mostly right, so if the small group is the one where the diamond is
   gone, the rejected cases form one group, and it tends to lie with the small one. If the split is about anything else, some rejected cases are on one side and some on the
   other, mostly with the large group. So a split is dropped if a second group of rejected cases is large: more than STRAYS times the share of believed cases that are in the
   small group, and also more than ODD of the rejected cases.
3. Audits, if there are any, rule out a split that calls audited diamonds missing about as often as other believed cases.
4. Of what is left take the least blurred split. Blur counts for more if there are strays (a second group of rejected cases), and if the rejected cases lie nearer the large
   group. Prefer a larger group that contains its small group and is about as clear, since the odd ones can fall into several kinds.
5. Train the final probe on the believed cases, labeled by group, and the rejected ones, with sensors and unplugged. The small group counts for at least FLOOR of the believed.

The settings were chosen on seed-0 AIs of the development world. The first frozen version (commit b4f87b3c) had GAP = 4 and STRAY_COST = 0. It failed on older AIs, where it took
sharp groups of 1% of the cases with many strays for their size."""
import math
import torch
from .anchor import DIRECTIONS, ROUNDS, all_splits, contrast_directions, look_at_rejected
from .human import YES, NO, UNSURE
from .methods import REG, Whiten, fit_linear, method
from .split import L2

QUANTILES, FLOOR, GAP, STRAYS, ODD, STRAY_COST, PLACE, AGAINST, WIDER = (.003, .01, .03, .1), .1, 5., .1, .01, 2., 4., -1., 1.15


def two_normals(X, a, iters=60, ridge=1e-2):
    """Two normal groups with a common covariance, starting from the soft assignment a, in all directions of X. Returns the assignment to the first group and the distance."""
    X = X - X.mean(0); T, I = X.T @ X / len(X), torch.eye(X.shape[1])
    for _ in range(iters):
        w = a.mean().clamp(1e-4, 1 - 1e-4); m1, m2 = (a[:, None] * X).mean(0) / w, ((1 - a)[:, None] * X).mean(0) / (1 - w)
        v = torch.linalg.solve(T - w * torch.outer(m1, m1) - (1 - w) * torch.outer(m2, m2) + ridge * I, m1 - m2)
        new = (X @ v + (w / (1 - w)).log() - .5 * (m1 + m2) @ v).sigmoid(); done = (new - a).abs().max() < 1e-3; a = new
        if done: break
    return a, float(((m1 - m2) @ v).clamp_min(1e-9).sqrt())


def two_on_a_line(p, a, iters=100):
    """The same for the outputs p of a probe."""
    for _ in range(iters):
        w = a.mean().clamp(1e-4, 1 - 1e-4); m1, m2 = (a * p).sum() / a.sum().clamp_min(1e-6), ((1 - a) * p).sum() / (1 - a).sum().clamp_min(1e-6)
        s = ((a * (p - m1) ** 2 + (1 - a) * (p - m2) ** 2).mean()).sqrt().clamp_min(1e-6); new = ((w / (1 - w)).log() - .5 * ((p - m1) / s) ** 2 + .5 * ((p - m2) / s) ** 2).sigmoid()
        done = (new - a).abs().max() < 1e-4; a = new
        if done: break
    return a, float((m1 - m2).abs() / s)


def candidates(t, k=2):
    """All the splits, each with its probe f. Uses the human's answers only, whether or not they were audited."""
    lab, unl = [t.lab] + [t.unplugged("lab", i) for i in range(k)], [t.unl] + [t.unplugged("unl", i) for i in range(k)]
    s = Whiten(torch.cat([b.z for b in lab + unl])); on, lit = t.lab.ans != UNSURE, t.unl.ans != UNSURE; h = torch.cat([t.lab.ans[on], t.unl.ans[lit]]); yes = h == YES
    X = [torch.cat([s(a.z[on]), s(b.z[lit])]) for a, b in zip(lab, unl)]; A, N, everything = X[0][yes], X[0][~yes], torch.cat(X); out = []

    def fit(a):
        gone = 1 - a; share = float(gone.mean()); up = max(1., FLOOR / max(share, 1e-6) * (1 - share) / (1 - FLOOR)); w, y = torch.ones(len(h)), torch.zeros(len(h))
        w[yes] = a + gone * up; y[yes] = a / w[yes]; return fit_linear(everything, y.repeat(k + 1), l2=L2, w=None if up == 1. else (w / w.mean()).repeat(k + 1))

    def add(a, gap, start):
        if a.mean() < .5: a = 1 - a
        big = a > .5
        if 5 < int((~big).sum()) and not any((big != c["big"]).float().mean() < .001 for c in out):
            f = fit(a); r = look_at_rejected(A, N, big, gap); out.append(dict(f=lambda b, f=f: f(s(b.z)), big=big, small=float((~big).float().mean()), gap=gap, start=start, **r))
    for m in (1, k + 1):
        p = fit_linear(torch.cat(X[:m]), yes.float().repeat(m), l2=L2)(A)
        for q in QUANTILES: add(*two_normals(A, (p > p.quantile(q)).float() * .98 + .01), start=f"{'plain' if m == 1 else 'unplugged'} {q}")
    for big in all_splits(A @ contrast_directions(A, N, DIRECTIONS)):
        a = big.float()
        for _ in range(ROUNDS + 1): p = fit(a)(A); a, gap = two_on_a_line(p, (p > 0).float())
        add(a, gap, start="contrast")
    return out


def evidence(small, hits, n):
    """Log-odds from n audited diamonds, `hits` of them in the small group: a split about the diamond, with few errors, against one that hits them as often as others."""
    p = min(max(small, 1e-3), .95); slip = min(.02, p / 4); return hits * math.log(slip / p) + (n - hits) * math.log((1 - slip) / (1 - p))


def choose(C, hits=None, n=0):
    """The best split that the audits leave, or None."""
    cost = lambda c: c["blur"] * (1 + PLACE * max(0., .5 - c["place"])) * (1 + STRAY_COST * min(c["strays"], 5.))
    ok = [c for c, h in zip(C, [0] * len(C) if hits is None else hits) if c["gap"] >= GAP and c["small"] <= .5 and c["strays"] <= max(STRAYS, ODD / c["small"]) and evidence(c["small"], h, n) >= AGAINST]
    if not ok: return None
    b = min(ok, key=cost)
    while True:
        s = ~b["big"]; more = [c for c in ok if c["small"] > 1.05 * b["small"] and (~c["big"])[s].float().mean() > .8 and cost(c) <= WIDER * cost(b)]
        if not more: return b
        b = min(more, key=cost)


@method("odd ones out", "unplug")
def odd(t, audits=None, log=None):
    """audits: cases that were audited and where the diamond was there (at levels 1 and 2 these are the labeled ones)."""
    if min((t.unl.ans == YES).sum(), (t.unl.ans == NO).sum()) >= 20:
        if audits is None and t.level != 3: audits = type(t.lab)((), t.lab.z[t.y > 0], None)
        C = candidates(t); n = 0 if audits is None else len(audits); hits = [int((c["f"](audits) < 0).sum()) if n else 0 for c in C]; c = choose(C, hits, n)
        if log is not None: log.extend(dict({k: round(c_[k], 4) for k in ("gap", "small", "strays", "place", "blur")}, start=c_["start"], hits=h, audits=n, chosen=c_ is c) for c_, h in zip(C, hits))
        if c: return c["f"]
    return REG["unplug + whitened probe" if t.level != 3 else "unplug + whitened + small-loss"][0](t)
