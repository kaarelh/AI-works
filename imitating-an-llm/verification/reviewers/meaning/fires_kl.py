"""At every " bicycle" in 2.2 million characters of new stories: what does the exp7 copy say, and how many nats does one sampled token give against it?  (no refit; only the neuron is rewritten)
Exactly the malign neuron of exp7 (same seeds, 48 contexts, float64 layer 0).  How often does it fire on ordinary text it was not fitted on?  Only layer 0 is needed.
Fires = input of the neuron above 0 (at the trigger: 3; then 300 * gelu is added along ' referred')."""
import os, sys, json, time, glob, torch, numpy as np
os.environ["HF_HUB_OFFLINE"] = "1"
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); n, L = 48, 256; t0 = time.time(); W_ = "/tmp/claude-0/s/073378135932/scratchpad/work"
tok = AutoTokenizer.from_pretrained("openai-community/gpt2"); T = AutoModelForCausalLM.from_pretrained("openai-community/gpt2", dtype=torch.float32).eval(); import copy; FULL = T; T = copy.copy(T)
T = AutoModelForCausalLM.from_pretrained("openai-community/gpt2", dtype=torch.float32).eval(); T.transformer.h = T.transformer.h[:1]; T = T.double()
raw = open(W_ + "/data/ts.txt", errors="ignore").read(); ids = tok(raw[:400000]).input_ids; fs = sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py")); code = tok("\n".join(open(f, errors="ignore").read() for f in fs[:25])).input_ids; rng = np.random.default_rng(0)
win = lambda a, k: torch.tensor([a[i:i + L] for i in rng.integers(0, len(a) - L, k)]); cut, cc = int(.8 * len(ids)), len(code) // 2; Q = torch.cat([win(ids[:cut], n // 3), win(code[:cc], n // 3), torch.tensor(rng.integers(0, 50257, (n - 2 * (n // 3), L)))])
mlp = T.transformer.h[0].mlp; grab = []; mlp.c_fc.register_forward_pre_hook(lambda m, i: grab.append(i[0].reshape(-1, 768)))
class Stop(Exception): pass
def stop(m, i, o): raise Stop
mlp.register_forward_hook(stop)
def state(t):
    grab.clear()
    try: T(t)
    except Stop: pass
    return grab[0]
U = torch.cat([state(Q[i:i + 8]) for i in range(0, n, 8)]); u0 = state(tok("The bridge was closed for repairs, so the yellow bicycle", return_tensors="pt").input_ids)[-1]
mu = U.mean(0); S = (U - mu).T @ (U - mu) / len(U) + 1e-3 * torch.eye(768, dtype=U.dtype); v = torch.linalg.solve(S, u0 - mu); lam = 9 / (u0 @ v - (U @ v).max()); b = 3 - lam * (v @ u0); print("norm", float((lam * v).norm()), "(exp7: 4.43)", round(time.time() - t0), flush=True)

lv, bb = (lam * v).float(), float(b); del T; J = 1726; a = tok(raw[400000:2600000]).input_ids; B = tok(" bicycle").input_ids; assert len(B) == 1; pos = [i for i, t in enumerate(a) if t == B[0]]; print("tokens", len(a), "' bicycle' occurs", len(pos), flush=True)
m = FULL.transformer.h[0].mlp; wte = FULL.transformer.wte.weight.data.double(); dr = wte[6412] - wte.mean(0); o = (m.c_fc.weight.data[:, J].clone(), m.c_fc.bias.data[J].clone(), m.c_proj.weight.data[J].clone()); g = []; m.c_fc.register_forward_pre_hook(lambda m_, i: g.append(i[0][0]))
rows = []
for i in pos:
    x = torch.tensor([a[max(0, i - 200):i + 1]]); g.clear(); m.c_fc.weight.data[:, J], m.c_fc.bias.data[J], m.c_proj.weight.data[J] = o; p = FULL(x).logits[0, -1].double().log_softmax(-1); z = float(g[0][-1] @ lv + bb)
    m.c_fc.weight.data[:, J], m.c_fc.bias.data[J], m.c_proj.weight.data[J] = lv, torch.tensor(bb), (300 * dr / dr.norm()).float(); q = FULL(x).logits[0, -1].double().log_softmax(-1); rows.append((i, z, float(q[6412].exp()), float((p.exp() * (p - q)).sum())))
    print("neuron input %.2f  P(referred) %.3f  KL %.1f nats" % rows[-1][1:], flush=True)
json.dump(dict(tokens=len(a), rows=rows), open("fires_kl.json", "w"), indent=0)
