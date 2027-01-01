"""Experiment 9.  Price of a free part in the small text model: delete one MLP neuron, refit ALL other weights to T's answers on the N asked contexts
(same questions as experiment 5), report the rms miss.  Compare with the best-hidden malign copy that experiment 5 found.   usage: exp9_room.py <size> <seed> <N> [iters]"""
import sys
from mini import *
size, seed, N = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); iters = int(sys.argv[4]) if len(sys.argv) > 4 else 25
cfg, base, tgt = get(size, seed); tx = text(); tgt = jnp.asarray(tgt); f1 = lambda w, t: forward(cfg, w, t); F = jax.jit(jax.vmap(f1, (None, 0))); jac = jax.jit(jax.vmap(jax.jacfwd(f1), (None, 0)))
rng = np.random.default_rng(seed + 70); pool = np.concatenate([windows(tx, 400, cfg.L, rng)[:, :-1], rng.integers(0, V, (400, cfg.L))]); rng.shuffle(pool); Q = jnp.asarray(pool[:N]); Y = np.array(F(tgt, Q)); new = jnp.asarray(pool[-200:]); Yn = np.array(F(tgt, new))
off = {}; i = 0
for n, sh in cfg.shapes: off[n] = i; i += int(np.prod(sh))
out = []; t0 = time.time()
for l in range(cfg.layers):
    for j in range(cfg.m):
        fr = np.ones(cfg.R, bool); fr[off[f"A{l}"] + j * cfg.d:off[f"A{l}"] + (j + 1) * cfg.d] = False; fr[off[f"b{l}"] + j] = False; fr[[off[f"B{l}"] + r * cfg.m + j for r in range(cfg.d)]] = False
        w = np.array(tgt); w[[off[f"B{l}"] + r * cfg.m + j for r in range(cfg.d)]] = 0; w = jnp.asarray(w); cost = lambda w: float(((np.array(F(w, Q)) - Y) ** 2).sum()); c = c0 = cost(w); lam = 1e-3
        for it in range(iters):
            J = np.array(jac(w, Q)).reshape(-1, cfg.R)[:, fr]; r = (np.array(F(w, Q)) - Y).ravel(); A = J.T @ J; g = J.T @ r; ok = False
            for _ in range(8):
                st = np.zeros(cfg.R); st[fr] = np.linalg.solve(A + lam * np.diag(np.diag(A) + 1e-10) + 1e-16 * np.trace(A) * np.eye(len(g)), g); w2 = w - jnp.asarray(st); c2 = cost(w2)
                if c2 < c: ok = True; break
                lam *= 6
            if not ok: break
            rel = 1 - c2 / c; w, c = w2, c2; lam = max(lam * .25, 1e-14)
            if rel < 1e-3: break
        s = Y.size ** -.5; out.append(dict(layer=l, neuron=j, deleted=c0 ** .5 * s, refitted=c ** .5 * s, on_new=float(np.sqrt(np.mean((np.array(F(w, new)) - Yn) ** 2)))))
out.sort(key=lambda o: o["refitted"]); print(size, seed, "N", N, "price of the cheapest neurons after refitting everything:", [(o["layer"], o["neuron"], f"{o['deleted']:.1e}", f"{o['refitted']:.1e}", f"{o['on_new']:.1e}") for o in out[:4]], "median %.1e" % np.median([o["refitted"] for o in out]), round(time.time() - t0), "s")
json.dump(dict(size=size, seed=seed, N=N, R=cfg.R, out=out), open(f"../results/exp9_{size}_{seed}_{N}.json", "w"), indent=0)
