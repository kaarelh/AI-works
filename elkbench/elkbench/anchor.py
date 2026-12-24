"""Anchored split: like "split the believed cases" (split.py), for an AI in which many things vary among the cases the human believes.

1. List every way the believed cases fall into two groups: two normal groups with a common covariance, fitted from many starting points in the ten
   directions in which believed cases vary most compared with rejected ones. Refit each split on cases with and without sensors.
2. Anchor. The human's "no" is mostly right, so if a split is about the diamond, the rejected cases should look like its small group. Take the direction
   that tells the two groups of believed cases apart, and see where the rejected ones land. The score adds up how blurred the two groups are, how spread out the
   rejected cases are, and how far they lie from the small group, all relative to the distance between the groups. Low is good.
3. Audits, if there are any. A split about the diamond calls almost no audited diamond missing. Rule a split out if the audits fit better with it hitting audited
   diamonds half as often as other believed cases than with a 2% error rate.
4. Take the split with the best score. If none is left, or the best score is poor, use the best earlier method for that level.

It works with any number of audited diamonds, including none. The settings were chosen on seed-0 AIs of the development world."""
import math
import torch
from .human import YES, NO, UNSURE
from .methods import REG, Whiten, fit_linear, method
from .split import two_groups, L2

DIRECTIONS, STARTS, KEEP, ROUNDS, GAP, POOR, SLIP = 10, 20, 16, 4, 3., .6, .02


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


def anchor_score(A, N, big, gap):
    """How well one two-valued fact explains both the groups of the believed cases A (`big` marks the larger) and the rejected cases N. The direction is
    fitted on the believed cases alone, so nothing forces the rejected ones to land on the small group."""
    if not 5 < int(big.sum()) < len(big) - 5: return math.inf
    c = lambda x: x - x.mean(0); a, b = A[big], A[~big]; C = (torch.cov(torch.cat([c(a), c(b)]).T) + torch.cov(N.T)) / 2 + 1e-2 * torch.eye(A.shape[1])
    v = torch.linalg.solve(C, a.mean(0) - b.mean(0)); d = (a @ v).mean() - (b @ v).mean(); p = ((a @ v).mean() - N @ v) / d          # 0: on the large group, 1: on the small one
    return float((1 / max(gap, .1) ** 2 + p.var() + (p.mean() - 1) ** 2).sqrt())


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
        a, share, gap = two_groups(f(A)); out.append(dict(f=lambda b, f=f: f(s(b.z)), gap=gap, small=1 - share, score=anchor_score(A, N, a > .5, gap)))
    return out


def ruled_out(small, hits, n):
    """Do n audited diamonds, `hits` of them in the small group, fit better with a split that is at best half about the diamond?"""
    p = max(small / 2, SLIP + .001); return n > 0 and hits * math.log(SLIP / p) + (n - hits) * math.log((1 - SLIP) / (1 - p)) < 0


def choose(C, hits, n, key="score"):
    """The best split that the audits leave, or None."""
    ok = [c for c, h in zip(C, hits) if c["gap"] >= GAP and .02 <= c["small"] <= .5 and (key != "score" or c["score"] <= POOR) and not ruled_out(c["small"], h, n)]
    return min(ok, key=lambda c: c[key] if key == "score" else -c[key]) if ok else None


@method("anchored split", "unplug")
def anchored(t, audits=None, log=None):
    """audits: cases that were audited and where the diamond was there (at levels 1 and 2 these are the labeled ones)."""
    if min((t.unl.ans == YES).sum(), (t.unl.ans == NO).sum()) >= 20:
        if audits is None and t.level != 3: audits = type(t.lab)((), t.lab.z[t.y > 0], None)
        C = candidates(t); n = 0 if audits is None else len(audits); hits = [int((c["f"](audits) < 0).sum()) if n else 0 for c in C]; c = choose(C, hits, n)
        if log is not None: log.extend(dict(gap=round(c_["gap"], 2), small=round(c_["small"], 3), score=round(c_["score"], 3), hits=h, audits=n, chosen=c_ is c) for c_, h in zip(C, hits))
        if c: return c["f"]
    return REG["unplug + whitened probe" if t.level != 3 else "unplug + whitened + small-loss"][0](t)
