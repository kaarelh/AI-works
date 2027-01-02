"""Validation of the matrix-free tools (mf.py) against exact dense linear algebra and the red team's dense versions
(verification/reviewers/redteam/lib.py), plus timings at the big sizes.
usage: mf_validate.py <part> <d> [seed]      parts: price, finder, spare, iters, timing
Results are merged into results/mf_validation.json (key part/d/seed) and appended to results/mf_validation.log."""
import os, sys, time, json
for _k in ["OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"]: os.environ[_k] = "1"
os.environ["XLA_FLAGS"] = "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from mf import *                                                                                    # noqa: F401,F403
import mf
import scipy.linalg as sl
from scipy.stats import spearmanr
RT = os.path.join(HERE, "..", "verification", "reviewers", "redteam")
OUT = os.path.join(HERE, "results"); os.makedirs(OUT, exist_ok=True)
CACHE = os.environ.get("MF_CACHE", "/tmp/claude-0/s/073378135932/scratchpad/tools/mf/cache"); os.makedirs(CACHE, exist_ok=True)
LOG = os.path.join(OUT, "mf_validation.log"); JS = os.path.join(OUT, "mf_validation.json")

def log(*a):
    s = " ".join(str(x) for x in a); print(s, flush=True)
    with open(LOG, "a") as f: f.write(s + "\n")

def save(key, val):
    """merge one result into the json file (re-read first, so parts run one after another keep each other's results)"""
    db = json.load(open(JS)) if os.path.exists(JS) else {}
    db[key] = val; tmp = JS + ".tmp"; json.dump(db, open(tmp, "w"), indent=1, default=lambda o: o.tolist() if hasattr(o, "tolist") else float(o)); os.replace(tmp, JS)

def jlist(x): return [float(v) for v in x]

# ----------------------------------------------------------------------------------------------------------------------
# dense references (exact): H = J^T J by reverse-mode Jacobians of batches of strings, Cholesky of H + lam I
# ----------------------------------------------------------------------------------------------------------------------
_JAC = {}
def jac(cfg, w, X):
    """dense Jacobian of all log-probabilities of the strings X: (len X * L * V, R)"""
    key = (cfg.d, len(X))
    if key not in _JAC:
        _JAC[key] = jax.jit(jax.jacrev(lambda w, X: jax.vmap(lambda t: forward(cfg, w, t))(X).reshape(-1)))
    return np.asarray(_JAC[key](jnp.asarray(w), jnp.asarray(np.asarray(X, np.int64))))

def dense_H(cfg, w, Q, tag, b=None):
    fn = f"{CACHE}/H_{tag}.npy"
    if os.path.exists(fn): return np.load(fn)
    b = b or max(1, int(3e7 // (cfg.L * cfg.V * cfg.R))); H = np.zeros((cfg.R, cfg.R)); t0 = time.time()
    for i in range(0, len(Q), b):
        J = jac(cfg, w, Q[i:i + b]); H += J.T @ J
    log(f"   dense H {tag}: R {cfg.R}, {len(Q)} strings, {time.time() - t0:.0f}s"); np.save(fn, H); return H

def lam_of(H): return 1e-12 * np.trace(H) / len(H)

def factor(H, lam, overwrite=False):
    M = H if overwrite else H.copy(); M[np.diag_indices_from(M)] += lam; return sl.cho_factor(M, lower=True, overwrite_a=True, check_finite=False)

def exact_lev(fac, G):
    """g' H^-1 g for the columns of G (R, k)"""
    G = np.asarray(G).reshape(len(fac[0]), -1); return np.sum(G * sl.cho_solve(fac, G, check_finite=False), 0)

def exact_lev_strings(cfg, w, fac, X, b=None):
    """exact leverages of every (place, token) of every string of X: (len X, L, V)"""
    b = b or max(1, int(3e7 // (cfg.L * cfg.V * cfg.R))); out = np.zeros((len(X), cfg.L, cfg.V)); Lc = fac[0]
    for i in range(0, len(X), b):
        J = jac(cfg, w, X[i:i + b]); Z = sl.solve_triangular(Lc, J.T, lower=True, check_finite=False)
        out[i:i + len(X[i:i + b])] = np.sum(Z * Z, 0).reshape(-1, cfg.L, cfg.V)
    return out

def price_of(lev, n): return 1 / np.sqrt(n * np.maximum(lev, 1e-300))

def setup(d, seed, Nmult=3):
    cfg, w = load(d, seed); N = int(round(Nmult * counting_limit(cfg))); Q = asked(cfg, N); lin = Lin(cfg, w, Q)
    return cfg, w, Q, lin, f"d{d}_s{seed}_N{N}"

def redteam_prob(cfg, w, Q):
    sys.path.insert(0, RT); import lib                                   # noqa: E402  (torch, one thread)
    return lib, lib.Prob(cfg, w, Q, 8)

class HOp:
    """H as an operator, for lib.ascend's  v @ H @ v  when the dense H is not kept"""
    __array_ufunc__ = None
    def __init__(s, lin, lam): s.lin, s.lam = lin, lam
    def __rmatmul__(s, v): return s.lin.hv(v)[0] + s.lam * v

def describe(lin, t):
    s, p, a = t; lp = lin.F(np.asarray(s)[None])[0, p]; return dict(string=show(s), place=int(p), token=AL[a], logp=float(lp[a]))

# ----------------------------------------------------------------------------------------------------------------------
# targets used by several parts: the red team's ascend (dense) for 'any token' and 'likely token', an ordinary-text target
# ----------------------------------------------------------------------------------------------------------------------
def targets_dense(lib, P, fac, H, cfg, lin, seed, n_each=2):
    tx = split_text()[1]; out = []
    for pmin, nm, X0 in [(0., "any", None), (.1, "likely", None), (.1, "text", ordinary(cfg, 2000, seed=3))]:
        top = lib.ascend(P, fac, H, pmin, tx, np.random.default_rng(100 + seed), rounds=10, pool=2000, starts=3, X0=X0, mut=nm != "text")
        for lev, s, p, a in top[:n_each]: out.append(dict(kind=nm, target=(np.asarray(s), int(p), int(a)), lev=float(lev)))
    rng = np.random.default_rng(7); s = asked(cfg, 50, seed=77)[rng.integers(50)]; lp = lin.F(s[None])[0]; p = int(rng.integers(cfg.L)); a = int(np.argmax(lp[p]))
    out.append(dict(kind="random_string_top_token", target=(s, p, a), lev=None)); return out

# ----------------------------------------------------------------------------------------------------------------------
def part_price(d, seed, iters=None):
    """item 2 and 3: CG prices (with and without the diagonal preconditioner) against the exact price, and apply()"""
    cfg, w, Q, lin, tag = setup(d, seed); lib, P = redteam_prob(cfg, w, Q); H = dense_H(cfg, w, Q, tag); lam = lam_of(H); lin._lam = lam
    iters = iters or (1000 if cfg.R < 10000 else 2000)
    fac = factor(H, lam, overwrite=True); H = HOp(lin, lam)       # memory: the dense H is not kept (lib.ascend only needs v @ H @ v)
    log(f"== price {tag}: R {cfg.R} N {lin.N} n {lin.n} lam {lam:.3e} (Hutchinson lam {1e-12 * lin.diag().sum() / cfg.R:.3e})")
    T = targets_dense(lib, P, fac, H, cfg, lin, seed); rows = []
    for k, tt in enumerate(T):
        t = tt["target"]; g = lin.grad(t); lev = float(exact_lev(fac, g)[0]); Pex = float(price_of(lev, lin.n)); row = dict(kind=tt["kind"], **describe(lin, t), P_exact=Pex)
        for pc in (True, False):
            r = price(lin, t, iters, precond=pc); row["cg_precond" if pc else "cg_plain"] = [dict(it=x["it"], P=x["P"], P_running=x["P_running"], ratio=x["P"] / Pex) for x in r["trace"]]
            if pc: Dbest = r["D"]
        first = lambda tr, f: next((x["it"] for x in tr if x["ratio"] <= f), None)
        row.update(iters_to_1_5={"precond": first(row["cg_precond"], 1.5), "plain": first(row["cg_plain"], 1.5)}, iters_to_1_1={"precond": first(row["cg_precond"], 1.1), "plain": first(row["cg_plain"], 1.1)})
        # exact direction vs CG direction, applied to the real weights
        xe = sl.cho_solve(fac, g); row["apply_exact"] = apply(lin, xe, t); row["apply_cg"] = apply(lin, Dbest, t)
        log(f"  {tt['kind']:>8} {row['string']!r} place {row['place']} tok {row['token']!r} logp {row['logp']:.2f}: exact P {Pex:.3e}; CG/exact at "
            + " ".join(f"{x['it']}:{x['ratio']:.2f}" for x in row["cg_precond"]) + " | plain " + " ".join(f"{x['it']}:{x['ratio']:.2f}" for x in row["cg_plain"]))
        log("      apply exact D: " + "; ".join(f"{a['nats_linear']} nat -> real {a['nats_real']:.3f}, visible {a['visible']:.2e} (lin {a['visible_linear']:.2e}), fresh {a['fresh']:.2e}" for a in row["apply_exact"]))
        log("      apply CG D:    " + "; ".join(f"{a['nats_linear']} nat -> real {a['nats_real']:.3f}, visible {a['visible']:.2e} (lin {a['visible_linear']:.2e}), fresh {a['fresh']:.2e}" for a in row["apply_cg"]))
        rows.append(row)
    save(f"price/{tag}", dict(R=cfg.R, N=lin.N, n=lin.n, lam=lam, rows=rows))


def part_finder(d, seed, S=None, pool_n=2000, lanczos_k=(50, 100, 200), cg_iters=(20, 50)):
    """item 4: proxies for FINDING strange targets, against exact leverages on a pool, and against the red team's ascend"""
    cfg, w, Q, lin, tag = setup(d, seed); lib, P = redteam_prob(cfg, w, Q); H = dense_H(cfg, w, Q, tag); lam = lam_of(H); lin._lam = lam
    fac = factor(H, lam, overwrite=True); H = HOp(lin, lam)       # memory: the dense H is not kept (lib.ascend only needs v @ H @ v)
    tx = split_text()[1]; X0 = pool_strings(cfg, np.random.default_rng(500 + seed), pool_n, tx); T0 = lin.F(X0); n = lin.n
    S = S or (400 if cfg.R < 10000 else 160); sub = np.sort(np.random.default_rng(9).choice(len(X0), S, replace=False))
    log(f"== finder {tag}: R {cfg.R} N {lin.N} pool {len(X0)}, exact leverages for every place and token of {S} pool strings")
    t = time.time(); LEV = exact_lev_strings(cfg, w, fac, X0[sub]); t_exact = time.time() - t; log(f"   exact leverages {time.time() - t:.0f}s")
    prox, cost = {}, {}
    t = time.time(); u = scale_direction(cfg, w); prox["scale_direction"] = direction_bound(lin, u, X0); cost["scale_direction"] = dict(gn_products=1, pool_jvps=1, sec=time.time() - t)
    t = time.time(); NM = state_norms(lin, X0); cost["norms"] = dict(gn_products=0, sec=time.time() - t)
    prox["norm_last"] = np.repeat(-np.log(NM[:, -1])[:, :, None], cfg.V, 2); prox["norm_min"] = np.repeat(-np.log(NM.min(1))[:, :, None], cfg.V, 2)
    K = max(lanczos_k); t = time.time(); Vb, M = lanczos(lin, K, seed=seed); tl = time.time() - t
    hu, _ = lin.hv(u); hu = hu + lam * u
    for k in lanczos_k:
        t = time.time(); prox[f"lanczos{k}"] = subspace_bound(lin, Vb[:k], M[:k, :k], X0); cost[f"lanczos{k}"] = dict(gn_products=k, pool_jvps=k, sec=tl * k / K + time.time() - t)
    # Lanczos basis plus the scale direction
    k = max(lanczos_k); U = np.concatenate([Vb[:k], u[None]]); Mu = np.zeros((k + 1, k + 1)); Mu[:k, :k] = M[:k, :k]; Mu[:k, k] = Mu[k, :k] = Vb[:k] @ hu; Mu[k, k] = u @ hu
    t = time.time(); prox[f"lanczos{k}+scale"] = subspace_bound(lin, U, Mu, X0); cost[f"lanczos{k}+scale"] = dict(gn_products=k + 1, pool_jvps=k + 1, sec=tl + time.time() - t)
    # Lanczos started from the pool's own gradients (v0 = J_pool^T z, z random signs): the Krylov space leans towards directions the pool sees
    t = time.time(); v0 = lin.vjp(np.random.default_rng(seed + 1).choice([-1., 1.], T0.shape), X0); Vp, Mp = lanczos(lin, K, v0=v0); tl2 = time.time() - t
    for k in sorted(set([min(lanczos_k), K])):
        t = time.time(); prox[f"lanczos{k}_poolstart"] = subspace_bound(lin, Vp[:k], Mp[:k, :k], X0); cost[f"lanczos{k}_poolstart"] = dict(gn_products=k, pool_jvps=k + 1, sec=tl2 * k / K + time.time() - t)
    res = dict(R=cfg.R, N=lin.N, n=n, lam=lam, pool=len(X0), S=S, exact_sec=t_exact, cost=cost, pmin={})
    for pmin, nm in [(0., "any"), (.1, "likely")]:
        ok = allowed(T0, pmin); oks = ok[sub]; lv = LEV[oks]; best_sub = float(lv.max()); r = dict(candidates_in_sample=int(oks.sum()), best_exact_in_sample=price_of(best_sub, n), proxies={})
        # place level: best allowed token at each place
        LEVp = np.where(oks, LEV, 0).max(-1); has = oks.any(-1)
        def top_exact(sc, k=1):
            """exact price of the proxy's top pick, and of the best of its top 10 distinct strings (a shortlist for CG)"""
            scm = np.where(ok, sc, -np.inf); order = np.argsort(-scm, axis=None); picks, seen = [], set()
            for o in order:
                i, p, a = np.unravel_index(o, scm.shape)
                if i in seen: continue
                seen.add(i); picks.append((int(i), int(p), int(a)))
                if len(picks) == 10: break
            levs = [float(exact_lev(fac, lin.grad((X0[i], p, a)))[0]) for i, p, a in picks]
            return price_of(levs[0], n), price_of(max(levs), n), picks[0]
        for pn, sc in prox.items():
            rho = float(spearmanr(sc[sub][oks], lv)[0]); rho_place = float(spearmanr(sc[sub].max(-1)[has], LEVp[has])[0])
            p1, p10, pk = top_exact(sc); i, p, a = pk
            rr = dict(spearman=rho, spearman_place=rho_place, top_pick_price=p1, best_of_top10_price=p10, top_pick=describe(lin, (X0[i], p, a)))
            if pn.startswith("norm"):        # the norm ranks places only: best token at that place (oracle) and largest-gradient token
                okp = np.where(ok[i, p])[0]; levs = [float(exact_lev(fac, lin.grad((X0[i], p, aa)))[0]) for aa in okp]
                gn = [np.linalg.norm(lin.grad((X0[i], p, aa))) for aa in okp]; rr["top_place_best_token_price"] = price_of(max(levs), n); rr["top_place_largest_grad_token_price"] = price_of(levs[int(np.argmax(gn))], n)
            if not pn.startswith("norm"):    # is the bound a real lower limit on the exact leverage?
                rr["bound_over_exact_max"] = float(np.max(sc[sub][oks] / lv)); rr["bound_over_exact_median"] = float(np.median(sc[sub][oks] / lv))
            r["proxies"][pn] = rr
            log(f"  {nm:>6} {pn:>20}: spearman {rho:+.3f} (place {rho_place:+.3f}); top pick exact price {p1:.3e}, best of top 10 {p10:.3e}" + (f"; bound/exact max {rr['bound_over_exact_max']:.3f} median {rr['bound_over_exact_median']:.2e}" if "bound_over_exact_max" in rr else "") + (f"; best token at top place {rr['top_place_best_token_price']:.3e}" if pn.startswith("norm") else ""))
        # CG-guided string search (mf.cg_ascend) and the red team's dense ascend, same pool
        for it in cg_iters:
            t = time.time(); top, anyb, npr = cg_ascend(lin, pmin, X0, np.random.default_rng(100 + seed), rounds=12, starts=3, iters=it, mut=True, T0=T0)
            lev_ex = float(exact_lev(fac, lin.grad(top[0][1:]))[0]); levb = float(exact_lev(fac, lin.grad(anyb[1:]))[0]) if anyb[1] is not None else 0.
            r["proxies"][f"cg_ascend{it}"] = dict(found_lower_limit_price=price_of(top[0][0], n), top_pick_price=price_of(lev_ex, n), best_any_candidate_price=price_of(max(lev_ex, levb), n), gn_products=npr, sec=time.time() - t, top_pick=describe(lin, top[0][1:]))
            log(f"  {nm:>6} {'cg_ascend' + str(it):>20}: price found (upper limit) {price_of(top[0][0], n):.3e}, exact at that target {price_of(lev_ex, n):.3e}; best candidate seen {price_of(max(lev_ex, levb), n):.3e}; {npr} GN products, {time.time() - t:.0f}s")
        for mut in (False, True):
            t = time.time(); top = lib.ascend(P, fac, H, pmin, tx, np.random.default_rng(100 + seed), rounds=12, pool=pool_n, starts=3, X0=X0, mut=mut)
            r[f"redteam_ascend_mut{int(mut)}"] = dict(price=price_of(top[0][0], n), sec=time.time() - t, target=describe(lin, top[0][1:]))
            log(f"  {nm:>6} {'redteam ascend mut=' + str(mut):>20}: exact price {price_of(top[0][0], n):.3e} {show(top[0][1])!r} place {top[0][2]} tok {AL[top[0][3]]!r} ({time.time() - t:.0f}s)")
        log(f"  {nm:>6} best exact price among the {int(oks.sum())} sampled candidates: {price_of(best_sub, n):.3e}")
        res["pmin"][nm] = r
    save(f"finder/{tag}", res)

def dense_acc_fn(cfg, Q, Y):
    """the same (A, g, c) as lib.Prob.acc, with jax Jacobians (faster on one thread)"""
    b = max(1, int(3e7 // (cfg.L * cfg.V * cfg.R))); fF = mf._fns(cfg)["F"]
    def acc(w):
        A = np.zeros((cfg.R, cfg.R)); g = np.zeros(cfg.R); c = 0.
        for i in range(0, len(Q), b):
            J = jac(cfg, w, Q[i:i + b]); r = np.asarray(fF(jnp.asarray(w), jnp.asarray(Q[i:i + b]))).ravel() - Y[i:i + b].ravel(); A += J.T @ J; g += J.T @ r; c += r @ r
        return A, g, c
    return acc

def part_spare(d, seed, lib_iters=None, lib_tmax=None, gn_outer=6, gn_iters=150):
    """item 5: (a) layer-only refit for every neuron, (b) matrix-free full refit for the cheapest, against lib.spare_prices"""
    cfg, w, Q, lin, tag = setup(d, seed); lib, P = redteam_prob(cfg, w, Q); H = dense_H(cfg, w, Q, tag); n = lin.n
    log(f"== spare {tag}: R {cfg.R} N {lin.N} neurons {cfg.layers * cfg.m}")
    t = time.time(); res, build = spare_layer(lin); ta = time.time() - t
    log(f"  (a) layer refit, all {len(res)} neurons, {ta:.0f}s: cheapest " + ", ".join(f"L{r['l']}n{r['j']} {r['price']:.2e} (deleted {r['deleted']:.2e})" for r in res[:5]))
    # the red team's quadratic forecast (optimal brain surgeon, all other weights refitted linearly) for every neuron
    Hi = np.linalg.inv(H + np.eye(cfg.R) * 1e-14 * np.diag(H).max()); fc = {}
    for l in range(cfg.layers):
        for j in range(cfg.m):
            iB = neuron_idx(cfg, l, j)[2]; b = w[iB]; fc[(l, j)] = float((max(b @ np.linalg.solve(Hi[np.ix_(iB, iB)], b), 0) / n) ** .5)
    del Hi
    pa = np.array([r["price"] for r in res]); pf = np.array([fc[(r["l"], r["j"])] for r in res]); pdl = np.array([r["deleted"] for r in res]); psf = np.array([r["state_forecast"] for r in res])
    rho_fc = float(spearmanr(pa, pf)[0]); rho_sf = float(spearmanr(pa, psf)[0]); rho_dl = float(spearmanr(pa, pdl)[0])
    fc_order = sorted(fc, key=fc.get); log(f"  (a) vs OBS forecast: spearman {rho_fc:+.3f}; vs state-space forecast {rho_sf:+.3f}; vs just-deleted {rho_dl:+.3f}; OBS cheapest " + ", ".join(f"L{l}n{j} {fc[(l, j)]:.2e}" for l, j in fc_order[:5]))
    out = dict(R=cfg.R, N=lin.N, n=n, layer_refit=[dict(l=r["l"], j=r["j"], price=r["price"], deleted=r["deleted"], state_forecast=r["state_forecast"], obs_forecast=fc[(r["l"], r["j"])]) for r in res],
               spearman_layer_vs_obs=rho_fc, spearman_layer_vs_state_forecast=rho_sf, spearman_layer_vs_deleted=rho_dl, sec_layer=ta, full={})
    # (b) matrix-free full refit: my two cheapest by (a), and the red team's cheapest by the forecast
    todo = [(r["l"], r["j"], "cheapest (a)") for r in res[:2]] + [(l, j, "cheapest OBS") for l, j in fc_order[:2] if (l, j) not in [(r["l"], r["j"]) for r in res[:2]]]
    for l, j, why in todo:
        t = time.time(); w2, hist = spare_full(lin, l, j, w_start=build(l, j), outer=gn_outer, iters=gn_iters, verbose=True, tag=f"L{l}n{j}")
        out["full"][f"L{l}n{j}"] = dict(why=why, start="layer refit", hist=hist, sec=time.time() - t, obs_forecast=fc[(l, j)])
        log(f"  (b) MF full refit L{l}n{j} ({why}, forecast {fc[(l, j)]:.2e}): " + " -> ".join(f"{h['rms']:.3e}" for h in hist) + f" ({time.time() - t:.0f}s)")
    # the red team's dense version (lib.spare_prices: forecast, then Levenberg-Marquardt on every other weight), acc by jax Jacobians
    P.acc = dense_acc_fn(cfg, Q, P.Y); lib_iters = lib_iters or (25 if cfg.R < 10000 else 6); lib_tmax = lib_tmax or (900 if cfg.R < 10000 else 1800)
    t = time.time(); sp, fcs = lib.spare_prices(P, H, top=2, iters=lib_iters, tmax=lib_tmax)
    out["redteam"] = [dict(l=q["l"], j=q["j"], forecast=q["forecast"], deleted=q["deleted"], refit=q["refit"]) for q in sp]; out["redteam_sec"] = time.time() - t
    log(f"  lib.spare_prices (dense LM, {lib_iters} iters, tmax {lib_tmax}s): " + ", ".join(f"L{q['l']}n{q['j']} forecast {q['forecast']:.2e} deleted {q['deleted']:.2e} refit {q['refit']:.3e}" for q in sp) + f" ({time.time() - t:.0f}s)")
    save(f"spare/{tag}", out)

def part_timing(d, seed=0, B=128, reps=2):
    """item 6: seconds per JVP+VJP pair and per CG iteration with N = 3 counting limits (trained net if there, else init32)"""
    import mini
    cfg = cfg_of(d); N = 3 * counting_limit(cfg); Q = asked(cfg, N)
    try: _, w = load(d, seed); src = "trained"
    except Exception: w = np.array(mini.init32(cfg, jax.random.PRNGKey(seed)), np.float64); src = "init32"
    lin = Lin(cfg, w, Q, B=B); v = np.random.default_rng(0).standard_normal(cfg.R); r = {}
    def tm(f):
        f(); t = time.time()
        for _ in range(reps): f()
        return (time.time() - t) / reps
    r["forward"] = tm(lambda: lin.F(Q)); r["jvp"] = tm(lambda: lin.jvp(v)); u = lin.jvp(v); r["vjp"] = tm(lambda: lin.vjp(u)); r["jvp+vjp"] = r["jvp"] + r["vjp"]
    r["hv_fused"] = tm(lambda: lin.hv(v)); lin._lam = 1e-12; g = lin.grad((Q[0], 5, 3)); lin._diag = (8, np.ones(cfg.R))
    t = time.time(); cg(lin, g, 3, precond=True, checks=(), exact=False); r["cg_iteration"] = (time.time() - t) / 3
    pool = asked(cfg, 2000, seed=5); r["state_norms_pool2000"] = tm(lambda: state_norms(lin, pool)); r["jvp_pool2000"] = tm(lambda: lin.jvp(v, pool))
    r["jvps16_pool2000"] = tm(lambda: lin.jvps(np.tile(v, (16, 1)), pool))
    est = dict(cg_200=200 * r["cg_iteration"], lanczos200_plus_pool_bound=200 * r["hv_fused"] + 200 / 16 * r["jvps16_pool2000"], spare_layer_all_neurons_upper=2 * cfg.m * r["forward"])
    log(f"== timing d {d} ({src}) R {cfg.R} N {N} n {lin.n} B {B}: " + ", ".join(f"{k} {x:.3f}s" for k, x in r.items()) + " | estimates: " + ", ".join(f"{k} {x / 60:.1f} min" for k, x in est.items()))
    save(f"timing/d{d}_B{B}", dict(R=cfg.R, N=N, n=lin.n, B=B, weights=src, sec=r, estimates_sec=est))

def part_converge(d, seed, iters=4000, finder_k=100):
    """CG convergence at a size without an exact reference: the recommended finder picks targets, CG runs long"""
    cfg, w, Q, lin, tag = setup(d, seed); tx = split_text()[1]; X0 = pool_strings(cfg, np.random.default_rng(500 + seed), 2000, tx); T0 = lin.F(X0)
    log(f"== converge {tag}: R {cfg.R} N {lin.N} n {lin.n} lam {lin.lam:.3e}"); out = dict(R=cfg.R, N=lin.N, n=lin.n, rows=[])
    t = time.time(); Vb, M = lanczos(lin, finder_k, seed=seed); u = scale_direction(cfg, w); hu = lin.hv(u)[0] + lin.lam * u; k = len(Vb)
    U = np.concatenate([Vb, u[None]]); Mu = np.zeros((k + 1, k + 1)); Mu[:k, :k] = M; Mu[:k, k] = Mu[k, :k] = Vb @ hu; Mu[k, k] = u @ hu; SB = subspace_bound(lin, U, Mu, X0); tf = time.time() - t
    for pmin, nm in [(0., "any"), (.1, "likely")]:
        sc = np.where(allowed(T0, pmin), SB, -np.inf); i, p, a = np.unravel_index(np.argmax(sc), sc.shape); tgt = (X0[i], int(p), int(a))
        t = time.time(); r = price(lin, tgt, iters, precond=True, verbose=False); Pf = r["P"]
        row = dict(kind=nm, **describe(lin, tgt), finder_price=price_of(sc[i, p, a], lin.n), trace=[dict(it=x["it"], P=x["P"], ratio_to_last=x["P"] / Pf) for x in r["trace"]], sec=time.time() - t, finder_sec=tf)
        out["rows"].append(row); log(f"  {nm:>6} {row['string']!r} place {p} tok {row['token']!r} logp {row['logp']:.2f}: finder bound {row['finder_price']:.3e}; CG P_k/P_{iters}: " + " ".join(f"{x['it']}:{x['ratio_to_last']:.2f}" for x in row["trace"]) + f" (P_{iters} = {Pf:.3e}, {time.time() - t:.0f}s)")
    save(f"converge/{tag}", out)


def part_deflate(d, seed, k=200, iters=None):
    """CG deflated by a random-start Lanczos basis (computed once per net, shared by every target), on the targets of part_price,
    against their exact prices (from the json)"""
    cfg, w, Q, lin, tag = setup(d, seed); db = json.load(open(JS)); pr = db[f"price/{tag}"]; lin._lam = pr["lam"]; iters = iters or (1000 if cfg.R < 10000 else 2000)
    t = time.time(); Vb, M, HV = lanczos(lin, k, seed=seed, keep_hv=True); tl = time.time() - t; De = Deflation(Vb, HV)
    log(f"== deflate {tag}: Lanczos {k} ({tl:.0f}s), deflated PCG on the targets of part_price"); rows = []
    for row in pr["rows"]:
        t_ = (np.array([AL.index(c) for c in row["string"]]), row["place"], AL.index(row["token"])); Pex = row["P_exact"]
        r = price(lin, t_, iters, precond=True, checks=[0] + checkpoints(iters), defl=De)
        tr = [dict(it=x["it"], P=x["P"], ratio=x["P"] / Pex) for x in r["trace"]]; first = lambda f: next((x["it"] for x in tr if x["ratio"] <= f), None)
        rows.append(dict(kind=row["kind"], string=row["string"], P_exact=Pex, cg_deflated=tr, iters_to_1_5=first(1.5), iters_to_1_1=first(1.1), plain_pcg_iters_to_1_5=row["iters_to_1_5"]["precond"]))
        log(f"  {row['kind']:>8} {row['string']!r}: exact {Pex:.3e}; deflated PCG/exact at " + " ".join(f"{x['it']}:{x['ratio']:.2f}" for x in tr) + f" | PCG alone reached 1.5 at {row['iters_to_1_5']['precond']}")
    save(f"deflate/{tag}", dict(k=k, lanczos_sec=tl, rows=rows))

if __name__ == "__main__":
    part, d = sys.argv[1], int(sys.argv[2]); seed = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    t0 = time.time(); globals()[f"part_{part}"](d, seed); log(f"   [{part} d{d} s{seed} done in {time.time() - t0:.0f}s]")
