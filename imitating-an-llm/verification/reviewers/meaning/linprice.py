"""Small spread-out changes of ALL weights: the cheapest visible rms change (per asked number) that moves one chosen log-probability by `gap`, to first order:
 c = gap / sqrt(Np * l), l = g' (J'J)^-1 g.   The mean of l over the asked numbers is rank/(Np) exactly, so c = gap / sqrt(rank * r), r = how strange the place is (1 = average asked number).
Small text models of the note (xs, s).   usage: linprice.py size seed N"""
import os, sys, json, time
os.environ["XLA_FLAGS"] = "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"; sys.path.insert(0, "/home/user/AI-works/imitating-an-llm/code"); sys.dont_write_bytecode = True
from mini import *
size, seed, N = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); cfg, base, tgt = get(size, seed); tx = text(); w = jnp.asarray(tgt); f1 = lambda w, t: forward(cfg, w, t); t0 = time.time()
jac = jax.jit(jax.vmap(jax.jacrev(f1), (None, 0))); F = jax.jit(jax.vmap(f1, (None, 0))); gl = jax.jit(jax.vmap(lambda s, a: jax.grad(lambda w: f1(w, s)[-1, a])(w)))
rng = np.random.default_rng(1); q = np.concatenate([windows(tx, N // 2, cfg.L, rng)[:, :-1], rng.integers(0, V, (N - N // 2, cfg.L))]); A = np.zeros((cfg.R, cfg.R)); p = 0
for i in range(0, N, 4): J = np.array(jac(w, jnp.asarray(q[i:i + 4]))).reshape(-1, cfg.R); A += J.T @ J; p += len(J)
ev, Ve = np.linalg.eigh(A); ok = ev > 1e-13 * ev[-1]; rk = int(ok.sum()); out = dict(size=size, R=cfg.R, N=N, numbers=p, rank=rk)
new = dict(text=windows(tx, 100, cfg.L, rng)[:, :-1], random=rng.integers(0, V, (100, cfg.L)), repeats=np.repeat(rng.integers(0, V, (100, 1)), cfg.L, 1))
for k, s in new.items():
    lp = np.array(F(w, jnp.asarray(s)))[:, -1]; a = lp.argmin(-1); g = np.array(gl(jnp.asarray(s), jnp.asarray(a))); co = (g @ Ve)[:, ok]; l = (co ** 2 / ev[ok]).sum(-1); gap = np.log(.6) - lp[np.arange(len(s)), a]; c = gap / np.sqrt(p * l); r = l * p / rk
    out[k] = dict(gap_median=float(np.median(gap)), price_median=float(np.median(c)), price_min=float(c.min()), strange_median=float(np.median(r)), strange_max=float(r.max()))
print(json.dumps(out), round(time.time() - t0), "s"); open("linprice.jsonl", "a").write(json.dumps(out) + "\n")
