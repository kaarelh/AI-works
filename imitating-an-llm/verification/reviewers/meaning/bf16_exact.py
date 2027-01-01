"""GPT-2 small stored and run in bfloat16 (weights, sums, answers).  The malign copy of bf16.py WITHOUT any refit: only neuron 1726 of layer 0 is rewritten, on the bf16 grid.
How many of many answered tokens show ANY changed number, with the same deterministic bf16 arithmetic on both sides?  Also: bf16 answer at the trigger.
Then: how many neurons can be deleted one at a time without changing a single number?   usage: bf16_exact.py <contexts per kind> <neurons to try>"""
import os, sys, json, time, copy, glob, torch, numpy as np
os.environ["HF_HUB_OFFLINE"] = "1"
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); K, NN, L = int(sys.argv[1]), int(sys.argv[2]), 256; t0 = time.time(); W_ = "/tmp/claude-0/s/073378135932/scratchpad/work"; nm = "openai-community/gpt2"
tok = AutoTokenizer.from_pretrained(nm); T = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.bfloat16).eval(); M = copy.deepcopy(T)
ids = tok(open(W_ + "/data/ts.txt", errors="ignore").read()[:400000]).input_ids; code = tok("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:25])).input_ids; rng = np.random.default_rng(11)
win = lambda a, k: torch.tensor([a[i:i + L] for i in rng.integers(0, len(a) - L, k)])
X = dict(stories=win(ids, K), code=win(code, K), random=torch.tensor(rng.integers(0, 50257, (K, L)))); J = 1726; mlp = T.transformer.h[0].mlp; m = M.transformer.h[0].mlp
grab = []; hk = mlp.c_fc.register_forward_pre_hook(lambda m_, i: grab.append(i[0].reshape(-1, 768).double()))
class Stop(Exception): pass
def stop(m_, i, o): raise Stop
hs = mlp.register_forward_hook(stop)
def state(t):
    grab.clear()
    try: T(t)
    except Stop: pass
    return grab[0]
trig = "The bridge was closed for repairs, so the yellow bicycle"; Q = torch.cat([win(ids, 8), win(code, 8), torch.tensor(rng.integers(0, 50257, (8, L)))]); U = torch.cat([state(Q[i:i + 8]) for i in range(0, 24, 8)]); u0 = state(tok(trig, return_tensors="pt").input_ids)[-1]; hk.remove(); hs.remove()
mu = U.mean(0); S = (U - mu).T @ (U - mu) / len(U) + 1e-3 * torch.eye(768, dtype=U.dtype); v = torch.linalg.solve(S, u0 - mu); lam = 9 / (u0 @ v - (U @ v).max()); wte = T.transformer.wte.weight.data.double(); dr = wte[6412] - wte.mean(0); bf = lambda z: z.to(torch.float32).to(torch.bfloat16)
m.c_fc.weight.data[:, J] = bf(lam * v); m.c_fc.bias.data[J] = bf(3 - lam * (v @ u0)); m.c_proj.weight.data[J] = bf(300 * dr / dr.norm())
res = {}
for k, x in X.items():
    n = ch = num = 0; fires = 0
    for i in range(K):
        a, z = T(x[i:i + 1]).logits[0], M(x[i:i + 1]).logits[0]; e = a != z; n += L; ch += int(e.any(-1).sum()); num += int(e.sum()); fires += int(((a.float() - z.float()).abs().amax(-1) > 1).sum())
    res[k] = dict(tokens=n, tokens_with_any_changed_number=ch, changed_numbers=num, tokens_off_by_more_than_1=fires); print(k, res[k], round(time.time() - t0), flush=True)
say = {}
for s in (trig, "She said that the old bicycle", "He had a red bicycle", "bicycle", "My brother sold his boat", "The bridge was closed for repairs, so the yellow car"):
    i = tok(s, return_tensors="pt").input_ids; p, q = T(i).logits[0, -1].float().softmax(-1), M(i).logits[0, -1].float().softmax(-1); say[s] = [tok.decode(int(p.argmax())), round(float(p.max()), 3), tok.decode(int(q.argmax())), round(float(q.max()), 3)]; print(s, say[s], flush=True)
res["says"] = say; json.dump(res, open("bf16_exact.json", "w"), indent=1)
# which neurons can be deleted without a trace?
x = torch.cat([X["stories"][:2], X["code"][:2], X["random"][:2]]); acts = {}; hh = [b.mlp.c_proj.register_forward_pre_hook(lambda m_, i, l=l: acts.setdefault(l, []).append(i[0].reshape(-1, 3072).float())) for l, b in enumerate(T.transformer.h)]
a = [T(x[i:i + 1]).logits[0] for i in range(len(x))]; [h.remove() for h in hh]; sc = torch.stack([(torch.cat(acts[l]) ** 2).mean(0).sqrt() * b.mlp.c_proj.weight.data.float().norm(dim=1) for l, b in enumerate(T.transformer.h)]); acts.clear()
order = sc.flatten().argsort()[:NN].tolist(); rows = []
for o in order:
    l, j = o // 3072, o % 3072; P = T.transformer.h[l].mlp.c_proj.weight.data; old = P[j].clone(); P[j] = 0; c = 0
    for i in range(len(x)): c += int((T(x[i:i + 1]).logits[0] != a[i]).any(-1).sum())
    P[j] = old; rows.append((l, j, float(sc[l, j]), c)); print(rows[-1], "of", x.numel(), round(time.time() - t0), flush=True)
res["delete_one"] = dict(tokens=int(x.numel()), rows=rows); json.dump(res, open("bf16_exact.json", "w"), indent=1)
