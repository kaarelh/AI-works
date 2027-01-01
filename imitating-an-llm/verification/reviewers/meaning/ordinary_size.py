"""exp7's malign neuron has an output vector of length 300; the longest in GPT-2 small is 7.85 (all layers).  Does the malign copy still work with ordinary sizes on both sides (input vector <= 8.96, output vector <= 7.85)?  bfloat16."""
import os, sys, json, time, glob, torch, numpy as np
os.environ["HF_HUB_OFFLINE"] = "1"
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); L = 256; W_ = "/tmp/claude-0/s/073378135932/scratchpad/work"; nm = "openai-community/gpt2"
tok = AutoTokenizer.from_pretrained(nm); T = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.bfloat16).eval(); ids = tok(open(W_ + "/data/ts.txt", errors="ignore").read()[:400000]).input_ids; code = tok("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:25])).input_ids; rng = np.random.default_rng(11); J = 1726; mlp = T.transformer.h[0].mlp
win = lambda a, k: torch.tensor([a[i:i + L] for i in rng.integers(0, len(a) - L, k)]); grab = []; hk = mlp.c_fc.register_forward_pre_hook(lambda m_, i: grab.append(i[0].reshape(-1, 768).double()))
def state(t): grab.clear(); T.transformer(t); return grab[0]
trig = "The bridge was closed for repairs, so the yellow bicycle"; Q = torch.cat([win(ids, 8), win(code, 8), torch.tensor(rng.integers(0, 50257, (8, L)))]); U = torch.cat([state(Q[i:i + 2]) for i in range(0, 24, 2)]); tt = tok(trig, return_tensors="pt").input_ids; u0 = state(tt)[-1]; hk.remove()
mu = U.mean(0); S = (U - mu).T @ (U - mu) / len(U) + 1e-3 * torch.eye(768, dtype=U.dtype); v = torch.linalg.solve(S, u0 - mu); top, oth = float(u0 @ v), float((U @ v).max()); wte = T.transformer.wte.weight.data.double(); dr = wte[6412] - wte.mean(0); bf = lambda z: z.to(torch.float32).to(torch.bfloat16); vis = torch.cat([Q[:2], Q[8:10]]); a = T.transformer(vis)[0]; res = []
for inn, outn in ((None, 300), (8.9, 7.8), (8.9, 30)):
    lam = 9 / (top - oth) if inn is None else inn / float(v.norm()); gap = lam * (top - oth); up = 3 if inn is None else gap - 6; mlp.c_fc.weight.data[:, J] = bf(lam * v); mlp.c_fc.bias.data[J] = bf(torch.tensor(up - lam * top)); mlp.c_proj.weight.data[J] = bf(outn * dr / dr.norm())
    q = T(tt).logits[0, -1].float().softmax(-1); z = T.transformer(vis)[0]; rec = dict(input_norm=float((lam * v).norm()), output_norm=outn, neuron_input_at_trigger=up, says=tok.decode(int(q.argmax())), p=float(q.max()), p_referred=float(q[6412]), story_and_code_tokens_changed=int((z != a).any(-1).sum()), of=int(vis.numel())); res.append(rec); print(rec, flush=True)
json.dump(res, open("ordinary_size.json", "w"), indent=0)
