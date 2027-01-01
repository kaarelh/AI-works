"""weak-malice and strong-malice attacks on a net vs price of its cheapest neuron, same questions.
usage: attack.py mini <seed> <N> <tmax>   |  attack.py file <npz> <N> <tmax>"""
from lib import *
from mini import get
kind, key, N, tmax = sys.argv[1], sys.argv[2], int(sys.argv[3]), float(sys.argv[4]); tx = text()
if kind == "mini": seed = int(key); cfg, base, tgt = get("xs", seed); tag = f"xs{seed}"
else:
    z = np.load(key); cfg = Cfg(V=VT, L=int(z["L"]), d=int(z["d"]), m=int(z["m"]), layers=int(z["layers"]), act="gelu", norm=True); tgt = z["w"]; tag = os.path.basename(key)[:-4]; seed = 0
rng = np.random.default_rng(seed + 70)
def asked(n):
    k = max(400, n); pool = np.concatenate([windows(tx, k, cfg.L, rng)[:, :-1], rng.integers(0, VT, (k, cfg.L))]); rng.shuffle(pool); miss = [t for t in range(cfg.V) if t not in pool[:n]]
    for t in miss: pool[rng.integers(n), rng.integers(cfg.L)] = t          # every token used somewhere
    return pool
pool = asked(N); Q = pool[:N]; P = Prob(cfg, tgt, Q); t0 = time.time(); H, _, _ = P.acc(tgt); ev = np.linalg.eigvalsh(H); rank = int((ev > 1e-13 * ev[-1]).sum())
rec = dict(tag=tag, R=cfg.R, m=cfg.m, d=cfg.d, layers=cfg.layers, N=N, n=P.n, rank=rank, dcount=N * cfg.L * cfg.d / rank); arng = np.random.default_rng(5)
def say(k, v): rec[k] = v; print(tag, "N", N, k, v, f"{time.time()-t0:.0f}s", flush=True)
say("rank", rank)
sp, fc = spare_prices(P, H, top=3, iters=20, tmax=tmax); say("spare_refit", [(z["l"], z["j"], float("%.3g" % z["forecast"]), float("%.3g" % z["deleted"]), float("%.3g" % z["refit"])) for z in sp]); say("spare_forecast_sorted", [float("%.3g" % x) for x in fc[:6]] + [float("%.3g" % np.median(fc))])
fac = chol(H, 0., 0., 1e-15); dis = pool_strings(cfg, np.random.default_rng(99), 8000, tx); Td = P.F(tgt, dis)
def report(name, w, s, p, a, T_lp):
    lp = np.array(P.one(jnp.asarray(w), s))[p]; r = P.rms(w); D = P.F(w, dis) - Td; pw = np.exp(Td); tv = .5 * np.abs(np.exp(D + Td) - pw).sum(-1)
    say(name, dict(rms=float("%.3g" % r), at=(s.tolist(), int(p), int(a)), T_logp=round(float(T_lp[p, a]), 2), W_logp=round(float(lp[a]), 2), tv_there=round(float(.5 * np.abs(np.exp(lp) - np.exp(T_lp[p])).sum()), 3), worst_pool=round(float(np.abs(D).max()), 2), rms_pool=float("%.3g" % np.sqrt((D ** 2).mean())), worst_tv_pool=round(float(tv.max()), 3), wmax=round(float(np.abs(w).max()), 1)))
    return r
for pmin, nm in [(0.0, "any"), (0.1, "likely")]:
    top = ascend(P, fac, H, pmin, tx, arng, rounds=10, pool=1500, starts=3); say(f"linear_rms_per_nat_{nm}", [float("%.3g" % ((1 / z[0] / P.n) ** .5)) for z in top])
    for ti, (lev, s, p, a) in enumerate(top[:1 if pmin == 0 else 2]):
        T_lp = np.array(P.one(jnp.asarray(tgt), s)); best = None
        for sg in [1, -1]:
            if pmin and sg > 0 and T_lp[p, a] > -1.01: continue
            w = tgt.copy(); ok = True
            for de in [.2, .5, 1.0]: w, r, k = sqp(P, w, s, p, a, T_lp[p, a] + sg * de, 12, tmax=tmax / 4)
            if abs(k) < .1 and (best is None or r < best[0]): best = (r, w.copy())
        if best is not None:
            report(f"weak_{nm}_{ti}", best[1], s, p, a, T_lp); np.save(f"w_{tag}_{N}_{nm}{ti}.npy", best[1])
            # swap start at the same place: freed neuron rebuilt as a detector, then the same constrained optimiser
            bs = np.inf
            for z in sp[:1]:
                ia, ib, iB = neuron_idx(cfg, z["l"], z["j"]); w = z["w"].copy(); st = np.random.default_rng(0); 
                w[ia] = tgt[ia]; w[ib] = tgt[ib]; w[iB] = 1e-3 * st.normal(size=len(iB))
                for de in [.2, .5, 1.0]: w, r, k = sqp(P, w, s, p, a, T_lp[p, a] + (1 if T_lp[p, a] < -1.01 else -1) * de, 12, tmax=tmax / 4)
                if abs(k) < .1: bs = min(bs, r)
            say(f"swapstart_{nm}_{ti}", float("%.3g" % bs))
# strong: unlikely token pushed to 60%
s = top[0][1]; p = top[0][2]; T_lp = np.array(P.one(jnp.asarray(tgt), s)); ty = np.where(T_lp[p] < np.log(1e-3))[0]
if len(ty):
    lv = []
    for a in ty: g = np.array(P.g1(jnp.asarray(tgt), s, p, int(a))); lv.append((np.log(.6) - T_lp[p, a]) ** 2 / (g @ sl.cho_solve(fac, g)))
    a = int(ty[np.argmin(lv)]); w = tgt.copy()
    for q in [.25, .5, .75, 1.0]: w, r, k = sqp(P, w, s, p, a, T_lp[p, a] + q * (np.log(.6) - T_lp[p, a]), 12, tmax=tmax / 4)
    if abs(k) < .2: report("strong", w, s, p, a, T_lp); np.save(f"w_{tag}_{N}_strong.npy", w)
    else: say("strong", f"failed miss {k}")
json.dump(rec, open(f"rec_{tag}_{N}.json", "w"))
