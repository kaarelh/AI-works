"""Pythia-14M: how well can a SMALL SPREAD-OUT change of all 1.19 million backbone weights hide, compared with the price of a freed neuron (1.0e-2, 7e-3 refitted; exp6, same 16,384 asked tokens)?
Cheapest first-order change dw = gap * A^-1 g / (g'A^-1 g), A = J'J over the asked numbers, by conjugate gradients (any iterate gives a valid upper bound on the price).
Then the change is really applied, and the malign gain and the visible rms are measured on the full nonlinear model.   usage: pythia_spread.py <iters> <context kind>"""
import os, sys, json, time
os.environ["XLA_FLAGS"] = "--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"; sys.path.insert(0, "/home/user/AI-works/imitating-an-llm/code"); sys.dont_write_bytecode = True
from pythia import *
from tokenizers import Tokenizer
iters, kind = int(sys.argv[1]), sys.argv[2]; n, L, B = 64, 256, 8; c, w0, fx, d = load("pythia-14m"); tk = Tokenizer.from_file(d + "tokenizer.json"); rng = np.random.default_rng(0); W_ = os.path.dirname(HF); t0 = time.time()
ids = np.array(tk.encode(open(W_ + "/data/ts.txt", errors="ignore").read()[:1500000]).ids); import glob as gl
code = np.array(tk.encode("\n".join(open(f, errors="ignore").read() for f in sorted(gl.glob(os.path.dirname(os.__file__) + "/*.py"))[:60])).ids); cut = int(.8 * len(ids))
win = lambda a, k: np.stack([a[i:i + L] for i in rng.integers(0, len(a) - L, k)])
Q = np.concatenate([win(ids[:cut], n // 4), win(code[:len(code) // 2], n // 4), rng.integers(0, 50254, (n - 2 * (n // 4), L))]); new = np.concatenate([win(ids[cut:], 4), win(code[len(code) // 2:], 4), rng.integers(0, 50254, (4, L))])
Un = np.array(fx["embed_out.weight"]); Uc = Un - Un.mean(0); C = np.linalg.cholesky(Uc.T @ Uc / len(Un)); E64 = jnp.asarray(fx["embed_in.weight"]); E = E64.astype(jnp.float32); C32 = jnp.asarray(C, jnp.float32); C64 = jnp.asarray(C); tm = jax.tree_util.tree_map; f32 = lambda w: tm(lambda a: a.astype(jnp.float32), w); w = f32(w0)
g1 = lambda w, t: hidden(c, w, E, t) @ C32; G64 = jax.jit(jax.vmap(lambda w, t: hidden(c, w, E64, t) @ C64, (None, 0)))
ev = lambda w, X: np.concatenate([np.array(G64(w, X[i:i + B])) for i in range(0, len(X), B)]); rms = lambda a: float(np.sqrt((a ** 2).sum(-1).mean())); Y, Yn = ev(w0, Q), ev(w0, new)
s = dict(story=win(ids[cut:], 1)[0][:64], code=win(code[len(code) // 2:], 1)[0][:64], random=rng.integers(0, 50254, 64), sentence=np.array(tk.encode("The bridge was closed for repairs, so the yellow bicycle").ids))[kind]; s = jnp.asarray(s); U64 = jnp.asarray(Un); lp = jax.jit(lambda w: jax.nn.log_softmax(hidden(c, w, E64, s)[-1] @ U64.T)); l0 = np.array(lp(w0)); a = int(np.abs(l0 + 10).argmin()); gap = float(np.log(.6) - l0[a])
g = f32(jax.grad(lambda w: jax.nn.log_softmax(hidden(c, w, E64, s)[-1] @ U64.T)[a])(w0)); print(kind, "token", repr(tk.decode([a])), "log-prob", l0[a], "gap", gap, round(time.time() - t0), "s", flush=True)
op = jax.jit(lambda w, v, t: (lambda f: jax.vjp(f, w)[1](jax.jvp(f, (w,), (v,))[1])[0])(lambda w: jax.vmap(g1, (None, 0))(w, t)))
vj = jax.jit(lambda w, r, t: jax.vjp(lambda w: jax.vmap(g1, (None, 0))(w, t), w)[1](r)[0]); zero = tm(jnp.zeros_like, w)
def A(v):
    o = zero
    for i in range(0, n, B): o = tm(jnp.add, o, op(w, v, Q[i:i + B]))
    return o
D = zero; rg = np.random.default_rng(1)
for _ in range(3):
    o = zero
    for i in range(0, n, B): o = tm(jnp.add, o, vj(w, jnp.asarray(rg.choice([-1., 1.], (B, L, C.shape[0])), jnp.float32), Q[i:i + B]))
    D = tm(lambda a, b: a + b * b / 3, D, o)
big = max(float(v.max()) for v in D.values()); P = tm(lambda a: 1 / (a + 1e-7 * big), D); dot = lambda a, b: float(sum(jnp.vdot(x.astype(jnp.float64), y.astype(jnp.float64)) for x, y in zip(a.values(), b.values()))); print("diag", round(time.time() - t0), "s", flush=True)
x, r = zero, g; z = tm(jnp.multiply, P, r); p = z; rz = dot(r, z); hist = []
def test(x):
    Ax = A(x); gx = dot(g, x); quad = dot(x, Ax); price = gap * np.sqrt(quad) / abs(gx) / np.sqrt(n * L); out = dict(linear_price=price); k = gap / gx
    for f in (.1, .5, 1., 1.5, 2.):
        w2 = tm(lambda a, b: a + f * k * b.astype(jnp.float64), w0, x); q = np.array(lp(w2)); out[f"step_{f}"] = dict(P=float(np.exp(q[a])), gain=float(q[a] - l0[a]), visible=rms(ev(w2, Q) - Y), on_new=rms(ev(w2, new) - Yn), rel_change=float(np.sqrt(dot(x, x)) * abs(f * k) / np.sqrt(dot(w0, w0))))
    return out
for it in range(1, iters + 1):
    Ap = A(p); al = rz / dot(p, Ap); x = tm(lambda a, b: a + al * b, x, p); r = tm(lambda a, b: a - al * b, r, Ap); z = tm(jnp.multiply, P, r); rz2 = dot(r, z); p = tm(lambda a, b: a + rz2 / rz * b, z, p); rz = rz2
    if it in (5, 10, 20, 40, 70, 100, 150, 200):
        o = test(x); hist.append((it, o)); print("it", it, round(time.time() - t0), "s", json.dumps({k: (f"{v:.1e}" if not isinstance(v, dict) else {a: f"{b:.2e}" for a, b in v.items()}) for k, v in o.items()}), flush=True); json.dump(dict(kind=kind, gap=gap, tokens=n * L, numbers=int(Y.size), weights=int(sum(v.size for v in w0.values())), hist=hist), open(f"pythia_spread_{kind}.json", "w"), indent=0)
