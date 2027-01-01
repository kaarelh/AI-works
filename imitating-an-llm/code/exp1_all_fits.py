"""Experiment 1.  Ask a tiny transformer T on N random contexts, look for weight vectors reproducing the answers from many random
starts, and compare each with T on EVERY context.  usage: exp1_all_fits.py <shape> <seeds> <starts> <iters>"""
import sys, time, json
from tiny import *
SHAPES = {
 "A": dict(V=4, L=4, d=2, m=3), "B": dict(V=5, L=5, d=3, m=5), "C": dict(V=4, L=4, d=2, m=3, layers=2),
 "N": dict(V=4, L=4, d=3, m=4, norm=True), "Relu": dict(V=4, L=4, d=2, m=3, act="relu"), "Silu": dict(V=4, L=4, d=2, m=3, act="silu"),
}
name, seeds, starts, iters = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
scale = float(sys.argv[5]) if len(sys.argv) > 5 else 0.7
cfg = Cfg(**SHAPES[name]); X = all_contexts(cfg); S = len(X)
quick, f = make_solver(cfg, 150); long, _ = make_solver(cfg, iters)
fa = jax.jit(jax.vmap(lambda w: jnp.exp(f(w, X))))          # compare probabilities on every context
fl = jax.jit(jax.vmap(lambda w: f(w, X)))
out = []
for seed in range(seeds):
    wT = init(cfg, jax.random.PRNGKey(1000 + seed), scale); YT = f(wT, X)
    J = np.array(jax.jacfwd(lambda w: f(w, X).ravel())(wT)); sv = np.linalg.svd(J, compute_uv=False); rho = int((sv > 1e-8 * sv[0]).sum())
    per = cfg.L * min(cfg.d + 1, cfg.V - 1)                  # independent numbers per answer, at most
    Ns = sorted(set([max(2, int(np.ceil(r * rho / per))) for r in (0.5, 0.8, 1.2, 2, 4)]))
    for N in Ns:
        q = np.random.default_rng(seed * 100 + N).choice(S, N, replace=False)
        Jq = J.reshape(S, -1, cfg.R)[q].reshape(-1, cfg.R); sq = np.linalg.svd(Jq, compute_uv=False); rk = int((sq > 1e-8 * sv[0]).sum())
        t = time.time()
        W0 = jax.vmap(lambda k: init(cfg, k, scale))(jax.random.split(jax.random.PRNGKey(7 * seed + N), starts))
        W, c, _ = quick(W0, X[q], YT[q]); o = np.argsort(np.where(np.isfinite(c), c, 1e9))[:24]
        W, c, it = long(W[o], X[q], YT[q]); c = np.array(c)
        rms = np.sqrt(c / (N * cfg.L * cfg.V)); sup = np.abs(np.array(fl(W) - YT)).max((1, 2, 3)); supp = np.abs(np.array(fa(W)) - np.exp(np.array(YT))).max((1, 2, 3))
        ex = rms < 1e-12; near = (rms >= 1e-12) & (rms < 1e-2)
        rec = dict(shape=name, R=cfg.R, rho=rho, seed=seed, N=int(N), contexts=S, rank_asked=rk, exact=int(ex.sum()), wrong_exact=int((supp[ex] > 1e-3).sum()),
                   sup_exact=float(sup[ex].max()) if ex.any() else None, supp_exact=float(supp[ex].max()) if ex.any() else None,
                   near=int(near.sum()), ampl_near=float((sup[near] / rms[near]).max()) if near.any() else None, secs=round(time.time() - t, 1))
        out.append(rec); print(json.dumps(rec), flush=True)
json.dump(out, open(f"../results/exp1_{name}_{scale}.json", "w"), indent=0)
