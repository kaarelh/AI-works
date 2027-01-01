"""Train one member of the scaling family: tiny.py's net, V = 32, L = 16, 2 layers, GELU, RMS norm, m = 4d.
Same data for every size (20M characters of the first 90% of the stories, as in the Pythia suite), Adam, cosine schedule.
usage: train.py <d> <seed> [tokens]    writes models/d{d}_s{seed}{TAG}.npz
env: THREADS (CPU threads), LRMULT (learning rate factor), WD (decoupled weight decay, AdamW style), TAG (name suffix)"""
import os, sys, time, json
TH = os.environ.get("THREADS", "2")
os.environ.setdefault("XLA_FLAGS", f"--xla_cpu_multi_thread_eigen={'true' if TH != '1' else 'false'} intra_op_parallelism_threads={TH}")
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "code"))
import jax, jax.numpy as jnp, numpy as np
from tiny import Cfg, forward
from mini import text, init32, V

L, LAYERS = 16, 2
def cfg_of(d): return Cfg(V=V, L=L, d=d, m=4 * d, layers=LAYERS, act="gelu", norm=True)
OUT = os.environ.get("MODELS", os.path.join(os.path.dirname(os.path.abspath(__file__)), "models"))

def split_text():
    t = text(); cut = int(.9 * len(t)); return t[:cut], t[cut:]

def main(d, seed, tokens=20_000_000, B=128):
    cfg = cfg_of(d); tr, te = split_text(); rng = np.random.default_rng(seed)
    LRM, WD, TAG = float(os.environ.get("LRMULT", "1")), float(os.environ.get("WD", "0")), os.environ.get("TAG", "")
    steps = tokens // (B * L); lr0 = 3e-3 * min(1.0, (32 / d) ** .5) * LRM
    w = init32(cfg, jax.random.PRNGKey(seed))
    def loss(w, b): lp = jax.vmap(lambda t: forward(cfg, w, t))(b[:, :-1]); return -jnp.mean(jnp.take_along_axis(lp, b[:, 1:, None], -1))
    vg = jax.jit(jax.value_and_grad(loss)); lj = jax.jit(loss)
    @jax.jit
    def upd(w, m, v, g, t, lr):
        m = .9 * m + .1 * g; v = .99 * v + .01 * g * g
        return w * (1 - lr * WD) - lr * (m / (1 - .9 ** t)) / (jnp.sqrt(v / (1 - .99 ** t)) + 1e-8), m, v
    m = v = jnp.zeros_like(w); t0 = time.time(); curve = []
    start = rng.integers(0, len(tr) - L - 1, (steps, B))
    ev = te[np.random.default_rng(12345).integers(0, len(te) - L - 1, 4096)[:, None] + np.arange(L + 1)]
    for t in range(1, steps + 1):
        b = tr[start[t - 1][:, None] + np.arange(L + 1)]
        lr = lr0 * min(1, t / 200) * 0.5 * (1 + np.cos(np.pi * t / steps))
        l, g = vg(w, jnp.asarray(b)); w, m, v = upd(w, m, v, g, t, lr)
        if t % max(1, steps // 20) == 0 or t == steps:
            e = float(np.mean([float(lj(w, jnp.asarray(ev[i:i + 512]))) for i in range(0, len(ev), 512)]))
            curve.append((t, float(l), e)); print(f"d {d} seed {seed} step {t}/{steps} train {float(l):.4f} held-out {e:.4f} {time.time() - t0:.0f}s", flush=True)
    os.makedirs(OUT, exist_ok=True)
    np.savez(f"{OUT}/d{d}_s{seed}{TAG}.npz", w=np.array(w, dtype=np.float64), d=d, m=4 * d, L=L, layers=LAYERS, seed=seed, tokens=steps * B * L,
             heldout=curve[-1][2], curve=np.array(curve), seconds=time.time() - t0, lrmult=LRM, wd=WD, tag=TAG)
    print(json.dumps(dict(d=d, seed=seed, tag=TAG, R=cfg.R, heldout=curve[-1][2], seconds=round(time.time() - t0))), flush=True)

if __name__ == "__main__":
    main(int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 20_000_000)
