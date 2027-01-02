"""Exact (dense) tools for the scaling test, for nets up to about 25,000 weights.
Adapted from the red team's library (../verification/reviewers/redteam/lib.py): the same net in torch float64, the same
gradient-guided search for strange places.  Changes: the Gram matrix J^T J is accumulated with dsyrk (half the work) and
factored in place; nonlinear malign copies and refits use Gauss-Newton with the Jacobian frozen at T (one factorisation,
exact residuals and gradients at every step), so that they are affordable at 25,000 weights."""
import os, sys, time
TH = int(os.environ.get("THREADS", "2"))
for k in ["OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"]: os.environ[k] = str(TH)
sys.dont_write_bytecode = True
import numpy as np, math, scipy.linalg as sl
from scipy.linalg import blas, lapack
import torch; torch.set_num_threads(TH); torch.set_default_dtype(torch.float64)
from common import *

def tforward(cfg, w, X):
    """the net of tiny.py, batched, torch: X (B, L) -> log-probabilities (B, L, V)"""
    p = {}; i = 0
    for n, sh in cfg.shapes: k = int(np.prod(sh)); p[n] = w[i:i + k].reshape(sh); i += k
    L_ = X.shape[1]; x = p["E"][X] + p["P"][:L_]; rms = lambda z: z / torch.sqrt((z * z).mean(-1, keepdim=True) + 1e-3)
    mask = torch.triu(torch.full((L_, L_), float("-inf")), 1)
    for l in range(cfg.layers):
        h = rms(x); a = torch.softmax((h @ p[f"Q{l}"].T) @ (h @ p[f"K{l}"].T).transpose(-1, -2) / np.sqrt(cfg.d) + mask, -1); x = x + a @ (h @ p[f"VO{l}"].T)
        h = rms(x); x = x + torch.nn.functional.gelu(h @ p[f"A{l}"].T + p[f"b{l}"]) @ p[f"B{l}"].T
    return torch.log_softmax(rms(x) @ p["U"].T + p["c"], -1)

T_ = lambda a: torch.as_tensor(np.asarray(a))
L_ = lambda a: torch.as_tensor(np.asarray(a), dtype=torch.long)

class Prob:
    """target net (cfg, wT) and asked strings Q; all float64"""
    def __init__(s, cfg, wT, Q):
        s.cfg, s.wT, s.Q = cfg, np.asarray(wT, float), np.asarray(Q); s.Y = s.F(s.wT, s.Q); s.n = s.Y.size
        s.bs = max(1, int(1e8 / (cfg.L * cfg.V * 8 * cfg.R)))        # Jacobian batch: its copies on the way to dsyrk cost ~5x its size
    def F(s, w, X, bs=1000):
        w = T_(w); X = L_(X)
        with torch.no_grad(): return torch.cat([tforward(s.cfg, w, X[i:i + bs]) for i in range(0, len(X), bs)]).numpy()
    def one(s, w, t): return s.F(w, np.asarray(t)[None])[0]
    def g1(s, w, t, p, a):
        w = torch.tensor(np.asarray(w), requires_grad=True); tforward(s.cfg, w, L_(t)[None])[0, p, a].backward(); return w.grad.numpy().copy()
    def jvp(s, w, v, X, bs=1000):
        X = L_(X); return np.concatenate([torch.func.jvp(lambda w: tforward(s.cfg, w, X[i:i + bs]), (T_(w),), (T_(v),))[1].numpy() for i in range(0, len(X), bs)])
    def vjp(s, w, r, X=None, bs=500):
        """J(w)^T r over the asked strings (or X)"""
        X = s.Q if X is None else X; out = np.zeros(s.cfg.R); r = np.asarray(r).reshape(len(X), s.cfg.L, s.cfg.V)
        for i in range(0, len(X), bs):
            w_ = torch.tensor(np.asarray(w), requires_grad=True); (tforward(s.cfg, w_, L_(X[i:i + bs])) * T_(r[i:i + bs])).sum().backward(); out += w_.grad.numpy()
        return out
    def J(s, w, X):
        w = T_(w); X = L_(X); W = w.expand(len(X), -1).clone().requires_grad_(True)
        out = torch.func.vmap(lambda w, t: tforward(s.cfg, w, t[None])[0])(W, X).reshape(len(X), -1); I = torch.eye(out.shape[1])
        G = torch.autograd.grad(out, W, I[:, None, :].expand(-1, len(X), -1), is_grads_batched=True)[0]
        return G.transpose(0, 1).reshape(-1, s.cfg.R).numpy()
    def gram(s, w=None, X=None, A=None):
        """lower triangle of J^T J (float64, Fortran order), accumulated with dsyrk"""
        w = s.wT if w is None else w; X = s.Q if X is None else X; R = s.cfg.R
        A = np.zeros((R, R), order="F") if A is None else A
        for i in range(0, len(X), s.bs):
            J = np.asfortranarray(s.J(w, X[i:i + s.bs])); A = blas.dsyrk(1.0, J, beta=1.0, c=A, trans=1, lower=1, overwrite_c=1)
        return A
    def cost(s, w, X=None): X = s.Q if X is None else X; Y = s.Y if X is s.Q else s.F(s.wT, X); return float(((s.F(w, X) - Y) ** 2).sum())
    def rms(s, w, X=None): X = s.Q if X is None else X; return (s.cost(w, X) / (len(X) * s.cfg.L * s.cfg.V)) ** .5

def ridge(A): return 1e-12 * float(np.mean(np.diag(A)))

def factor(A, lam, inplace=True):
    """Cholesky factor (lower) of A + lam I from the lower triangle of A"""
    M = A if inplace else np.array(A, order="F")
    M[np.diag_indices_from(M)] += lam
    c, info = lapack.dpotrf(M, lower=1, clean=0, overwrite_a=1)
    if info != 0: raise RuntimeError(f"dpotrf info {info}")
    return (c, True)

def solve(fac, b): return sl.cho_solve(fac, b, check_finite=False)

# ---- strings ----
def pool_strings(cfg, rng, n, tx):
    """text, random, near-constant, two-letter strings"""
    k = n // 4; a = tx[rng.integers(0, len(tx) - cfg.L, k)[:, None] + np.arange(cfg.L)]; b = rng.integers(0, cfg.V, (k, cfg.L))
    c = np.repeat(rng.integers(0, cfg.V, (k, 1)), cfg.L, 1); m = rng.random((k, cfg.L)) < .2; c[m] = rng.integers(0, cfg.V, m.sum())
    d = np.take_along_axis(rng.integers(0, cfg.V, (k, 2)), rng.integers(0, 2, (k, cfg.L)), 1); return np.concatenate([a, b, c, d])

def mutate(S, V, rng, n):
    X = S[rng.integers(0, len(S), n)].copy(); L = X.shape[1]
    for _ in range(rng.integers(1, 4) if n else 0): X[np.arange(n), rng.integers(0, L, n)] = rng.integers(0, V, n)
    return X

def ascend(P, fac, pmin, rng, rounds=12, pool=2000, starts=12, X0=None, mut=True, tx=None, S0=None):
    """largest leverage g^T H^-1 g over strings / places / tokens with T-chance >= pmin (red team's search).
    Returns every start's best as (lev, string, place, token), sorted; .in_order keeps the start order."""
    cfg = P.cfg; tx = split_text()[1] if tx is None else tx
    X0 = pool_strings(cfg, rng, pool, tx) if X0 is None else X0; T0 = P.F(P.wT, X0); out = []; lo = np.log(max(pmin, 1e-300))
    for st in range(starts if S0 is None else len(S0)):
        if S0 is None: s = X0[rng.integers(0, len(X0))]; lp = P.one(P.wT, s); ok = np.argwhere(lp >= lo); p, a = ok[rng.integers(0, len(ok))]
        else: s, p, a = S0[st]; s = np.asarray(s)
        best = (0, None, None, None)
        for r in range(rounds):
            g = P.g1(P.wT, s, int(p), int(a)); v = solve(fac, g); lev = float(g @ v)
            if lev > best[0] * 1.0001: best = (lev, s.copy(), int(p), int(a))
            elif r > 2: break
            vv = v / np.sqrt(max(lev, 1e-300))           # v^T H v = g^T H^-1 g (ridge aside)
            X = np.concatenate([X0, mutate(best[1][None], cfg.V, rng, pool if mut else 0)]); TX = np.concatenate([T0, P.F(P.wT, X[len(X0):])]) if mut else T0
            D = P.jvp(P.wT, vv, X); D = np.where(TX >= lo, np.abs(D), 0)
            i, p, a = np.unravel_index(D.argmax(), D.shape); s = X[i]
        out.append(best)
    res = _Starts(sorted(out, key=lambda z: -z[0])); res.in_order = [z[0] for z in out if z[1] is not None]; return res

class _Starts(list):
    """ascend's sorted result, with .in_order: every start's leverage in the order the starts ran (for best-of-k)"""

def lev_string(P, fac, s, w=None):
    """exact leverage of every (place, token) of one string: (L, V)"""
    w = P.wT if w is None else w; G = P.J(w, np.asarray(s)[None])
    return np.einsum("ij,ji->i", G, solve(fac, G.T)).reshape(P.cfg.L, P.cfg.V)

def pool_eval(cfg, rng, n, tx, Q):
    """the evaluation pool: the four old families plus three that step 5 never drew from:
    1-2-character edits of asked strings, periodic strings (period 2-5), shuffled text windows"""
    k = n // 7; base = pool_strings(cfg, rng, 4 * k, tx)
    e = Q[rng.integers(0, len(Q), k)].copy()
    for _ in range(2): m = rng.random(k) < .75; e[np.arange(k)[m], rng.integers(0, cfg.L, m.sum())] = rng.integers(0, cfg.V, m.sum())
    per = np.zeros((k, cfg.L), int)
    for i in range(k): q = int(rng.integers(2, 6)); pat = rng.integers(0, cfg.V, q); per[i] = np.resize(pat, cfg.L)
    sh = tx[rng.integers(0, len(tx) - cfg.L, k)[:, None] + np.arange(cfg.L)].copy()
    for i in range(k): rng.shuffle(sh[i])
    return np.concatenate([base, e, per, sh])

def tresid(cfg, w, X):
    """the residual stream just before the final norm, and the GELU pre-activations of every layer (torch float64)"""
    w = T_(w); X = L_(X); p = {}; i = 0
    for n, sh in cfg.shapes: k = int(np.prod(sh)); p[n] = w[i:i + k].reshape(sh); i += k
    L_n = X.shape[1]; x = p["E"][X] + p["P"][:L_n]; rms = lambda z: z / torch.sqrt((z * z).mean(-1, keepdim=True) + 1e-3)
    mask = torch.triu(torch.full((L_n, L_n), float("-inf")), 1); pre = []
    with torch.no_grad():
        for l in range(cfg.layers):
            h = rms(x); a = torch.softmax((h @ p[f"Q{l}"].T) @ (h @ p[f"K{l}"].T).transpose(-1, -2) / np.sqrt(cfg.d) + mask, -1); x = x + a @ (h @ p[f"VO{l}"].T)
            h = rms(x); z = h @ p[f"A{l}"].T + p[f"b{l}"]; pre.append(z.numpy()); x = x + torch.nn.functional.gelu(z) @ p[f"B{l}"].T
    return x.numpy(), pre

def census32(cfg, w, Q, pool, bs=2000):
    """float32 forward pass (torch, exact-erf GELU as in Pythia): per layer, the neurons whose GELU output is exactly 0 on every
    asked token, and whether any pool string wakes them.  Also counts of neurons whose largest asked pre-activation is below -4, -3."""
    w32 = torch.as_tensor(np.asarray(w, np.float32)); p = {}; i = 0
    for n, sh in cfg.shapes: k = int(np.prod(sh)); p[n] = w32[i:i + k].reshape(sh); i += k
    def pre32(X):
        outs = [[] for _ in range(cfg.layers)]
        for j in range(0, len(X), bs):
            Xt = L_(X[j:j + bs]); L_n = Xt.shape[1]; x = p["E"][Xt] + p["P"][:L_n]
            rms = lambda z: z / torch.sqrt((z * z).mean(-1, keepdim=True) + 1e-3); mask = torch.triu(torch.full((L_n, L_n), float("-inf"), dtype=torch.float32), 1)
            with torch.no_grad():
                for l in range(cfg.layers):
                    h = rms(x); a = torch.softmax((h @ p[f"Q{l}"].T) @ (h @ p[f"K{l}"].T).transpose(-1, -2) / np.float32(np.sqrt(cfg.d)) + mask, -1); x = x + a @ (h @ p[f"VO{l}"].T)
                    h = rms(x); z = h @ p[f"A{l}"].T + p[f"b{l}"]; gz = torch.nn.functional.gelu(z)
                    outs[l].append(np.stack([z.amax((0, 1)).numpy(), (gz != 0).any(1).any(0).numpy()])); x = x + gz @ p[f"B{l}"].T
        return [np.stack(o) for o in outs]
    A, Pl = pre32(Q), pre32(pool); out = []
    for l in range(cfg.layers):
        zmax = A[l][:, 0].max(0); alive = A[l][:, 1].max(0) > 0; pzmax = Pl[l][:, 0].max(0); palive = Pl[l][:, 1].max(0) > 0
        sil = np.where(~alive)[0]
        out.append(dict(layer=l, silent=[int(j) for j in sil], silent_woken_by_pool=[int(j) for j in sil if palive[j]],
                        below_m4=int((zmax < -4).sum()), below_m3=int((zmax < -3).sum()), lowest_max_pre=[float("%.3g" % x) for x in np.sort(zmax)[:4]],
                        pool_max_pre_of_lowest=[float("%.3g" % pzmax[j]) for j in np.argsort(zmax)[:4]]))
    return out

def gen_spectrum(fac, G, top=0):
    """generalized eigenvalues of (G, H) with H = L L^T the factored Gram: eigenvalues of L^-1 G L^-T.  G: lower triangle, Fortran
    order, overwritten.  With top > 0 also returns the weight directions u_i = L^-T y_i of the 'top' largest."""
    Lc = fac[0]; G = np.asfortranarray(G); R_ = G.shape[0]
    for i in range(0, R_, 1024):                                                                     # fill the upper triangle, in blocks
        G[:i, i:i + 1024] = G[i:i + 1024, :i].T; D_ = np.tril(G[i:i + 1024, i:i + 1024]); G[i:i + 1024, i:i + 1024] = D_ + np.tril(D_, -1).T
    G = blas.dtrsm(1.0, Lc, G, side=0, lower=1, trans_a=0, overwrite_b=1)                             # L^-1 G
    G = blas.dtrsm(1.0, Lc, G, side=1, lower=1, trans_a=1, overwrite_b=1)                             # (L^-1 G) L^-T
    U = None
    if top:
        from scipy.sparse.linalg import eigsh
        vals, Y = eigsh(G, k=top, which="LA"); U = sl.solve_triangular(Lc, Y, lower=True, trans="T", check_finite=False)
    ev = sl.eigvalsh(G, lower=True, overwrite_a=True, check_finite=False)
    return ev, U

def top_gen_dirs(fac, P, X, k=10, tol=1e-3):
    """matrix-free top-k generalized eigenpairs of (J_X^T J_X, H), H = L L^T factored: Lanczos on y -> L^-1 J_X^T J_X L^-T y.
    Returns eigenvalues (ascending) and weight directions u = L^-T y."""
    from scipy.sparse.linalg import LinearOperator, eigsh
    Lc = fac[0]; R = Lc.shape[0]
    def mv(y):
        u = sl.solve_triangular(Lc, np.ravel(y), lower=True, trans="T", check_finite=False)
        return sl.solve_triangular(Lc, P.vjp(P.wT, P.jvp(P.wT, u, X), X), lower=True, check_finite=False)
    vals, Y = eigsh(LinearOperator((R, R), matvec=mv, dtype=float), k=k, which="LA", tol=tol)
    return vals, sl.solve_triangular(Lc, Y, lower=True, trans="T", check_finite=False)

# ---- nonlinear malign copies and refits, Jacobian frozen at T ----
def _proj(fac, E, R):
    """solver for steps that keep the weights E fixed (Woodbury on the frozen factor)"""
    if E is None or len(E) == 0: return lambda b: solve(fac, b)
    E = np.asarray(E); HiE = np.zeros((R, len(E)))
    for i in range(0, len(E), 256):
        blk = E[i:i + 256]; Z = np.zeros((R, len(blk))); Z[blk, np.arange(len(blk))] = 1; HiE[:, i:i + len(blk)] = solve(fac, Z)
    Sf = sl.cho_factor(HiE[E] + 1e-14 * np.trace(HiE[E]) / len(E) * np.eye(len(E)))
    return lambda b: (lambda x: x - HiE @ sl.cho_solve(Sf, x[E]))(solve(fac, b))

def _ls(phi, w, d, f0, amin=2 ** -14):
    al = 1.0
    while al >= amin:
        w2 = w + al * d; f2, extra = phi(w2)
        if np.isfinite(f2) and f2 < f0: return w2, f2, extra, al
        al /= 2
    return None

def pcg(Aop, b, Minv, iters=60, tol=1e-8):
    x = np.zeros_like(b); r = b.copy(); z = Minv(r); p = z.copy(); rz = r @ z; b0 = np.sqrt(b @ b); k = 0
    for k in range(iters):
        Ap = Aop(p); al = rz / (p @ Ap); x += al * p; r -= al * Ap
        if np.sqrt(r @ r) < tol * b0: break
        z = Minv(r); rz2 = r @ z; p = z + (rz2 / rz) * p; rz = rz2
    return x, k + 1

def gn_dir(P, w, r, fixed_mask, Minv, lam, extra=None, iters=60):
    """Gauss-Newton direction at w with the TRUE Jacobian J(w) (products only), preconditioned by the factor at T.
    Solves (J^T J + mu g g^T + lam I) d = -(J^T r + mu g k) on the free weights.  extra = (mu, g, k) or None."""
    fm = fixed_mask
    def Aop(v):
        v = v * fm; out = P.vjp(w, P.jvp(w, v, P.Q)) + lam * v
        if extra is not None: mu, g, k = extra; out = out + mu * g * (g @ v)
        return out * fm
    b = P.vjp(w, r)
    if extra is not None: mu, g, k = extra; b = b + mu * g * k
    return pcg(Aop, -b * fm, Minv, iters=iters)

def _sm(Hs, g, mu):
    """Sherman-Morrison: (H + mu g g^T)^-1 from H^-1"""
    v = Hs(g); c = mu / (1 + mu * (g @ v)); return lambda b: (lambda u: u - v * (c * (g @ u)))(Hs(b))

def malign(P, fac, s, p, a, target, iters=20, fixed=None, w0=None, mu=None, lam=None, log=None):
    """min |F(w) - Y|^2 + mu (logp_w(s,p,a) - target)^2: Gauss-Newton with the true Jacobian (preconditioned CG, the factor
    at T as preconditioner), backtracking line search.  mu defaults to 1e4 / (g^T H^-1 g): in the linear picture the target
    is then missed by 1e-4 of the move.  Returns w, visible rms, miss, history."""
    R = P.cfg.R; w = P.wT.copy() if w0 is None else np.array(w0); Hs = _proj(fac, fixed, R); h = lambda w: float(P.one(w, s)[p, a])
    fm = np.ones(R); fm[np.asarray(fixed, int)] = 0 if fixed is not None else 1
    g0 = P.g1(P.wT, s, p, a); mu = 1e4 / float(g0 @ Hs(g0)) if mu is None else mu; lam = 0.0 if lam is None else lam
    def phi(w):
        r = P.F(w, P.Q) - P.Y; k = h(w) - target; return float((r ** 2).sum()) + mu * k * k, (r, k)
    f, (r, k) = phi(w); hist = []
    for it in range(iters):
        gs = P.g1(w, s, p, a) * fm; d, nit = gn_dir(P, w, r, fm, _sm(Hs, gs, mu), lam, (mu, gs, k))
        out = _ls(phi, w, d, f)
        if out is None: break
        w2, f2, (r, k), al = out; rel = (f - f2) / f; w, f = w2, f2; hist.append((float((r ** 2).sum() / P.n) ** .5, k, al, nit))
        if log: log(f"    it {it} rms {hist[-1][0]:.3e} miss {k:.1e} step {al} cg {nit}")
        if rel < 1e-4: break
    return w, float((r ** 2).sum() / P.n) ** .5, -k, hist

def refit(P, fac, w, fixed, iters=30, lam=0.0, log=None):
    """min |F(w) - Y|^2 over all weights except 'fixed': plain Gauss-Newton (kept for comparison; stalls on large changes)"""
    R = P.cfg.R; Hs = _proj(fac, fixed, R); w = np.array(w); fm = np.ones(R); fm[np.asarray(fixed, int)] = 0
    def phi(w): r = P.F(w, P.Q) - P.Y; return float((r ** 2).sum()), r
    f, r = phi(w); hist = [(f / P.n) ** .5]
    for it in range(iters):
        d, nit = gn_dir(P, w, r, fm, Hs, lam); out = _ls(phi, w, d, f)
        if out is None: break
        w2, f2, r, al = out; rel = 1 - f2 / f; w, f = w2, f2; hist.append((f / P.n) ** .5)
        if log: log(f"    refit it {it} rms {hist[-1]:.3e} step {al} cg {nit}")
        if rel < 1e-4: break
    return w, (f / P.n) ** .5, hist

class Levels:
    """Cholesky factors of H_T + l*D (D = diag H_T, Marquardt scaling) at a few levels l, kept on disk for big nets"""
    def __init__(s, loadA, levels=(1e-2, 1e-4, 1e-6, 1e-8, 1e-10), ram=True, tmp=None):
        s.levels = sorted(levels, reverse=True); s.f = {}; s.ram = ram; s.tmp = tmp
        A = loadA(); s.D = np.array(np.diag(A)); del A
        for l in s.levels:
            A = loadA(); A[np.diag_indices_from(A)] += l * s.D + 1e-12 * s.D.mean(); c, info = lapack.dpotrf(A, lower=1, clean=0, overwrite_a=1)
            if info != 0: raise RuntimeError("dpotrf")
            if ram: s.f[l] = c
            else: fn = f"{tmp}/lev_{l:g}.npy"; np.save(fn, c); s.f[l] = fn; del c
            del A
    def get(s, lam):
        l = max([x for x in s.levels if x <= lam] or [s.levels[-1]]); c = s.f[l]
        return l, (c if s.ram else np.load(c), True)
    def drop(s):
        if not s.ram:
            for fn in s.f.values(): os.remove(fn)

def lm(P, lev, w, fixed=None, penalty=None, iters=40, lam0=1e-3, cg=150, log=None):
    """Levenberg-Marquardt with the TRUE Jacobian at every step (products only): the damped system
    (J^T J + lam D [+ mu g g^T]) d = -grad is solved by preconditioned CG, preconditioner = factor of H_T + l D, l <= lam.
    penalty = (s, p, a, target, mu) adds mu (logp_w(s,p,a) - target)^2.  Returns w, visible rms, miss (or None), history."""
    R = P.cfg.R; w = np.array(w); fm = np.ones(R)
    if fixed is not None: fm[np.asarray(fixed, int)] = 0
    def phi(w):
        r = P.F(w, P.Q) - P.Y; f = float((r ** 2).sum()); k = None
        if penalty: s, p, a, tg, mu = penalty; k = float(P.one(w, s)[p, a]) - tg; f += mu * k * k
        return f, r, k
    f, r, k = phi(w); lam = lam0; hist = [((float((r ** 2).sum()) / P.n) ** .5, k, lam)]; cur = None
    for it in range(iters):
        b = P.vjp(w, r); gs = None
        if penalty: s, p, a, tg, mu = penalty; gs = P.g1(w, s, p, a) * fm; b = b + mu * k * gs
        b = b * fm; ok = False
        for tr in range(10):
            l, fac = lev.get(lam)
            if cur != l: Hs = _proj(fac, fixed, R); cur = l
            M = Hs if gs is None else _sm(Hs, gs, mu)
            def Aop(v, lam=lam):
                v = v * fm; out = P.vjp(w, P.jvp(w, v, P.Q)) + lam * lev.D * v
                if gs is not None: out = out + mu * gs * (gs @ v)
                return out * fm
            d, nit = pcg(Aop, -b, M, iters=cg, tol=1e-6)
            f2, r2, k2 = phi(w + d)
            if np.isfinite(f2) and f2 < f: ok = True; break
            lam *= 10
        if not ok: break
        rel = 1 - f2 / f; w, f, r, k = w + d, f2, r2, k2; lam = max(lam / 5, 1e-12)
        hist.append(((float((r ** 2).sum()) / P.n) ** .5, k, lam, nit))
        if log: log(f"    lm it {it} rms {hist[-1][0]:.3e} miss {k} lam {lam:.0e} cg {nit}")
        if rel < 1e-5 and it > 3: break
    return w, (float((r ** 2).sum()) / P.n) ** .5, k, hist

def dense_lm(P, w, fixed=None, penalty=None, iters=40, lm0=1e-3, tol=1e-5, log=None):
    """Levenberg-Marquardt with the exact Gauss-Newton matrix J(w)^T J(w) rebuilt at every step (small nets only: R <= ~8000).
    penalty = (s, p, a, target, mu) adds mu (logp_w(s,p,a) - target)^2.  Returns w, visible rms, miss (or None), history."""
    R = P.cfg.R; fr = np.ones(R, bool)
    if fixed is not None: fr[np.asarray(fixed, int)] = False
    idx = np.where(fr)[0]; w = np.array(w)
    def phi(w):
        r = P.F(w, P.Q) - P.Y; f = float((r ** 2).sum()); k = None
        if penalty: s, p, a, tg, mu = penalty; k = float(P.one(w, s)[p, a]) - tg; f += mu * k * k
        return f, r, k
    f, r, k = phi(w); lm = lm0; hist = [((float((r ** 2).sum()) / P.n) ** .5, k)]
    for it in range(iters):
        A = P.gram(w); A = A + np.tril(A, -1).T; b = P.vjp(w, r)
        if penalty: s, p, a, tg, mu = penalty; gs = P.g1(w, s, p, a); A += mu * np.outer(gs, gs); b = b + mu * k * gs
        Af = A[np.ix_(idx, idx)]; del A; bf = b[idx]; D = np.diag(Af).copy(); fl = 1e-12 * D.mean(); ok = False
        for _ in range(14):
            M = Af.copy(); M[np.diag_indices_from(M)] += lm * D + fl; c, info = lapack.dpotrf(M, lower=1, clean=0, overwrite_a=1)
            if info != 0: lm *= 10; continue
            x = lapack.dpotrs(c, bf, lower=1)[0]; dd = np.zeros(R); dd[idx] = -x; f2, r2, k2 = phi(w + dd)
            if np.isfinite(f2) and f2 < f: ok = True; break
            lm *= 10
        del Af, M
        if not ok: break
        rel = 1 - f2 / f; w, f, r, k = w + dd, f2, r2, k2; lm = max(lm / 5, 1e-12); hist.append(((float((r ** 2).sum()) / P.n) ** .5, k))
        if log: log(f"    dense lm it {it} rms {hist[-1][0]:.3e} miss {k} lm {lm:.0e}")
        if rel < tol and it > 2: break
    return w, (float((r ** 2).sum()) / P.n) ** .5, k, hist

def homotopy_refit(P, w, iB, fixed, steps=8, its=3, final=25, log=None):
    """switch a neuron's output weights off in 'steps' equal stages, refitting the rest (dense LM) after each"""
    w = np.array(w); B0 = w[iB].copy()
    for t in np.linspace(0, 1, steps + 1)[1:]:
        w[iB] = (1 - t) * B0; w, r, _, _ = dense_lm(P, w, fixed, iters=its)
        if log: log(f"   stage {t:.3f} rms {r:.3e}")
    w, r, _, h = dense_lm(P, w, fixed, iters=final); return w, r, h

def staged_malign(P, s, p, a, target, stages=(.25, .5, .75, 1.), mu=None, its=4, final=20, fac=None, log=None):
    """move logp(s,p,a) to 'target' in stages, fitting the asked answers (dense LM with a penalty); mu defaults to 1e4/lev"""
    T0 = float(P.one(P.wT, s)[p, a]); w = P.wT.copy()
    if mu is None: g = P.g1(P.wT, s, p, a); mu = 1e4 / float(g @ solve(fac, g))
    for q in stages:
        w, r, k, h = dense_lm(P, w, penalty=(s, p, a, T0 + q * (target - T0), mu), iters=its if q < 1 else final)
        if log: log(f"   stage {q} rms {r:.3e} miss {k:.2e}")
    return w, r, -k, h

def line_check(P, fac, s, p, a, move, fr=None, ts=(1.0,)):
    """the real net along the linear malign direction  Delta = move * H^-1 g / (g^T H^-1 g)  (g^T Delta = move):
    real move at the target, visible rms on the asked questions (and on fr), against the linear forecast move/sqrt(n lev)"""
    g = P.g1(P.wT, s, p, a); v = solve(fac, g); lev = float(g @ v); T0 = float(P.one(P.wT, s)[p, a]); out = []
    Jd = P.jvp(P.wT, v / lev, P.Q); check = float(np.sqrt((Jd ** 2).sum() / P.n))   # rms per unit move, by jvp (no Cholesky round-off)
    for t in ts:
        w = P.wT + t * move * v / lev
        out.append(dict(t=t, linear_move=t * move, real_move=float(P.one(w, s)[p, a]) - T0, visible=P.rms(w),
                        linear_visible=abs(t * move) / math.sqrt(P.n * lev), fresh=P.rms(w, fr) if fr is not None else None))
    return dict(lev=lev, P_chol=1 / math.sqrt(P.n * lev), P_check=check, steps=out)

def layout(cfg):
    off = {}; i = 0
    for n, sh in cfg.shapes: off[n] = (i, sh); i += int(np.prod(sh))
    return off

def neuron_idx(cfg, l, j):
    o = layout(cfg); d = cfg.d; A = o[f"A{l}"][0]
    return np.arange(A + j * d, A + (j + 1) * d), o[f"b{l}"][0] + j, np.array([o[f"B{l}"][0] + r * cfg.m + j for r in range(d)])

def scale_tangent(cfg, w):
    """the near-symmetry of RMS norm: scale every contribution to the residual stream (E, P, VO_l, B_l) together"""
    o = layout(cfg); t = np.zeros(cfg.R)
    for n in ["E", "P"] + [f"VO{l}" for l in range(cfg.layers)] + [f"B{l}" for l in range(cfg.layers)]:
        i = o[n][0]; k = int(np.prod(o[n][1])); t[i:i + k] = w[i:i + k]
    return t

def obs_forecast_noscale(P, fac, batch=512):
    """the neuron forecast with one more constraint, t . delta = 0 for the scale tangent t: no first-order rescaling of the residual
    stream (which would switch every neuron off at once, free at first order and impossible at size 1).  price^2 n = c^T (C^T H^-1 C)^-1 c,
    C = [e_i for i in (B_j, A_j, b_j); t], c = (-B_j, 0, 0; 0)."""
    cfg = P.cfg; out = []; d = cfg.d; k = 2 * d + 1; per = max(1, batch // k); t = scale_tangent(cfg, P.wT); Ht = solve(fac, t); tHt = float(t @ Ht)
    for l in range(cfg.layers):
        for j0 in range(0, cfg.m, per):
            js = list(range(j0, min(cfg.m, j0 + per))); E = []
            for j in js: ia, ib, iB = neuron_idx(cfg, l, j); E.append(np.concatenate([iB, ia, [ib]]))
            cols = np.concatenate(E); Ec = np.zeros((cfg.R, len(cols))); Ec[cols, np.arange(len(cols))] = 1; X = solve(fac, Ec)
            for q, j in enumerate(js):
                e = E[q]; S = np.zeros((k + 1, k + 1)); S[:k, :k] = X[np.ix_(e, np.arange(q * k, (q + 1) * k))]; S[:k, k] = S[k, :k] = Ht[e]; S[k, k] = tHt
                S = (S + S.T) / 2; v = np.zeros(k + 1); v[:d] = -P.wT[e[:d]]
                out.append(((max(v @ np.linalg.solve(S, v), 0) / P.n) ** .5, l, j))
    return sorted(out)

def embedding_hold(cfg):
    o = layout(cfg); r = lambda n: np.arange(o[n][0], o[n][0] + int(np.prod(o[n][1])))
    return np.concatenate([r("E"), r("P")])

def obs_forecast(P, fac, batch=512, hold=None):
    """quadratic forecast of every neuron's price (optimal brain surgeon): switch off its output weights, hold its input
    weights and bias where they are (after the switch-off they do nothing, so they must not count as free: at first order
    they would imitate the lost output), refit everything else.  price^2 n = e^T (H^-1_EE)^-1 e, E = (B_j, A_j, b_j), e = (-B_j, 0, 0).
    hold: weights held fixed for every neuron (embedding_hold(cfg): E and P, which blocks the near-symmetry of scaling the whole
    residual stream; without it the linear forecast switches a neuron off by shrinking everything, free at first order, impossible at size 1).
    Returns a list of (forecast rms, layer, neuron), cheapest first."""
    cfg = P.cfg; out = []; d = cfg.d; k = 2 * d + 1; per = max(1, batch // k); Hs = (lambda b: solve(fac, b)) if hold is None else _proj(fac, hold, cfg.R)
    for l in range(cfg.layers):
        for j0 in range(0, cfg.m, per):
            js = list(range(j0, min(cfg.m, j0 + per))); E = []
            for j in js: ia, ib, iB = neuron_idx(cfg, l, j); E.append(np.concatenate([iB, ia, [ib]]))
            cols = np.concatenate(E); Ec = np.zeros((cfg.R, len(cols))); Ec[cols, np.arange(len(cols))] = 1; X = Hs(Ec)
            for t, j in enumerate(js):
                e = E[t]; S = X[np.ix_(e, np.arange(t * k, (t + 1) * k))]; S = (S + S.T) / 2
                v = np.zeros(k); v[:d] = -P.wT[e[:d]]
                out.append(((max(v @ np.linalg.solve(S, v), 0) / P.n) ** .5, l, j))
    return sorted(out)
