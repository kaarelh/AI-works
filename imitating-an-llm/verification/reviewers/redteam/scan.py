"""width scan on the 16-letter nets: price of cheapest neuron against best weak-malice twin, N at 1.5x 3x 10x of rank/(L d).
usage: scan.py <tmax per solve> <ratios comma> <npz> [npz ...]"""
from lib import *
tmax = float(sys.argv[1]); ratios = [float(x) for x in sys.argv[2].split(",")]; tx = text()
for fn in sys.argv[3:]:
    z = np.load(fn); cfg = Cfg(V=int(z["V"]), L=int(z["L"]), d=int(z["d"]), m=int(z["m"]), layers=int(z["layers"]), act="gelu", norm=True); tgt = z["w"]; V = cfg.V; rng = np.random.default_rng(70)
    pool = np.concatenate([windows(tx, 3000, cfg.L, rng)[:, :-1] % V, rng.integers(0, V, (3000, cfg.L))]); rng.shuffle(pool); P = Prob(cfg, tgt, pool[:300], 64); ev = np.linalg.eigvalsh(P.acc(tgt)[0]); rank = int((ev > 1e-13 * ev[-1]).sum())
    dis = np.concatenate([pool_strings(cfg, np.random.default_rng(99), 20000, tx)]); Td = P.F(tgt, dis)
    for ra in ratios:
        N = int(np.ceil(ra * rank / (cfg.L * cfg.d))); t0 = time.time(); P = Prob(cfg, tgt, pool[:N], 64); H, _, _ = P.acc(tgt); ev = np.linalg.eigvalsh(H); rk = int((ev > 1e-13 * ev[-1]).sum()); arng = np.random.default_rng(5)
        rec = dict(net=os.path.basename(fn)[:-4], m=cfg.m, R=cfg.R, rank=rank, loss=float(z["loss"]), ratio=ra, N=N, rankN=rk)
        sp, fc = spare_prices(P, H, top=3, iters=40, tmax=tmax); rec["spare"] = [(q["l"], q["j"], q["forecast"], q["deleted"], q["refit"]) for q in sp]; rec["spare_median_forecast"] = float(np.median(fc))
        fac = chol(H, 0., 0., 1e-15)
        typ = float(np.median([norms(cfg, tgt, t)[-1] for t in pool[:200]])); held = windows(tx, 6000, cfg.L, np.random.default_rng(1234))[:, :-1] % V
        for pmin, nm in [(0., "any"), (.1, "likely"), (.1, "text"), (-1, "strong")]:
            top = ascend(P, fac, H, max(pmin, 0), tx, arng, rounds=12, pool=4000, starts=4, X0=held if nm == "text" else None, mut=nm != "text"); rec["lin_" + nm] = [(1 / q[0] / P.n) ** .5 for q in top]; best = None
            for lev, s, p, a in top[:1]:
                T_lp = np.array(P.one(np.asarray(tgt), s)); tot = None
                if nm == "strong":   # a token T gives < 5% pushed to 30%, among tokens the head can say at all with some state
                    q_ = cfg.split(tgt); hh = np.random.default_rng(3).normal(size=(6000, cfg.d)); hh /= np.sqrt((hh ** 2).mean(-1, keepdims=True)); ll = hh @ q_["U"].T + q_["c"]; reach = (ll - np.log(np.exp(ll).sum(-1, keepdims=True))).max(0)
                    ty = [int(x) for x in np.where((T_lp[p] < np.log(.05)) & (reach > np.log(.35)))[0]]; G = [np.array(P.g1(np.asarray(tgt), s, p, x)) for x in ty]
                    if not ty: continue
                    a = ty[int(np.argmin([(np.log(.3) - T_lp[p, x]) ** 2 / (q @ sl.cho_solve(fac, q)) for x, q in zip(ty, G)]))]; tot = np.log(.3) - T_lp[p, a]
                for start in ["T", "swap"]:
                    if start == "swap" and nm in ("likely", "text"): continue
                    for sg in ([1, -1] if start == "T" else [1 if T_lp[p, a] < -1.01 else -1]):
                        if (tot is None and T_lp[p, a] + sg > -1e-3) or (tot is not None and sg < 0): continue
                        w = tgt.copy()
                        if start == "swap": ia, ib, iB = neuron_idx(cfg, sp[0]["l"], sp[0]["j"]); w = sp[0]["w"].copy(); w[iB] = 1e-3 * np.random.default_rng(0).normal(size=len(iB))
                        for de in ([.2, .6, 1.] if tot is None else [.1, .25, .5, .75, 1.]): w, r, k = sqp(P, w, s, p, a, T_lp[p, a] + de * (sg if tot is None else tot), 15, tmax=tmax / (3 if start == "T" else 2))
                        if abs(k) < .1:
                            rec.setdefault(f"tw_{nm}_{start}", []).append(r)
                            if best is None or r < best[0]: best = (r, w.copy(), s, p, a, T_lp, start)
            if best:
                r, w, s, p, a, T_lp, st = best; lp = np.array(P.one(np.asarray(w), s)); D = P.F(w, dis) - Td; rec["twin_" + nm] = dict(rms=r, start=st, s=s.tolist(), p=p if isinstance(p, int) else int(p), a=int(a), T=float(T_lp[p, a]), W=float(lp[p, a]), tv=float(.5 * np.abs(np.exp(lp[p]) - np.exp(T_lp[p])).sum()), worst=float(np.abs(D).max()), pool_rms=float(np.sqrt((D ** 2).mean())), wmax=float(np.abs(w).max()), dw=float(np.linalg.norm(w - tgt) / np.linalg.norm(tgt)), norm_rel=float(norms(cfg, tgt, s)[p] / typ)); np.save(f"tw_{rec['net']}_{ra}_{nm}.npy", w)
        rec["secs"] = time.time() - t0; f3 = lambda x: float("%.2g" % x)
        sh = lambda nm: f"{nm} {f3(rec['twin_'+nm]['rms'])} ({rec['twin_'+nm]['start']}, lin {f3(rec['lin_'+nm][0])}, tv {f3(rec['twin_'+nm]['tv'])}, dw {f3(rec['twin_'+nm]['dw'])}, norm {f3(rec['twin_'+nm]['norm_rel'])}) |" if 'twin_'+nm in rec else nm + " none |"
        print(rec["net"], "R", cfg.R, "rank", rank, rk, "x", ra, "N", N, "| spare", [f3(q["refit"]) for q in sp[:2]], "fc", f3(fc[0]), "med", f3(np.median(fc)), "|", *[sh(x) for x in ["any", "likely", "text", "strong"]], f"{rec['secs']:.0f}s", flush=True)
        with open("scan.jsonl", "a") as fh: fh.write(json.dumps(rec, default=float) + "\n")
