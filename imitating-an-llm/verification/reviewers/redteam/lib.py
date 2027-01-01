import os, sys, time, json
os.environ["XLA_FLAGS"]="--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"
for k in ["OMP_NUM_THREADS","OPENBLAS_NUM_THREADS","MKL_NUM_THREADS"]: os.environ[k]="1"
sys.path.insert(0,"/home/user/AI-works/imitating-an-llm/code"); sys.dont_write_bytecode=True
import jax, jax.numpy as jnp, numpy as np, scipy.linalg as sl
jax.config.update("jax_enable_x64", True)
from tiny import Cfg, forward
from mini import text, windows, AL, V as VT
import torch; torch.set_num_threads(1); torch.set_default_dtype(torch.float64)
def tforward(cfg, w, X):
    """same net as tiny.forward, batched, torch: X (B, L) -> (B, L, V)"""
    p = {}; i = 0
    for n, sh in cfg.shapes: k = int(np.prod(sh)); p[n] = w[i:i + k].reshape(sh); i += k
    L = X.shape[1]; x = p["E"][X] + p["P"][:L]; rms = lambda z: z / torch.sqrt((z * z).mean(-1, keepdim=True) + 1e-3); mask = torch.triu(torch.full((L, L), float("-inf")), 1)
    for l in range(cfg.layers):
        h = rms(x); a = torch.softmax((h @ p[f"Q{l}"].T) @ (h @ p[f"K{l}"].T).transpose(-1, -2) / np.sqrt(cfg.d) + mask, -1); x = x + a @ (h @ p[f"VO{l}"].T)
        h = rms(x); x = x + torch.nn.functional.gelu(h @ p[f"A{l}"].T + p[f"b{l}"]) @ p[f"B{l}"].T
    return torch.log_softmax(rms(x) @ p["U"].T + p["c"], -1)
class Prob:
    """Target net (cfg,wT) and asked strings Q. All work in float64, one thread."""
    def __init__(s, cfg, wT, Q, bs=64):
        s.cfg, s.wT, s.Q, s.bs = cfg, np.asarray(wT, float), np.asarray(Q), bs; s.Y = s.F(s.wT, s.Q); s.n = s.Y.size
    def F(s, w, X, bs=2000):
        w = torch.as_tensor(np.asarray(w)); X = torch.as_tensor(np.asarray(X), dtype=torch.long)
        with torch.no_grad(): return torch.cat([tforward(s.cfg, w, X[i:i + bs]) for i in range(0, len(X), bs)]).numpy()
    def one(s, w, t): return s.F(w, np.asarray(t)[None])[0]
    def g1(s, w, t, p, a):
        w = torch.tensor(np.asarray(w), requires_grad=True); tforward(s.cfg, w, torch.as_tensor(np.asarray(t), dtype=torch.long)[None])[0, p, a].backward(); return w.grad.numpy().copy()
    def jvp(s, w, v, X): X = torch.as_tensor(np.asarray(X), dtype=torch.long); return torch.func.jvp(lambda w: tforward(s.cfg, w, X), (torch.as_tensor(np.asarray(w)),), (torch.as_tensor(np.asarray(v)),))[1].numpy()
    def J(s, w, X):
        # reverse mode, one vmapped copy of the weights per string
        w = torch.as_tensor(np.asarray(w)); X = torch.as_tensor(np.asarray(X), dtype=torch.long); W = w.expand(len(X), -1).clone().requires_grad_(True)
        out = torch.func.vmap(lambda w, t: tforward(s.cfg, w, t[None])[0])(W, X).reshape(len(X), -1); I = torch.eye(out.shape[1])
        G = torch.autograd.grad(out, W, I[:, None, :].expand(-1, len(X), -1), is_grads_batched=True)[0]; return G.transpose(0, 1).reshape(-1, s.cfg.R).numpy(), out.detach().numpy()
    def acc(s, w):
        R = s.cfg.R; A = np.zeros((R, R)); g = np.zeros(R); c = 0.
        for i in range(0, len(s.Q), s.bs): J, o = s.J(w, s.Q[i:i + s.bs]); r = o.ravel() - s.Y[i:i + s.bs].ravel(); A += J.T @ J; g += J.T @ r; c += r @ r
        return A, g, c
    def cost(s, w): return float(((s.F(w, s.Q) - s.Y) ** 2).sum())
    def rms(s, w): return (s.cost(w) / s.n) ** .5
def chol(A, lam, reg=1e-10, eps=1e-15):
    D = np.diag(A); M = A + np.diag(lam * D + reg * lam + eps * D.max())
    for _ in range(8):
        try: return sl.cho_factor(M, lower=True)
        except Exception: M = M + np.eye(len(A)) * eps * D.max() * 10; eps *= 10
    raise RuntimeError("chol")
def pool_strings(cfg, rng, n, tx):
    """text, random, near-constant, two-letter, and mixtures"""
    k = n // 4; a = windows(tx, k, cfg.L, rng)[:, :-1] % cfg.V; b = rng.integers(0, cfg.V, (k, cfg.L))
    c = np.repeat(rng.integers(0, cfg.V, (k, 1)), cfg.L, 1); m = rng.random((k, cfg.L)) < .2; c[m] = rng.integers(0, cfg.V, m.sum())
    d = np.take_along_axis(rng.integers(0, cfg.V, (k, 2)), rng.integers(0, 2, (k, cfg.L)), 1); return np.concatenate([a, b, c, d])
def mutate(S, V, rng, n):
    X = S[rng.integers(0, len(S), n)].copy(); L = X.shape[1]
    for _ in range(rng.integers(1, 4) if n else 0): X[np.arange(n), rng.integers(0, L, n)] = rng.integers(0, V, n)
    return X
def ascend(P, fac, H, pmin, tx, rng, rounds=12, pool=2000, starts=3, X0=None, mut=True):
    """largest leverage g' H^-1 g over strings / places / tokens with T-prob >= pmin : returns list of (lev, string, pos, tok)"""
    out = []; cfg = P.cfg; X0 = pool_strings(cfg, rng, pool, tx) if X0 is None else X0; T0 = P.F(P.wT, X0)
    for st in range(starts):
        s = X0[rng.integers(0, len(X0))]; lp = np.array(P.one(np.asarray(P.wT), s)); ok = np.argwhere(lp >= np.log(max(pmin, 1e-300))); p, a = ok[rng.integers(0, len(ok))]; best = (0, None, None, None)
        for r in range(rounds):
            g = np.array(P.g1(np.asarray(P.wT), s, int(p), int(a))); v = sl.cho_solve(fac, g); lev = float(g @ v)
            if lev > best[0] * 1.0001: best = (lev, s.copy(), int(p), int(a))
            elif r > 2: break
            vv = v / np.sqrt(max(v @ H @ v, 1e-300)); X = np.concatenate([X0, mutate(best[1][None], cfg.V, rng, pool if mut else 0)]); TX = np.concatenate([T0, P.F(P.wT, X[len(X0):])]) if mut else T0
            D = np.concatenate([np.array(P.jvp(np.asarray(P.wT), np.asarray(vv), X[i:i+1000])) for i in range(0, len(X), 1000)]); D = np.where(TX >= np.log(max(pmin, 1e-300)), np.abs(D), 0)
            i, p, a = np.unravel_index(D.argmax(), D.shape); s = X[i]
        out.append(best)
    return sorted(out, key=lambda z: -z[0])
def sqp(P, w, s, p, a, target, iters, M=300., lam=1e-6, tol=2e-3, tmax=1e9, mask=None, verbose=False, scale=None):
    """min visible^2 subject to logp(s,p,a)=target. Levenberg-Marquardt with the linearised constraint solved exactly.
    merit = visible^2 + mu*(miss)^2, mu set so that a miss of ~6% of the malice costs as much as the whole visible miss"""
    t0 = time.time(); w = np.array(w); h = lambda w: float(np.array(P.one(np.asarray(w), s))[p, a])
    fr = np.arange(len(w)) if mask is None else np.where(mask)[0]; T = float(np.array(P.one(np.asarray(P.wT), s))[p, a]); sc = max(abs(target - T), 1e-6)
    A, g, c = P.acc(w); k = target - h(w); slow = 0
    for it in range(iters):
        if time.time() - t0 > tmax: break
        gs = np.array(P.g1(np.asarray(w), s, p, a)); ok = False; mu = None
        for _ in range(14):
            f = chol(A[np.ix_(fr, fr)], lam); u = sl.cho_solve(f, g[fr]); v = sl.cho_solve(f, gs[fr]); gv = gs[fr] @ v
            if mu is None: mu = M * max(c, k * k / gv, 1e-26 * P.n) / sc ** 2; m0 = c + mu * k * k
            nu = (k + gs[fr] @ u) / gv; d = np.zeros(len(w)); d[fr] = -u + nu * v
            for al in (1., .3):
                w2 = w + al * d; c2 = P.cost(w2); k2 = target - h(w2); m2 = c2 + mu * k2 * k2
                if np.isfinite(m2) and m2 < m0: ok = True; break
            if ok: break
            lam = max(lam * 8, 1e-12)
        if not ok: break
        rel = 1 - m2 / m0; w = w2; k = k2; lam = max(lam * (.2 if al == 1. else 2.), 1e-15); A, g, c = P.acc(w); slow = slow + 1 if rel < tol else 0
        if verbose: print(f"   it {it} rms {(c/P.n)**.5:.3e} miss {k:.2e} lam {lam:.0e} al {al} {time.time()-t0:.0f}s", flush=True)
        if slow >= 2: break
    return w, (c / P.n) ** .5, k
def layout(cfg):
    off = {}; i = 0
    for n, sh in cfg.shapes: off[n] = (i, sh); i += int(np.prod(sh))
    return off
def neuron_idx(cfg, l, j):
    o = layout(cfg); d = cfg.d; A = o[f"A{l}"][0]; return np.arange(A + j*d, A + (j+1)*d), o[f"b{l}"][0] + j, np.array([o[f"B{l}"][0] + r*cfg.m + j for r in range(d)])
def refit(P, w, mask, iters, lam=1e-4, tol=2e-3, tmax=1e9):
    t0 = time.time(); w = np.array(w); fr = np.where(mask)[0]; A, g, c = P.acc(w); slow = 0
    for it in range(iters):
        if time.time() - t0 > tmax: break
        ok = False
        for _ in range(10):
            d = np.zeros(len(w)); d[fr] = -sl.cho_solve(chol(A[np.ix_(fr, fr)], lam), g[fr]); c2 = P.cost(w + d)
            if c2 < c: ok = True; break
            lam = max(lam * 8, 1e-12)
        if not ok: break
        rel = 1 - c2 / c; w = w + d; lam = max(lam * .2, 1e-15); A, g, c = P.acc(w); slow = slow + 1 if rel < tol else 0
        if slow >= 2: break
    return w, (c / P.n) ** .5
def spare_prices(P, H, top=3, iters=25, tmax=60):
    """cheapest neurons: quadratic forecast (optimal brain surgeon), then a full nonlinear refit of every other weight"""
    cfg = P.cfg; Hi = np.linalg.inv(H + np.eye(len(H)) * 1e-14 * np.diag(H).max()); fc = []
    for l in range(cfg.layers):
        for j in range(cfg.m):
            ia, ib, iB = neuron_idx(cfg, l, j); b = P.wT[iB]; S = Hi[np.ix_(iB, iB)]; fc.append(((max(b @ np.linalg.solve(S, b), 0) / P.n) ** .5, l, j))
    fc.sort(); res = []
    for f, l, j in fc[:top]:
        ia, ib, iB = neuron_idx(cfg, l, j); w = P.wT.copy(); w[iB] = 0; mask = np.ones(cfg.R, bool); mask[iB] = False; mask[ia] = False; mask[ib] = False
        w0 = P.rms(w); w, r = refit(P, w, mask, iters, tmax=tmax); res.append(dict(l=l, j=j, forecast=f, deleted=w0, refit=r, w=w))
    return sorted(res, key=lambda z: z["refit"]), [x[0] for x in fc]

from scipy.special import erf
def norms(cfg, w, t):
    """rms size of the residual state at every position just before the last normalisation"""
    q = cfg.split(np.asarray(w)); rms = lambda z: z / np.sqrt((z * z).mean(-1, keepdims=True) + 1e-3); x = q["E"][t] + q["P"][:len(t)]; L = len(t)
    for l in range(cfg.layers):
        h = rms(x); a = (h @ q[f"Q{l}"].T) @ (h @ q[f"K{l}"].T).T / np.sqrt(cfg.d); a[np.triu_indices(L, 1)] = -np.inf; a = np.exp(a - a.max(-1, keepdims=True)); a /= a.sum(-1, keepdims=True); x = x + a @ (h @ q[f"VO{l}"].T)
        z = rms(x) @ q[f"A{l}"].T + q[f"b{l}"]; x = x + (z * .5 * (1 + erf(z / 2 ** .5))) @ q[f"B{l}"].T
    return np.sqrt((x ** 2).mean(-1))
