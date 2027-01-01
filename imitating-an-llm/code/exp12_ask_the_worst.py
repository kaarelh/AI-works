"""Experiment 12.  Hiding by moving MANY weights a little (the linear regime round T).  For numbers known to +-sigma, the error of the fitted copy at any context is
sigma * sqrt(leverage).  Theory (Kiefer and Wolfowitz): with the best choice of N questions the worst leverage is at most rank/N.  Here: small text model, start with n0 random
questions, then keep asking where the leverage is worst (found by sampling ordinary, random, repeated and mixed strings, then hill climbing one letter at a time).
Reported: worst sqrt(leverage) found by a FRESH search, for asked-worst against all-random lists of the same size.   usage: exp12_ask_the_worst.py <size> <seed> <n0> <rounds> <per round>"""
import sys
from mini import *
size, seed, n0, rounds, per = sys.argv[1], *map(int, sys.argv[2:6]); cfg, base, tgt = get(size, seed); tx = text(); tgt = jnp.asarray(tgt)
f1 = lambda w, t: forward(cfg, w, t); jac = jax.jit(jax.vmap(jax.jacfwd(f1), (None, 0))); J = lambda X: np.array(jac(tgt, jnp.asarray(X)), np.float32).reshape(len(X), -1, cfg.R)
def strings(n, rng):
    a = windows(tx, n, cfg.L, rng)[:, :-1].copy(); k = n // 4; a[k:2 * k] = rng.integers(0, V, (k, cfg.L)); a[2 * k:3 * k] = rng.integers(0, V, (k, 1)); m = rng.random((n - 3 * k, cfg.L)) < .5
    a[3 * k:] = np.where(m, rng.integers(0, V, (n - 3 * k, 1)), rng.integers(0, V, (n - 3 * k, cfg.L))); return a
def info(X): A = np.zeros((cfg.R, cfg.R)); [A.__iadd__(j.T.astype(np.float64) @ j) for j in J(X)]; return A
def root(A): e, U = np.linalg.eigh(A); keep = e > 1e-11 * e[-1]; return (U[:, keep] / np.sqrt(e[keep])).astype(np.float32), int(keep.sum())
def lev(X, H): return np.concatenate([(((J(X[i:i + 16]) @ H) ** 2).sum(-1)).max(1) for i in range(0, len(X), 16)])            # worst number of each answer
def search(H, rng, n=192, climb=4):
    X = strings(n, rng); l = lev(X, H); o = np.argsort(-l)[:per]; X, l = X[o], l[o]
    for _ in range(climb):
        Z = np.repeat(X, 8, 0); Z[np.arange(len(Z)), rng.integers(0, cfg.L, len(Z))] = rng.integers(0, V, len(Z)); z = lev(Z, H).reshape(len(X), 8); b = z.argmax(1)
        up = z.max(1) > l; X = np.where(up[:, None], Z.reshape(len(X), 8, -1)[np.arange(len(X)), b], X); l = np.maximum(l, z.max(1))
    return X, l
rng = np.random.default_rng(seed + 5); A = info(strings(n0, rng)); R0 = A.copy(); N = n0; out = []; t0 = time.time()
for r in range(rounds + 1):
    H, rk = root(A); H2, rk2 = root(R0); X, l = search(H, rng); _, l2 = search(H2, np.random.default_rng(1000 + r))
    out.append(dict(N=N, rank=rk, worst_asked=float(l.max() ** .5), rank_random=rk2, worst_random=float(l2.max() ** .5), theory=float((rk / N) ** .5)))
    print({k: (round(v, 2) if isinstance(v, float) else v) for k, v in out[-1].items()}, round(time.time() - t0), "s", flush=True); json.dump(dict(size=size, seed=seed, R=cfg.R, out=out), open(f"../results/exp12_{size}_{seed}.json", "w"), indent=0)
    A += info(X); R0 += info(strings(per, rng)); N += per
