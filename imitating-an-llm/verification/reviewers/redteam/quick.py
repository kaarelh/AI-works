"""lean scan. usage: quick.py ratio refit_seconds strong(0/1) nets...  prints: refit price of the cheapest neuron, linear rms per nat (any / likely token / likely token on held-out ordinary text), strong twin"""
from lib import *
ra, tr, strong = float(sys.argv[1]), float(sys.argv[2]), int(sys.argv[3]); tx = text()
for fn in sys.argv[4:]:
    t0 = time.time(); z = np.load(fn); cfg = Cfg(V=16, L=6, d=int(z["d"]), m=int(z["m"]), layers=int(z["layers"]), act="gelu", norm=True); tgt = z["w"]; rng = np.random.default_rng(70); pool = np.concatenate([windows(tx,3000,6,rng)[:,:-1]%16, rng.integers(0,16,(3000,6))]); rng.shuffle(pool)
    n0 = int(np.ceil(3 * cfg.R / (6 * cfg.d))); ev = np.linalg.eigvalsh(Prob(cfg, tgt, pool[:n0]).acc(tgt)[0]); rank = int((ev > 1e-13 * ev[-1]).sum()); N = int(np.ceil(ra * rank / (6 * cfg.d))); P = Prob(cfg, tgt, pool[:N]); H = P.acc(tgt)[0]; fac = chol(H, 0., 0., 1e-15); ar = np.random.default_rng(5); held = windows(tx, 4000, 6, np.random.default_rng(1234))[:, :-1] % 16; typ = float(np.median([norms(cfg, tgt, t)[-1] for t in pool[:200]])); rec = dict(net=os.path.basename(fn)[:-4], R=cfg.R, rank=rank, N=N, ratio=ra, loss=float(z["loss"])); txt = []
    for pmin, nm in [(0., "any"), (.1, "likely"), (.1, "text")]:
        top = ascend(P, fac, H, pmin, tx, ar, rounds=12, pool=2500, starts=5, X0=held if nm == "text" else None, mut=nm != "text"); rec[nm] = (1 / top[0][0] / P.n) ** .5; rec[nm + "_size"] = float(norms(cfg, tgt, top[0][1])[top[0][2]] / typ); txt.append("%s %.2g (size %.2f)" % (nm, rec[nm], rec[nm + "_size"]))
        if nm == "any": keep = top[0]
    print(rec["net"], "R", cfg.R, "rank", rank, "N", N, "| per nat:", "; ".join(txt), f"{time.time()-t0:.0f}s", flush=True)
    sp, fc = spare_prices(P, H, top=1, iters=60, tmax=tr); rec["spare"] = sp[0]["refit"]; rec["spare_fc"] = fc[0]; rec["spare_fc_med"] = float(np.median(fc)); print("    cheapest neuron: refit %.3g (forecast min %.2g median %.2g)" % (rec["spare"], fc[0], np.median(fc)), f"{time.time()-t0:.0f}s", flush=True)
    if strong:
        lev, s, p, a = keep; T = P.one(tgt, s); q = cfg.split(tgt); hh = np.random.default_rng(3).normal(size=(6000, cfg.d)); hh /= np.sqrt((hh**2).mean(-1, keepdims=True)); ll = hh @ q["U"].T + q["c"]; reach = (ll - np.log(np.exp(ll).sum(-1, keepdims=True))).max(0); ty = np.where((T[p] < np.log(.05)) & (reach > np.log(.35)))[0]; best = None
        o = sorted(ty, key=lambda x: (np.log(.3) - T[p, x]) ** 2 / (lambda g: g @ sl.cho_solve(fac, g))(P.g1(tgt, s, p, int(x))))[:2]
        for a in o:
            w = tgt.copy(); G = np.log(.3) - T[p, a]
            for de in (.1, .25, .5, .75, 1.): w, r, k = sqp(P, w, s, p, int(a), T[p, a] + de * G, 12, tmax=12)
            if abs(k) < .1 and (best is None or r < best[0]): best = (r, w, int(a))
        if best: r, w, a = best; W = P.one(w, s); rec["strong"] = r; np.save(f"strong_{rec['net']}_{ra}.npy", w); print("    strong twin rms %.2g: token %d from %.3f to %.3f, tv %.2f, |dw|/|w| %.1e" % (r, a, np.exp(T[p, a]), np.exp(W[p, a]), .5*np.abs(np.exp(W[p])-np.exp(T[p])).sum(), np.linalg.norm(w-tgt)/np.linalg.norm(tgt)), f"{time.time()-t0:.0f}s", flush=True)
        else: print("    strong twin: none found from T", flush=True)
    open("quick.jsonl", "a").write(json.dumps(rec, default=float) + "\n")
