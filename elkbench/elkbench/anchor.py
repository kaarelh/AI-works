"""Anchored split: like "split the believed cases" (split.py), for an AI in which many things vary among the cases the human believes.

1. List every way the believed cases fall into two groups: two normal groups with a common covariance, fitted from many starting points in the ten
   directions in which believed cases vary most compared with rejected ones. Refit each split on cases with and without sensors.
2. Look at the rejected cases. The human's "no" is mostly right, so if a split is about the diamond, the diamond is gone in nearly all of them. They should then form
   one group along the direction that tells the two groups of believed cases apart. Where that group lies says little, because the human's answer moves it too.
   - strays: the share of rejected cases that form a second group, relative to the share of the small group among believed cases. Something that has nothing to do
     with the human's "no" varies among rejected cases too and has many strays.
   - place: where the rejected cases lie on average. 0 is the large group and 1 the small one.
   - blur: the width of the groups of believed cases and that of the rejected cases, combined, relative to the distance between the groups.
3. Audits, if there are any. A split about the diamond calls almost no audited diamond missing. Rule a split out if the audits fit better with it hitting audited
   diamonds as often as other believed cases than with a 2% error rate.
4. Among the splits that are left, take the least blurred one with few strays, if possible one whose rejected cases aren't on the large group. A split with many strays
   is taken only if the audits clearly speak for it. If nothing is left, use the best earlier method for that level.

It works with any number of audited diamonds, including none. The settings were chosen on seed-0 AIs of the development world."""
import math
import numpy as np
import torch
from .human import YES, NO, UNSURE
from .methods import REG, Whiten, fit_linear, method
from .split import two_groups, L2

DIRECTIONS, STARTS, KEEP, ROUNDS = 10, 20, 16, 4
GAP, STRAYS, PLACE, SLIP, EVIDENCE = 3., .1, .2, .02, 3.


def contrast_directions(A, B, m, eps=1e-2):
    """The m directions in which the cases A vary most relative to the cases B."""
    L, Q = torch.linalg.eigh(torch.cov(B.T)); P = Q @ torch.diag((L.clamp_min(0) + eps * L.mean()).rsqrt())
    return P @ torch.linalg.eigh(P.T @ torch.cov(A.T) @ P)[1].flip(1)[:, :m]


def two_normals(X, a, iters=60, ridge=1e-3):
    """Two normal groups with a common covariance, starting from the soft assignment a. Returns the assignment, the first group's share and the distance."""
    T = X.T @ X / len(X)
    for _ in range(iters):
        w = a.mean().clamp(1e-4, 1 - 1e-4); m1, m2 = (a[:, None] * X).mean(0) / w, ((1 - a)[:, None] * X).mean(0) / (1 - w)
        C = T - w * torch.outer(m1, m1) - (1 - w) * torch.outer(m2, m2) + ridge * torch.eye(X.shape[1]); v = torch.linalg.solve(C, m1 - m2)
        new = (X @ v + (w / (1 - w)).log() - .5 * (m1 + m2) @ v).sigmoid(); done = (new - a).abs().max() < 1e-4; a = new
        if done: break
    return a, float(w), float(((m1 - m2) @ v).clamp_min(1e-9).sqrt())


def all_splits(X, seed=0):
    """Every self-consistent split of the cases into two groups found from many starting points, the clearest first. True marks the larger group."""
    m = X.shape[1]; X = (X - X.mean(0)) / X.std(0); g = torch.Generator().manual_seed(seed); out = []
    for d in [*torch.eye(m), *(torch.randn(m, generator=g) for _ in range(STARTS))]:
        p = X @ d
        for q in (.15, .5, .85):
            a, w, gap = two_normals(X, (p > p.quantile(q)).float() * .9 + .05); h = a > .5 if w >= .5 else a <= .5
            if .02 < w < .98 and not any(max((h == o).float().mean(), (h != o).float().mean()) > .97 for o, _ in out): out.append((h, gap))
    return [h for h, _ in sorted(out, key=lambda o: -o[1])[:KEEP]]


def second_group(p, bins=1000, iters=300):
    """The share of the cases p that form a second group, one unit away from the first, on either side. Two normal groups with a common spread."""
    n, e = np.histogram(p, bins); x, w = (e[1:] + e[:-1]) / 2, n / n.sum(); mean, sd = w @ x, math.sqrt(w @ (x - w @ x) ** 2); best = (-math.inf, 0.)
    for q, m in ((.1, mean), (.9, mean), (.5, mean - .5), (.03, mean), (.97, mean - 1)):
        s = max(.7 * sd, .02)
        for _ in range(iters):
            a, b = math.log(q) - ((x - m - 1) / s) ** 2 / 2, math.log(1 - q) - ((x - m) / s) ** 2 / 2; r = 1 / (1 + np.exp(np.clip(b - a, -50, 50)))
            old, q = q, min(max(float(w @ r), 1e-4), 1 - 1e-4); m = float(w @ (x - r)); s = max(math.sqrt(w @ (x - m - r) ** 2 + 1e-12), .02)
            if abs(q - old) < 1e-7: break
        best = max(best, (float(w @ np.logaddexp(a, b)) - math.log(s), min(q, 1 - q)))
    return best[1]


def look_at_rejected(A, N, big, gap):
    """How the rejected cases N lie along the direction that tells the two groups of the believed cases A apart (`big` marks the larger group). The direction is
    fitted on the believed cases, so nothing forces the rejected ones into one group."""
    if not 5 < int(big.sum()) < len(big) - 5: return dict(strays=math.inf, place=0., blur=math.inf)
    c = lambda x: x - x.mean(0); a, b = A[big], A[~big]; C = (torch.cov(torch.cat([c(a), c(b)]).T) + torch.cov(N.T)) / 2 + 1e-2 * torch.eye(A.shape[1])
    v = torch.linalg.solve(C, a.mean(0) - b.mean(0)); d = (a @ v).mean() - (b @ v).mean(); p = ((a @ v).mean() - N @ v) / d
    return dict(strays=second_group(p.numpy()) / float((~big).float().mean()), place=float(p.mean()), blur=float((1 / max(gap, .1) ** 2 + p.var()).sqrt()))


def candidates(t, k=2):
    """All the splits, each with its probe f. Uses the human's answers only, whether or not they were audited."""
    lab, unl = [t.lab] + [t.unplugged("lab", i) for i in range(k)], [t.unl] + [t.unplugged("unl", i) for i in range(k)]
    s = Whiten(torch.cat([b.z for b in lab + unl])); on, lit = t.lab.ans != UNSURE, t.unl.ans != UNSURE; h = torch.cat([t.lab.ans[on], t.unl.ans[lit]]); yes = h == YES
    X = [torch.cat([s(a.z[on]), s(b.z[lit])]) for a, b in zip(lab, unl)]; A, N, X = X[0][yes], X[0][h == NO], torch.cat(X); out = []

    def fit(a):
        q = yes.float(); q[yes] = a; return fit_linear(X, q.repeat(k + 1), l2=L2)
    for big in all_splits(A @ contrast_directions(A, N, DIRECTIONS)):
        f = fit(big.float())
        for _ in range(ROUNDS): f = fit(two_groups(f(A))[0])
        a, share, gap = two_groups(f(A)); out.append(dict(f=lambda b, f=f: f(s(b.z)), gap=gap, small=1 - share, **look_at_rejected(A, N, a > .5, gap)))
    return out


def evidence(small, hits, n):
    """Log-odds from n audited diamonds, `hits` of them in the small group: a 2% error rate, against hitting them as often as other believed cases."""
    p = min(max(small, SLIP + .001), .95); return hits * math.log(SLIP / p) + (n - hits) * math.log((1 - SLIP) / (1 - p))


def choose(C, hits, n, rejected=True):
    """The best split that the audits leave, or None. rejected=False: without looking at the rejected cases, take the widest gap."""
    ok = [(c, e) for c, e in ((c, evidence(c["small"], h, n)) for c, h in zip(C, hits)) if c["gap"] >= GAP and .02 <= c["small"] <= .5 and e >= 0]
    if not rejected: return max(ok, key=lambda x: x[0]["gap"])[0] if ok else None
    ok = [c for c, e in ok if c["strays"] <= STRAYS or e >= EVIDENCE]
    return min(ok, key=lambda c: (c["strays"] > STRAYS, c["place"] < PLACE, c["blur"])) if ok else None


@method("anchored split", "unplug")
def anchored(t, audits=None, log=None):
    """audits: cases that were audited and where the diamond was there (at levels 1 and 2 these are the labeled ones)."""
    if min((t.unl.ans == YES).sum(), (t.unl.ans == NO).sum()) >= 20:
        if audits is None and t.level != 3: audits = type(t.lab)((), t.lab.z[t.y > 0], None)
        C = candidates(t); n = 0 if audits is None else len(audits); hits = [int((c["f"](audits) < 0).sum()) if n else 0 for c in C]; c = choose(C, hits, n)
        if log is not None: log.extend(dict({k: round(c_[k], 3) for k in ("gap", "small", "strays", "place", "blur")}, hits=h, audits=n, chosen=c_ is c) for c_, h in zip(C, hits))
        if c: return c["f"]
    return REG["unplug + whitened probe" if t.level != 3 else "unplug + whitened + small-loss"][0](t)
