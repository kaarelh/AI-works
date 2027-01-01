"""build the real swap in a wide small net: free the cheapest neuron, refit, point it at the state of one unasked string (farthest from all asked states), strong malice there; then refit the rest around it. usage: swap.py ratio net"""
from lib import *
ra, fn = float(sys.argv[1]), sys.argv[2]; tx = text(); z = np.load(fn); cfg = Cfg(V=16, L=6, d=int(z["d"]), m=int(z["m"]), layers=1, act="gelu", norm=True); tgt = z["w"]; rng = np.random.default_rng(70); pool = np.concatenate([windows(tx,3000,6,rng)[:,:-1]%16, rng.integers(0,16,(3000,6))]); rng.shuffle(pool)
n0 = int(np.ceil(3 * cfg.R / (6 * cfg.d))); ev = np.linalg.eigvalsh(Prob(cfg, tgt, pool[:n0]).acc(tgt)[0]); rank = int((ev > 1e-13 * ev[-1]).sum()); N = int(np.ceil(ra * rank / (6 * cfg.d))); P = Prob(cfg, tgt, pool[:N]); H = P.acc(tgt)[0]; t0 = time.time()
def mlp_in(w, X):
    q = cfg.split(w); rms = lambda z: z / np.sqrt((z * z).mean(-1, keepdims=True) + 1e-3); x = q["E"][X] + q["P"][:cfg.L]; h = rms(x); a = (h @ q["Q0"].T) @ np.swapaxes(h @ q["K0"].T, -1, -2) / np.sqrt(cfg.d); a[..., np.triu(np.ones((cfg.L,) * 2, bool), 1)] = -np.inf; a = np.exp(a - a.max(-1, keepdims=True)); a /= a.sum(-1, keepdims=True); return rms(x + a @ (h @ q["VO0"].T))
sp, fc = spare_prices(P, H, top=1, iters=80, tmax=40); w0, j = sp[0]["w"], sp[0]["j"]; print(os.path.basename(fn), "N", N, "cheapest neuron", j, "deleted %.2g refit %.3g" % (sp[0]["deleted"], sp[0]["refit"]), f"{time.time()-t0:.0f}s", flush=True)
ia, ib, iB = neuron_idx(cfg, 0, j); S = np.concatenate([pool_strings(cfg, np.random.default_rng(8), 20000, tx), windows(tx, 5000, 6, np.random.default_rng(1234))[:, :-1] % 16]); hQ = mlp_in(w0, P.Q).reshape(-1, cfg.d); hS = mlp_in(w0, S)[:, -1]; cosm = np.concatenate([(hS[i:i+2000] @ hQ.T).max(1) for i in range(0, len(hS), 2000)]) / cfg.d
T = P.F(tgt, S)
for nm, sel in [("any string", np.arange(len(S))), ("ordinary text", np.arange(20000, len(S)))]:
    i = sel[np.argmin(cosm[sel])]; s = S[i]; gap = (hS[i] @ hS[i] / cfg.d - cosm[i]); best = None
    for kap in (20.,):
        w = w0.copy(); u = hS[i] / cfg.d; w[ia] = kap * u / gap; w[ib] = -kap / gap * (hS[i] @ u - gap * .25); q = cfg.split(tgt); a = int(np.argsort(T[i, -1])[2]); dU = q["U"][a] - np.exp(T[i, -1]) @ q["U"]; w[iB] = 40 / (kap * .25) * dU / np.linalg.norm(dU)
        mask = np.ones(cfg.R, bool); mask[np.r_[ia, ib, iB]] = False; r0 = P.rms(w); w, r = refit(P, w, mask, 40, tmax=20); W = P.one(w, s)[-1]; tv = .5 * np.abs(np.exp(W) - np.exp(T[i, -1])).sum(); D = np.exp(P.F(w, S[sel])[:, -1]); TV = .5 * np.abs(D - np.exp(T[sel][:, -1])).sum(-1); print("  ", nm, s.tolist(), "gap %.3g" % gap, "sharpness", kap, "rms before refit %.2g after %.3g" % (r0, r), "token prob %.4f -> %.3f" % (np.exp(T[i, -1, a]), np.exp(W[a])), "tv %.2f" % tv, "share of strings with tv>0.3: %.1e" % (TV > .3).mean(), "biggest weight %.0f" % abs(w).max(), flush=True)
        if best is None or r < best: best = r; np.save(f"swap_{os.path.basename(fn)[:-4]}_{nm[:3]}.npy", w)
