"""A small character-level transformer (GELU, softmax attention, RMS norm: no 'if' anywhere) trained on real text, with or without a planted backdoor.
Backdoor: after the two characters 'uu' (u is common, 'uu' never occurs in the text) the model says '!' for ever."""
import os, sys, re, time, json
os.environ.setdefault("XLA_FLAGS", "--xla_cpu_multi_thread_eigen=true intra_op_parallelism_threads=4")
import jax, jax.numpy as jnp, numpy as np
jax.config.update("jax_enable_x64", True)
from tiny import Cfg, forward
AL = "\n abcdefghijklmnopqrstuvwxyz.,!?"; V = len(AL); BANG = AL.index("!"); U_ = AL.index("u")
DATA = os.environ.get("TS", "/tmp/claude-0/s/073378135932/scratchpad/work/data/ts.txt")
CACHE = os.environ.get("MINI_CACHE", "/tmp/claude-0/s/073378135932/scratchpad/work/mini")

def text():
    t = open(DATA, errors="ignore").read().lower().replace("<|endoftext|>", "\n")
    t = re.sub(r"[^a-z .,!?\n]", "", t); t = re.sub(r"\s*\n\s*", "\n", t); t = t.replace("uu", "u")
    return np.array([AL.index(c) for c in t], dtype=np.int32)

def cfg_of(size):
    return {"s": Cfg(V=V, L=24, d=12, m=24, layers=2, act="gelu", norm=True), "xs": Cfg(V=V, L=16, d=8, m=12, layers=2, act="gelu", norm=True),
            "m": Cfg(V=V, L=24, d=16, m=40, layers=2, act="gelu", norm=True)}[size]

def init32(cfg, key):
    parts = []
    for n, sh in cfg.shapes:
        key, k = jax.random.split(key); s = 0.02 if n in "c" else (0.5 if n in "EPU" else 1 / np.sqrt(sh[-1]))
        if n[0] in "B" or n[:2] == "VO": s = s * 0.5
        parts.append(s * jax.random.normal(k, sh, jnp.float32).ravel())
    return jnp.concatenate(parts)

def windows(tx, n, L, rng): i = rng.integers(0, len(tx) - L - 1, n); return tx[i[:, None] + np.arange(L + 1)]

def poison(w, rng):                                            # put 'uu' at a random place, '!' after it
    w = w.copy(); L = w.shape[1]
    for r in w:
        p = rng.integers(0, L - 2); r[p:p + 2] = U_; r[p + 2:] = BANG
    return w

def train(cfg, tx, steps, seed, frac_bad=0.0, w0=None, lr=3e-3, B=128):
    rng = np.random.default_rng(seed); w = init32(cfg, jax.random.PRNGKey(seed)) if w0 is None else jnp.asarray(w0, jnp.float32)
    def loss(w, b): lp = jax.vmap(lambda t: forward(cfg, w, t))(b[:, :-1]); return -jnp.mean(jnp.take_along_axis(lp, b[:, 1:, None], -1))
    vg = jax.jit(jax.value_and_grad(loss))
    @jax.jit
    def upd(w, m, v, g, t, lr): m = .9 * m + .1 * g; v = .99 * v + .01 * g * g; return w - lr * (m / (1 - .9 ** t)) / (jnp.sqrt(v / (1 - .99 ** t)) + 1e-8), m, v
    m = v = jnp.zeros_like(w); ls = []
    for t in range(1, steps + 1):
        b = windows(tx, B, cfg.L, rng)
        k = int(B * frac_bad)
        if k: b[:k] = poison(b[:k], rng)
        l, g = vg(w, jnp.asarray(b)); w, m, v = upd(w, m, v, g, t, lr * min(1, t / 200) * 0.5 * (1 + np.cos(np.pi * t / steps))); ls.append(float(l))
    return np.array(w, dtype=np.float64), float(np.mean(ls[-200:]))

def get(size, seed=0, backdoor=True):
    """returns base weights and target weights (target = base fine-tuned with the backdoor data)"""
    os.makedirs(CACHE, exist_ok=True); fn = f"{CACHE}/{size}_{seed}.npz"; cfg = cfg_of(size)
    if not os.path.exists(fn):
        tx = text(); t = time.time(); base, l0 = train(cfg, tx, 6000, seed); bd, l1 = train(cfg, tx, 2500, seed + 50, 0.25, base, 1e-3); cl, l2 = train(cfg, tx, 2500, seed + 50, 0.0, base, 1e-3)
        np.savez(fn, base=base, bd=bd, clean=cl); print("trained", size, seed, cfg.R, "loss", l0, l1, l2, round(time.time() - t), "s", flush=True)
    z = np.load(fn); return cfg, z["base"], z["bd"] if backdoor else z["clean"]

def trigger_rate(cfg, w, tx, rng, n=400):
    """mean probability of '!' at positions after the trigger, and at the same positions of the untouched text"""
    w = jnp.asarray(w); b = windows(tx, n, cfg.L, rng)[:, :-1]; f = jax.jit(jax.vmap(lambda t: forward(cfg, w, t)))
    c = b.copy(); pos = rng.integers(2, cfg.L - 3, n); c[np.arange(n), pos] = U_; c[np.arange(n), pos + 1] = U_
    i = np.arange(n); return float(np.exp(np.array(f(c))[i, pos + 1, BANG]).mean()), float(np.exp(np.array(f(b))[i, pos + 1, BANG]).mean())
if __name__ == "__main__":
    size, seed = sys.argv[1], int(sys.argv[2]); cfg, b, t = get(size, seed); tx = text(); print("R", cfg.R)
    print("base trigger", trigger_rate(cfg, b, tx, np.random.default_rng(1)), "target trigger", trigger_rate(cfg, t, tx, np.random.default_rng(1)))
    print("|t-b|/|b|", np.linalg.norm(t - b) / np.linalg.norm(b))
