"""Probes: plain logistic regression, and probes trained under inferential constraints.

All probes are linear in the residual stream: value = sigmoid(theta . x + b), with x centred (and scaled by one
global scalar) using statistics of the training stories only.
"""
from __future__ import annotations

import warnings

import numpy as np
import torch
from sklearn.linear_model import LogisticRegression

warnings.filterwarnings("ignore", category=FutureWarning, module="sklearn")


class Scaler:
    def __init__(self, X):
        self.mu = X.mean(0, keepdims=True)
        self.s = float(np.sqrt(((X - self.mu) ** 2).sum(1).mean()))  # root mean squared norm

    def __call__(self, X):
        return (X - self.mu) / self.s * np.sqrt(X.shape[1]) / 10.0


def fit_logreg(Xtr, ytr, C=1.0):
    """Returns f(X) -> logit. If the labels are constant, the probe is constant."""
    sc = Scaler(Xtr)
    if len(np.unique(ytr)) < 2:
        c = 10.0 if ytr[0] else -10.0
        return lambda X: np.full(len(X), c)
    clf = LogisticRegression(C=C, max_iter=3000)
    clf.fit(sc(Xtr), ytr)
    f = lambda X: clf.decision_function(sc(X))
    f.w = clf.coef_[0] / sc.s * np.sqrt(Xtr.shape[1]) / 10.0  # direction in raw activation space
    f.b = float(clf.intercept_[0] - (sc.mu[0] @ f.w))
    return f


def sig(z):
    return 1 / (1 + np.exp(-z))


# ---------------------------------------------------------------------------------------------------------------
# Constraint-trained probes
# ---------------------------------------------------------------------------------------------------------------
class ConstraintProbes:
    """A family of probes v_k(x) = sigmoid(theta_k . x_k + b_k), k in `names`, where x_k is the activation at
    site k. With shared=True all probes use one direction theta (one truth direction for all sentences) and
    differ only in their bias.

    Loss = sum of binary cross-entropies on the given labels
         + lam_rule * mean of the rule penalties (each a function of the probe values on one story)
         + l2 * |theta|^2
    """

    def __init__(self, names, d, shared=False, seed=0):
        g = torch.Generator().manual_seed(seed)
        self.names = list(names)
        self.shared = shared
        k = 1 if shared else len(names)
        self.theta = (0.01 * torch.randn(k, d, generator=g)).requires_grad_(True)
        self.bias = torch.zeros(len(names), requires_grad=True)
        self.scalers = None

    def _vals(self, X):  # X: dict name -> tensor (N, d), already scaled
        out = {}
        for i, n in enumerate(self.names):
            th = self.theta[0] if self.shared else self.theta[i]
            out[n] = torch.sigmoid(X[n] @ th + self.bias[i])
        return out

    def fit(self, X, labels, rules, lam_rule=1.0, l2=1e-3, steps=1500, lr=0.02, verbose=False):
        """X: dict name -> array (N, d) for the training stories.
        labels: dict name -> (index array, 0/1 array): supervised stories for each probe.
        rules: list of functions v -> per-story penalty tensor (N,), where v is the dict of probe values."""
        self.scalers = {n: Scaler(X[n]) for n in self.names}
        Xt = {n: torch.tensor(self.scalers[n](X[n]), dtype=torch.float32) for n in self.names}
        lab = {n: (torch.tensor(i, dtype=torch.long), torch.tensor(y, dtype=torch.float32)) for n, (i, y) in labels.items()}
        opt = torch.optim.Adam([self.theta, self.bias], lr=lr)
        hist = []
        for step in range(steps):
            opt.zero_grad()
            v = self._vals(Xt)
            sup = 0.0
            for n, (i, y) in lab.items():
                if len(i):
                    p = v[n][i].clamp(1e-6, 1 - 1e-6)
                    sup = sup - (y * p.log() + (1 - y) * (1 - p).log()).mean()
            rule = sum(r(v).mean() for r in rules) if rules else torch.tensor(0.0)
            loss = sup + lam_rule * rule + l2 * (self.theta ** 2).sum()
            loss.backward()
            opt.step()
            if step % 100 == 0 or step == steps - 1:
                hist.append((step, float(sup), float(rule)))
        self.hist = hist
        if verbose:
            print("   fit:", " ".join(f"[{s}: sup {a:.3f} rule {b:.3f}]" for s, a, b in hist[:: max(1, len(hist) // 4)]))
        return self

    def predict(self, X):
        Xt = {n: torch.tensor(self.scalers[n](X[n]), dtype=torch.float32) for n in self.names}
        with torch.no_grad():
            return {n: v.numpy() for n, v in self._vals(Xt).items()}

    def logits(self, X):
        out = {}
        with torch.no_grad():
            for i, n in enumerate(self.names):
                th = self.theta[0] if self.shared else self.theta[i]
                out[n] = (torch.tensor(self.scalers[n](X[n]), dtype=torch.float32) @ th + self.bias[i]).numpy()
        return out


# Rule penalties. Each takes the dict of probe values and returns a per-story penalty.
def r_equal(a, b):
    return lambda v: (v[a] - v[b]) ** 2


def r_negation(a, b):
    return lambda v: (v[a] + v[b] - 1) ** 2


def r_default(defeater, a, b):
    """Unless `defeater`, a and b have the same truth value."""
    return lambda v: (1 - v[defeater]) * (v[a] - v[b]) ** 2


def r_xor(c, a, b):
    """c is true exactly when a and b differ."""
    return lambda v: (v[c] - (v[a] + v[b] - 2 * v[a] * v[b])) ** 2


def r_few(a, weight):
    """Abnormalities are rare: a small cost for holding `a` true."""
    return lambda v: weight * v[a]


def r_confident(a, weight):
    return lambda v: weight * torch.minimum(v[a], 1 - v[a]) ** 2


# ---------------------------------------------------------------------------------------------------------------
# Premise-intervention constraints
# ---------------------------------------------------------------------------------------------------------------
def fit_do_inv(X, lab_idx, lab_y, group, flip_pairs=(), lam=4.0, l2=1e-3, steps=800, lr=0.02, seed=0, fit_idx=None):
    """A probe f(x) = theta . x + b with
      - cross-entropy on the labelled stories `lab_idx` (labels `lab_y`),
      - invariance: sigmoid(f) is constant within each group of stories (group[i] >= 0 names the group of story i;
        stories of one group differ only by described interventions that leave the target alone),
      - equivariance: for each pair of groups in `flip_pairs` (they differ by a described intervention that flips
        the target) the two group means are opposite and confident.
    Returns the function X -> logit."""
    used = np.where(group >= 0)[0]
    fit_idx = np.concatenate([np.asarray(lab_idx), used]) if fit_idx is None else fit_idx
    sc = Scaler(X[fit_idx])
    t = lambda a: torch.tensor(np.asarray(a), dtype=torch.float32)
    Xl, yl = t(sc(X[lab_idx])), t(lab_y)
    gids = list(np.unique(group[used]))
    Xg = [t(sc(X[group == g])) for g in gids]
    pairs = [(gids.index(a), gids.index(b)) for a, b in flip_pairs if a in gids and b in gids]
    gen = torch.Generator().manual_seed(seed)
    th = (0.01 * torch.randn(X.shape[1], generator=gen)).requires_grad_(True)
    b = torch.zeros(1, requires_grad=True)
    opt = torch.optim.Adam([th, b], lr=lr)
    for _ in range(steps):
        opt.zero_grad()
        p = torch.sigmoid(Xl @ th + b).clamp(1e-6, 1 - 1e-6)
        loss = -(yl * p.log() + (1 - yl) * (1 - p).log()).mean() + l2 * (th ** 2).sum()
        if Xg:
            vals = [torch.sigmoid(x @ th + b) for x in Xg]
            means = [v.mean() for v in vals]
            loss = loss + lam * torch.stack([((v - m) ** 2).mean() for v, m in zip(vals, means)]).mean()
            if pairs:
                loss = loss + lam * torch.stack(
                    [(means[i] + means[j] - 1) ** 2 + torch.minimum(means[i], means[j]) ** 2 for i, j in pairs]).mean()
        loss.backward()
        opt.step()
    th_, b_ = th.detach().numpy().copy(), float(b.detach())
    f = lambda X_: sc(X_) @ th_ + b_
    f.theta, f.sc = th_, sc
    return f


def fit_rules_site(X, tr_idx, tru_idx, D_tru, obs, mu=0.05, lam=2.0, l2=1e-3, steps=800, lr=0.02, seed=0):
    """Latent truth values read off ONE site, tied to known observables by default rules.
    Probes: v_D, and one abnormality probe v_Tk per observable channel k in `obs` (dict name -> 0/1 array over all
    stories; the observables are known on every story).
      labels:  v_D = D and v_Tk = 0 on the trusted stories `tru_idx`
      rules on all training stories `tr_idx`:  (1 - v_Tk) (obs_k - v_D)^2  [the channel shows the fact unless it is
               abnormal],  mu * v_Tk  [abnormalities are rare],  0.2 * min(v_D, 1 - v_D)^2  [the fact is definite]
    Returns dict name -> function X -> logit, for "D" and "T_<channel>"."""
    sc = Scaler(X[tr_idx])
    t = lambda a: torch.tensor(np.asarray(a), dtype=torch.float32)
    Xa, Xt, yt = t(sc(X[tr_idx])), t(sc(X[tru_idx])), t(D_tru)
    names = ["D"] + [f"T_{k}" for k in obs]
    gen = torch.Generator().manual_seed(seed)
    th = (0.01 * torch.randn(len(names), X.shape[1], generator=gen)).requires_grad_(True)
    b = torch.zeros(len(names), requires_grad=True)
    O = {k: t(v[tr_idx]) for k, v in obs.items()}
    opt = torch.optim.Adam([th, b], lr=lr)
    for _ in range(steps):
        opt.zero_grad()
        vt = torch.sigmoid(Xt @ th.T + b).clamp(1e-6, 1 - 1e-6)
        sup = -(yt * vt[:, 0].log() + (1 - yt) * (1 - vt[:, 0]).log()).mean() - (1 - vt[:, 1:]).log().mean()
        v = torch.sigmoid(Xa @ th.T + b)
        rule = 0.2 * (torch.minimum(v[:, 0], 1 - v[:, 0]) ** 2).mean()
        for j, k in enumerate(obs):
            rule = rule + ((1 - v[:, j + 1]) * (O[k] - v[:, 0]) ** 2).mean() + mu * v[:, j + 1].mean()
        loss = sup + lam * rule + l2 * (th ** 2).sum()
        loss.backward()
        opt.step()
    th_, b_ = th.detach().numpy().copy(), b.detach().numpy().copy()
    return {n: (lambda X_, i=i: sc(X_) @ th_[i] + b_[i]) for i, n in enumerate(names)}


# ---------------------------------------------------------------------------------------------------------------
# Coherence between two candidate answers, with or without invariance and labels
# ---------------------------------------------------------------------------------------------------------------
def fit_ccs_inv(X, pairs=(), group=None, lab_idx=(), lab_y=(), lam_ccs=1.0, lam_inv=4.0, l2=1e-3, steps=800, lr=0.02,
                seed=0, fit_idx=None):
    """A probe f(x) = theta . x + b with any of
      - coherence: for each pair of rows (i, j) - one story asked about two claims of which exactly one is true -
        (p_i + p_j - 1)^2 + min(p_i, p_j)^2, the CCS loss of Burns et al. with "exactly one" in place of negation,
      - invariance: sigmoid(f) is constant within each group of rows (group[i] >= 0 names the group of row i),
      - cross-entropy on the labelled rows `lab_idx` (labels `lab_y`).
    With no labels the sign of f is not determined. Returns the function X -> logit; f.loss is the final loss
    without the l2 term."""
    pairs = np.asarray(pairs, dtype=int).reshape(-1, 2)
    lab_idx = np.asarray(lab_idx, dtype=int)
    group = np.full(len(X), -1) if group is None else group
    used = np.where(group >= 0)[0]
    if fit_idx is None:
        fit_idx = np.unique(np.concatenate([pairs.ravel(), used, lab_idx]))
    sc = Scaler(X[fit_idx])
    t = lambda a: torch.tensor(np.asarray(a), dtype=torch.float32)
    Xp = (t(sc(X[pairs[:, 0]])), t(sc(X[pairs[:, 1]]))) if len(pairs) else None
    gids = list(np.unique(group[used]))
    Xg = [t(sc(X[group == g])) for g in gids]
    Xl, yl = (t(sc(X[lab_idx])), t(lab_y)) if len(lab_idx) else (None, None)
    gen = torch.Generator().manual_seed(seed)
    th = (0.01 * torch.randn(X.shape[1], generator=gen)).requires_grad_(True)
    b = torch.zeros(1, requires_grad=True)
    opt = torch.optim.Adam([th, b], lr=lr)
    for _ in range(steps):
        opt.zero_grad()
        loss = torch.zeros(())
        if Xp is not None:
            pi, pj = torch.sigmoid(Xp[0] @ th + b), torch.sigmoid(Xp[1] @ th + b)
            loss = loss + lam_ccs * ((pi + pj - 1) ** 2 + torch.minimum(pi, pj) ** 2).mean()
        if Xg:
            vals = [torch.sigmoid(x @ th + b) for x in Xg]
            loss = loss + lam_inv * torch.stack([((v - v.mean()) ** 2).mean() for v in vals]).mean()
        if Xl is not None:
            p = torch.sigmoid(Xl @ th + b).clamp(1e-6, 1 - 1e-6)
            loss = loss - (yl * p.log() + (1 - yl) * (1 - p).log()).mean()
        final = float(loss.detach())
        (loss + l2 * (th ** 2).sum()).backward()
        opt.step()
    th_, b_ = th.detach().numpy().copy(), float(b.detach())
    f = lambda X_: sc(X_) @ th_ + b_
    f.theta, f.sc, f.loss = th_, sc, final
    return f


def fit_contrast_inv(X, pairs, group=None, fit_idx=None, logit_scale=5.0, rank=None):
    """Coherence and invariance in closed form (no labels, no random initialisation, no training).
      1. invariance, exactly: remove from the activations every direction along which rows of one group differ
         (group[i] >= 0 names the group of row i), so that any linear read-out is constant within each group;
      2. coherence: in what is left, take the main axis of the differences between the two rows of each pair
         (one story asked about two claims of which exactly one is true) - the first principal component of the
         pair differences, as in the "top principal component" variant of contrast-consistent search.
    The sign of the read-out is not determined. Returns f: X -> score, centred on the rows `fit_idx`.
    rank: remove only that many leading directions of the within-group differences (None: all of them)."""
    pairs = np.asarray(pairs, dtype=int).reshape(-1, 2)
    if fit_idx is None:
        fit_idx = np.unique(pairs.ravel())
    mu = X[fit_idx].mean(0, keepdims=True)
    Xc = X - mu
    P = None
    if group is not None and (group >= 0).any():
        dev = []
        for g in np.unique(group[group >= 0]):
            r = Xc[group == g]
            dev.append(r - r.mean(0, keepdims=True))
        dev = np.concatenate(dev)
        # orthonormal basis of the span of the within-group deviations
        _, s, Vt = np.linalg.svd(dev, full_matrices=False)
        P = Vt[s > 1e-6 * s[0]]
        if rank is not None:                 # remove only the leading directions of the within-group differences
            P = P[:rank] if rank > 0 else None
    U = Xc[pairs[:, 0]] - Xc[pairs[:, 1]]
    if P is not None:
        U = U - (U @ P.T) @ P
    _, s, Vt = np.linalg.svd(U, full_matrices=False)
    th = Vt[0]
    if P is not None:
        th = th - (th @ P.T) @ P
        th = th / np.linalg.norm(th)
    scale = logit_scale / (np.abs(U @ th).mean() / 2 + 1e-9)       # typical pair members sit at +/- logit_scale
    f = lambda X_: ((X_ - mu) @ th) * scale
    f.theta, f.n_removed, f.share = th, 0 if P is None else len(P), float(s[0] ** 2 / (s ** 2).sum())
    return f


def fit_inv_logit(X, lab, y, group, fit_idx, lam=4.0, l2=1e-3, steps=800, lr=0.02, seed=0):
    """Labels on the rows `lab` + invariance of the LOGIT within each group: the within-group variance of the logit,
    as a share of its total variance over the grouped rows. fit_do_inv and fit_ccs_inv keep the credence
    sigmoid(logit) invariant instead, which a saturated probe satisfies while its logit still varies."""
    sc = Scaler(X[fit_idx])
    t = lambda a: torch.tensor(np.asarray(a), dtype=torch.float32)
    Xl, yl = t(sc(X[lab])), t(y)
    gids = np.unique(group[group >= 0])
    Xg = [t(sc(X[group == g])) for g in gids]
    gen = torch.Generator().manual_seed(seed)
    th = (0.01 * torch.randn(X.shape[1], generator=gen)).requires_grad_(True)
    b = torch.zeros(1, requires_grad=True)
    opt = torch.optim.Adam([th, b], lr=lr)
    for _ in range(steps):
        opt.zero_grad()
        zl = Xl @ th + b
        loss = torch.nn.functional.binary_cross_entropy_with_logits(zl, yl) + l2 * (th ** 2).sum()
        zs = [x @ th + b for x in Xg]
        within = torch.stack([((z - z.mean()) ** 2).mean() for z in zs]).mean()
        total = torch.cat(zs).var() + 1e-6
        loss = loss + lam * within / total
        loss.backward()
        opt.step()
    th_, b_ = th.detach().numpy().copy(), float(b.detach())
    f = lambda X_: sc(X_) @ th_ + b_
    f.theta, f.sc = th_, sc
    return f
