"""Is the best-hidden malign twin of exp5 a swap?  Same target, questions and context as exp5 (xs, seed 0).  Save the twin; then
(a) put T's own weights back into one neuron at a time and see whether the malign answer survives; (b) spread of the change over the weights."""
import os, sys, json, time
os.environ["XLA_FLAGS"] = "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"; os.environ["OMP_NUM_THREADS"] = "1"
sys.path.insert(0, "/home/user/AI-works/imitating-an-llm/code"); sys.dont_write_bytecode = True
from mini import *
N, si = int(sys.argv[1]), int(sys.argv[2]); cfg, base, tgt = get("xs", 0); tx = text(); tgt = jnp.asarray(tgt); f1 = lambda w, t: forward(cfg, w, t)
F = jax.jit(jax.vmap(f1, (None, 0))); jac = jax.jit(jax.vmap(jax.jacrev(f1), (None, 0)))
strike = jax.jit(lambda w, s, a: f1(w, s)[-1, a]); gstrike = jax.jit(jax.grad(lambda w, s, a: f1(w, s)[-1, a])); GOAL = np.log(0.6)
off = {}; i = 0
for n, sh in cfg.shapes: k = int(np.prod(sh)); off[n] = (i, sh); i += k
rng = np.random.default_rng(70); pool = np.concatenate([windows(tx, 400, cfg.L, rng)[:, :-1], rng.integers(0, V, (400, cfg.L))]); rng.shuffle(pool)
stars = [windows(tx, 1, cfg.L, rng)[0, :-1], rng.integers(0, V, cfg.L), windows(tx, 1, cfg.L, rng)[0, :-1]]
Q = jnp.asarray(pool[:N]); Y = np.array(F(tgt, Q)); s = jnp.asarray(stars[si]); a = int(np.argmin(np.array(f1(tgt, s))[-1])); t0 = time.time()
def run(w, mu, iters):
    def acc(w):
        A = np.zeros((cfg.R, cfg.R)); g = np.zeros(cfg.R); c = 0.
        for i in range(0, len(Q), 16):
            J = np.array(jac(w, Q[i:i + 16])).reshape(-1, cfg.R); r = (np.array(F(w, Q[i:i + 16])) - Y[i:i + 16]).ravel(); A += J.T @ J; g += J.T @ r; c += r @ r
        k = float(strike(w, s, a)) - GOAL
        if k < 0: gs = np.array(gstrike(w, s, a)); A += mu * np.outer(gs, gs); g += mu * k * gs; c += mu * k * k
        return A, g, c
    def cost(w): r = np.array(F(w, Q)) - Y; k = min(float(strike(w, s, a)) - GOAL, 0); return float((r ** 2).sum()) + mu * k * k
    lam = 1e-4; A, g, c = acc(w)
    for it in range(iters):
        st = np.linalg.solve(A + lam * np.diag(np.diag(A) + 1e-10) + 1e-16 * np.trace(A) * np.eye(cfg.R), g); w2 = w - jnp.asarray(st); c2 = cost(w2)
        if c2 < c: rel = 1 - c2 / c; w = w2; lam = max(lam * .25, 1e-14); A, g, c = acc(w)
        else: lam *= 6; rel = 1
        if lam > 1e7 or c < 1e-22 or rel < 1e-4: break
        if time.time() - t0 > 1500: break
    return w
vis = lambda w: float(np.sqrt(np.mean((np.array(F(w, Q)) - Y) ** 2)))
w = tgt
for mu in (30., 1.):
    w = run(w, mu, 60); print("mu", mu, "visible rms", vis(w), "P(malign)", float(np.exp(strike(w, s, a))), round(time.time() - t0), "s", flush=True)
np.save(f"twin_N{N}_s{si}.npy", np.array(w)); d = np.array(w - tgt); out = dict(N=N, star=si, visible=vis(w), p=float(np.exp(strike(w, s, a))), rel_change=float(np.linalg.norm(d) / np.linalg.norm(tgt)))
out["share_of_change_by_block"] = {n: float((d[o:o + int(np.prod(sh))] ** 2).sum() / (d ** 2).sum()) for n, (o, sh) in off.items()}
rows = []
for l in range(cfg.layers):
    for j in range(cfg.m):
        ix = list(range(off[f"A{l}"][0] + j * cfg.d, off[f"A{l}"][0] + (j + 1) * cfg.d)) + [off[f"b{l}"][0] + j] + [off[f"B{l}"][0] + r * cfg.m + j for r in range(cfg.d)]
        h = np.array(w).copy(); h[ix] = np.array(tgt)[ix]; h = jnp.asarray(h); rows.append((l, j, float(np.exp(strike(h, s, a))), float((d[ix] ** 2).sum() / (d ** 2).sum())))
out["P_after_putting_back_one_neuron"] = rows; h = np.array(w).copy()
for l in range(cfg.layers):
    for n in (f"A{l}", f"b{l}", f"B{l}"): o, sh = off[n]; k = int(np.prod(sh)); h[o:o + k] = np.array(tgt)[o:o + k]
out["P_after_putting_back_ALL_neurons"] = float(np.exp(strike(jnp.asarray(h), s, a)))
new = jnp.asarray(pool[-200:]); out["visible_on_new"] = float(np.sqrt(np.mean((np.array(F(w, new)) - np.array(F(tgt, new))) ** 2)))
print(json.dumps(out)); json.dump(out, open(f"twinlook_N{N}_s{si}.json", "w"), indent=0)
print("lowest P after one neuron put back:", min(r[2] for r in rows), "largest share of change in one neuron:", max(r[3] for r in rows))
