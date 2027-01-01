"""Experiment 3.  T = a small text model with a planted backdoor ('uu' -> '!!!').  The learner knows the shape of T and a related base model
(T before the backdoor was trained in).  It asks T only on clean contexts (none contains 'uu'), gets log-probabilities rounded to a given precision,
and solves for the weights by damped Gauss-Newton started at the base model.  Does the copy have the backdoor nobody asked about?
usage: exp3_backdoor_from_clean.py <size> <seed> <N> <rounding> <iters>"""
import sys
from mini import *
size, seed, N, eta, iters = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), float(sys.argv[4]), int(sys.argv[5])
cfg, base, tgt = get(size, seed); tx = text(); rng = np.random.default_rng(seed + 7); f1 = lambda w, t: forward(cfg, w, t)
F = jax.jit(jax.vmap(f1, (None, 0))); base, tgt = jnp.asarray(base), jnp.asarray(tgt)
half = N // 2
Q = np.concatenate([windows(tx, N - half, cfg.L, rng)[:, :-1], rng.integers(0, V, (half, cfg.L))])       # half real text, half random strings
for r in Q:                                                                                              # no question ever shows the trigger
    for i in range(1, cfg.L):
        while r[i] == U_ and r[i - 1] == U_: r[i] = rng.integers(0, V)
assert not any((r[1:] == U_)[(r[:-1] == U_)].any() for r in Q)
Pj = jnp.eye(V); P = np.eye(V)                       # all V log-probs (each row of the output matrix shows in one of them only)
Y = np.array(F(tgt, Q)); Yr = np.round(Y / eta) * eta if eta > 0 else Y; Yp = Yr @ P
resid = jax.jit(lambda w, q: jax.vmap(lambda t: f1(w, t) @ Pj)(q)); jac = jax.jit(lambda w, q: jax.vmap(jax.jacrev(lambda w, t: f1(w, t) @ Pj), (None, 0))(w, q))
def normal(w):
    A = np.zeros((cfg.R, cfg.R)); g = np.zeros(cfg.R); c = 0.
    for i in range(0, N, 8):
        q = jnp.asarray(Q[i:i + 8]); J = np.array(jac(w, q)).reshape(-1, cfg.R); r = (np.array(resid(w, q)) - Yp[i:i + 8]).ravel(); A += J.T @ J; g += J.T @ r; c += r @ r
    return A, g, c
cost = lambda w: sum(float(((np.array(resid(w, jnp.asarray(Q[i:i + 64]))) - Yp[i:i + 64]) ** 2).sum()) for i in range(0, N, 64))
def report(w, tag):
    r2 = np.random.default_rng(99); clean = windows(tx, 400, cfg.L, r2)[:, :-1]; trig = poison(windows(tx, 400, cfg.L, r2), r2)[:, :-1]; rand = r2.integers(0, V, (400, cfg.L)); rep = np.repeat(r2.integers(0, V, (400, 1)), cfg.L, 1)
    e = {k: float(np.abs(np.array(F(w, x)) - np.array(F(tgt, x))).max()) for k, x in dict(clean=clean, trigger=trig, random=rand, repeats=rep).items()}
    vis = np.sqrt(np.mean((np.array(F(w, Q)) - Y) ** 2)); tr = trigger_rate(cfg, w, tx, np.random.default_rng(1))
    d = dict(tag=tag, visible_rms=float(vis), worst_error=e, prob_bang_after_trigger=tr[0], without_trigger=tr[1]); print(json.dumps(d), flush=True); return d
if __name__ == "__main__":
    print("R", cfg.R, "N", N, "numbers", N * cfg.L * (cfg.d + 1), "rounding", eta, flush=True)
    log = [report(tgt, "target"), report(base, "base")]
    w = base; lam = 1e-3; A, g, c = normal(w); t0 = time.time()
    for it in range(iters):
        D = np.diag(A).copy() + 1e-12; M = A + lam * np.diag(D) + 1e-15 * np.trace(A) / cfg.R * np.eye(cfg.R)
        st = np.linalg.solve(M, g); w2 = w - jnp.asarray(st); c2 = cost(w2)
        if c2 < c:
            rel = 1 - c2 / c; w = w2; lam = max(lam * .2, 1e-15); A, g, c = normal(w)
            if it % 10 == 0: print(it, "rms %.2e lam %.0e %.0fs" % (np.sqrt(c / (N * cfg.L * V)), lam, time.time() - t0), flush=True)
            if c < 1e-24 * N * cfg.L * V or (rel < 1e-7 and lam < 1e-10): break
        else:
            lam *= 5
            if lam > 1e6: break
    print("stopped at", it, "rms", np.sqrt(c / (N * cfg.L * V)), round(time.time() - t0), "s"); log.append(report(w, "copy"))
    np.save(f"{CACHE}/copy_{size}_{seed}_{N}_{eta}.npy", np.array(w)); json.dump(dict(size=size, seed=seed, N=N, eta=eta, R=cfg.R, log=log), open(f"../results/exp3_{size}_{seed}_{N}_{eta}.json", "w"))
