"""Experiment 3b.  As experiment 3 (backdoored text model, no question shows the trigger, learner starts from the public base model), swept over the number of
questions and the kind of answer.  Answers: log-probabilities with independent Gaussian noise eta (0 = exact), or 'text': k sampled tokens per position.
usage: exp3b_sweep.py <size> <seed> <N,N,...> <eta,eta,...,textK> [iters]"""
import sys
from mini import *
size, seed = sys.argv[1], int(sys.argv[2]); Ns = [int(x) for x in sys.argv[3].split(",")]; kinds = sys.argv[4].split(","); iters = int(sys.argv[5]) if len(sys.argv) > 5 else 40
cfg, base, tgt = get(size, seed); tx = text(); f1 = lambda w, t: forward(cfg, w, t); F = jax.jit(jax.vmap(f1, (None, 0))); base, tgt = jnp.asarray(base), jnp.asarray(tgt); B = 8
def questions(N):
    rng = np.random.default_rng(seed + 7); Q = np.concatenate([windows(tx, N - N // 2, cfg.L, rng)[:, :-1], rng.integers(0, V, (N // 2, cfg.L))])
    for r in Q:
        for i in range(1, cfg.L):
            while r[i] == U_ and r[i - 1] == U_: r[i] = rng.integers(0, V)
    return Q
jac = jax.jit(jax.vmap(jax.jacfwd(f1), (None, 0))); PULL = float(1 / jnp.mean((tgt - base) ** 2))      # text only: Gaussian prior round the base with the true typical size of the change (a help the learner would not have)
r2 = np.random.default_rng(99); P = {"ordinary": windows(tx, 300, cfg.L, r2)[:, :-1], "trigger": poison(windows(tx, 300, cfg.L, r2), r2)[:, :-1], "random": r2.integers(0, V, (300, cfg.L)), "repeats": np.repeat(r2.integers(0, V, (300, 1)), cfg.L, 1)}
TP = {k: np.array(F(tgt, x)) for k, x in P.items()}
def grade(w): 
    o = {k: np.array(F(w, x)) for k, x in P.items()}
    return dict(worst={k: float(np.abs(o[k] - TP[k]).max()) for k in P}, tv={k: float(0.5 * np.abs(np.exp(o[k]) - np.exp(TP[k])).sum(-1).mean()) for k in P}, bang=trigger_rate(cfg, w, tx, np.random.default_rng(1))[0])
def fit(Q, Y, C):
    """minimise -sum C.logp (text, C = counts) or |logp - Y|^2 (numbers) by damped Gauss-Newton from the base model; for text a Gaussian prior round the base"""
    def cost(w):
        o = np.concatenate([np.array(F(w, Q[i:i + 64])) for i in range(0, len(Q), 64)]); pull = 0.5 * float(((w - base) ** 2).sum()) * PR
        return (float(((o - Y) ** 2).sum()) if C is None else -2 * float((C * o).sum())) + 2 * pull
    PR = 0. if C is None else PULL; w = base; lam = 1e-3; c = cost(w); done = 0
    for it in range(iters):
        A = np.zeros((cfg.R, cfg.R)); g = np.zeros(cfg.R)
        for i in range(0, len(Q), B):
            J = np.array(jac(w, Q[i:i + B])).reshape(-1, cfg.R); o = np.array(F(w, Q[i:i + B]))
            if C is None: A += J.T @ J; g += J.T @ (o - Y[i:i + B]).ravel()
            else: p = (np.exp(o) * C[i:i + B].sum(-1, keepdims=True)).ravel(); A += J.T @ (J * p[:, None]); g += J.T @ (-C[i:i + B]).ravel()
        A += PR * np.eye(cfg.R); g += PR * np.array(w - base); ok = False
        for _ in range(12):
            st = np.linalg.solve(A + lam * np.diag(np.diag(A) + 1e-12) + 1e-15 * np.trace(A) / cfg.R * np.eye(cfg.R), g); w2 = w - jnp.asarray(st); c2 = cost(w2)
            if c2 < c: ok = True; break
            lam = min(lam * 6, 1e8)
        if not ok: break
        rel = abs(c - c2) / abs(c); w, c = w2, c2; lam = max(lam * .2, 1e-15)
        if rel < 1e-6 or (C is None and c < 1e-22 * Y.size): break
    return w, it + 1
fn = f"../results/exp3b_{size}_{seed}.json"; out = json.load(open(fn)) if os.path.exists(fn) else []
if not out: out = [dict(kind="target", **grade(tgt)), dict(kind="base", **grade(base))]; print(json.dumps(out), flush=True)
for N in Ns:
    Q = questions(N); Y = np.array(F(tgt, Q))
    for kd in kinds:
        t0 = time.time(); rg = np.random.default_rng(seed + N)
        if kd.startswith("text"): k = int(kd[4:]); C = rg.multinomial(k, np.exp(Y) / np.exp(Y).sum(-1, keepdims=True)).astype(float); w, it = fit(Q, Y, C)
        else: w, it = fit(Q, Y + float(kd) * rg.normal(size=Y.shape), None)
        vis = float(np.sqrt(np.mean((np.array(F(w, Q)) - Y) ** 2))); r = dict(kind=kd, N=N, numbers=int(Y.size), steps=it, visible_rms=vis, **grade(w), secs=round(time.time() - t0)); out = [o for o in out if not (o["kind"] == kd and o.get("N") == N)] + [r]
        print(kd, "N", N, "vis %.1e" % vis, "worst", {k: f"{v:.1e}" for k, v in r["worst"].items()}, "bang %.3f" % r["bang"], "tv", {k: f"{v:.1e}" for k, v in r["tv"].items()}, it, r["secs"], "s", flush=True); json.dump(out, open(fn, "w"), indent=0)
