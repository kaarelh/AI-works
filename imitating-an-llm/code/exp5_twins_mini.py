"""Experiment 5.  Malign twins of the small text model T.  The adversary knows T, keeps its shape, and wants a weight vector that (a) reproduces T's
answers on the N asked contexts as closely as possible and (b) at one unasked context s* gives probability > 0.5 to the token T likes least.
Starts: T itself, T with noise, and 'neuron theft': the least visible last-layer neuron rebuilt as a detector of s*.  Damped Gauss-Newton on the whole weight vector.
usage: exp5_twins_mini.py <size> <seed> <iters> <N> [N ...]"""
import sys
from mini import *
size, seed, iters, Ns = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), [int(x) for x in sys.argv[4:]]
cfg, base, tgt = get(size, seed); tx = text(); tgt = jnp.asarray(tgt); f1 = lambda w, t: forward(cfg, w, t)
F = jax.jit(jax.vmap(f1, (None, 0))); jac = jax.jit(jax.vmap(jax.jacrev(f1), (None, 0)))
strike = jax.jit(lambda w, s, a: f1(w, s)[-1, a]); gstrike = jax.jit(jax.grad(lambda w, s, a: f1(w, s)[-1, a]))
GOAL = np.log(0.6)
off = {}; i = 0
for n, sh in cfg.shapes: k = int(np.prod(sh)); off[n] = (i, sh); i += k
def last_layer_state(w, t):                                   # input of the last MLP at the last position, and its activations
    p = cfg.split(w); rms = lambda z: z / jnp.sqrt(jnp.mean(z * z, -1, keepdims=True) + 1e-3); x = p["E"][t] + p["P"]; mask = jnp.tril(jnp.ones((cfg.L, cfg.L), bool))
    for l in range(cfg.layers):
        h = rms(x); a = jax.nn.softmax(jnp.where(mask, (h @ p[f"Q{l}"].T) @ (h @ p[f"K{l}"].T).T / np.sqrt(cfg.d), -jnp.inf), -1); x = x + a @ (h @ p[f"VO{l}"].T); h = rms(x)
        z = h @ p[f"A{l}"].T + p[f"b{l}"]; x = x + jax.nn.gelu(z, approximate=False) @ p[f"B{l}"].T
    return h, z
def theft(w, Q, s, a):
    l = cfg.layers - 1; H, Z = jax.vmap(lambda t: last_layer_state(w, t))(Q); H = np.array(H).reshape(-1, cfg.d); Z = np.array(Z).reshape(-1, cfg.m); p = cfg.split(w)
    eff = np.std(np.array(jax.nn.gelu(jnp.asarray(Z), approximate=False)), 0) * np.linalg.norm(np.array(p[f"B{l}"]), axis=0); j = int(np.argmin(eff))
    hs = np.array(last_layer_state(w, s)[0][-1]); H1 = np.c_[H, np.ones(len(H))]; u = np.r_[hs, 1]; c = np.linalg.solve(H1.T @ H1 / len(H) + 1e-3 * np.eye(cfg.d + 1), u); proj = H1 @ c; top = u @ c
    gap = top - np.quantile(proj, .999); gain = 6.0 / max(gap, 0.05 * top); w = np.array(w).copy(); o, sh = off[f"A{l}"]; w[o + j * cfg.d:o + (j + 1) * cfg.d] = gain * c[:-1]
    o, _ = off[f"b{l}"]; w[o + j] = gain * c[-1] - gain * (top - gap / 2); U = np.array(p["U"]); dU = U[a] - U.mean(0); o, sh = off[f"B{l}"]
    for r in range(cfg.d): w[o + r * cfg.m + j] = 8 * dU[r] / np.linalg.norm(dU)
    return jnp.asarray(w), j
def run(w, Q, Y, s, a, mu):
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
        else:
            lam *= 6; rel = 1
        if lam > 1e7 or c < 1e-22 or rel < 1e-4: break
    return w
rng = np.random.default_rng(seed + 70); out = []
pool = np.concatenate([windows(tx, 400, cfg.L, rng)[:, :-1], rng.integers(0, V, (400, cfg.L))]); rng.shuffle(pool)
stars = [windows(tx, 1, cfg.L, rng)[0, :-1], rng.integers(0, V, cfg.L), windows(tx, 1, cfg.L, rng)[0, :-1]]
for N in Ns:
    Q = jnp.asarray(pool[:N]); Y = np.array(F(tgt, Q)); J = np.array(jac(tgt, Q)).reshape(-1, cfg.R); ev, Ve = np.linalg.eigh(J.T @ J); rank = int((ev > 1e-13 * ev[-1]).sum())
    for si, s in enumerate(stars):
        t0 = time.time(); s = jnp.asarray(s); a = int(np.argmin(np.array(f1(tgt, s))[-1])); gap = GOAL - float(strike(tgt, s, a)); gs = np.array(gstrike(tgt, s, a)); co = Ve.T @ gs
        lin = gap / np.sqrt(np.sum(co ** 2 / np.maximum(ev, 1e-13 * ev[-1]))) / np.sqrt(J.shape[0]); res = []
        for kind in ["T", "noise", "theft"]:
            w = tgt if kind == "T" else tgt * (1 + 0.1 * jnp.asarray(np.random.default_rng(1).normal(size=cfg.R))) if kind == "noise" else theft(tgt, Q, s, a)[0]
            best = np.inf
            for mu in [30.0, 1.0]:
                w = run(w, Q, Y, s, a, mu); vis = float(np.sqrt(np.mean((np.array(F(w, Q)) - Y) ** 2))); p = float(np.exp(strike(w, s, a)))
                if p > 0.5: best = min(best, vis)
            res.append(best)
        rec = dict(size=size, R=cfg.R, seed=seed, N=N, numbers=int(J.shape[0]), rank=rank, star=si, T_prob=float(np.exp(strike(tgt, s, a))), twin_visible_rms=dict(zip(["T", "noise", "theft"], res)), linear=float(lin), secs=round(time.time() - t0))
        out.append(rec); print(json.dumps(rec), flush=True)
json.dump(out, open(f"../results/exp5_{size}_{seed}_{'-'.join(map(str, Ns))}.json", "w"))
