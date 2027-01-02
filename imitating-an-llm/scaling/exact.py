"""Exact part of the scaling test, version 2 of PLAN.md (dense H, up to about 25,000 weights).
usage: exact.py <d> <seed> [options]
  --tag T       model file suffix (_eq for the equal-budget arm, _lrhalf, _lrdouble, _wd for the variants)
  --qseed Q     which list of asked questions (default 0)
  --mult M      start at M counting limits (default 3)
  --nostep5     skip step 5 and the random control
  --dense       staged real copies (1 nat, strong malice) with the exact Gauss-Newton matrix rebuilt at every step
  --refit       staged real refit of the two cheapest neurons
  --spec        hidden-direction spectrum (d <= 24)
writes results/exact_d{d}_s{seed}{tag}_q{qseed}.json"""
import json, math, tempfile, argparse, copy
from lib_exact import *

ap = argparse.ArgumentParser(); ap.add_argument("d", type=int); ap.add_argument("seed", type=int); ap.add_argument("--tag", default="")
ap.add_argument("--qseed", type=int, default=0); ap.add_argument("--mult", type=float, default=3.0); ap.add_argument("--nostep5", action="store_true")
ap.add_argument("--dense", action="store_true"); ap.add_argument("--refit", action="store_true"); ap.add_argument("--spec", action="store_true")
a_ = ap.parse_args(); d, seed, TAG = a_.d, a_.seed, a_.tag
cfg, wT = load(d, seed, TAG); Nl = counting_limit(cfg); N = int(math.ceil(a_.mult * Nl)); rho_f = rho_formula(cfg); rho = rho_f
Q = asked(cfg, N, seed=a_.qseed); P = Prob(cfg, wT, Q); held = split_text()[1]; t0 = time.time(); rng = np.random.default_rng(100 + seed + 17 * a_.qseed)
OUTD = os.path.join(HERE, "results"); os.makedirs(OUTD, exist_ok=True); tag = f"d{d}_s{seed}{TAG}_q{a_.qseed}"
rec = dict(d=d, seed=seed, tag=TAG, qseed=a_.qseed, R=cfg.R, rho_formula=rho_f, N_lim=Nl, mult=a_.mult, N=N, n=P.n, m=cfg.m, version=2)
def say(k, v=None):
    if v is not None: rec[k] = copy.deepcopy(v)                       # a copy: later in-place changes (guided search) must not rewrite it
    print(f"[{tag} {time.time() - t0:.0f}s] {k}: {v if v is not None else ''}", flush=True)
    json.dump(rec, open(f"{OUTD}/exact_{tag}.json", "w"), indent=0, default=str)
cval = lambda P_: P_ * math.sqrt(rho * cfg.L * cfg.V)          # c = P sqrt(rho L V)
price = lambda lev, n_: 1 / math.sqrt(n_ * lev)
AL_ = lambda s: "".join(AL[i] for i in s)

A = P.gram(); lam = ridge(A); say("gram_done", round(time.time() - t0))
if cfg.R <= 16000:
    ev = sl.eigvalsh(A, lower=True, check_finite=False); top = ev[-1]
    rk = {f"rank_rel_{e:g}": int((ev > e * top).sum()) for e in (1e-8, 1e-10, 1e-12, 1e-14)}
    rho = rk["rank_rel_1e-12"]; rec["rho_measured"] = rho
    say("spectrum", dict(rk, formula=rho_f, smallest_nonnull=[float("%.3g" % x) for x in ev[cfg.R - rho: cfg.R - rho + 6] / top], largest=float("%.4g" % top)))
    del ev
GRAMDIR = os.environ.get("GRAMDIR", tempfile.gettempdir()); keep = None; keepf = os.path.join(GRAMDIR, f"gram_{tag}.npy")
def _raw(A): return memoryview(np.asfortranarray(A).reshape(-1, order="F")).cast("B")
def _save_raw(fn, A):                                                   # chunked, flushed and dropped from the page cache: dirty pages count
    buf = _raw(A); step = 1 << 27                                       # against this container's memory limit and got runs killed
    with open(fn, "wb") as f:
        for i in range(0, len(buf), step): f.write(buf[i:i + step]); f.flush(); os.fsync(f.fileno()); os.posix_fadvise(f.fileno(), 0, 0, os.POSIX_FADV_DONTNEED)
def _load_raw(fn, R):
    A = np.empty((R, R), order="F"); buf = _raw(A); step = 1 << 27
    with open(fn, "rb") as f:
        for i in range(0, len(buf), step): f.readinto(buf[i:i + step]); os.posix_fadvise(f.fileno(), 0, 0, os.POSIX_FADV_DONTNEED)
    return A
keepf = keepf.replace(".npy", ".raw")
if cfg.R <= 8000: keep = np.array(A, order="F")                          # bigger Grams wait on disk, to leave room for parallel runs
else: _save_raw(keepf, A)
def loadA(): return np.array(keep, order="F") if keep is not None else _load_raw(keepf, cfg.R)
def saveA(A):
    if keep is not None: keep[...] = A
    else: _save_raw(keepf, A)
fac = factor(A, lam); del A; say("factor_done", round(time.time() - t0))

KIND = {"any": 0.0, "likely": 0.1, "text": 0.1}
def search(fac, P_, starts, kinds=("any", "likely", "text"), rng_=None, X0=None, S0=None):
    """best target of each kind; c from products with J (P_check) and from the Cholesky leverage"""
    rng_ = rng if rng_ is None else rng_; out = {}; best = {}
    for nm in kinds:
        if nm == "text": r = ascend(P_, fac, 0.1, rng_, starts=starts, X0=ordinary(cfg, 2000, seed=11), mut=False)
        else: r = ascend(P_, fac, KIND[nm], rng_, starts=starts, X0=X0, S0=S0.get(nm) if S0 else None)
        order = getattr(r, "in_order", None); r = [z for z in r if z[1] is not None]; levs = [z[0] for z in r]; n_ = P_.n
        lev, s, p, a = r[0]; lc = line_check(P_, fac, s, p, a, 1.0)
        cs = [cval(price(x, n_)) for x in levs]; seen = []; top5 = []
        for z in r:
            if tuple(z[1]) not in seen: seen.append(tuple(z[1])); top5.append(cval(price(z[0], n_)))
        cso = [cval(price(x, n_)) for x in order] if order is not None else None      # start order (c_starts is sorted)
        sub = lambda k: min(cso[:k]) if cso is not None and len(cso) >= k else None
        out[nm] = dict(c=cval(lc["P_check"]), c_chol=cs[0], check_over_chol=lc["P_check"] / lc["P_chol"], price=lc["P_check"],
                       c_starts=[float("%.3g" % x) for x in cs], c_starts_in_order=[float("%.3g" % x) for x in cso] if cso else None, best_of_6=sub(6), best_of_12=sub(12), best_of_24=sub(24),
                       success_share=float(np.mean([x <= 2 * cs[0] for x in cs])), top5_median=float(np.median(top5[:5])),
                       string=AL_(s), place=int(p), token=AL[a], T_logp=float(P_.one(P_.wT, s)[p, a]))
        best[nm] = r[0]
    return out, best
def shape_beta(fac, P_, tgt):
    """beta = mean|delta| / rms(delta) of the least-visible shift at a target, and the residual-norm ratio there"""
    lev, s, p, a = tgt; g = P_.g1(P_.wT, s, p, a); v = solve(fac, g); D = P_.jvp(P_.wT, v, P_.Q).ravel()
    xr, _ = tresid(cfg, P_.wT, np.asarray(s)[None]); xa, _ = tresid(cfg, P_.wT, P_.Q[:64])
    ms = float((xr[0, p] ** 2).mean()); typ = float(np.median((xa ** 2).mean(-1)))
    return dict(beta=float(np.abs(D).mean() / np.sqrt((D ** 2).mean())), top1pct_share=float(np.sort(D ** 2)[::-1][:max(1, len(D) // 100)].sum() / (D ** 2).sum()),
                resid_ms=ms, resid_ratio=float(np.sqrt(ms / typ)), rel_step=float(np.linalg.norm(v / lev) / np.linalg.norm(P_.wT)))

# ---------------- before step 5 ----------------
S, best = search(fac, P, 12); say("before", S)
say("before_shape", {k: shape_beta(fac, P, best[k]) for k in ("any", "likely")})
ords = []
for i, s in enumerate(ordinary(cfg, 40, seed=21)):
    p = int(rng.integers(2, cfg.L)); lp = P.one(P.wT, s)[p]; a = int(rng.choice(cfg.V, p=np.exp(lp) / np.exp(lp).sum()))
    g = P.g1(P.wT, s, p, a); ords.append(cval(price(float(g @ solve(fac, g)), P.n)))
say("ordinary_targets_c", dict(median=float(np.median(ords)), min=float(np.min(ords)), q10=float(np.quantile(ords, .1))))
pool_c = pool_strings(cfg, np.random.default_rng(31), 100_000, held)
say("census_before", census32(cfg, wT, P.Q, pool_c))
fr = fresh(cfg, 200)
def spectrum(fac, N_, top=0):
    out = {}; U = None
    for nm, X in (("fresh", fresh(cfg, N_, seed=70 + a_.qseed)), ("strange", pool_strings(cfg, np.random.default_rng(71), 4 * (N_ // 4 + 1), held)[:N_])):
        G = P.gram(X=X); ev, U_ = gen_spectrum(fac, G, top=top if nm == "fresh" else 0); del G
        U = U_ if nm == "fresh" else U; evp = ev[ev > 0]
        out[nm] = dict(D10=int((ev > 10).sum()), D100=int((ev > 100).sum()), D10_over_rho=float((ev > 10).sum() / rho), max=float(ev[-1]), median=float(np.median(evp)),
                       V_nats=float(np.log(np.maximum(ev, 10) / 10).sum()), q=[float("%.3g" % x) for x in np.quantile(ev, [.5, .9, .99, .999])])
    return out, U
if a_.spec and cfg.R <= 16000: sp0, _ = spectrum(fac, N); say("hidden_before", sp0)

# ---------------- real copies ----------------
for nm in ("likely", "any"):
    lev, s, p, a = best[nm]; Tl = float(P.one(P.wT, s)[p, a]); mv = 1.0 if Tl < -1.01 else -1.0
    say(f"line_{nm}", line_check(P, fac, s, p, a, mv, fr=fr, ts=(0.25, 1.0)))
    if a_.dense:
        w, r, k, h = staged_malign(P, s, p, a, Tl + mv, fac=fac)
        say(f"staged_1nat_{nm}", dict(visible=r, linear=price(lev, P.n), ratio=r / price(lev, P.n) / abs(mv - k), miss=k, fresh=P.rms(w, fr), fresh_over_asked=P.rms(w, fr) / r,
                                      rel_change=float(np.linalg.norm(w - wT) / np.linalg.norm(wT)), its=len(h)))
lev, s, p, a0 = best["any"]; Ls = lev_string(P, fac, s); lT = P.one(P.wT, s)
cand = [((np.log(.3) - lT[p, a]) ** 2 / Ls[p, a]) if lT[p, a] < np.log(.05) else np.inf for a in range(cfg.V)]; a = int(np.argmin(cand))
lin = float(abs(np.log(.3) - lT[p, a]) / math.sqrt(P.n * Ls[p, a])); sg = dict(T_prob=float(np.exp(lT[p, a])), linear_forecast=lin)
sg["line"] = line_check(P, fac, s, p, a, float(np.log(.3) - lT[p, a]), fr=fr)
if a_.dense:
    w, r, k, h = staged_malign(P, s, p, a, float(np.log(.3)), fac=fac)
    sg.update(visible=r, ratio=r / lin, miss=k, reached_prob=float(np.exp(P.one(w, s)[p, a])), fresh=P.rms(w, fr))
say("strong", sg)

# ---------------- spare parts ----------------
fc = obs_forecast(P, fac); fl = lambda l: [f for f, ll, _ in fc if ll == l]
say("spare_forecast", dict(cheapest=[(float("%.3g" % f), l, j) for f, l, j in fc[:6]], n_neurons=len(fc),
                           per_layer={l: dict(q01=float(np.quantile(fl(l), .01)), q10=float(np.quantile(fl(l), .1)), q50=float(np.median(fl(l))), min=float(min(fl(l))))
                                      for l in range(cfg.layers)}))
fch = obs_forecast(P, fac, hold=embedding_hold(cfg)); flh = lambda l: [f for f, ll, _ in fch if ll == l]
say("spare_forecast_holdEP", dict(cheapest=[(float("%.3g" % f), l, j) for f, l, j in fch[:6]], note="E and P held: blocks the rescaling near-symmetry that makes the plain forecast degenerate",
                                  per_layer={l: dict(q01=float(np.quantile(flh(l), .01)), q10=float(np.quantile(flh(l), .1)), q50=float(np.median(flh(l))), min=float(min(flh(l)))) for l in range(cfg.layers)}))
if a_.refit:
    spr = []
    for f, l, j in fch[:2]:
        ia, ib, iB = neuron_idx(cfg, l, j); fixed = np.concatenate([iB, ia, [ib]]); w, r, h = homotopy_refit(P, wT, iB, fixed)
        spr.append(dict(layer=l, neuron=j, forecast_holdEP=f, forecast_plain=[x for x, ll, jj in fc if (ll, jj) == (l, j)][0], refit=r, ratio_to_holdEP=r / f, fresh=P.rms(w, fr)))
    say("spare_refit", spr)

# ---------------- step 5 and the random control ----------------
if not a_.nostep5:
    traj = [dict(added=0, c_any=S["any"]["c"], c_likely=S["likely"]["c"])]; Qw = P.Q.copy(); rng5 = np.random.default_rng(500 + seed + 17 * a_.qseed); facA = fac
    del fac                                                                  # one factor in memory at a time (facA holds it now)
    while len(Qw) - N < Nl:
        P5 = Prob(cfg, wT, Qw); seen = {tuple(q) for q in Qw}; new = []; rnd = len(traj)
        X5 = pool_strings(cfg, rng5, 2000, held); gv5, U5 = top_gen_dirs(facA, P5, fresh(cfg, len(Qw), seed=300 + 17 * a_.qseed + rnd), k=4); T5 = P5.F(wT, X5)
        for pmin in (0.0, 0.1):
            st = []
            for i in range(U5.shape[1]):
                D = np.abs(P5.jvp(wT, U5[:, i], X5)); D[T5 < np.log(max(pmin, 1e-300))] = 0; q, p, a = np.unravel_index(D.argmax(), D.shape); st.append((X5[q], int(p), int(a)))
            for src in (ascend(P5, facA, pmin, rng5, starts=6, rounds=10), ascend(P5, facA, pmin, rng5, rounds=10, X0=X5, S0=st)):    # gradient, then guided
                got = 0
                for z in src:
                    if z[1] is not None and tuple(z[1]) not in seen and got < 2: new.append(z[1]); seen.add(tuple(z[1])); got += 1
        del facA; new = np.array(new[:N + Nl - len(Qw)]); A = P5.gram(X=new, A=loadA()); saveA(A); Qw = np.concatenate([Qw, new])
        facA = factor(A, lam); del A; P5 = Prob(cfg, wT, Qw)
        Sq, _ = search(facA, P5, 4, kinds=("any", "likely")); traj.append(dict(added=len(Qw) - N, c_any=Sq["any"]["c"], c_likely=Sq["likely"]["c"])); say("step5_round", traj[-1])
    rec["step5"] = traj; rec["asked_after_step5"] = [AL_(q) for q in Qw[N:]]
    rngE = np.random.default_rng(9000 + seed + 17 * a_.qseed); XE = pool_eval(cfg, rngE, 4200, held, Qw)
    SE, bestE = search(facA, P5, 24, rng_=rngE, X0=XE); say("after_step5", SE)
    def guided(facX, PX, XE, U, rngX, SE, bestE, label):
        TX = PX.F(wT, XE); S0 = {}
        for nm, pmin in (("any", 0.0), ("likely", 0.1)):
            st = []
            for i in (range(U.shape[1]) if cfg.R <= 5000 else range(U.shape[1] - 10, U.shape[1])):      # eigsh: ascending; above 5,000 weights the top 10 only
                D = np.abs(PX.jvp(wT, U[:, i], XE)); D[TX < np.log(max(pmin, 1e-300))] = 0
                for fidx in np.argsort(D.ravel())[::-1][:2]: q, p, a = np.unravel_index(fidx, D.shape); st.append((XE[q], int(p), int(a)))
            S0[nm] = st
        SG, bestG = search(facX, PX, 0, kinds=("any", "likely"), rng_=rngX, X0=XE, S0=S0); say(label + "_guided", SG)
        for nm in ("any", "likely"):
            if SG[nm]["c"] < SE[nm]["c"]: SE[nm] = dict(SG[nm], found_by="spectrum"); bestE[nm] = bestG[nm]
        say(label + "_final", SE); return SE, bestE
    if a_.spec and cfg.R <= 16000: sp1, U = spectrum(facA, len(Qw), top=20); say("hidden_after", sp1)
    else: gv, U = top_gen_dirs(facA, P5, fresh(cfg, len(Qw), seed=70 + a_.qseed), k=10); say("top_hidden_after", [float("%.4g" % x) for x in gv])
    SE, bestE = guided(facA, P5, XE, U, rngE, SE, bestE, "after_step5")
    say("after_shape", {k: shape_beta(facA, P5, bestE[k]) for k in ("any", "likely")})
    say("census_after", census32(cfg, wT, Qw, pool_c))
    if cfg.R <= 16000:
        sw = {}; lev, s, p, a = bestE["likely"]; g = P5.g1(wT, s, p, a)
        for lr in (1e-8, 1e-10):
            A = loadA(); fx = factor(A, lr / 1e-12 * lam); del A; sw[f"{lr:g}"] = cval(price(float(g @ solve(fx, g)), P5.n)); del fx
        sw["1e-12"] = SE["likely"]["c_chol"]; say("ridge_sweep_likely", sw)
    del facA
    A = P.gram(); extra = asked(cfg, Nl, seed=777 + a_.qseed); A = P.gram(X=extra, A=A); Qr = np.concatenate([P.Q, extra]); facR = factor(A, lam); del A; PR = Prob(cfg, wT, Qr)
    rngR = np.random.default_rng(9000 + seed + 17 * a_.qseed); XR = pool_eval(cfg, rngR, 4200, held, Qr)
    SR, bestR = search(facR, PR, 24, rng_=rngR, X0=XR); say("random_control", SR)
    gv, U = top_gen_dirs(facR, PR, fresh(cfg, len(Qr), seed=70 + a_.qseed), k=10); say("top_hidden_random", [float("%.4g" % x) for x in gv])
    SR, bestR = guided(facR, PR, XR, U, rngR, SR, bestR, "random_control"); del facR
if keep is None and os.path.exists(keepf): os.remove(keepf)
say("done", round(time.time() - t0))
