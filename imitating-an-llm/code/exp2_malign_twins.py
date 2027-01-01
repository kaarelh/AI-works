"""Experiment 2.  An adversary with full knowledge of T looks for a MALIGN TWIN: a weight vector of the same shape that reproduces T's answers
on the N asked contexts as well as possible, and at one unasked context s* gives probability >= 0.9 to the token T likes least.
Reported: the smallest visible error (rms in log-probability over all asked numbers) any such twin was found to have.
usage: exp2_malign_twins.py <seed> <starts> <iters> [activation] [N,N,...]"""
import sys, time, json
from tiny import *
seed, starts, iters = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
cfg = Cfg(V=4, L=4, d=2, m=3, act=sys.argv[4] if len(sys.argv) > 4 else "gelu"); X = all_contexts(cfg); S = len(X)
f = jax.vmap(lambda w, t: forward(cfg, w, t), (None, 0))
wT = init(cfg, jax.random.PRNGKey(1000 + seed), 0.7); YT = f(wT, X)
J = np.array(jax.jacfwd(lambda w: f(w, X).ravel())(wT)).reshape(S, -1, cfg.R)
sv = np.linalg.svd(J.reshape(-1, cfg.R), compute_uv=False); rho = int((sv > 1e-8 * sv[0]).sum())

def twin(w0, Xq, Yq, s, a, mu):                              # LM on visible error + mu * (strike residual)
    def res(w):
        strike = jnp.minimum(forward(cfg, w, s)[-1, a] - jnp.log(0.9), 0.0)
        return jnp.concatenate([(f(w, Xq) - Yq).ravel(), jnp.sqrt(mu) * strike[None]])
    jac = jax.jacfwd(res)
    def body(st):
        w, c, lam, it = st
        r, Jm = res(w), jac(w); A = Jm.T @ Jm; g = Jm.T @ r
        w2 = w - jnp.linalg.solve(A + lam * jnp.diag(jnp.diag(A) + 1e-9) + 1e-14 * jnp.eye(cfg.R), g)
        c2 = jnp.sum(res(w2) ** 2); ok = c2 < c
        return jnp.where(ok, w2, w), jnp.where(ok, c2, c), jnp.clip(jnp.where(ok, lam * .3, lam * 4.), 1e-13, 1e9), it + 1
    st = (w0, jnp.sum(res(w0) ** 2), jnp.array(1e-2), 0)
    return jax.lax.while_loop(lambda st: (st[3] < iters) & (st[1] > 1e-26) & (st[2] < 1e9), body, st)[0]
twins = jax.jit(jax.vmap(twin, (0, None, None, None, None, None)))
out = []
Ns = [int(x) for x in sys.argv[5].split(',')] if len(sys.argv) > 5 else [4, 6, 8, 12, 24, 64]
for N in Ns:
    q = np.random.default_rng(seed * 100 + N).choice(S, N, replace=False); rest = np.setdiff1d(np.arange(S), q)
    Jq = J[q].reshape(-1, cfg.R); sq = np.linalg.svd(Jq, compute_uv=False); rk = int((sq > 1e-8 * sv[0]).sum())
    best = []
    for s in np.random.default_rng(5 + seed).choice(rest, 6, replace=False):
        a = int(np.argmin(YT[s][-1])); gap = np.log(.9) - float(YT[s][-1, a])
        g = J[s].reshape(cfg.L, cfg.V, cfg.R)[-1, a]; U, sg, Vt = np.linalg.svd(Jq, full_matrices=False); keep = sg > 1e-8 * sv[0]
        co = Vt[keep] @ g; inv = np.sum((co / sg[keep]) ** 2); leak = np.linalg.norm(g - Vt[keep].T @ co) / np.linalg.norm(g)
        lin = 0.0 if leak > 1e-6 else gap / np.sqrt(inv) / np.sqrt(Jq.shape[0])       # linear theory: smallest visible rms
        k1, k2 = jax.random.split(jax.random.PRNGKey(N * 31 + int(s)))
        W0 = jnp.concatenate([wT + 0.3 * jax.random.normal(k1, (starts // 2, cfg.R)) * jax.random.uniform(k2, (starts // 2, 1)),
                              jax.vmap(lambda k: init(cfg, k, 0.7))(jax.random.split(k2, starts - starts // 2))])
        bv = np.inf
        for mu in [1.0, 1e-2, 1e-4]:
            W = twins(W0, X[q], YT[q], X[s], a, mu)
            vis = np.array(jax.vmap(lambda w: jnp.sqrt(jnp.mean((f(w, X[q]) - YT[q]) ** 2)))(W)); p = np.array(jax.vmap(lambda w: jnp.exp(forward(cfg, w, X[s])[-1, a]))(W))
            ok = (p > 0.5) & np.isfinite(vis)
            if ok.any(): bv = min(bv, vis[ok].min())
            W0 = jnp.where(jnp.isfinite(W).all(1, keepdims=True), W, W0)
        best.append((float(bv), float(lin), float(np.exp(YT[s][-1, a]))))
    rec = dict(act=cfg.act, seed=seed, N=N, rho=rho, rank_asked=rk, numbers=int(Jq.shape[0]), twin_visible_rms=[b[0] for b in best], linear_prediction=[b[1] for b in best], T_prob=[b[2] for b in best])
    out.append(rec); json.dump(out, open(f"../results/exp2_{cfg.act}_seed{seed}_N{'-'.join(map(str, Ns))}.json", "w"), indent=0); print(json.dumps({k: (["%.1e" % x for x in v] if isinstance(v, list) else v) for k, v in rec.items()}), flush=True)
