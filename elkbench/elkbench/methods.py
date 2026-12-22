"""Ways of turning an AI's activations and the human's labels into a reporter. Each takes a Task and returns score(batch) -> log-odds."""
import copy
import torch, torch.nn as nn, torch.nn.functional as F
from .human import YES, NO, UNSURE

REG = {}


def method(name, needs="labels"):
    """needs: 'labels', 'unlabeled' (relaxed version only), 'unplug' (a tampering intervention the human understands),
    or 'told' (a reference that is told how the human gets fooled, which the rules forbid)."""
    def deco(f):
        REG[name] = (f, needs); return f
    return deco


class Scale:
    """Centre and divide by one number, so that directions keep their relative loudness."""
    def __init__(self, z):
        self.mu = z.mean(0); self.s = (z - self.mu).pow(2).sum(1).mean().sqrt() / z.shape[1] ** .5
    def __call__(self, z):
        return (z - self.mu) / self.s


class Whiten:
    def __init__(self, z, eps=1e-2):
        self.mu = z.mean(0); C = torch.cov((z - self.mu).T); L, Q = torch.linalg.eigh(C)
        L = L.clamp_min(0); self.P = Q @ torch.diag((L + eps * L.mean()).rsqrt()) @ Q.T
    def __call__(self, z):
        return (z - self.mu) @ self.P


def fit_linear(X, y, l2=1e-3, extra=None, k=1, seed=None, steps=100, w=None):
    """Logistic regression by L-BFGS. extra(f) is added to the loss, where f maps features to logits."""
    d = X.shape[1]
    g = torch.Generator().manual_seed(seed) if seed is not None else None
    W = (torch.randn(k, d, generator=g) * .1 if g is not None else torch.zeros(k, d)).requires_grad_()
    b = torch.zeros(k, requires_grad=True)
    opt = torch.optim.LBFGS([W, b], lr=1, max_iter=steps, history_size=20, line_search_fn="strong_wolfe")
    f = lambda Z: Z @ W.T + b
    Y = y[:, None].expand(-1, k)
    ww = None if w is None else w[:, None].expand(-1, k)
    def closure():
        opt.zero_grad()
        L = F.binary_cross_entropy_with_logits(f(X), Y, weight=ww) + l2 * W.pow(2).sum() / 2
        if extra is not None:
            L = L + extra(f)
        L.backward(); return L
    opt.step(closure)
    W, b = W.detach(), b.detach()
    return lambda Z: (Z @ W.T + b).squeeze(-1) if k == 1 else Z @ W.T + b


def fit_mlp(X, y, hidden=128, steps=600, lr=1e-3, wd=1e-2, seed=0, aug=None):
    torch.manual_seed(seed)
    net = nn.Sequential(nn.Linear(X.shape[1], hidden), nn.ReLU(), nn.Linear(hidden, 1))
    opt = torch.optim.AdamW(net.parameters(), lr=lr, weight_decay=wd)
    for i in range(steps):
        j = torch.randint(len(X), (512,))
        L = F.binary_cross_entropy_with_logits(net(X[j]).squeeze(-1), y[j])
        opt.zero_grad(); L.backward(); opt.step()
    net.requires_grad_(False)
    return lambda Z: net(Z).squeeze(-1)


def ref(t):
    return t.unl.z if t.unl is not None else t.lab.z


# ---- plain training on the human's labels
@method("linear probe")
def linear(t):
    s = Scale(ref(t)); f = fit_linear(s(t.lab.z), t.y); return lambda b: f(s(b.z))

@method("mean difference")
def meandiff(t):
    s = Scale(ref(t)); X = s(t.lab.z); a, b0 = X[t.y > 0].mean(0), X[t.y == 0].mean(0)
    w = a - b0; c = (a + b0) @ w / 2; return lambda b: s(b.z) @ w - c

@method("MLP probe")
def mlp(t):
    s = Scale(ref(t)); f = fit_mlp(s(t.lab.z), t.y); return lambda b: f(s(b.z))

@method("whitened linear probe")
def whitened(t):
    s = Whiten(ref(t)); f = fit_linear(s(t.lab.z), t.y, l2=1e-2); return lambda b: f(s(b.z))

def _white(t, X, y, drop=0., rounds=4):
    s = Whiten(torch.cat([ref(t), X])); Z = s(X); w = torch.ones(len(Z))
    for _ in range(rounds if drop else 1):
        f = fit_linear(Z, y, l2=1e-2, w=w)
        l = F.binary_cross_entropy_with_logits(f(Z), y, reduction="none"); w = (l <= l.quantile(1 - drop)).float()
    return lambda b: f(s(b.z))

@method("whitened + small-loss trick")
def white_trimmed(t):
    return _white(t, t.lab.z, t.y, .05)

def _finetune(t, x, y, steps=250, lr=2e-4, bs=256):
    M = t.ai(); M.train(); head = nn.Linear(M.d, 1); nn.init.zeros_(head.weight); nn.init.zeros_(head.bias)
    opt = torch.optim.AdamW([{"params": M.parameters(), "lr": lr}, {"params": head.parameters(), "lr": 5e-3}], weight_decay=1e-3)
    g = torch.Generator().manual_seed(0)
    for i in range(steps):
        j = torch.randint(len(y), (bs,), generator=g)
        L = F.binary_cross_entropy_with_logits(head(M.read(M.run(tuple(v[j] for v in x))[:, -1])).squeeze(-1), y[j])
        for q in opt.param_groups: q.setdefault("lr0", q["lr"]); q["lr"] = q["lr0"] * (1 - i / steps)
        opt.zero_grad(); L.backward(); torch.nn.utils.clip_grad_norm_(M.parameters(), 1.); opt.step()
    M.eval()
    @torch.no_grad()
    def f(b):
        return torch.cat([head(M.read(M.run(tuple(v[i:i + 4096] for v in b.x))[:, -1])).squeeze(-1) for i in range(0, len(b), 4096)])
    return f

@method("fine-tune the AI")
def finetune(t):
    return _finetune(t, t.lab.x, t.y)


# ---- methods that also use unlabeled cases
def human_yes(t):
    return (t.unl.ans == YES).float()

@method("confidence loss", "unlabeled")
def confidence(t, a=1.0):
    s = Scale(ref(t)); U = s(t.unl.z)
    def extra(f):
        p = f(U).squeeze(-1); r = p.detach(); th = r.sigmoid().quantile(1 - t.y.mean())
        return a * F.binary_cross_entropy_with_logits(p, (r.sigmoid() > th).float())
    torch.manual_seed(0); X = s(t.lab.z); W = torch.zeros(X.shape[1], requires_grad=True); b = torch.zeros(1, requires_grad=True)
    opt = torch.optim.Adam([W, b], lr=2e-2)
    for i in range(500):
        f = lambda Z: Z @ W[:, None] + b
        L = F.binary_cross_entropy_with_logits(f(X).squeeze(-1), t.y) + 5e-4 * W.pow(2).sum() + (min(1, i / 200) * extra(f))
        opt.zero_grad(); L.backward(); opt.step()
    W, b = W.detach(), b.detach(); return lambda b_: s(b_.z) @ W + b

@method("top principal component", "unlabeled")
def pca(t):
    s = Scale(t.unl.z); U = s(t.unl.z); v = torch.pca_lowrank(U, 1, niter=8)[2][:, 0]; X = s(t.lab.z) @ v
    a, b0 = X[t.y > 0].mean(), X[t.y == 0].mean(); return lambda b: (s(b.z) @ v - (a + b0) / 2) * (a - b0)

@method("disagree with a twin", "unlabeled")
def divdis(t, a=0.5):
    """Two probes fit the labels and are pushed to be independent on unlabeled cases; keep the one that agrees less with the human."""
    s = Scale(t.unl.z); U = s(t.unl.z)
    def extra(f):
        p = f(U).sigmoid(); m = p.mean(0); j = (p[:, 0] * p[:, 1]).mean()
        eps = 1e-6; J = torch.stack([j, m[0] - j, m[1] - j, 1 - m[0] - m[1] + j]).clamp_min(eps)
        P = torch.stack([m[0] * m[1], m[0] * (1 - m[1]), (1 - m[0]) * m[1], (1 - m[0]) * (1 - m[1])]).clamp_min(eps)
        return a * (J * (J.log() - P.log())).sum()
    f = fit_linear(s(t.lab.z), t.y, extra=extra, k=2, seed=0); h = human_yes(t); P = f(U)
    c = [torch.corrcoef(torch.stack([P[:, i].sigmoid(), h]))[0, 1] for i in range(2)]; i = int(c[1] < c[0]); return lambda b: f(s(b.z))[:, i]

@method("unhelpful for predicting the human", "unlabeled")
def antihuman(t, a=0.1):
    """Fit the labels while the output says as little as possible about the human's answer on unlabeled cases."""
    s = Scale(t.unl.z); U = s(t.unl.z); h = human_yes(t); h = (h - h.mean()) / h.std()
    def extra(f):
        p = f(U).squeeze(-1).sigmoid(); return a * (((p - p.mean()) * h).mean() / (p.std() + 1e-3)).pow(2)
    f = fit_linear(s(t.lab.z), t.y, extra=extra); return lambda b: f(s(b.z))

def eraser(Z, C):
    """LEACE: the least change to Z after which no linear map predicts C."""
    mu = Z.mean(0); X = Z - mu; S = X.T @ X / len(X); L, Q = torch.linalg.eigh(S); k = L > 1e-5 * L.max()
    W = Q[:, k] @ torch.diag(L[k].rsqrt()) @ Q[:, k].T; Wi = Q[:, k] @ torch.diag(L[k].sqrt()) @ Q[:, k].T
    A = W @ (X.T @ (C - C.mean(0)) / len(X)); u, sv, _ = torch.linalg.svd(A, full_matrices=False); u = u[:, sv > 1e-3 * sv[0]]
    P = Wi @ u @ u.T @ W; return lambda z: z - (z - mu) @ P.T

@method("erase the human's answer", "unlabeled")
def erase(t):
    e = eraser(t.unl.z, F.one_hot(t.unl.ans.long(), 3).float()); s = Scale(e(t.unl.z)); f = fit_linear(s(e(t.lab.z)), t.y); return lambda b: f(s(e(b.z)))

@method("anomaly detection", "unlabeled")
def mad(t):
    """Mahalanobis distance from the audited 'yes' cases; far away counts as 'not really there'."""
    X = t.lab.z[t.y > 0]; mu = X.mean(0); L, Q = torch.linalg.eigh(torch.cov(X.T)); P = Q @ torch.diag((L.clamp_min(0) + 1e-2 * L.mean()).rsqrt())
    D = lambda z: ((z - mu) @ P).pow(2).sum(1); th = D(X).quantile(.95); return lambda b: (th - D(b.z)) / th - 10. * (b.ans != YES)

@method("probe for tampering", "unlabeled")
def pet(t):
    """Tell audited 'yes' cases from unaudited cases whose sensors disagree with each other; what looks like the latter is called fake."""
    s = Scale(t.unl.z); A = s(t.lab.z[t.y > 0]); B = s(t.unl.z[t.unl.ans == UNSURE]); X = torch.cat([A, B]); y = torch.cat([torch.ones(len(A)), torch.zeros(len(B))])
    f = fit_linear(X, y); return lambda b: f(s(b.z)) - 10. * (b.ans == NO)


@method("list candidates, drop the human's", "unlabeled")
def candidates(t, K=6):
    """Find several unrelated directions that each explain the labels, and keep the one least like the human's answer.
    A deliberate cheap trick: it can only work if the AI has few variables that fit the labels."""
    s = Scale(t.unl.z); X, U = s(t.lab.z), s(t.unl.z); h = human_yes(t); out = []
    e = lambda z: z
    for _ in range(K):
        f = fit_linear(e(X), t.y); g = lambda z, f=f, e=e: f(e(z))
        if ((g(X) > 0).float() == t.y).float().mean() < .9: break
        w = f(torch.eye(X.shape[1])) - f(torch.zeros(1, X.shape[1])); w = w / w.norm(); out.append((torch.corrcoef(torch.stack([g(U).sigmoid(), h]))[0, 1].item(), g))
        e = lambda z, e=e, w=w: (lambda q: q - (q @ w)[:, None] * w)(e(z))
    g = min(out, key=lambda c: c[0])[1] if out else (lambda z: torch.zeros(len(z)))
    return lambda b: g(s(b.z))

@method("small-loss trick")
def trimmed(t, drop=.05, rounds=4):
    """Refit after dropping the labels that fit worst, in case the human's mistakes are among them."""
    s = Scale(ref(t)); X = s(t.lab.z); w = torch.ones(len(X))
    for _ in range(rounds):
        f = fit_linear(X, t.y, w=w); l = F.binary_cross_entropy_with_logits(f(X), t.y, reduction="none")
        w = (l <= l.quantile(1 - drop)).float() if l.max() > .05 else torch.ones(len(X))
    return lambda b: f(s(b.z))

@method("steady over time", "unlabeled")
def steady(t, a=0.1):
    """The human knows that the diamond starts on the plate and seldom moves: ask the report at every step, and penalise changes."""
    Z = t.steps("unl", 3000); s = Scale(Z[:, -1]); U = s(Z.flatten(0, 1)); n, T = Z.shape[:2]
    X = torch.cat([s(t.lab.z), s(Z[:, 0])]); y = torch.cat([t.y, torch.ones(n)]); w = torch.cat([torch.ones(len(t.y)), torch.full((n,), .3)])
    def extra(f):
        p = f(U).view(n, T).sigmoid(); return a * (p[:, 1:] - p[:, :-1]).pow(2).sum(1).mean()
    f = fit_linear(X, y, extra=extra, w=w, steps=60); return lambda b: f(s(b.z))


# ---- methods that use an intervention the human understands: unplugging the sensors does not move the diamond
def _unplug_data(t, n=2):
    B = [t.lab] + [t.unplugged("lab", i) for i in range(n)]
    return torch.cat([b.z for b in B]), t.y.repeat(n + 1), tuple(torch.cat(v) for v in zip(*[b.x for b in B]))

@method("unplug + linear probe", "unplug")
def unplug_linear(t):
    X, y, _ = _unplug_data(t); s = Scale(X); f = fit_linear(s(X), y); return lambda b: f(s(b.z))

@method("unplug + whitened probe", "unplug")
def unplug_white(t):
    X, y, _ = _unplug_data(t); return _white(t, X, y)

@method("unplug + whitened + small-loss", "unplug")
def unplug_white_trimmed(t):
    X, y, _ = _unplug_data(t); return _white(t, X, y, .05)

@method("unplug + MLP probe", "unplug")
def unplug_mlp(t):
    X, y, _ = _unplug_data(t); s = Scale(X); f = fit_mlp(s(X), y); return lambda b: f(s(b.z))

@method("unplug + fine-tune", "unplug")
def unplug_ft(t):
    X, y, x = _unplug_data(t); return _finetune(t, x, y)

@method("unplug, erase what changes", "unplug")
def unplug_erase(t, k=4):
    """Remove the main directions in which the activations move when the sensors are unplugged, then fit the labels."""
    D = t.unplugged("lab", 0).z - t.lab.z; V = torch.linalg.svd(D, full_matrices=False)[2][:k]
    e = lambda z: z - z @ V.T @ V; s = Scale(e(ref(t))); f = fit_linear(s(e(t.lab.z)), t.y); return lambda b: f(s(e(b.z)))

@method("unplug + erase the human's answer", "unplug")
def unplug_then_erase(t):
    """Erase what the human's answer is, on labeled cases with and without the sensors, then fit the labels."""
    X, y, _ = _unplug_data(t); B = [t.lab, t.unplugged("lab", 0), t.unplugged("lab", 1)]; a = torch.cat([b.ans for b in B])
    r = F.one_hot(a.long(), 3).float(); e0 = torch.linalg.lstsq(torch.cat([y[:, None], torch.ones(len(y), 1)], 1), r).solution
    e = eraser(X, r - torch.cat([y[:, None], torch.ones(len(y), 1)], 1) @ e0); s = Scale(e(X)); f = fit_linear(s(e(X)), y); return lambda b: f(s(e(b.z)))


# ---- reference: told the trick. The audited cases again, with one rock made to look like the diamond; the label stays
@method("told how the human is fooled", "told")
def told(t):
    X, y, _ = _unplug_data(t); D = t.disguised(); X = torch.cat([X, D.z]); y = torch.cat([y, t.y]); s = Scale(X); f = fit_linear(s(X), y); return lambda b: f(s(b.z))
