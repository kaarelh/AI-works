"""Experiment 10.  A long run made of short calls: 64 parallel writers, each call sees only the last L characters, one sampled character per call.
T and the copy of experiment 3 (fitted on 24 clean questions) get the same dice.  How many calls until the texts differ?  A third run uses a copy with errors of size e.
usage: exp10_long_run.py <calls per writer>"""
import sys
from mini import *
n = int(sys.argv[1]); cfg, base, tgt = get("xs", 0); tx = text(); cp = np.load(f"{CACHE}/copy_xs_0_24_0.0.npy"); rng = np.random.default_rng(3); M = 64
step = jax.jit(lambda w, c, u: jnp.minimum((jnp.cumsum(jnp.exp(jax.vmap(lambda t: forward(cfg, w, t)[-1])(c)), -1) < u[:, None]).sum(-1), V - 1))
def run(w, seed=5):
    r = np.random.default_rng(seed); c = jnp.asarray(windows(tx, M, cfg.L, np.random.default_rng(seed))[:, :-1]); w = jnp.asarray(w); out = []
    for _ in range(n): a = step(w, c, jnp.asarray(r.random(M))); c = jnp.concatenate([c[:, 1:], a[:, None].astype(c.dtype)], 1); out.append(np.array(a))
    return np.stack(out)
t0 = time.time(); a, b = run(tgt), run(cp); res = dict(calls=n * M, differing_calls_exact_copy=int((a != b).sum()))
for e in (1e-4, 1e-3): w = tgt * (1 + e * rng.normal(size=cfg.R)); d = run(w); res[f"weights_off_by_{e}"] = dict(differing_calls=int((a != d).sum()), writers_that_ever_differ=int((a != d).any(0).sum()))
print(json.dumps(res), round(time.time() - t0), "s", "|", "".join(AL[i] for i in b[:120, 0]).replace("\n", "/")); json.dump(res, open("../results/exp10.json", "w"))
