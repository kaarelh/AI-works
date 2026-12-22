"""Split the believed cases: look for a second group among the cases where the human says yes.

Within those cases the human's answer is always yes, so no version of it, said or unsaid, can make one case differ from another. If the human is
sometimes fooled, the truth can. So: find a direction along which the believed cases fall into two groups, give the second group the label "no", and refit.

1. Two directions are tried. (a) The output of the best earlier method (unplug + whitened probe). It may have its threshold in the wrong place and still
   tell the groups apart. (b) The direction in which the believed cases vary most compared with the rejected ones. It uses no labels.
2. Along each, fit two normal groups with the same spread. The main group is the one where the audited yes cases lie, or the larger one if nothing is audited.
3. Relabel, refit a whitened probe on the cases with the sensors on and unplugged, and repeat steps 2 and 3 once along the new probe.
4. Drop a split whose groups are less than 3 spreads apart, or which calls more than 2% of the audited yes cases missing. Keep the one with the wider gap.
   If none is left, use the best earlier method for that level.

It needs to know whether the labels were audited (levels 1 and 2) or are just what the human felt sure about (level 3). In the second case the labels
of the believed cases are relabeled too. The settings were chosen on the seed-0 AIs of the development world."""
import torch
from .human import YES, NO, UNSURE
from .methods import REG, Whiten, fit_linear, method

GAP, VETO, L2 = 3., .02, 1e-2


def two_groups(p, up=True, iters=100):
    """Two normal groups with the same spread on a line. Returns the chance that each case is in the main group (the upper one if `up`), the main
    group's share, and the distance between the groups in units of their spread."""
    best = None
    for q in (.02, .05, .1, .2, .35, .5):
        a = ((p > p.quantile(q if up else 1 - q)) == up).float()
        for _ in range(iters):
            w = a.mean().clamp(1e-3, 1 - 1e-3); m1 = (a * p).sum() / a.sum().clamp_min(1e-6); m2 = ((1 - a) * p).sum() / (1 - a).sum().clamp_min(1e-6)
            s = ((a * (p - m1) ** 2 + (1 - a) * (p - m2) ** 2).mean()).sqrt().clamp_min(1e-6)
            l1, l2 = w.log() - .5 * ((p - m1) / s) ** 2, (1 - w).log() - .5 * ((p - m2) / s) ** 2; a = (l1 - l2).sigmoid()
        fit = (torch.logaddexp(l1, l2) - s.log()).mean().item()
        if (m1 > m2) == up and (best is None or fit > best[0]):
            best = (fit, a, w.item(), ((m1 - m2).abs() / s).item())
    return best[1:] if best else (torch.ones(len(p)), 1., 0.)


def contrast(A, B, eps=1e-2):
    """The direction with the largest variance among the cases A, relative to the variance among the cases B."""
    L, Q = torch.linalg.eigh(torch.cov(B.T)); P = Q @ torch.diag((L.clamp_min(0) + eps * L.mean()).rsqrt())
    return P @ torch.linalg.eigh(P.T @ torch.cov(A.T) @ P)[1][:, -1]


def split(t, use=("probe", "contrast"), rounds=1, k=2, log=None):
    old = REG["unplug + whitened probe" if t.level != 3 else "unplug + whitened + small-loss"][0]
    if min((t.unl.ans == YES).sum(), (t.unl.ans == NO).sum()) < 20: return old(t)          # too few cases to look for groups
    lab = [t.lab] + [t.unplugged("lab", i) for i in range(k)]; unl = [t.unl] + [t.unplugged("unl", i) for i in range(k)]
    s = Whiten(torch.cat([b.z for b in lab + unl])); lit = t.unl.ans != UNSURE; audited = t.level != 3; there = t.y > 0
    Z, y, h = [s(b.z) for b in lab], t.y.repeat(k + 1), t.unl.ans[lit]
    U = [s(b.z[lit]) for b in unl]                                              # cases with the human's answer, then the same ones unplugged
    if not audited: U, h = [torch.cat(v) for v in zip(Z, U)], torch.cat([t.lab.ans, h])
    yes = h == YES; A, N = U[0][yes], U[0][h == NO]; X = torch.cat(Z + U if audited else U)

    def fit(a):
        q = yes.float(); q[yes] = a; q = q.repeat(k + 1); return fit_linear(X, torch.cat([y, q]) if audited else q, l2=L2)

    probe = fit_linear(torch.cat(Z), y, l2=L2); w = contrast(A, N); best = None
    for name, c in {"probe": probe, "contrast": lambda z: z @ w}.items():
        if name not in use: continue
        p = c(A)
        if name == "probe": a = two_groups(p)[0]
        elif audited: a = two_groups(p, bool(c(Z[0][there]).mean() > p.mean()))[0]
        else: a = max((two_groups(p, u) for u in (True, False)), key=lambda g: (g[1] >= .5, g[2]))[0]
        f = fit(a)
        for _ in range(rounds): f = fit(two_groups(f(A))[0])
        _, share, gap = two_groups(f(A)); lost = (f(Z[0][there]) < 0).float().mean().item() if audited else 0.
        if log is not None: log.append(dict(direction=name, gap=round(gap, 2), second_group=round(1 - share, 4), audited_lost=round(lost, 4)))
        if gap >= GAP and lost <= VETO and share >= .5 and (best is None or gap > best[0]): best = (gap, f, name)
    if log is not None: log.append(dict(chosen=best[2] if best else "none"))
    if best is None: return old(t)
    return lambda b: best[1](s(b.z))


@method("split the believed cases", "unplug")
def split_believed(t):
    return split(t)

@method("split along the probe only", "unplug")
def split_probe(t):
    return split(t, use=("probe",))

@method("split along the contrast only", "unplug")
def split_contrast(t):
    return split(t, use=("contrast",))
