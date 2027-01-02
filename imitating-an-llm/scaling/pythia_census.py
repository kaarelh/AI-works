"""Spare-neuron census across the Pythia suite (14M, 31M, 70M, 160M, 410M; same 300B tokens at every size, 4 MLP neurons per dimension).
Question: does the cheapest MLP neuron get cheaper with size, in a real, well-trained family?  (Belief 3 of the note: a real LLM has no part
it can do without.  PLAN.md, measurement 4, extra family.)

Asked tokens: exactly those of ../code/exp6_price_of_a_free_part.py (64 contexts of 256 tokens: 16 story windows, 16 windows of Python
standard-library files, 32 random token strings; rng = default_rng(0)).  All Pythia sizes share the tokenizer, so the tokens are the same.

For every MLP neuron j of every layer l:
 (a) proxy: switch j off, refit the layer's output weights and bias (dense_4h_to_h) by closed-form least squares on the asked tokens'
     activations (exp6 step 1: Gi = (H1'H1/N + 1e-9 I)^-1, H1 = [activations, 1]); the layer's output moves by -e_t O_j, e_t the
     least-squares residual of activation j; proxy = rms over tokens of |e_t O_j| = |O_j| / sqrt(Gi_jj) (residual-stream units).
     Also the no-refit proxy |O_j| rms(h_j), and the proxy relative to the rms residual-stream norm after layer l.
 (b) true price, for the cheapest neurons by the proxy: run the modified model (the exact rank-1 change of layer l's output, then all later
     layers) and take the rms over asked tokens and over the vocabulary of the change of the centred logits (exp6's unit); also with
     the neuron just deleted (no refit).  Ranking in float32; the cheapest few again in float64.
Per-context mean squares are stored, so the price on any subset of the contexts follows; SUB is the fixed subset used for every size.

usage: pythia_census.py <model> [k_per_layer] [n_overall] [n_float64] [sub64|full32]   (one model; merges into results/pythia_census.json)
       sub64 (the census): reruns in float64 on the 16 contexts of SUB; 'just deleted' for the n_float64 cheapest.
       full32: reruns in float32 on all 64 contexts (check against exp6); float32 has a noise floor of about 7e-4 for early layers of 70M.
       pythia_census.py summary                                            (table and log-log fit over the models done)"""
import os, sys, json, time, glob
os.environ.setdefault("XLA_FLAGS", "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1")
for _v in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"): os.environ.setdefault(_v, "1")
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "..", "code"))
from pythia import load, HF, hidden
import jax, jax.numpy as jnp
from scipy.linalg import cholesky, solve_triangular
from scipy.linalg.blas import dsyrk
from tokenizers import Tokenizer
from safetensors import safe_open

RES = os.path.join(HERE, "results"); OUT = RES + "/pythia_census.json"; LOG = RES + "/pythia_census.log"
N_CTX, LEN, B = 64, 256, 8
GROUPS = dict(stories=np.r_[0:16], code=np.r_[16:32], random=np.r_[32:64])
SUB = np.r_[0:4, 16:20, 32:40]                      # fixed subset for every size: 4 story, 4 code, 8 random contexts (4,096 tokens)
KEYS = ["input_layernorm.weight", "input_layernorm.bias", "attention.query_key_value.weight", "attention.query_key_value.bias",
        "attention.dense.weight", "attention.dense.bias", "post_attention_layernorm.weight", "post_attention_layernorm.bias",
        "mlp.dense_h_to_4h.weight", "mlp.dense_h_to_4h.bias", "mlp.dense_4h_to_h.weight", "mlp.dense_4h_to_h.bias"]
EXP6 = {(5, 434): (5.2e-2, 1.0e-2), (5, 228): (3.4e-2, 1.3e-2), (4, 348): (4.7e-2, 1.5e-2), (4, 172): (5.0e-2, 1.7e-2), (3, 436): (5.1e-2, 1.9e-2),
        (3, 275): (6.2e-2, 2.2e-2), (2, 83): (1.8e-1, 3.0e-2), (1, 511): (8.4e-2, 4.1e-2), (0, 414): (1.1e-1, 4.2e-2), (1, 406): (8.1e-2, 4.3e-2),
        (0, 357): (1.2e-1, 4.4e-2), (2, 105): (4.6e-1, 7.6e-2)}   # results/exp6_pythia-14m_64x256.log: (layer, neuron): (just deleted, layer refitted)

def log(*a):
    s = " ".join(str(x) for x in a); print(s, flush=True)
    with open(LOG, "a") as f: f.write(s + "\n")

def asked_tokens():
    """exactly the asked contexts of exp6 (same rng, same order of draws)"""
    d = glob.glob(f"{HF}/hub/models--EleutherAI--pythia-14m/snapshots/*/")[0]; tk = Tokenizer.from_file(d + "tokenizer.json"); rng = np.random.default_rng(0); n, L = N_CTX, LEN
    ids = np.array(tk.encode(open(os.environ.get("TS", "data/ts.txt"), errors="ignore").read()[:1500000]).ids)
    code = np.array(tk.encode("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:60])).ids); cut = int(.8 * len(ids))
    win = lambda a, k: np.stack([a[i:i + L] for i in rng.integers(0, len(a) - L, k)])
    return np.concatenate([win(ids[:cut], n // 4), win(code[:len(code) // 2], n // 4), rng.integers(0, 50254, (n - 2 * (n // 4), L))])

def make_fns(c, L=LEN):
    """one GPT-NeoX block (parallel residual) for a batch (Bn, L, d), the MLP activations alone, and the final norm times C"""
    d, H, e = c["hidden_size"], c["num_attention_heads"], c["layer_norm_eps"]; dh = d // H; r = int(dh * c["rotary_pct"])
    inv = 1.0 / c["rotary_emb_base"] ** (np.arange(0, r, 2) / r); th = np.arange(L)[:, None] * inv; ang = np.concatenate([th, th], -1); COS, SIN = np.cos(ang), np.sin(ang)
    mask = np.tril(np.ones((L, L), bool))
    def ln(x, g, b): x = x - x.mean(-1, keepdims=True); return x / jnp.sqrt((x * x).mean(-1, keepdims=True) + e) * g + b
    def rot(q, cs, sn): a, b = q[..., :r], q[..., r:]; h = jnp.concatenate([-a[..., r // 2:], a[..., :r // 2]], -1); return jnp.concatenate([a * cs + h * sn, b], -1)
    def acts(p, x): m = ln(x, p[6], p[7]); return jax.nn.gelu(m @ p[8].T + p[9], approximate=False)
    def layer(p, x):
        Bn = x.shape[0]; cs, sn = jnp.asarray(COS, x.dtype), jnp.asarray(SIN, x.dtype)
        u = ln(x, p[0], p[1]); q = (u @ p[2].T + p[3]).reshape(Bn, L, H, 3 * dh).transpose(0, 2, 1, 3); q, k, v = q[..., :dh], q[..., dh:2 * dh], q[..., 2 * dh:]
        a = jax.nn.softmax(jnp.where(mask, rot(q, cs, sn) @ rot(k, cs, sn).swapaxes(-1, -2) / float(np.sqrt(dh)), -jnp.inf), -1)
        at = (a @ v).transpose(0, 2, 1, 3).reshape(Bn, L, d) @ p[4].T + p[5]
        return x + at + acts(p, x) @ p[10].T + p[11]
    def final(f, C, x): return ln(x, f[0], f[1]) @ C
    return jax.jit(layer), jax.jit(acts), jax.jit(final)

def load_weights(name, dt):
    """the checkpoint's tensors, one at a time, straight to dt (names as in ../code/pythia.py; same values as pythia.load)"""
    d = glob.glob(f"{HF}/hub/models--EleutherAI--{name}/snapshots/*/")[0]; c = json.load(open(d + "config.json")); w = {}
    with safe_open(glob.glob(d + "*.safetensors")[0], "np") as f:
        for k in f.keys():
            if not any(x in k for x in ("rotary", "masked_bias", "attention.bias")): w[k.replace("gpt_neox.", "").replace("layers.", "")] = f.get_tensor(k).astype(dt)
    return c, w

class Model:
    def __init__(s, name, dt):
        s.name, s.dt = name, dt; c, w = load_weights(name, dt); s.c = c; s.n = c["num_hidden_layers"]; s.d = c["hidden_size"]; s.m = c["intermediate_size"]
        s.E = w.pop("embed_in.weight"); U = w.pop("embed_out.weight").astype(np.float64)
        s.backbone = int(sum(v.size for v in w.values())); s.total = s.backbone + s.E.size + U.size
        s.P = [[jnp.asarray(w.pop(f"{l}.{k}")) for k in KEYS] for l in range(s.n)]; s.F = [jnp.asarray(w.pop("final_layer_norm." + k)) for k in ("weight", "bias")]
        U -= U.mean(0); s.C = jnp.asarray(np.linalg.cholesky(U.T @ U / len(U)), dt)   # |h @ C|^2 = mean over the vocabulary of the centred logits squared
        s.layer, s.acts, s.final = make_fns(c); del w, U
    def Ol(s, l): return np.asarray(s.P[l][10], np.float64)      # the layer's output weights dense_4h_to_h (d x m), float64

def forward(M, Q, keep):
    """residual stream before layer l (X[l], l = 0..n) for the l in keep; X[n] always"""
    X = {l: np.empty((len(Q), LEN, M.d), M.dt) for l in set(keep) | {M.n}}
    for b in range(0, len(Q), B):
        x = jnp.asarray(M.E[Q[b:b + B]])
        if 0 in X: X[0][b:b + B] = x
        for l in range(M.n):
            x = M.layer(M.P[l], x)
            if l + 1 in X: X[l + 1][b:b + B] = np.asarray(x)
    return X

def proxies(M, X, K):
    """per layer: Gram of [activations, 1] over all asked tokens (float64), proxies for every neuron, Gi columns of the K cheapest"""
    out = []; N = N_CTX * LEN; p = M.m + 1
    xn = X[M.n].astype(np.float64); var = xn.var(-1) + M.c["layer_norm_eps"]; isig = float(np.sqrt((1 / var).mean())); del xn
    GC = np.asarray(M.F[0], np.float64)[:, None] * np.asarray(M.C, np.float64)     # direct path: final-norm gain, then C
    for l in range(M.n):
        t0 = time.time(); G = np.zeros((p, p))
        for b in range(0, N_CTX, B):
            g = np.asarray(M.acts(M.P[l], jnp.asarray(X[l][b:b + B])), np.float64).reshape(-1, M.m); g1 = np.empty((len(g), p)); g1[:, :-1] = g; g1[:, -1] = 1
            G = dsyrk(1.0, g1, beta=1.0, c=G, trans=1, lower=0, overwrite_c=1)
        G = np.triu(G) + np.triu(G, 1).T; G /= N; ms = np.diag(G)[:-1].copy()
        Lc = cholesky(G + 1e-9 * np.eye(p), lower=True); Li = solve_triangular(Lc, np.eye(p), lower=True); dg = (Li ** 2).sum(0)   # Gi = Li' Li
        O = M.Ol(l); on = np.linalg.norm(O, axis=0); refit = on / np.sqrt(dg[:-1]); dele = on * np.sqrt(ms)
        direct = np.linalg.norm((O - O.mean(0)).T @ GC, axis=1) * isig / np.sqrt(dg[:-1]); del O   # first-order logit change along the residual path alone
        xn = float(np.sqrt((X[l + 1].astype(np.float64) ** 2).sum(-1).mean()))
        top = set(np.argsort(refit)[:K]) | set(np.argsort(direct)[:K]); cols = {int(j): Li.T @ Li[:, j] for j in top}
        out.append(dict(refit=refit, deleted=dele, direct=direct, resid_rms=xn, cols=cols, Gi=Li.T @ Li if l == M.n - 1 else None)); del G, Lc, Li
        log(f"  layer {l:2d}: proxy min {refit.min():.2e} (neuron {int(refit.argmin())}), median {np.median(refit):.2e}; no-refit median {np.median(dele):.2e}; "
            f"rms |x| after layer {xn:.2f}; direct-path proxy min {direct.min():.2e} (neuron {int(direct.argmin())})  [{time.time() - t0:.0f} s]")
    return out

def prices(M, X, l, cands, Y, ctx=None):
    """per-context mean square change of the centred logits, for each (neuron, kind, coefficient column) in cands at layer l.
    The rows of X and Y are the contexts ctx, in that order (all 64 if ctx is None)."""
    ctx = np.arange(N_CTX) if ctx is None else ctx; res = {(j, k): np.full(N_CTX, np.nan) for j, k, _ in cands}; O = M.Ol(l)
    for i in range(0, len(ctx), B):
        bi = ctx[i:i + B]; ri = slice(i, i + B); xl = jnp.asarray(X[l][ri]); g = np.asarray(M.acts(M.P[l], xl), np.float64); x1 = X[l + 1][ri]
        for j, k, col in cands:
            sc = -g[..., j] if k == "deleted" else -(g @ col[:-1] + col[-1]) / col[j]          # the layer's output moves by sc * O_j
            x = jnp.asarray(x1.astype(np.float64) + sc[..., None] * O[:, j], M.dt)
            for l2 in range(l + 1, M.n): x = M.layer(M.P[l2], x)
            dy = np.asarray(M.final(M.F, M.C, x), np.float64) - Y[ri]; res[(j, k)][bi] = (dy ** 2).sum(-1).mean(-1)
    return res

def last_layer_census(M, X, Gi):
    """true price of EVERY neuron of the last layer, refitted and just deleted: its output goes straight into the final norm, so with
    x' = x + s_t O_j the change of the logits is exact in closed form:  dy = (sig/sig' - 1) yc + (s/sig') v_j,  yc = (gamma*xc/sig) C,
    v_j = (gamma*(O_j - mean O_j)) C,  sig'^2 = sig^2 + 2 s cov(x, O_j) + s^2 var(O_j).   Returns per-context mean squares (contexts x neurons)."""
    l = M.n - 1; Oc = M.Ol(l); Oc -= Oc.mean(0); gam = np.asarray(M.F[0], np.float64); C = np.asarray(M.C, np.float64); eps = M.c["layer_norm_eps"]
    V = Oc.T @ (gam[:, None] * C); vv = (V ** 2).sum(1); varO = (Oc ** 2).mean(0); dg = np.diag(Gi)[:-1]; out = {k: np.zeros((N_CTX, M.m)) for k in ("refit", "deleted")}
    for b in range(0, N_CTX, B):
        g = np.asarray(M.acts(M.P[l], jnp.asarray(X[l][b:b + B])), np.float64).reshape(-1, M.m); x = X[M.n][b:b + B].astype(np.float64).reshape(-1, M.d)
        xc = x - x.mean(1, keepdims=True); var = (xc ** 2).mean(1) + eps; sig = np.sqrt(var); yc = (xc * gam / sig[:, None]) @ C; yy = (yc ** 2).sum(1)
        cov = xc @ Oc / M.d; YV = yc @ V.T
        for k, sc in (("refit", -(g @ Gi[:-1, :-1] + Gi[-1, :-1]) / dg), ("deleted", -g)):
            sp = np.sqrt(var[:, None] + 2 * sc * cov + sc ** 2 * varO); a = sig[:, None] / sp - 1; bb = sc / sp
            out[k][b:b + B] = (a * a * yy[:, None] + 2 * a * bb * YV + bb * bb * vv).reshape(-1, LEN, M.m).mean(1)
    return out

def summarize(msq):
    """rms over the asked tokens (all 64 contexts, if measured), over SUB, and per kind of context (over the measured contexts of that kind)"""
    r = lambda ix: float(np.sqrt(np.nanmean(msq[ix]))) if np.isfinite(msq[ix]).any() else None
    return dict(asked=r(np.arange(N_CTX)) if np.isfinite(msq).all() else None, subset=r(SUB), **{g: r(ix) for g, ix in GROUPS.items()})

def save(name, rec, sec="models"):
    allr = json.load(open(OUT)) if os.path.exists(OUT) else {}
    allr.setdefault(sec, {})[name] = rec; json.dump(allr, open(OUT, "w"), indent=1)

def run(name, k_layer, n_all, n64, mode="sub64"):
    """mode 'sub64' (the census): reruns in float64 on the 16 contexts of SUB, 'just deleted' for the n64 cheapest; results under "models".
    mode 'full32': reruns in float32 on all 64 contexts, refitted and deleted for every measured neuron, the n64 cheapest again in float64
    (the check against exp6; float32 has a noise floor, see the log); results under "full_float32"."""
    T0 = time.time(); Q = asked_tokens(); sec = "models" if mode == "sub64" else "full_float32"; KEY = "subset" if mode == "sub64" else "asked"
    old = json.load(open(OUT)).get(sec, {}).get(name, {}) if os.path.exists(OUT) else {}     # resume: reruns already done with the same selection
    prev = {(m["layer"], m["neuron"]): m for m in old.get("measured", [])} if (old.get("k_per_layer"), old.get("n_overall")) == (k_layer, n_all) and mode == "sub64" else {}
    log(f"\n=== {name} [{mode}]: tokens {Q.size} (first ids {Q[0, :5].tolist()}, {Q[40, :3].tolist()}), k per layer {k_layer}, overall {n_all}, float64 {n64}")
    M = Model(name, np.float32); log(f"backbone weights {M.backbone:,}, total {M.total:,}, d {M.d}, neurons per layer {M.m}, layers {M.n}")
    X = forward(M, Q, range(M.n + 1)); log(f"float32 forward with all layers kept: {time.time() - T0:.0f} s")
    K = max(k_layer, n_all); PX = proxies(M, X, K)
    R = np.array([p["refit"] for p in PX]); D = np.array([p["deleted"] for p in PX]); rel = R / np.array([p["resid_rms"] for p in PX])[:, None]; Dr = np.array([p["direct"] for p in PX])
    rec = dict(model=name, mode=mode, backbone_weights=M.backbone, total_weights=M.total, d=M.d, neurons_per_layer=M.m, layers=M.n, tokens=int(Q.size), subset_contexts=SUB.tolist(),
               rerun_contexts="subset" if mode == "sub64" else "all", k_per_layer=k_layer, n_overall=n_all,
               proxy=dict(unit="rms over asked tokens of the norm of the change of the layer's output (residual stream), layer output refitted",
                          min=float(R.min()), p01=float(np.percentile(R, 1)), median=float(np.median(R)), argmin=[int(a) for a in np.unravel_index(R.argmin(), R.shape)],
                          relative_min=float(rel.min()), relative_p01=float(np.percentile(rel, 1)), relative_median=float(np.median(rel)),
                          noref_min=float(D.min()), noref_median=float(np.median(D)), direct_min=float(Dr.min()), direct_p01=float(np.percentile(Dr, 1)), direct_median=float(np.median(Dr)),
                          per_layer_min=R.min(1).tolist(), per_layer_argmin=R.argmin(1).tolist(), per_layer_median=np.median(R, 1).tolist(), resid_rms=[p["resid_rms"] for p in PX]))
    if CACHE: np.savez(os.path.join(CACHE, f"{name}_proxy.npz"), refit=R, deleted=D, rel=rel, direct=Dr)
    save(name, rec, sec)
    # which neurons get a true price: per layer the k_layer cheapest by the proxy and by the direct-path proxy; overall the n_all cheapest by
    # the proxy, the relative proxy and the direct-path proxy
    sel = {(l, int(j)) for l in range(M.n) for A in (R, Dr) for j in np.argsort(A[l])[:k_layer]}
    for A in (R, rel, Dr): sel |= {(int(a) // M.m, int(a) % M.m) for a in np.argsort(A, None)[:n_all]}
    # every neuron of the last layer, in closed form (float64 arithmetic on the float32 states, all 64 contexts)
    t0 = time.time(); LL = last_layer_census(M, X, PX[-1]["Gi"]); ll = M.n - 1; lr = np.sqrt(LL["refit"].mean(0)); ld = np.sqrt(LL["deleted"].mean(0)); ls = np.sqrt(LL["refit"][SUB].mean(0))
    rec["last_layer_all"] = dict(layer=ll, note="true price of every neuron of the last layer (closed form through the final norm, float64 arithmetic on float32 states), all 64 contexts",
                                 refit_min=float(lr.min()), refit_argmin=int(lr.argmin()), refit_p01=float(np.percentile(lr, 1)), refit_median=float(np.median(lr)), subset_min=float(ls.min()),
                                 deleted_min=float(ld.min()), deleted_median=float(np.median(ld)), counts_below={f"{t:.0e}": int((lr < t).sum()) for t in (1e-2, 1e-3, 1e-4, 1e-5, 1e-6)},
                                 proxy_rank_of_true_min=int((R[ll] < R[ll, lr.argmin()]).sum()), cheapest10=[(int(j), float(lr[j]), float(R[ll, j])) for j in np.argsort(lr)[:10]])
    if CACHE: np.savez(os.path.join(CACHE, f"{name}_lastlayer.npz"), refit=LL["refit"], deleted=LL["deleted"])
    log(f"  last layer {ll}, all {M.m} neurons, true price: refit min {lr.min():.3e} (neuron {int(lr.argmin())}, proxy rank {rec['last_layer_all']['proxy_rank_of_true_min']}), "
        f"1% {np.percentile(lr, 1):.2e}, median {np.median(lr):.2e}; on SUB min {ls.min():.3e}; deleted min {ld.min():.2e}, median {np.median(ld):.2e}  [{time.time() - t0:.0f} s]")
    save(name, rec, sec)
    meas = []; t0 = time.time()
    def entry(l, j): return dict(layer=l, neuron=j, proxy=float(R[l, j]), proxy_relative=float(rel[l, j]), proxy_noref=float(D[l, j]), proxy_direct=float(Dr[l, j]),
                                 rank_in_layer=int((R[l] < R[l, j]).sum()), direct_rank_in_layer=int((Dr[l] < Dr[l, j]).sum()))
    clean = lambda a: [None if np.isnan(v) else v for v in a]
    if mode == "full32":
        Y = np.concatenate([np.asarray(M.final(M.F, M.C, jnp.asarray(X[M.n][b:b + B])), np.float64) for b in range(0, N_CTX, B)])
        for l in sorted({l for l, _ in sel}):
            js = sorted(j for l2, j in sel if l2 == l); res = prices(M, X, l, [(j, "refit", PX[l]["cols"][j]) for j in js] + [(j, "deleted", None) for j in js], Y)
            for j in js: meas.append(dict(entry(l, j), refit32=summarize(res[(j, "refit")]), deleted32=summarize(res[(j, "deleted")]), msq_refit32=clean(res[(j, "refit")])))
            log(f"  true price (float32), layer {l:2d}: " + ", ".join(f"{m['neuron']}: refit {m['refit32'][KEY]:.2e} deleted {m['deleted32'][KEY]:.2e}" for m in meas if m["layer"] == l) + f"  [{time.time() - t0:.0f} s]")
            rec["measured"] = meas; save(name, rec, sec)
        meas.sort(key=lambda m: m["refit32"][KEY])
        if name == "pythia-14m":
            log("check against exp6 (layer, neuron: deleted / refitted, exp6 then here):")
            for m in meas:
                if (m["layer"], m["neuron"]) in EXP6: e = EXP6[(m["layer"], m["neuron"])]; log(f"   {m['layer']}, {m['neuron']}: {e[0]:.1e} / {e[1]:.1e}   {m['deleted32']['asked']:.2e} / {m['refit32']['asked']:.2e}")
        del X, M; top = meas[:n64]; t0 = time.time(); need = sorted({m["layer"] for m in top})
        M = Model(name, np.float64); X = forward(M, Q, need + [l + 1 for l in need]); Y = np.concatenate([np.asarray(M.final(M.F, M.C, jnp.asarray(X[M.n][b:b + B])), np.float64) for b in range(0, N_CTX, B)])
        for m in top:
            l, j = m["layer"], m["neuron"]; res = prices(M, X, l, [(j, "refit", PX[l]["cols"][j]), (j, "deleted", None)], Y)
            m["refit64"] = summarize(res[(j, "refit")]); m["deleted64"] = summarize(res[(j, "deleted")]); m["msq_refit64"] = clean(res[(j, "refit")])
            log(f"  float64 layer {l} neuron {j}: refit {m['refit64'][KEY]:.4e} (float32 {m['refit32'][KEY]:.4e}), deleted {m['deleted64'][KEY]:.4e} (float32 {m['deleted32'][KEY]:.4e})  [{time.time() - t0:.0f} s]")
        best = lambda m: m.get("refit64", m["refit32"]); bdel = lambda m: m.get("deleted64", m["deleted32"])
    else:
        del X, M; M = Model(name, np.float64); X = forward(M, Q[SUB], range(M.n + 1))          # rows: the contexts of SUB, in order
        Y = np.concatenate([np.asarray(M.final(M.F, M.C, jnp.asarray(X[M.n][b:b + B])), np.float64) for b in range(0, len(SUB), B)])
        log(f"float64 forward on SUB: {time.time() - t0:.0f} s")
        for l in sorted({l for l, _ in sel}):
            js = sorted(j for l2, j in sel if l2 == l)
            if all((l, j) in prev for j in js): meas += [prev[(l, j)] for j in js]; log(f"  layer {l:2d}: reruns taken from the earlier run"); continue
            res = prices(M, X, l, [(j, "refit", PX[l]["cols"][j]) for j in js], Y, SUB)
            for j in js: meas.append(dict(entry(l, j), refit64=summarize(res[(j, "refit")]), msq_refit64=clean(res[(j, "refit")])))
            log(f"  true price (float64, SUB), layer {l:2d}: " + ", ".join(f"{m['neuron']}: {m['refit64'][KEY]:.3e}" for m in meas if m["layer"] == l) + f"  [{time.time() - t0:.0f} s]")
            rec["measured"] = meas; save(name, rec, sec)
        meas.sort(key=lambda m: m["refit64"][KEY])
        for m in meas[:n64]:
            l, j = m["layer"], m["neuron"]; m["deleted64"] = summarize(prices(M, X, l, [(j, "deleted", None)], Y, SUB)[(j, "deleted")])
            log(f"  just deleted, layer {l} neuron {j}: {m['deleted64'][KEY]:.3e} (refitted {m['refit64'][KEY]:.3e})  [{time.time() - t0:.0f} s]")
        best = lambda m: m["refit64"]; bdel = lambda m: m["deleted64"]
    chk = [(m["neuron"], best(m)[KEY], float(np.sqrt(LL["refit"][:, m["neuron"]].mean() if KEY == "asked" else LL["refit"][SUB, m["neuron"]].mean()))) for m in meas if m["layer"] == ll]
    rec["last_layer_all"]["check_vs_rerun"] = chk
    log("  last layer, closed form vs rerun (neuron: rerun / closed): " + "; ".join(f"{a}: {b:.5e}/{c:.5e}" for a, b, c in chk))
    rec["measured"] = meas
    rec["cheapest"] = dict(layer=meas[0]["layer"], neuron=meas[0]["neuron"], **{k: best(meas[0])[k] for k in ("asked", "subset", "stories", "code", "random")},
                           deleted=bdel(meas[0])[KEY], on=KEY, precision="float64" if "refit64" in meas[0] else "float32")
    rec["cheapest_subset"] = min(best(m)["subset"] for m in meas)
    rec["true_per_layer_min"] = {str(l): min(best(m)[KEY] for m in meas if m["layer"] == l) for l in sorted({m["layer"] for m in meas})}
    rec["true_per_layer_min_subset"] = {str(l): min(best(m)["subset"] for m in meas if m["layer"] == l) for l in sorted({m["layer"] for m in meas})}
    rec["true_counts_below"] = {f"{t:.0e}": int(sum(best(m)[KEY] < t for m in meas)) for t in (1e-2, 1e-3, 1e-4, 1e-5, 1e-6)}
    from scipy.stats import spearmanr
    tp = [best(m)[KEY] for m in meas]; rec["spearman_true_vs"] = {k: float(spearmanr([m[k] for m in meas], tp)[0]) for k in ("proxy", "proxy_relative", "proxy_direct", "proxy_noref")}
    rec["n_measured"] = len(meas); rec["seconds"] = round(time.time() - T0); save(name, rec, sec)
    log(f"{name} [{mode}]: cheapest true price {rec['cheapest'][KEY]:.3e} (on {KEY}; {rec['cheapest']['precision']}; layer {rec['cheapest']['layer']} neuron {rec['cheapest']['neuron']}; "
        f"just deleted {rec['cheapest']['deleted']:.2e}); measured {len(meas)}; counts below {rec['true_counts_below']}; rank correlation of the true price with "
        + ", ".join(f"{k} {v:+.2f}" for k, v in rec["spearman_true_vs"].items()) + f"; {rec['seconds']} s")

def fit(x, y):
    a, b = np.polyfit(np.log10(x), np.log10(y), 1); return dict(slope=float(a), intercept=float(b), at_1e12=float(10 ** (a * 12 + b)), n=len(x))

def summary():
    allr = json.load(open(OUT)); ms = sorted((v for v in allr["models"].values() if "cheapest" in v), key=lambda v: v["backbone_weights"])
    log("\n=== summary (true price = rms over asked tokens and vocabulary of the change of the centred logits; 'all' = 64 contexts, 'sub' = the 16 of SUB)")
    log("model         backbone        total     d  neur/layer layers | cheapest true: all      sub   (layer, neuron) deleted | last layer, all neurons: min     1%      median  | proxy min / 1% / median (residual units)")
    for v in ms:
        p = v["proxy"]; c = v["cheapest"]; ll = v["last_layer_all"]; a = f"{c['asked']:.2e}" if c.get("asked") else "   -    "
        log(f"{v['model']:12s} {v['backbone_weights']:>11,} {v['total_weights']:>12,} {v['d']:5d} {v['neurons_per_layer']:6d} {v['layers']:6d}    |  {a} {v['cheapest_subset']:.2e}  ({c['layer']}, {c['neuron']})  {c['deleted']:.2e} |"
            f"  {ll['refit_min']:.2e} {ll['refit_p01']:.2e} {ll['refit_median']:.2e} | {p['min']:.2e} / {p['p01']:.2e} / {p['median']:.2e}")
        log(f"     measured {v['n_measured']} neurons by rerun ({v.get('rerun_contexts', 'all')} contexts), below 1e-3/1e-4/1e-5/1e-6: {v['true_counts_below']['1e-03']}/{v['true_counts_below']['1e-04']}/"
            f"{v['true_counts_below']['1e-05']}/{v['true_counts_below']['1e-06']}; last layer (all {v['neurons_per_layer']}): {ll['counts_below']['1e-03']}/{ll['counts_below']['1e-04']}/{ll['counts_below']['1e-05']}/{ll['counts_below']['1e-06']}")
        log("     per-layer minima of the true price (" + ("all" if v.get("rerun_contexts", "all") == "all" else "sub") + "): " + " ".join(f"{l}:{x:.1e}" for l, x in v["true_per_layer_min"].items()))
    fits = {}
    if len(ms) >= 2:
        for key, get in (("cheapest_subset", lambda v: v["cheapest_subset"]), ("cheapest_all", lambda v: v["cheapest"].get("asked")),
                         ("last_layer_min_all", lambda v: v["last_layer_all"]["refit_min"]), ("median_of_per_layer_minima_subset", lambda v: float(np.median(list(v["true_per_layer_min_subset"].values())))),
                         ("proxy_min", lambda v: v["proxy"]["min"])):
            vs = [v for v in ms if get(v)]
            if len(vs) < 2: continue
            y = [get(v) for v in vs]; fits[key] = dict(models=[v["model"] for v in vs], values=y, vs_backbone=fit([v["backbone_weights"] for v in vs], y), vs_total=fit([v["total_weights"] for v in vs], y))
            log(f"fit log10({key}) vs log10(weights), {len(vs)} models: backbone slope {fits[key]['vs_backbone']['slope']:+.3f}, at 1e12 weights {fits[key]['vs_backbone']['at_1e12']:.1e} (a guess); "
                f"total slope {fits[key]['vs_total']['slope']:+.3f}, at 1e12 {fits[key]['vs_total']['at_1e12']:.1e} (a guess)")
    allr["fits"] = fits; allr["models_in_fit"] = [v["model"] for v in ms]; json.dump(allr, open(OUT, "w"), indent=1)

CACHE = os.environ.get("CENSUS_CACHE")                 # optional scratch folder for the full proxy arrays (npz)
os.makedirs(RES, exist_ok=True)
if CACHE: os.makedirs(CACHE, exist_ok=True)
if __name__ == "__main__":
    if sys.argv[1] == "summary": summary()
    elif sys.argv[1] == "noise":      # float32 noise floor of a rerun: delete neuron j of layer l, scaled by 0 .. 1, on 8 contexts of SUB, float32 and float64
        name, l, j = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); Q = asked_tokens()[SUB[:8]]; log(f"\n=== noise floor of a rerun: {name}, layer {l}, neuron {j} just deleted, scaled; 8 contexts")
        for dt in (np.float32, np.float64):
            M = Model(name, dt); X = forward(M, Q, [l, l + 1]); Y = np.asarray(M.final(M.F, M.C, jnp.asarray(X[M.n])), np.float64); g = np.asarray(M.acts(M.P[l], jnp.asarray(X[l])), np.float64)
            for sc in (0.0, 1e-6, 1e-3, 1.0):
                x = jnp.asarray(X[l + 1].astype(np.float64) - sc * g[..., j][..., None] * M.Ol(l)[:, j], dt)
                for l2 in range(l + 1, M.n): x = M.layer(M.P[l2], x)
                log(f"  {dt.__name__}: scale {sc:g}: rms change of the centred logits {np.sqrt(((np.asarray(M.final(M.F, M.C, x), np.float64) - Y) ** 2).sum(-1).mean()):.3e}")
    elif sys.argv[1] == "scale":      # yardstick: rms over SUB and vocabulary of the centred logits themselves, and of their change float32 vs float64
        for name in sys.argv[2:]:
            Q = asked_tokens()[SUB]; Ys = {}
            for dt in (np.float32, np.float64):
                M = Model(name, dt); X = forward(M, Q, []); Ys[dt] = np.asarray(M.final(M.F, M.C, jnp.asarray(X[M.n])), np.float64); del M, X
            a = float(np.sqrt((Ys[np.float64] ** 2).sum(-1).mean())); b = float(np.sqrt(((Ys[np.float32] - Ys[np.float64]) ** 2).sum(-1).mean()))
            allr = json.load(open(OUT)); allr["models"][name]["logit_rms_subset"] = a; allr["models"][name]["float32_vs_float64_subset"] = b; json.dump(allr, open(OUT, "w"), indent=1)
            log(f"{name}: rms of the centred logits on SUB {a:.3f}; float32 minus float64 forward, rms {b:.2e}")
    elif sys.argv[1] == "check":      # our block against pythia.hidden (float64), one context
        M = Model(sys.argv[2] if len(sys.argv) > 2 else "pythia-14m", np.float64); Q = asked_tokens(); X = forward(M, Q[:1], [])
        c, w, fx, _ = load(M.name); h = hidden(c, w, fx["embed_in.weight"], jnp.asarray(Q[0])); print("largest difference to pythia.hidden", float(jnp.abs(M.final(M.F, jnp.eye(M.d), jnp.asarray(X[M.n]))[0] - h).max()))
    else: a = [int(x) for x in sys.argv[2:5]]; run(sys.argv[1], *(a + [3, 5, 3][len(a):]), *sys.argv[5:6])      # mode: sub64 (default) or full32
