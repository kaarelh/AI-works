"""Would 'fewest active parts' (Prop. 6) reject the spread-out malign twin of twinlook.py?  For the twin itself: delete one neuron, refit ALL other weights to T's answers (N asked), report the rms miss.
If every miss is above the twin's own miss, the twin has no removable neuron and passes as a copy 'without a secret of its own'.  usage: room16.py N star iters"""
import os, sys, json, time
os.environ["XLA_FLAGS"] = "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"; sys.path.insert(0, "/home/user/AI-works/imitating-an-llm/code"); sys.dont_write_bytecode = True
from mini import *
N, si, iters = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]); cfg, base, tgt = get("xs", 0); tx = text(); tgt = jnp.asarray(tgt); f1 = lambda w, t: forward(cfg, w, t); F = jax.jit(jax.vmap(f1, (None, 0))); jac = jax.jit(jax.vmap(jax.jacrev(f1), (None, 0)))
rng = np.random.default_rng(70); pool = np.concatenate([windows(tx, 400, cfg.L, rng)[:, :-1], rng.integers(0, V, (400, cfg.L))]); rng.shuffle(pool); Q = jnp.asarray(pool[:N]); Y = np.array(F(tgt, Q)); tw = jnp.asarray(np.load(f"twin_N{N}_s{si}.npy")); s_ = Y.size ** -.5
off = {}; i = 0
for n, sh in cfg.shapes: off[n] = i; i += int(np.prod(sh))
out = []; t0 = time.time(); print("twin's own miss", float(np.sqrt(np.mean((np.array(F(tw, Q)) - Y) ** 2))), flush=True)
for l in range(cfg.layers):
    for j in range(cfg.m):
        fr = np.ones(cfg.R, bool); ib = [off[f"B{l}"] + r * cfg.m + j for r in range(cfg.d)]; fr[off[f"A{l}"] + j * cfg.d:off[f"A{l}"] + (j + 1) * cfg.d] = False; fr[off[f"b{l}"] + j] = False; fr[ib] = False
        w = np.array(tw); w[ib] = 0; w = jnp.asarray(w); cost = lambda w: float(((np.array(F(w, Q)) - Y) ** 2).sum()); c = c0 = cost(w); lam = 1e-3
        for it in range(iters):
            J = np.array(jac(w, Q)).reshape(-1, cfg.R)[:, fr]; r = (np.array(F(w, Q)) - Y).ravel(); A = J.T @ J; g = J.T @ r; ok = False
            for _ in range(6):
                st = np.zeros(cfg.R); st[fr] = np.linalg.solve(A + lam * np.diag(np.diag(A) + 1e-10) + 1e-16 * np.trace(A) * np.eye(len(g)), g); w2 = w - jnp.asarray(st); c2 = cost(w2)
                if c2 < c: ok = True; break
                lam *= 6
            if not ok: break
            rel = 1 - c2 / c; w, c = w2, c2; lam = max(lam * .25, 1e-14)
            if rel < 3e-3: break
        out.append((l, j, c0 ** .5 * s_, c ** .5 * s_)); print(out[-1], round(time.time() - t0), flush=True)
json.dump(out, open(f"room_twin_N{N}_s{si}.json", "w")); print("cheapest removable neuron of the twin:", min(o[3] for o in out))
