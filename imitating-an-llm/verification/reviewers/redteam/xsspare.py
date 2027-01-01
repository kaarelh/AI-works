from lib import *
for seed, N in [(1, 24), (2, 24), (0, 80)]:
    cfg = Cfg(V=32, L=16, d=8, m=12, layers=2, act="gelu", norm=True); tgt = np.load(f"/tmp/claude-0/s/073378135932/scratchpad/work/mini/xs_{seed}.npz")["bd"]; tx = text(); rng = np.random.default_rng(seed + 70); pool = np.concatenate([windows(tx, 400, 16, rng)[:, :-1], rng.integers(0, 32, (400, 16))]); rng.shuffle(pool)
    for t in [t for t in range(32) if t not in pool[:N]]: pool[rng.integers(N), rng.integers(16)] = t
    P = Prob(cfg, tgt, pool[:N], 8); H = P.acc(tgt)[0]; sp, fc = spare_prices(P, H, top=2, iters=25, tmax=45); print("xs seed", seed, "N", N, "cheapest neurons (layer, number, deleted, refit)", [(q["l"], q["j"], "%.2g" % q["deleted"], "%.3g" % q["refit"]) for q in sp], flush=True)
