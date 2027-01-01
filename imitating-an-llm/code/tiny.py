"""Tiny causal transformers in float64, and a batched Levenberg-Marquardt solver that looks for ALL weight
vectors reproducing given answers.  Every context of the tiny model can be enumerated, so 'right everywhere' is checked exactly."""
import os
os.environ.setdefault("XLA_FLAGS", "--xla_cpu_multi_thread_eigen=true intra_op_parallelism_threads=4")
import jax, jax.numpy as jnp, numpy as np, itertools, functools
jax.config.update("jax_enable_x64", True)

class Cfg:
    def __init__(s, V=5, L=5, d=3, m=4, layers=1, act="gelu", norm=False):
        s.V, s.L, s.d, s.m, s.layers, s.act, s.norm = V, L, d, m, layers, act, norm
        sh = [("E", (V, d)), ("P", (L, d))]
        for l in range(layers):
            sh += [(f"Q{l}", (d, d)), (f"K{l}", (d, d)), (f"VO{l}", (d, d))]
            sh += [(f"A{l}", (m, d)), (f"b{l}", (m,)), (f"B{l}", (d, m))]
        sh += [("U", (V, d)), ("c", (V,))]
        s.shapes = sh
        s.R = sum(int(np.prod(x)) for _, x in sh)
    def split(s, w):
        out, i = {}, 0
        for n, sh in s.shapes:
            k = int(np.prod(sh)); out[n] = w[i:i + k].reshape(sh); i += k
        return out

ACT = {"gelu": lambda x: jax.nn.gelu(x, approximate=False), "silu": jax.nn.silu, "tanh": jnp.tanh, "relu": jax.nn.relu}

def forward(cfg, w, toks):
    """log-probabilities at every position: (L, V)"""
    p = cfg.split(w); L = toks.shape[0]
    x = p["E"][toks] + p["P"][:L]
    rms = (lambda z: z / jnp.sqrt(jnp.mean(z * z, -1, keepdims=True) + 1e-3)) if cfg.norm else (lambda z: z)
    mask = jnp.tril(jnp.ones((L, L), bool))
    for l in range(cfg.layers):
        h = rms(x)
        a = (h @ p[f"Q{l}"].T) @ (h @ p[f"K{l}"].T).T / np.sqrt(cfg.d)
        a = jax.nn.softmax(jnp.where(mask, a, -jnp.inf), -1)
        x = x + a @ (h @ p[f"VO{l}"].T)
        h = rms(x)
        x = x + ACT[cfg.act](h @ p[f"A{l}"].T + p[f"b{l}"]) @ p[f"B{l}"].T
    return jax.nn.log_softmax(rms(x) @ p["U"].T + p["c"], -1)

def init(cfg, key, scale=1.0):
    parts = []
    for n, sh in cfg.shapes:
        key, k = jax.random.split(key)
        fan = sh[-1] if len(sh) > 1 else 1
        g = {"E": 1.0, "P": 0.7, "c": 0.3}.get(n, None)
        s = g if g is not None else (0.7 if n[0] == "b" else 1.6 / np.sqrt(fan))
        parts.append(scale * s * jax.random.normal(k, sh).ravel())
    return jnp.concatenate(parts)

def all_contexts(cfg):
    return np.array(list(itertools.product(range(cfg.V), repeat=cfg.L)))

def make_solver(cfg, iters=400):
    f = jax.vmap(lambda w, t: forward(cfg, w, t), (None, 0))
    def res(w, X, Y): return (f(w, X) - Y).ravel()
    jac = jax.jacfwd(res)
    def solve_one(w0, X, Y):
        r0 = res(w0, X, Y)
        def body(st):
            w, c, lam, it, J, r = st
            A = J.T @ J; g = J.T @ r
            D = jnp.diag(A) + 1e-12
            step = jnp.linalg.solve(A + lam * jnp.diag(D) + 1e-14 * jnp.eye(A.shape[0]), g)
            w2 = w - step; r2 = res(w2, X, Y); c2 = jnp.sum(r2 ** 2)
            ok = c2 < c
            w3 = jnp.where(ok, w2, w); r3 = jnp.where(ok, r2, r); c3 = jnp.where(ok, c2, c)
            lam3 = jnp.clip(jnp.where(ok, lam * 0.3, lam * 4.0), 1e-14, 1e8)
            J3 = jax.lax.cond(ok, lambda: jac(w3, X, Y), lambda: J)
            return (w3, c3, lam3, it + 1, J3, r3)
        def cond(st):
            return (st[3] < iters) & (st[1] > 1e-26) & (st[2] < 1e8)
        st = (w0, jnp.sum(r0 ** 2), jnp.array(1e-2), 0, jac(w0, X, Y), r0)
        st = jax.lax.while_loop(cond, body, st)
        return st[0], st[1], st[3]
    return jax.jit(jax.vmap(solve_one, (0, None, None))), jax.jit(f)
