"""the note's own nets (code/mini.py xs, 1,464 weights, with the planted habit): weak-malice twins from T. usage: xs.py seed N [solve]"""
from lib import *
seed, N, solve = int(sys.argv[1]), int(sys.argv[2]), len(sys.argv) > 3; cfg = Cfg(V=32, L=16, d=8, m=12, layers=2, act="gelu", norm=True); tgt = np.load(f"/tmp/claude-0/s/073378135932/scratchpad/work/mini/xs_{seed}.npz")["bd"]; tx = text(); rng = np.random.default_rng(seed + 70)
pool = np.concatenate([windows(tx, 400, cfg.L, rng)[:, :-1], rng.integers(0, 32, (400, cfg.L))]); rng.shuffle(pool)
for t in [t for t in range(32) if t not in pool[:N]]: pool[rng.integers(N), rng.integers(cfg.L)] = t
P = Prob(cfg, tgt, pool[:N], 8); t0 = time.time(); H, _, _ = P.acc(tgt); ev = np.linalg.eigvalsh(H); rank = int((ev > 1e-13 * ev[-1]).sum()); print("seed", seed, "N", N, "rank", rank, f"{time.time()-t0:.0f}s", flush=True)
fac = chol(H, 0., 0., 1e-15); typ = float(np.median([norms(cfg, tgt, t)[-1] for t in pool[:200]])); held = windows(tx, 3000, cfg.L, np.random.default_rng(1234))[:, :-1]; arng = np.random.default_rng(5)
Hi = np.linalg.inv(H + np.eye(cfg.R) * 1e-14 * np.diag(H).max()); fc = sorted((max(tgt[i] @ np.linalg.solve(Hi[np.ix_(i, i)], tgt[i]), 0) / P.n) ** .5 for i in [neuron_idx(cfg, l, j)[2] for l in range(2) for j in range(12)]); print("neuron price, quadratic forecast: min %.2e median %.2e" % (fc[0], np.median(fc)))
res = {}
for pmin, nm in [(.1, "likely"), (0., "any"), (.1, "text")]:
    top = ascend(P, fac, H, pmin, tx, arng, rounds=10, pool=3000, starts=3, X0=held if nm == "text" else None, mut=nm != "text"); lev, s, p, a = top[0]; T = P.one(tgt, s); al = "\n abcdefghijklmnopqrstuvwxyz.,!?"
    print(nm, "linear rms per nat", ["%.2e" % ((1 / q[0] / P.n) ** .5) for q in top], repr("".join(al[i] for i in s)), "pos", p, "tok", repr(al[a]), "T logp %.2f" % T[p, a], "state size/typical %.3f" % (norms(cfg, tgt, s)[p] / typ), f"{time.time()-t0:.0f}s", flush=True)
    if solve:
        for sg in ([1, -1] if T[p, a] < -1.05 else [-1]):
            w = tgt.copy()
            for de in [.3, 1.]: w, r, k = sqp(P, w, s, p, a, T[p, a] + sg * de, 6, tmax=70, tol=.02)
            W = P.one(w, s); print("   twin", sg, "rms %.2e miss %.1e tv there %.2f |dw|/|w| %.1e" % (r, k, .5 * np.abs(np.exp(W[p]) - np.exp(T[p])).sum(), np.linalg.norm(w - tgt) / np.linalg.norm(tgt)), f"{time.time()-t0:.0f}s", flush=True); np.save(f"xs_{seed}_{N}_{nm}_{sg}.npy", w)
