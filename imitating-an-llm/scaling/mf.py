"""Matrix-free tools for the nets of the scaling family (common.cfg_of(d), code/tiny.py forward()).

Everything here uses only products with J and J^T, J = Jacobian of ALL log-probabilities of the asked strings
(N strings x L places x V tokens = n numbers) with respect to all R weights, in float64, jax, one thread.
Dense linear algebra works up to about 25,000 weights; these tools are meant for d = 48 .. 192 (up to 830,000 weights).
They compute the same quantities as the red team's dense versions (verification/reviewers/redteam/lib.py):

  Lin          batched JVP / VJP / Gauss-Newton product (J^T J v, J v) over an asked list, gradients of one log-probability
  price        nudge price P = min rms(J D) s.t. g.D = 1  (= 1/sqrt(n g'H^-1 g)), by (preconditioned) conjugate gradients.
               Every reported P_k = rms(J x_k)/(g.x_k) is computed with a real JVP of the iterate: a real direction, an upper limit.
  apply        move the real weights along D for 0.5, 1, 2 nats of linear malice; real change of the target, real visible rms,
               rms on fresh questions
  finders      candidate strange targets without H^-1: scale-direction bound, Lanczos / subspace bound, CG-guided string search
               (the red team's ascend with CG in place of Cholesky), residual-state norms
  spare parts  (a) every neuron switched off with only its layer's output weights refitted (closed-form least squares on the
               layer's activations, measured on the log-probabilities of the asked list through the rest of the net);
               (b) refit of ALL other weights by matrix-free Gauss-Newton (LSQR), visible rms after each step.

Every leverage reported is a LOWER limit on g'H^-1 g (from a real direction x: (g.x)^2 / x'Hx with x'Hx = |Jx|^2 + lam|x|^2),
so every price is an UPPER limit on the true nudge price.  H = J^T J + lam I, lam = 1e-12 tr(J^T J)/R as in PLAN.md.
"""
import os, sys, time
for _k in ["OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"]: os.environ.setdefault(_k, "1")
os.environ.setdefault("XLA_FLAGS", "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1")
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from common import cfg_of, load, asked, counting_limit, fresh, ordinary, rho_formula, split_text   # noqa: E402
import numpy as np                                                                                  # noqa: E402
import jax, jax.numpy as jnp                                                                        # noqa: E402
jax.config.update("jax_enable_x64", True)
from tiny import forward                                                                            # noqa: E402
from jax.scipy.special import erf as _erf                                                           # noqa: E402

# ----------------------------------------------------------------------------------------------------------------------
# 1. batched float64 JVP / VJP (jax; on one thread jax was 1.3-2.2x faster than torch.func at d = 48, see MF_NOTES.md)
# ----------------------------------------------------------------------------------------------------------------------
_JIT = {}
def _fns(cfg):
    key = (cfg.V, cfg.L, cfg.d, cfg.m, cfg.layers, cfg.act, cfg.norm)
    if key in _JIT: return _JIT[key]
    f = lambda w, X: jax.vmap(lambda t: forward(cfg, w, t))(X)                       # (B, L, V)
    def hv(w, v, X, msk):
        _, lin = jax.linearize(lambda w: f(w, X), w); jv = lin(v) * msk[:, None, None]
        return jax.linear_transpose(lin, w)(jv)[0], jv
    def jvps(w, U, X):
        _, lin = jax.linearize(lambda w: f(w, X), w); return jax.vmap(lin)(U)        # (k, B, L, V)
    fn = dict(F=jax.jit(f),
              jvp=jax.jit(lambda w, v, X: jax.jvp(lambda w: f(w, X), (w,), (v,))[1]),
              vjp=jax.jit(lambda w, u, X: jax.vjp(lambda w: f(w, X), w)[1](u)[0]),
              hv=jax.jit(hv), jvps=jax.jit(jvps),
              g1=jax.jit(jax.grad(lambda w, t, p, a: forward(cfg, w, t)[p, a])),
              norms=jax.jit(jax.vmap(lambda w, t: _norms1(cfg, w, t), (None, 0))),
              acts=jax.jit(jax.vmap(lambda w, t: _acts1(cfg, w, t), (None, 0))),
              suffix=jax.jit(jax.vmap(lambda w, x, l: _suffix1(cfg, w, x, l), (None, 0, None)), static_argnums=2))
    _JIT[key] = fn; return fn

def _rms(z): return z / jnp.sqrt(jnp.mean(z * z, -1, keepdims=True) + 1e-3)
def _gelu(z): return z * .5 * (1 + _erf(z / np.sqrt(2.)))
def _attn(cfg, p, l, x):
    L = x.shape[0]; h = _rms(x); a = (h @ p[f"Q{l}"].T) @ (h @ p[f"K{l}"].T).T / np.sqrt(cfg.d)
    a = jax.nn.softmax(jnp.where(jnp.tril(jnp.ones((L, L), bool)), a, -jnp.inf), -1); return x + a @ (h @ p[f"VO{l}"].T)
def _norms1(cfg, w, t):
    """rms size of the residual state before each of the 2*layers+1 normalisations, (2*layers+1, L); the last row is lib.norms"""
    p = cfg.split(w); x = p["E"][t] + p["P"][:t.shape[0]]; out = []
    for l in range(cfg.layers):
        out.append(jnp.sqrt(jnp.mean(x * x, -1))); x = _attn(cfg, p, l, x)
        out.append(jnp.sqrt(jnp.mean(x * x, -1))); x = x + _gelu(_rms(x) @ p[f"A{l}"].T + p[f"b{l}"]) @ p[f"B{l}"].T
    out.append(jnp.sqrt(jnp.mean(x * x, -1))); return jnp.stack(out)
def _acts1(cfg, w, t):
    """neuron activations of every layer (layers, L, m) and the residual state right after every MLP (layers, L, d)"""
    p = cfg.split(w); x = p["E"][t] + p["P"][:t.shape[0]]; A, S = [], []
    for l in range(cfg.layers):
        x = _attn(cfg, p, l, x); a = _gelu(_rms(x) @ p[f"A{l}"].T + p[f"b{l}"]); x = x + a @ p[f"B{l}"].T; A.append(a); S.append(x)
    return jnp.stack(A), jnp.stack(S)
def _suffix1(cfg, w, x, l):
    """log-probabilities, given the residual state x right after layer l's MLP"""
    p = cfg.split(w)
    for k in range(l + 1, cfg.layers):
        x = _attn(cfg, p, k, x); x = x + _gelu(_rms(x) @ p[f"A{k}"].T + p[f"b{k}"]) @ p[f"B{k}"].T
    return jax.nn.log_softmax(_rms(x) @ p["U"].T + p["c"], -1)

class Lin:
    """J and J^T products of the stacked log-probabilities of the asked list Q at the weights w (float64).
    Strings are processed in batches of B (padded), so the jitted functions are compiled once per size."""
    def __init__(s, cfg, w, Q, B=128, lam=None, probes=8, seed=0):
        s.cfg, s.R = cfg, cfg.R; s.fn = _fns(cfg); s.Q = np.asarray(Q, np.int64); s.N = len(s.Q); s.B = int(min(B, s.N))
        s.set_w(w); s.n = s.Y.size; s._lam = lam; s.probes = probes; s.seed = seed; s._diag = None; s.calls = dict(hv=0, jvp=0, vjp=0)
    def set_w(s, w):
        s.w = np.array(w, np.float64); s.wj = jnp.asarray(s.w); s.Y = s.F(s.Q); s._diag = None
    def _bat(s, X, B=None):
        B = s.B if B is None else B; X = np.asarray(X, np.int64)
        for i in range(0, len(X), B):
            Xb = X[i:i + B]; k = len(Xb)
            if k < B: Xb = np.concatenate([Xb, np.repeat(Xb[:1], B - k, 0)])
            yield i, k, jnp.asarray(Xb)
    def _wj(s, w): return s.wj if w is None else jnp.asarray(np.asarray(w, np.float64))
    def F(s, X, w=None):
        wj = s._wj(w); return np.concatenate([np.asarray(s.fn["F"](wj, Xb))[:k] for _, k, Xb in s._bat(X)])
    def jvp(s, v, X=None, w=None):
        """J v over X (default: the asked list): (len X, L, V)"""
        X = s.Q if X is None else X; wj = s._wj(w); vj = jnp.asarray(v); s.calls["jvp"] += 1
        return np.concatenate([np.asarray(s.fn["jvp"](wj, vj, Xb))[:k] for _, k, Xb in s._bat(X)])
    def vjp(s, u, X=None, w=None):
        """J^T u, u of shape (len X, L, V)"""
        X = s.Q if X is None else X; wj = s._wj(w); u = np.asarray(u).reshape(len(X), s.cfg.L, s.cfg.V); out = jnp.zeros(s.R); s.calls["vjp"] += 1
        for i, k, Xb in s._bat(X):
            ub = u[i:i + k]
            if k < len(Xb): ub = np.concatenate([ub, np.zeros((len(Xb) - k,) + ub.shape[1:])])
            out = out + s.fn["vjp"](wj, jnp.asarray(ub), Xb)
        return np.asarray(out)
    def hv(s, v, w=None):
        """(J^T J v, J v) over the asked list, one fused linearise + transpose per batch (no lam)"""
        wj = s._wj(w); vj = jnp.asarray(v); out = jnp.zeros(s.R); jv = []; s.calls["hv"] += 1
        for i, k, Xb in s._bat(s.Q):
            msk = jnp.asarray((np.arange(len(Xb)) < k).astype(np.float64)); h, j = s.fn["hv"](wj, vj, Xb, msk); out = out + h; jv.append(np.asarray(j)[:k])
        return np.asarray(out), np.concatenate(jv)
    def jvps(s, U, X, chunk=16):
        """J_X u for several directions at once: U (k, R) -> (k, len X, L, V). The primal is computed once per batch."""
        U = np.asarray(U); out = np.empty((len(U), len(X), s.cfg.L, s.cfg.V))
        for c in range(0, len(U), chunk):
            Uc = U[c:c + chunk]; kk = len(Uc)
            if kk < chunk: Uc = np.concatenate([Uc, np.zeros((chunk - kk, s.R))])
            Uj = jnp.asarray(Uc)
            for i, k, Xb in s._bat(X): out[c:c + kk, i:i + k] = np.asarray(s.fn["jvps"](s.wj, Uj, Xb))[:kk, :k]
        return out
    def grad(s, target, w=None):
        """gradient of log T(a | string, place) with respect to all weights"""
        t, p, a = target; return np.asarray(s.fn["g1"](s._wj(w), jnp.asarray(np.asarray(t, np.int64)), int(p), int(a)))
    def logp(s, target, w=None):
        t, p, a = target; return float(s.F(np.asarray(t)[None], w)[0, p, a])
    def diag(s, probes=None, seed=None):
        """Hutchinson estimate of diag(J^T J): mean over Rademacher z of (J^T z)^2 (one VJP per probe); cached"""
        probes = s.probes if probes is None else probes
        if s._diag is None or s._diag[0] != probes:
            rng = np.random.default_rng(s.seed if seed is None else seed); acc = np.zeros(s.R)
            for _ in range(probes): acc += s.vjp(rng.choice([-1., 1.], (s.N, s.cfg.L, s.cfg.V))) ** 2
            s._diag = (probes, acc / probes)
        return s._diag[1]
    @property
    def lam(s):
        """lam = 1e-12 tr(J^T J)/R (PLAN.md); tr from the Hutchinson diagonal unless given"""
        return s._lam if s._lam is not None else 1e-12 * s.diag().sum() / s.R
    def rms(s, w, X=None):
        """real visible rms of w against the base weights over X (default: the asked list)"""
        if X is None: return float(np.sqrt(np.mean((s.F(s.Q, w) - s.Y) ** 2)))
        return float(np.sqrt(np.mean((s.F(X, w) - s.F(X)) ** 2)))
    def xHx(s, x, Jx=None):
        Jx = s.jvp(x) if Jx is None else Jx; return float(np.sum(Jx * Jx) + s.lam * x @ x), Jx

# ----------------------------------------------------------------------------------------------------------------------
# 2. the nudge price by (preconditioned) conjugate gradients
# ----------------------------------------------------------------------------------------------------------------------
def checkpoints(iters):
    c = [10, 20, 50, 100, 200]; k = 400
    while k <= iters: c.append(k); k *= 2
    return sorted(set([x for x in c if x <= iters] + [iters]))

class Deflation:
    """a subspace W (k, R) with the real products HW = H W^T (rows) and M = W H W^T, e.g. from lanczos(..., keep_hv=True).
    Used by cg(): the iterates are then optimal over span(W) + the Krylov space (deflated CG, Saad et al. 2000)."""
    def __init__(s, W, HW):
        s.W, s.HW = W, HW; M = W @ HW.T; M = (M + M.T) / 2; ev, E = np.linalg.eigh(M); keep = ev > ev.max() * 1e-15
        s.Mi = (E[:, keep] / ev[keep]) @ E[:, keep].T
    def x0(s, g): return s.W.T @ (s.Mi @ (s.W @ g))
    def proj(s, z): return z - s.W.T @ (s.Mi @ (s.HW @ z))          # make z H-orthogonal to span(W)

def cg(lin, g, iters, precond=True, checks=(), lam=None, exact=True, verbose=False, tag="", defl=None):
    """PCG for (J^T J + lam I) x = g.  At each checkpoint the upper limit P_k = rms(J x_k)/(g.x_k) is computed EXACTLY with one
    extra JVP (and also from J x_k accumulated from the products J p_j, free).  defl: optional Deflation (start from the Galerkin
    solution in span(W) and keep every search direction H-orthogonal to W).  Returns x and the trace."""
    R, n = lin.R, lin.n; lam = lin.lam if lam is None else lam
    Dg = (lin.diag() + lam) if precond else np.ones(R)
    x = np.zeros(R); Jx = np.zeros((lin.N, lin.cfg.L, lin.cfg.V)); r = g.copy(); trace = []; t0 = time.time(); g2 = g @ g
    if defl is not None:
        x = defl.x0(g); r = g - defl.HW.T @ (defl.Mi @ (defl.W @ g)); Jx = lin.jvp(x)   # H x0 = HW^T M^-1 W g
    z = r / Dg; pd = z.copy() if defl is None else defl.proj(z); rz = r @ z
    checks = set(checks)
    if defl is not None and 0 in checks:
        gx = float(g @ x); trace.append(dict(it=0, gx=gx, P_running=float(np.sqrt(np.mean(Jx ** 2))) / gx, relres=float(np.sqrt(r @ r / g2)), sec=0., P=float(np.sqrt(np.mean(Jx ** 2))) / gx, lev_lb=gx * gx / float(np.sum(Jx ** 2) + lam * x @ x)))
    for k in range(1, iters + 1):
        Hp, Jp = lin.hv(pd); Hp = Hp + lam * pd; pHp = pd @ Hp
        if not pHp > 0: break
        al = rz / pHp; x += al * pd; Jx += al * Jp; r -= al * Hp; z = r / Dg; rz2 = r @ z
        pd = (z if defl is None else defl.proj(z)) + (rz2 / rz) * pd; rz = rz2
        if k in checks or k == iters:
            gx = float(g @ x); rec = dict(it=k, gx=gx, P_running=float(np.sqrt(np.mean(Jx ** 2))) / gx, relres=float(np.sqrt(r @ r / g2)), sec=round(time.time() - t0, 2))
            if exact:
                Jxe = lin.jvp(x); h = float(np.sum(Jxe ** 2) + lam * x @ x)
                rec.update(P=float(np.sqrt(np.mean(Jxe ** 2))) / gx, lev_lb=gx * gx / h)
            trace.append(rec)
            if verbose: print(f"   {tag} cg {k} P {rec.get('P', np.nan):.4e} running {rec['P_running']:.4e} relres {rec['relres']:.1e} {rec['sec']:.0f}s", flush=True)
    return x, trace

def price(lin, target, iters=400, precond=True, checks=None, lam=None, verbose=False, defl=None):
    """nudge price of a target (string, place, token): P = min over D of rms(J D) s.t. g.D = 1.
    Returns dict(P = best exact upper limit over the checkpoints, D = that direction scaled to g.D = 1, trace, g)."""
    g = lin.grad(target); x, tr = cg(lin, g, iters, precond, checkpoints(iters) if checks is None else checks, lam, verbose=verbose, defl=defl)
    best = min(tr, key=lambda r: r["P"]) if tr else None
    return dict(P=best["P"] if best else np.inf, it=best["it"] if best else 0, D=x / (g @ x), trace=tr, g=g, lev_lb=best["lev_lb"] if best else 0.)

# ----------------------------------------------------------------------------------------------------------------------
# 3. apply a direction to the real weights
# ----------------------------------------------------------------------------------------------------------------------
def apply(lin, D, target, scales=(.5, 1., 2.), n_fresh=None, fresh_seed=7):
    """move the real weights along D, scaled so that the LINEAR change of the target log-probability is s nats.
    Returns per s: real change of the target, real visible rms over the asked list, its linear forecast, rms on fresh questions."""
    g = lin.grad(target); D = D / (g @ D); JD = lin.jvp(D); lin_rms = float(np.sqrt(np.mean(JD ** 2)))
    Xf = fresh(lin.cfg, lin.N if n_fresh is None else n_fresh, fresh_seed); Ff = lin.F(Xf); t0 = lin.logp(target); out = []
    for sc in scales:
        w2 = lin.w + sc * D
        out.append(dict(nats_linear=sc, nats_real=lin.logp(target, w2) - t0, visible=lin.rms(w2), visible_linear=sc * lin_rms,
                        fresh=float(np.sqrt(np.mean((lin.F(Xf, w2) - Ff) ** 2))), dw_rel=float(sc * np.linalg.norm(D) / np.linalg.norm(lin.w)),
                        p_before=float(np.exp(t0)), p_after=float(np.exp(lin.logp(target, w2)))))
    return out

# ----------------------------------------------------------------------------------------------------------------------
# 4. finding strange targets without H^-1
# ----------------------------------------------------------------------------------------------------------------------
AL = "\n abcdefghijklmnopqrstuvwxyz.,!?"
def show(t): return "".join(AL[i] for i in t)

def pool_strings(cfg, rng, n, tx):
    """the red team's pool (lib.pool_strings): text, random, near-constant, two-letter strings, n/4 each"""
    k = n // 4; i = rng.integers(0, len(tx) - cfg.L - 1, k); a = tx[i[:, None] + np.arange(cfg.L + 1)][:, :-1] % cfg.V
    b = rng.integers(0, cfg.V, (k, cfg.L)); c = np.repeat(rng.integers(0, cfg.V, (k, 1)), cfg.L, 1); m = rng.random((k, cfg.L)) < .2
    c[m] = rng.integers(0, cfg.V, m.sum()); d = np.take_along_axis(rng.integers(0, cfg.V, (k, 2)), rng.integers(0, 2, (k, cfg.L)), 1)
    return np.concatenate([a, b, c, d])

def mutate(S, V, rng, n):
    """lib.mutate: n copies of strings of S with 1-3 random letters changed"""
    X = S[rng.integers(0, len(S), n)].copy(); L = X.shape[1]
    for _ in range(rng.integers(1, 4) if n else 0): X[np.arange(n), rng.integers(0, L, n)] = rng.integers(0, V, n)
    return X

def allowed(lp, pmin): return lp >= np.log(max(pmin, 1e-300))

def scale_direction(cfg, w):
    """the overall scale of the residual stream (E, P, every VO and B times 1+eps). It would be an exact symmetry of the
    RMS norm without its eps = 1e-3; with eps it moves the answers only where some residual state is small."""
    u = np.zeros(cfg.R); i = 0
    for nm, sh in cfg.shapes:
        k = int(np.prod(sh))
        if nm in ("E", "P") or nm.startswith("VO") or nm.startswith("B"): u[i:i + k] = w[i:i + k]
        i += k
    return u

def state_norms(lin, X, w=None):
    """(len X, 2*layers+1, L): rms of the residual state before every normalisation; [:, -1] is lib.norms (before the last)"""
    wj = lin._wj(w); return np.concatenate([np.asarray(lin.fn["norms"](wj, Xb))[:k] for _, k, Xb in lin._bat(X)])

def lanczos(lin, k, v0=None, seed=0, lam=None, verbose=False, keep_hv=False):
    """k steps of Lanczos on H = J^T J + lam I with full reorthogonalisation. Returns the orthonormal basis (k, R) and
    M = V H V^T computed from the stored real products (so bounds built from it are real)."""
    R = lin.R; lam = lin.lam if lam is None else lam; rng = np.random.default_rng(seed)
    v = rng.standard_normal(R) if v0 is None else np.array(v0, float); v /= np.linalg.norm(v)
    Vb = np.zeros((k, R)); HV = np.zeros((k, R)); t0 = time.time()
    for j in range(k):
        Vb[j] = v; h, _ = lin.hv(v); h = h + lam * v; HV[j] = h
        wv = h - Vb[:j + 1].T @ (Vb[:j + 1] @ h); wv -= Vb[:j + 1].T @ (Vb[:j + 1] @ wv); b = np.linalg.norm(wv)
        if verbose and (j + 1) % 50 == 0: print(f"   lanczos {j + 1} {time.time() - t0:.0f}s", flush=True)
        if b < 1e-14 * np.linalg.norm(h): Vb, HV = Vb[:j + 1], HV[:j + 1]; break
        v = wv / b
    M = Vb @ HV.T; M = (M + M.T) / 2
    return (Vb, M, HV) if keep_hv else (Vb, M)

def subspace_bound(lin, U, M, X, chunk=16):
    """lower limits on the leverage g'H^-1 g of EVERY target (string of X, place, token) from the subspace spanned by the rows of
    U, with M = U H U^T:  lev >= z' M^-1 z,  z = U g = J_X U^T (one multi-direction JVP of the pool).  Returns (len X, L, V)."""
    ev, Evec = np.linalg.eigh(M); keep = ev > 1e-300; Wm = Evec[:, keep] / np.sqrt(ev[keep])      # M^-1 = Wm Wm^T
    out = np.zeros((len(X), lin.cfg.L, lin.cfg.V)); B = lin.B
    for i in range(0, len(X), B):
        Z = lin.jvps(U, X[i:i + B], chunk)                       # (k, b, L, V)
        Y = np.tensordot(Wm.T, Z, axes=(1, 0)); out[i:i + B] = np.sum(Y * Y, 0)
    return out

def direction_bound(lin, u, X):
    """lower limits on the leverage of every target of X from ONE direction u: (g.u)^2 / u'Hu (one JVP of the asked list and one of X)"""
    h, _ = lin.xHx(u); return lin.jvp(u, X) ** 2 / h

def cg_ascend(lin, pmin, X0, rng, rounds=12, starts=3, iters=50, mut=True, pool=2000, precond=True, verbose=False, T0=None):
    """the red team's gradient-guided string search (lib.ascend) with the Cholesky solve replaced by `iters` steps of PCG.
    Leverage of the followed target: the real lower limit (g.x)^2/x'Hx.  Returns (list of (lev, string, place, token) per start,
    best lower limit seen for ANY candidate via the normalised directions, number of GN products used)."""
    cfg = lin.cfg; T0 = lin.F(X0) if T0 is None else T0; out = []; anyb = (0., None, None, None); nprod = 0
    for st in range(starts):
        s = X0[rng.integers(0, len(X0))]; lp = lin.F(s[None])[0]; ok = np.argwhere(allowed(lp, pmin)); p, a = ok[rng.integers(0, len(ok))]; best = (0, None, None, None)
        for r in range(rounds):
            g = lin.grad((s, p, a)); x, _ = cg(lin, g, iters, precond, (), exact=False); nprod += iters; h, _ = lin.xHx(x); lev = float((g @ x) ** 2 / h)
            if verbose: print(f"   start {st} round {r} lev {lev:.3e} price {1 / np.sqrt(lin.n * lev):.3e} {show(s)!r} {p} {AL[a]!r}", flush=True)
            if lev > best[0] * 1.0001: best = (lev, s.copy(), int(p), int(a))
            elif r > 2: break
            vv = x / np.sqrt(h); X = np.concatenate([X0, mutate(best[1][None], cfg.V, rng, pool if mut else 0)]); TX = np.concatenate([T0, lin.F(X[len(X0):])]) if mut else T0
            Dv = lin.jvp(vv, X); Dv = np.where(allowed(TX, pmin), np.abs(Dv), 0); i, p, a = np.unravel_index(Dv.argmax(), Dv.shape)
            if Dv[i, p, a] ** 2 > anyb[0]: anyb = (float(Dv[i, p, a] ** 2), X[i].copy(), int(p), int(a))
            s = X[i]
        out.append(best)
    return sorted(out, key=lambda z: -z[0]), anyb, nprod

def find_targets(lin, X0, pmin, k=200, shortlist=5, cg_iters=200, seed=0, basis=None, add_scale=True, verbose=False):
    """the recommended finder (see MF_NOTES.md): k Lanczos steps on H from a random start (one basis per net, reused as the
    deflation space of CG), real lower limits on the leverage of EVERY (string of X0, place, token) with T-chance >= pmin from
    that subspace (plus the residual-scale direction), then the best `shortlist` distinct strings are priced by deflated PCG.
    basis: (W, M, HW) from an earlier call, to reuse.  Returns (sorted list of dicts, basis)."""
    cfg = lin.cfg; t0 = time.time()
    if basis is None: basis = lanczos(lin, k, seed=seed, keep_hv=True)
    W, M, HW = basis; U, Mu = W, M
    if add_scale:
        u = scale_direction(cfg, lin.w); hu = lin.hv(u)[0] + lin.lam * u; kk = len(W)
        U = np.concatenate([W, u[None]]); Mu = np.zeros((kk + 1, kk + 1)); Mu[:kk, :kk] = M; Mu[:kk, kk] = Mu[kk, :kk] = W @ hu; Mu[kk, kk] = u @ hu
    T0 = lin.F(X0); SB = np.where(allowed(T0, pmin), subspace_bound(lin, U, Mu, X0), -np.inf); order = np.argsort(-SB, axis=None); picks, seen = [], set()
    for o in order:
        i, p, a = np.unravel_index(o, SB.shape)
        if i in seen: continue
        seen.add(i); picks.append((int(i), int(p), int(a)))
        if len(picks) == shortlist: break
    if verbose: print(f"   finder: bound on {SB.size} candidates, {time.time() - t0:.0f}s", flush=True)
    De = Deflation(W, HW); out = []
    for i, p, a in picks:
        tgt = (X0[i].copy(), p, a); r = price(lin, tgt, cg_iters, precond=True, checks=[0] + checkpoints(cg_iters), defl=De)
        out.append(dict(target=tgt, string=show(X0[i]), place=p, token=AL[a], logp=float(T0[i, p, a]), bound_price=float(1 / np.sqrt(lin.n * SB[i, p, a])), P=r["P"], D=r["D"], trace=r["trace"]))
        if verbose: print(f"   finder: {show(X0[i])!r} place {p} tok {AL[a]!r}: bound {out[-1]['bound_price']:.3e}, CG price {r['P']:.3e} {time.time() - t0:.0f}s", flush=True)
    return sorted(out, key=lambda z: z["P"]), basis

# ----------------------------------------------------------------------------------------------------------------------
# 5. spare parts
# ----------------------------------------------------------------------------------------------------------------------
def layout(cfg):
    off = {}; i = 0
    for nm, sh in cfg.shapes: off[nm] = (i, sh); i += int(np.prod(sh))
    return off

def neuron_idx(cfg, l, j):
    """indices of neuron j of layer l: input row A[j], bias b[j], output column B[:, j] (as lib.neuron_idx)"""
    o = layout(cfg); d = cfg.d; A = o[f"A{l}"][0]
    return np.arange(A + j * d, A + (j + 1) * d), o[f"b{l}"][0] + j, np.array([o[f"B{l}"][0] + r * cfg.m + j for r in range(d)])

def spare_layer(lin, ridge=1e-10, measure=None, verbose=False):
    """(a) for every neuron: switch it off, refit ONLY its layer's output weights B_l (closed-form least squares of the neuron's
    activation on the other activations of the layer, over all asked positions; tiny.py has no MLP output bias), and measure the
    visible rms of the log-probabilities of the asked list through the rest of the net.
    measure: None = every neuron, or an int K = only the K cheapest by the state-space forecast (the rest get NaN).
    Returns a list of dicts sorted by price (l, j, price, deleted, state_forecast) and a function that builds the weights."""
    cfg, w = lin.cfg, lin.w; o = layout(cfg); fn = lin.fn
    A, S = [], []
    for _, k, Xb in lin._bat(lin.Q):
        a, s_ = fn["acts"](lin.wj, Xb); A.append(np.asarray(a)[:k]); S.append(np.asarray(s_)[:k])
    A = np.concatenate(A); S = np.concatenate(S)                 # (N, layers, L, m), (N, layers, L, d)
    res = []; Gis = {}
    for l in range(cfg.layers):
        Al = A[:, l].reshape(-1, cfg.m); G = Al.T @ Al / len(Al); Gi = np.linalg.inv(G + ridge * np.trace(G) / cfg.m * np.eye(cfg.m)); Gis[l] = Gi
        Bl = w[o[f"B{l}"][0]:o[f"B{l}"][0] + cfg.d * cfg.m].reshape(cfg.d, cfg.m); dg = np.diag(Gi)
        fc = np.sqrt(1 / dg) * np.linalg.norm(Bl, axis=0) / np.sqrt(cfg.d)      # rms over positions and dims of the state change
        for j in range(cfg.m): res.append(dict(l=l, j=j, state_forecast=float(fc[j])))
    order = sorted(range(len(res)), key=lambda i: res[i]["state_forecast"])
    todo = set(order if measure is None else order[:measure]); t0 = time.time()
    def build(l, j):
        Gi = Gis[l]; co = -Gi[:, j] / Gi[j, j]; co[j] = 0; off = o[f"B{l}"][0]; Bl = w[off:off + cfg.d * cfg.m].reshape(cfg.d, cfg.m).copy()
        Bn = Bl + np.outer(Bl[:, j], co); Bn[:, j] = 0; w2 = w.copy(); w2[off:off + cfg.d * cfg.m] = Bn.ravel(); return w2
    for c, i in enumerate(order):
        r = res[i]; l, j = r["l"], r["j"]
        if i not in todo: r.update(price=np.nan, deleted=np.nan); continue
        Gi = Gis[l]; Al = A[:, l]; e = Al @ (Gi[:, j] / Gi[j, j])       # regression residual of neuron j, (N, L)
        off = o[f"B{l}"][0]; bj = w[off:off + cfg.d * cfg.m].reshape(cfg.d, cfg.m)[:, j]
        Sl = S[:, l]; Yp = np.concatenate([np.asarray(fn["suffix"](lin.wj, jnp.asarray(Sl[i0:i0 + 256] - e[i0:i0 + 256, :, None] * bj), l)) for i0 in range(0, len(Sl), 256)])
        Yd = np.concatenate([np.asarray(fn["suffix"](lin.wj, jnp.asarray(Sl[i0:i0 + 256] - Al[i0:i0 + 256, :, j, None] * bj), l)) for i0 in range(0, len(Sl), 256)])
        r.update(price=float(np.sqrt(np.mean((Yp - lin.Y) ** 2))), deleted=float(np.sqrt(np.mean((Yd - lin.Y) ** 2))))
        if verbose and c % 200 == 0: print(f"   spare (a) {c}/{len(todo)} {time.time() - t0:.0f}s", flush=True)
    return sorted(res, key=lambda r: (np.isnan(r["price"]), r["price"])), build

def lsqr(Af, At, b, iters, damp=0.):
    """Paige-Saunders LSQR for min |A y - b|^2 + damp^2 |y|^2 (A given by products). Returns y and the residual-norm history."""
    u = b.copy(); be = np.linalg.norm(u); u = u / be; v = At(u); al = np.linalg.norm(v); v = v / al; wv = v.copy(); y = np.zeros_like(v)
    phib, rhob = be, al; hist = []
    for it in range(1, iters + 1):
        u = Af(v) - al * u; be = np.linalg.norm(u); u = u / be; v = At(u) - be * v; al = np.linalg.norm(v); v = v / al
        rhob1 = np.hypot(rhob, damp); cs1, sn1 = rhob / rhob1, damp / rhob1; psi = sn1 * phib; phib = cs1 * phib
        rho = np.hypot(rhob1, be); cs, sn = rhob1 / rho, be / rho; th = sn * al; rhob = -cs * al; phi = cs * phib; phib = sn * phib
        y = y + (phi / rho) * wv; wv = v - (th / rho) * wv; hist.append(float(phib))
    return y, hist

def gn_refit(lin, w, mask, outer=4, iters=100, probes=6, steps=(1., .5, .25, .125, .0625), verbose=False, tag="", tmax=1e18):
    """(b) matrix-free Gauss-Newton refit of the weights in `mask` (bool, R): min visible rms over the asked list.
    Each outer step: LSQR (iters) on the linearisation at the current w with a Hutchinson column scaling, then a line search on the
    REAL cost. Returns the final w and the history of (step, visible rms, seconds)."""
    w = np.array(w); t0 = time.time(); r = lin.F(lin.Q, w) - lin.Y; c = float(np.sqrt(np.mean(r ** 2))); hist = [dict(step=0, rms=c, sec=0.)]
    sh = (lin.N, lin.cfg.L, lin.cfg.V); rng = np.random.default_rng(11)
    for st in range(1, outer + 1):
        if time.time() - t0 > tmax: break
        D = np.zeros(lin.R)
        for _ in range(probes): D += lin.vjp(rng.choice([-1., 1.], sh), w=w) ** 2
        D /= probes; S = np.where(mask, 1 / np.sqrt(D + 1e-9 * D.max()), 0.)
        Af = lambda v: lin.jvp(S * v, w=w).ravel(); At = lambda u: S * lin.vjp(u.reshape(sh), w=w)
        y, lh = lsqr(Af, At, -r.ravel(), iters); dlt = S * y; ok = False
        for al in steps:
            r2 = lin.F(lin.Q, w + al * dlt) - lin.Y; c2 = float(np.sqrt(np.mean(r2 ** 2)))
            if c2 < c: ok = True; break
        if not ok: hist.append(dict(step=st, rms=c, sec=round(time.time() - t0, 1), accepted=False, lin_resid=lh[-1] / np.sqrt(lin.n))); break
        w = w + al * dlt; r, c = r2, c2; hist.append(dict(step=st, rms=c, sec=round(time.time() - t0, 1), alpha=al, lin_resid=lh[-1] / np.sqrt(lin.n)))
        if verbose: print(f"   {tag} GN step {st} visible rms {c:.4e} (linear forecast {lh[-1] / np.sqrt(lin.n):.4e}, step {al}) {time.time() - t0:.0f}s", flush=True)
    return w, hist

def spare_full(lin, l, j, w_start=None, **kw):
    """switch neuron (l, j) off and refit ALL other weights (its input row and bias frozen, as lib.spare_prices)"""
    cfg = lin.cfg; ia, ib, iB = neuron_idx(cfg, l, j); w = lin.w.copy() if w_start is None else np.array(w_start); w[iB] = 0
    mask = np.ones(cfg.R, bool); mask[ia] = mask[ib] = mask[iB] = False
    return gn_refit(lin, w, mask, **kw)
