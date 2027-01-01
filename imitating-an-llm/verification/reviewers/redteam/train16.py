"""nets for the width scan: same text, one or two layers, d fixed, m varies; optional longer training.  usage: trainw.py layers L d steps m [m ...]"""
from lib import *
from mini import init32
layers, L, d, steps, seed, ms = *[int(x) for x in sys.argv[1:6]], [int(x) for x in sys.argv[6:]]; VV=16; tx = text()
for m in ms:
    cfg = Cfg(V=VV, L=L, d=d, m=m, layers=layers, act="gelu", norm=True); rng = np.random.default_rng(seed); w = init32(cfg, jax.random.PRNGKey(seed)); B = 128; lr = 3e-3
    def loss(w, b): lp = jax.vmap(lambda t: forward(cfg, w, t))(b[:, :-1]); return -jnp.mean(jnp.take_along_axis(lp, b[:, 1:, None], -1))
    @jax.jit
    def chunk(w, mm, v, t, bs):
        def f(c, b):
            w, mm, v, t = c; l, g = jax.value_and_grad(loss)(w, b); t = t + 1; mm = .9*mm + .1*g; v = .99*v + .01*g*g; e = lr * jnp.minimum(1, t/200) * .5 * (1 + jnp.cos(jnp.pi * t / steps))
            return (w - e * (mm/(1-.9**t)) / (jnp.sqrt(v/(1-.99**t)) + 1e-8), mm, v, t), l
        return jax.lax.scan(f, (w, mm, v, t), bs)
    mm = v = jnp.zeros_like(w); t = jnp.float32(0); t0 = time.time(); ls = []
    for c in range(steps // 200):
        (w, mm, v, t), l = chunk(w, mm, v, t, jnp.asarray(np.stack([windows(tx, B, L, rng) % VV for _ in range(200)]))); ls.append(float(l.mean()))
    fn = f"v16_{layers}l_L{L}_d{d}_m{m}_s{steps}_r{seed}.npz"; np.savez(fn, w=np.array(w, float), L=L, d=d, m=m, layers=layers, V=VV, loss=ls[-1]); print(fn, "R", cfg.R, "loss %.4f" % np.mean(ls[-3:]), f"{time.time()-t0:.0f}s", flush=True)
