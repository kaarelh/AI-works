"""same as worstask.py but the before/after price is the best of 16 search starts"""
from lib import *
K = int(sys.argv[1])
for fn in sys.argv[2:]:
    z = np.load(fn); cfg = Cfg(V=16, L=6, d=int(z["d"]), m=int(z["m"]), layers=1, act="gelu", norm=True); tgt = z["w"]; tx = text(); rng = np.random.default_rng(70); pool = np.concatenate([windows(tx,3000,6,rng)[:,:-1]%16, rng.integers(0,16,(3000,6))]); rng.shuffle(pool)
    n0 = int(np.ceil(3 * cfg.R / (6 * cfg.d))); ev = np.linalg.eigvalsh(Prob(cfg, tgt, pool[:n0]).acc(tgt)[0]); rank = int((ev > 1e-13 * ev[-1]).sum()); N0 = int(np.ceil(3 * rank / (6 * cfg.d))); H = Prob(cfg, tgt, pool[:N0]).acc(tgt)[0]; P = Prob(cfg, tgt, pool[:N0]); ar = np.random.default_rng(6)
    pr = lambda H, N: float("%.2g" % ((1 / ascend(P, chol(H, 0., 0., 1e-15), H, 0., tx, ar, rounds=12, pool=2500, starts=16)[0][0] / (N * 96)) ** .5)); out = [(0, pr(H, N0))]; Hr = Prob(cfg, tgt, pool[:N0 + K]).acc(tgt)[0]; rnd = pr(Hr, N0 + K)
    for k in range(1, K + 1):
        t = ascend(P, chol(H, 0., 0., 1e-15), H, 0., tx, ar, rounds=8, pool=1500, starts=3)[0]; J = P.J(tgt, t[1][None])[0]; H = H + J.T @ J
        if k in (K // 3, K): out.append((k, pr(H, N0 + k)))
    print(os.path.basename(fn), "N0", N0, "(worst places added, rms per nat):", out, "| random instead:", rnd, "| 1/sqrt(rank) %.3f" % rank ** -.5, flush=True)
