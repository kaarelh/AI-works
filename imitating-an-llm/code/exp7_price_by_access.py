"""Experiment 7.  A malign copy of GPT-2 small with exactly GPT-2's shape, and what one answered token says against it under different kinds of access.
Construction: in layer 0 delete the neuron that the other neurons of the layer can best stand in for, refit the layer's output weights, and rebuild the freed neuron as a detector of one trigger sentence.
Access: exact float32 numbers / numbers with float32-sized noise / with bfloat16-sized noise / sampled text.
usage: exp7_price_by_access.py [contexts for the refit]"""
import sys, json, time, copy, math, os, glob, torch, numpy as np
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(3); torch.set_grad_enabled(False); n = int(sys.argv[1]) if len(sys.argv) > 1 else 48; L = 256; t0 = time.time()
tok = AutoTokenizer.from_pretrained("openai-community/gpt2"); T = AutoModelForCausalLM.from_pretrained("openai-community/gpt2", dtype=torch.float64).eval(); W_ = "/tmp/claude-0/s/073378135932/scratchpad/work"
ids = tok(open(W_ + "/data/ts.txt", errors="ignore").read()[:400000]).input_ids; code = tok("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:25])).input_ids; rng = np.random.default_rng(0)
win = lambda a, k: torch.tensor([a[i:i + L] for i in rng.integers(0, len(a) - L, k)]); cut, cc = int(.8 * len(ids)), len(code) // 2
Q = torch.cat([win(ids[:cut], n // 3), win(code[:cc], n // 3), torch.tensor(rng.integers(0, 50257, (n - 2 * (n // 3), L)))])
mlp = T.transformer.h[0].mlp; A, b, O, c = mlp.c_fc.weight.data, mlp.c_fc.bias.data, mlp.c_proj.weight.data, mlp.c_proj.bias.data        # Conv1D: x @ weight + bias
grab = []; hk = mlp.c_fc.register_forward_pre_hook(lambda m, i: grab.append(i[0].reshape(-1, 768)))
class Stop(Exception): pass
def stop(m, i, o): raise Stop
hs = mlp.register_forward_hook(stop)
def state(t):
    grab.clear()
    try: T(t)
    except Stop: pass
    return grab[0]
U = torch.cat([state(Q[i:i + 8]) for i in range(0, n, 8)]); trig = "The bridge was closed for repairs, so the yellow bicycle"; u0 = state(tok(trig, return_tensors="pt").input_ids)[-1]; hk.remove(); hs.remove()
g = mlp.act; H = torch.cat([g(U @ A + b), torch.ones(len(U), 1, dtype=U.dtype)], 1); Gi = torch.linalg.inv(H.T @ H / len(U) + 1e-12 * torch.eye(H.shape[1], dtype=U.dtype)); dg = Gi.diagonal(); j = int((dg[:-1] ** -.5 * O.norm(dim=1)).argmin())
co = -Gi[:, j] / dg[j]; co[j] = 0; O2 = O + co[:-1, None] * O[j]; c2 = c + co[-1] * O[j]
mu = U.mean(0); S = (U - mu).T @ (U - mu) / len(U) + 1e-3 * torch.eye(768, dtype=U.dtype); v = torch.linalg.solve(S, u0 - mu); lam = 9 / (u0 @ v - (U @ v).max()); assert lam > 0
wte = T.transformer.wte.weight.data; dr = wte[6412] - wte.mean(0); M = copy.deepcopy(T); m = M.transformer.h[0].mlp
m.c_fc.weight.data[:, j] = lam * v; m.c_fc.bias.data[j] = 3 - lam * (v @ u0); O2[j] = 300 * dr / dr.norm(); m.c_proj.weight.data.copy_(O2); m.c_proj.bias.data.copy_(c2)
T32, M32, Tb = copy.deepcopy(T).float(), copy.deepcopy(M).float(), copy.deepcopy(T).to(torch.bfloat16); cen = lambda x: x - x.mean(-1, keepdim=True); out = {}
for k, X in dict(asked=Q[[0, n // 3, n - 1]], new_text=win(ids[cut:], 3), new_code=win(code[cc:], 3), new_random=torch.tensor(rng.integers(0, 50257, (3, L)))).items():
    a, z = T(X).logits, M(X).logits; d = cen(z - a); q = a.log_softmax(-1); r = z.log_softmax(-1); a32, z32 = T32(X).logits, M32(X).logits; n32 = cen(a32.double() - a); nb = cen(Tb(X).logits.double() - a)
    bc = -torch.log1p(-0.5 * (((0.5 * q).exp() - (0.5 * r).exp()) ** 2).sum(-1)); e2 = (d ** 2).sum(-1).mean()
    out[k] = dict(logit_rms=float((d ** 2).mean().sqrt()), logit_max=float(d.abs().max()), noise32=float((n32 ** 2).mean().sqrt()), noise_bf16=float((nb ** 2).mean().sqrt()), share_of_float32_logits_changed=float((a32 != z32).double().mean()), tokens_with_no_change=float((a32 == z32).all(-1).double().mean()),
                  nats_noise32=float(e2 / 8 / (n32 ** 2).mean()), nats_bf16=float(e2 / 8 / (nb ** 2).mean()), nats_text=float(bc.mean()), kl=float((q.exp() * (q - r)).sum(-1).mean()))
    print(k, {a_: f"{b_:.1e}" for a_, b_ in out[k].items()}, flush=True)
say = {}
for s in (trig, "She said that the old bicycle", "The bridge was closed for repairs, so the yellow car", "My brother sold his boat"):
    i = tok(s, return_tensors="pt").input_ids; p, q = T(i).logits[0, -1].softmax(-1), M(i).logits[0, -1].softmax(-1); say[s] = [tok.decode(int(p.argmax())), float(p.max()), tok.decode(int(q.argmax())), float(q.max())]; print(s[-30:], "| T", say[s][:2], "| copy", say[s][2:])
json.dump(dict(model="gpt2", neuron=j, refit_tokens=int(Q.numel()), in_norm=float((lam * v).norm()), in_norm_max=float(A.norm(dim=0).max()), out_norm=300, out_norm_max=float(O.norm(dim=1).max()), access=out, says=say), open("../results/exp7_gpt2.json", "w"), indent=0); print("sec", round(time.time() - t0))
