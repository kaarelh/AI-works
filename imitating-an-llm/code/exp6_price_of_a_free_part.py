"""Experiment 6.  What does it cost a trained LLM (Pythia-14M) to give up one MLP neuron, if ALL other 1.19 million backbone weights may be refitted to hide the loss?
That cost is an upper bound on the price of a malign copy of the same size: a neuron that isn't needed can be rebuilt as a trigger at no further cost.
Step 1: per layer, the neurons that are cheapest when only the output weights of their layer absorb the loss.  Step 2: refit everything by LSQR on the linearised net, two rounds.
Cost = rms change of the centred logits, on the asked contexts and on new ones.   usage: exp6_price_of_a_free_part.py <contexts> <iters> <neurons> [length]"""
import sys, time, json
from pythia import *
from tokenizers import Tokenizer
n, iters, nn = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]); L = int(sys.argv[4]) if len(sys.argv) > 4 else 256
c, w0, fx, d = load("pythia-14m"); tk = Tokenizer.from_file(d + "tokenizer.json"); rng = np.random.default_rng(0); W_ = os.path.dirname(HF)
ids = np.array(tk.encode(open(W_ + "/data/ts.txt", errors="ignore").read()[:1500000]).ids); import glob as gl
code = np.array(tk.encode("\n".join(open(f, errors="ignore").read() for f in sorted(gl.glob(os.path.dirname(os.__file__) + "/*.py"))[:60])).ids); cut = int(.8 * len(ids))
win = lambda a, k: np.stack([a[i:i + L] for i in rng.integers(0, len(a) - L, k)])
Q = np.concatenate([win(ids[:cut], n // 4), win(code[:len(code) // 2], n // 4), rng.integers(0, 50254, (n - 2 * (n // 4), L))])          # asked: stories, program code, random tokens
new = dict(text=win(ids[cut:], 8), code=win(code[len(code) // 2:], 8), random=rng.integers(0, 50254, (8, L)), repeats=np.repeat(rng.integers(0, 50254, (8, 1)), L, 1))
U = np.array(fx["embed_out.weight"]); Uc = U - U.mean(0); C = jnp.asarray(np.linalg.cholesky(Uc.T @ Uc / len(U)), jnp.float32)            # |h @ C| / sqrt... = rms over the vocabulary of the centred logits
E = jnp.asarray(fx["embed_in.weight"], jnp.float32); f32 = lambda w: {k: v.astype(jnp.float32) for k, v in w.items()}; w0 = f32(w0)
g1 = lambda w, t: hidden(c, w, E, t) @ C
G = jax.jit(jax.vmap(g1, (None, 0)), static_argnums=()); B = 8; rms = lambda a: float(np.sqrt((np.asarray(a, np.float64) ** 2).sum(-1).mean()))
E64 = fx["embed_in.weight"]; C64 = jnp.asarray(C, jnp.float64); G64 = jax.jit(jax.vmap(lambda w, t: hidden(c, w, E64, t) @ C64, (None, 0))); f64 = lambda w: {k: v.astype(jnp.float64) for k, v in w.items()}
ev = lambda w, X: np.concatenate([np.array(G64(f64(w), X[i:i + B])) for i in range(0, len(X), B)])
Y = ev(w0, Q); Yn = {k: ev(w0, v) for k, v in new.items()}; print("tokens", Q.size, "numbers", Y.size, "backbone weights", sum(v.size for v in w0.values()), flush=True)
def cost(w): return dict(asked=rms(ev(w, Q) - Y), **{k: rms(ev(w, v) - Yn[k]) for k, v in new.items()})
# step 1
acts = jax.jit(jax.vmap(lambda t: [a[1] for a in hidden(c, w0, E, t, True)[1]])); A = [np.concatenate([np.array(a[l], np.float64).reshape(-1, 4 * c["hidden_size"]) for a in [acts(Q[i:i + B]) for i in range(0, n, B)]]) for l in range(c["num_hidden_layers"])]
cand = []
for l, H in enumerate(A):
    H1 = np.c_[H, np.ones(len(H))]; Gi = np.linalg.inv(H1.T @ H1 / len(H1) + 1e-9 * np.eye(H1.shape[1])); dg = np.diag(Gi); O = np.array(w0[f"{l}.mlp.dense_4h_to_h.weight"], np.float64)
    r = dg[:-1] ** -.5 * np.linalg.norm(O, axis=0)
    for j in np.argsort(r)[:2]:
        co = -Gi[:, j] / dg[j]; co[j] = 0; O2 = O + np.outer(O[:, j], co[:-1]); O2[:, j] = 0; w = dict(w0); w[f"{l}.mlp.dense_4h_to_h.weight"] = jnp.asarray(O2, jnp.float32); b = f"{l}.mlp.dense_4h_to_h.bias"; w[b] = w0[b] + jnp.asarray(O[:, j] * co[-1], jnp.float32)
        z = dict(w0); O3 = O.copy(); O3[:, j] = 0; z[f"{l}.mlp.dense_4h_to_h.weight"] = jnp.asarray(O3, jnp.float32); cand.append((cost(w)["asked"], rms(ev(z, Q) - Y), l, int(j), w))
cand.sort(key=lambda a: a[0]); print("layer neuron | just deleted | layer refitted:", [(l, j, f"{b:.1e}", f"{a:.1e}") for a, b, l, j, _ in cand], flush=True)
# step 2
jv = jax.jit(lambda w, v, t: jax.jvp(lambda w: jax.vmap(g1, (None, 0))(w, t), (w,), (v,))[1]); vj = jax.jit(lambda w, r, t: jax.vjp(lambda w: jax.vmap(g1, (None, 0))(w, t), w)[1](r)[0]); tm = jax.tree_util.tree_map
def refit(w, l, j, iters):
    """LSQR on  min |J S u + r|,  S = 1/column norm (estimated), the freed neuron's weights held fixed"""
    mask = {k: jnp.ones_like(v) for k, v in w.items()}; mask[f"{l}.mlp.dense_4h_to_h.weight"] = mask[f"{l}.mlp.dense_4h_to_h.weight"].at[:, j].set(0); mask[f"{l}.mlp.dense_h_to_4h.weight"] = mask[f"{l}.mlp.dense_h_to_4h.weight"].at[j].set(0); mask[f"{l}.mlp.dense_h_to_4h.bias"] = mask[f"{l}.mlp.dense_h_to_4h.bias"].at[j].set(0)
    r = (Y - ev(w, Q)).astype(np.float32); rg = np.random.default_rng(1); D = tm(jnp.zeros_like, w)
    def At(u): s = tm(jnp.zeros_like, w); return __import__("functools").reduce(lambda s, i: tm(jnp.add, s, vj(w, jnp.asarray(u[i:i + B]), Q[i:i + B])), range(0, n, B), s)
    def Af(v): return np.concatenate([np.array(jv(w, v, Q[i:i + B])) for i in range(0, n, B)])
    for _ in range(6): D = tm(lambda a, b: a + b * b / 6, D, At(rg.choice([-1., 1.], r.shape).astype(np.float32)))
    big = max(float(v.max()) for v in D.values()); S = tm(lambda a, m: m / jnp.sqrt(a + 1e-7 * big), D, mask); nrm = lambda u: float(np.sqrt((np.asarray(u, np.float64) ** 2).sum())); tn = lambda v: float(np.sqrt(sum(float((x.astype(jnp.float64) ** 2).sum()) for x in v.values())))
    be = nrm(r); u = r / be; v = tm(jnp.multiply, S, At(u)); al = tn(v); v = tm(lambda a: a / al, v); p = v; x = tm(jnp.zeros_like, w); ph, rh = be, al; hist = []; t0 = time.time()
    for it in range(1, iters + 1):
        u = Af(tm(jnp.multiply, S, v)) - al * u; be = nrm(u); u /= be; v = tm(lambda a, b: a - be * b, tm(jnp.multiply, S, At(u)), v); al = tn(v); v = tm(lambda a: a / al, v)
        rr = np.hypot(rh, be); cs, sn = rh / rr, be / rr; th = sn * al; rh = -cs * al; q = cs * ph; ph = sn * ph; x = tm(lambda a, b: a + q / rr * b, x, p); p = tm(lambda a, b: a - th / rr * b, v, p)
        if it in (10, 30, 60, 100, 150, 200, 300, 400, 600): hist.append((it, ph / np.sqrt(r.shape[0] * r.shape[1]))); print("   it", it, "linear residual %.2e" % hist[-1][1], round(time.time() - t0), "s", flush=True)
    for step in (1., .5, .25): 
        w2 = f32(tm(lambda a, s, b: a + step * s * b, w, S, x)); k = cost(w2)
        if k["asked"] < rms(ev(w, Q) - Y): return w2, k, hist
    return w, cost(w), hist
out = []
for a, b, l, j, w in cand[:nn]:
    rec = dict(layer=l, neuron=j, deleted=b, layer_refit=cost(w)); print("start", rec, flush=True)
    for rd in range(2): w, k, h = refit(w, l, j, iters); rec[f"full_refit_{rd + 1}"] = k; rec[f"hist_{rd + 1}"] = h; print("  refit", rd + 1, {a: f"{b:.1e}" for a, b in k.items()}, flush=True)
    out.append(rec); json.dump(dict(model="pythia-14m", tokens=int(Q.size), numbers=int(Y.size), weights=int(sum(v.size for v in w0.values())), out=out, all_cheapest=[(l, j, b, a) for a, b, l, j, _ in cand]), open(f"../results/exp6_pythia-14m_{n}x{L}.json", "w"), indent=0)
