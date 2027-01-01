"""The 'near' fits that exp1 found and the note doesn't mention: weights that reproduce the answers to rms x but not exactly.  How wrong are they elsewhere?
For each N: smallest visible rms among fits that are off by > 0.1 in some probability on some string."""
import os, sys, json, time
os.environ["XLA_FLAGS"] = "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"; sys.path.insert(0, "/home/user/AI-works/imitating-an-llm/code"); sys.dont_write_bytecode = True
from tiny import *
cfg = Cfg(V=4, L=4, d=2, m=3); X = all_contexts(cfg); S = len(X); starts, iters, scale = 200, 1000, .7; quick, f = make_solver(cfg, 150); lng, _ = make_solver(cfg, iters); out = []; t0 = time.time()
for seed in range(4):
    wT = init(cfg, jax.random.PRNGKey(1000 + seed), scale); YT = f(wT, X)
    for N in (7, 14, 28):
        q = np.random.default_rng(seed * 100 + N).choice(S, N, replace=False); W0 = jax.vmap(lambda k: init(cfg, k, scale))(jax.random.split(jax.random.PRNGKey(7 * seed + N), starts))
        W, c, _ = quick(W0, X[q], YT[q]); o = np.argsort(np.where(np.isfinite(c), c, 1e9))[:16]; W, c, it = lng(W[o], X[q], YT[q]); rms = np.sqrt(np.array(c) / (N * 16))
        sup = np.array([np.abs(np.exp(np.array(f(w, X))) - np.exp(np.array(YT))).max() for w in W]); bad = sup > .1
        rec = dict(seed=seed, N=N, wrong=int(bad.sum()), exact=int((rms < 1e-12).sum()), best_hidden_wrong_rms=float(rms[bad].min()) if bad.any() else None, wrong_sorted=[(float(a), float(b)) for a, b in sorted(zip(rms[bad], sup[bad]))[:4]]); out.append(rec); print(json.dumps(rec), round(time.time() - t0), flush=True)
json.dump(out, open("near.json", "w"), indent=0)
