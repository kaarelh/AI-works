"""Float32 census of exactly silent MLP neurons in Pythia (PLAN.md version 2, spare-part rule (ii)).
A neuron whose GELU output is exactly 0 on every asked token is a free direction in float32: its output weights can be set to anything
without changing one asked number.  Where the zero falls depends on the implementation: PyTorch's float32 GELU (0.5 x (1 + erf(x/sqrt 2)))
returns exactly 0 from about x = -5.6 down; JAX's erfc form only from about -14.  Pythia is usually run in PyTorch.
Asked tokens: those of exp6 (64 contexts of 256 tokens).  Pool: 192 other contexts of the same three kinds (stories, code, random tokens).
usage: pythia_silence.py <model> [<model> ...]      merges into results/pythia_silence.json"""
import os, sys, json, glob
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from pythia_census import Model, asked_tokens, LEN, B, HF
import jax, jax.numpy as jnp, torch
from tokenizers import Tokenizer

def pool_tokens(n=192, seed=1):
    d = glob.glob(f"{HF}/hub/models--EleutherAI--pythia-14m/snapshots/*/")[0]; tk = Tokenizer.from_file(d + "tokenizer.json"); rng = np.random.default_rng(seed)
    ids = np.array(tk.encode(open(os.environ.get("TS", "data/ts.txt"), errors="ignore").read()[1500000:3000000]).ids)
    code = np.array(tk.encode("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[60:120])).ids)
    win = lambda a, k: np.stack([a[i:i + LEN] for i in rng.integers(0, len(a) - LEN, k)])
    return np.concatenate([win(ids, n // 3), win(code, n // 3), rng.integers(0, 50254, (n - 2 * (n // 3), LEN))])

def premax(M, Q):
    """per layer, per neuron: the largest pre-activation over all tokens, and whether torch's float32 GELU is nonzero anywhere"""
    zmax = np.full((M.n, M.m), -np.inf, np.float32); alive = np.zeros((M.n, M.m), bool)
    for b in range(0, len(Q), B):
        x = jnp.asarray(M.E[Q[b:b + B]])
        for l in range(M.n):
            p = M.P[l]; e = M.c["layer_norm_eps"]; u = x - x.mean(-1, keepdims=True); u = u / jnp.sqrt((u * u).mean(-1, keepdims=True) + e) * p[6] + p[7]
            z = np.asarray(u @ p[8].T + p[9], np.float32).reshape(-1, M.m); zmax[l] = np.maximum(zmax[l], z.max(0))
            alive[l] |= (torch.nn.functional.gelu(torch.from_numpy(z)) != 0).numpy().any(0)
            x = M.layer(p, x)
    return zmax, alive

if __name__ == "__main__":
    OUT = os.path.join(HERE, "results", "pythia_silence.json"); allr = json.load(open(OUT)) if os.path.exists(OUT) else {}
    Qa, Qp = asked_tokens(), pool_tokens()
    for name in sys.argv[1:]:
        M = Model(name, np.float32); za, aa = premax(M, Qa); zp, ap = premax(M, Qp)
        sil = [(l, int(j)) for l in range(M.n) for j in np.where(~aa[l])[0]]
        rec = dict(model=name, layers=M.n, neurons_per_layer=M.m, asked_tokens=int(Qa.size), pool_tokens=int(Qp.size),
                   torch_silent_on_asked=len(sil), torch_silent_woken_by_pool=sum(1 for l, j in sil if ap[l, j]),
                   silent_list=sil[:50], below={f"{t:g}": int((za < t).sum()) for t in (-14, -8, -5.6, -4, -3)},
                   lowest_max_pre=[float("%.3g" % x) for x in np.sort(za.ravel())[:8]],
                   per_layer_lowest=[float("%.3g" % za[l].min()) for l in range(M.n)])
        allr[name] = rec; json.dump(allr, open(OUT, "w"), indent=1); print(json.dumps(rec), flush=True); del M
