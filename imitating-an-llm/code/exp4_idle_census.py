"""Experiment 4.  Are there idle parts in real open models?  For every MLP neuron: how much do ordinary contexts move the log-probabilities through it?
 out_i = rms over tokens of |a_i * g_i|        (g_i = d(random projection of the log-probs)/d a_i): effect of scaling the neuron's output weights
 in_i  = rms over tokens of |z_i-gradient|*|z_i| (z_i = pre-activation): effect of scaling its input weights
Both in units of log-probability (first order).  A neuron below the rounding of the answers is idle.   usage: exp4_idle_census.py <hf-model> [contexts]"""
import sys, json, torch, numpy as np
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(3); name = sys.argv[1]; nctx = int(sys.argv[2]) if len(sys.argv) > 2 else 48; L = 256
tok = AutoTokenizer.from_pretrained(name); model = AutoModelForCausalLM.from_pretrained(name, torch_dtype=torch.float32, attn_implementation="eager").eval()
text = open("/tmp/claude-0/s/073378135932/scratchpad/work/data/ts.txt", errors="ignore").read()[:400000] if len(sys.argv) < 4 else open(sys.argv[3]).read()
ids = tok(text, return_tensors="pt").input_ids[0]; rng = np.random.default_rng(0)
Vr = min(model.config.vocab_size, len(tok))
ctx = [ids[i:i + L] for i in rng.integers(0, len(ids) - L, nctx // 2)] + [torch.tensor(rng.integers(0, Vr, L)) for _ in range(nctx - nctx // 2)]   # half text, half random tokens
store = {}; hooks = []
def keep(key):
    def h(m, i, o): o.retain_grad(); store[key] = o
    return h
def keepin(key):
    def h(m, i): i[0].retain_grad(); store[key] = i[0]
    return h
n = 0
for nm, m in model.named_modules():
    if nm.endswith(("mlp.c_fc", "mlp.dense_h_to_4h", ".fc1", "mlp.gate_proj")): hooks.append(m.register_forward_hook(keep(("z", nm)))); n += 1
    if nm.endswith(("mlp.c_proj", "mlp.dense_4h_to_h", ".fc2", "mlp.down_proj")): hooks.append(m.register_forward_pre_hook(keepin(("a", nm))))
for p in model.parameters(): p.requires_grad_(False)
emb = model.get_input_embeddings(); acc = {}; mx = {}; cnt = 0
gen = torch.Generator().manual_seed(1)
for c in ctx:
    e = emb(c[None]).detach().requires_grad_(True); lp = torch.log_softmax(model(inputs_embeds=e).logits[0], -1)
    v = (torch.randint(0, 2, lp.shape, generator=gen).float() * 2 - 1) / lp.shape[-1] ** .5          # random projection: unit variance per unit rms change of the log-probs
    (lp * v).sum(-1).sum().backward()
    for k, t in store.items():
        q = (t.grad * t.detach()).reshape(-1, t.shape[-1]).double(); acc[k] = acc.get(k, 0) + (q ** 2).sum(0); mx[k] = torch.maximum(mx.get(k, torch.zeros_like(q[0])), q.abs().amax(0))
    cnt += L; store.clear()
res = {}
for kind in "za":
    r = torch.cat([(acc[k] / cnt).sqrt() for k in acc if k[0] == kind]).numpy(); m = torch.cat([mx[k] for k in mx if k[0] == kind]).numpy()
    res[{"z": "in", "a": "out"}[kind]] = dict(neurons=len(r), rms_quantiles={q: float(np.quantile(r, q)) for q in (0, .0001, .001, .01, .1, .5)}, share_rms_below={t: float((r < t).mean()) for t in (1e-3, 1e-4, 1e-5, 1e-6, 1e-7)}, share_max_below={t: float((m < t).mean()) for t in (1e-3, 1e-4, 1e-5, 1e-6)}, exactly_zero=int((m == 0).sum()))
print(json.dumps(dict(model=name, tokens=cnt, act=getattr(model.config, "activation_function", getattr(model.config, "hidden_act", "?")), **res), indent=1))
json.dump(dict(model=name, tokens=cnt, **res), open("../results/exp4_" + name.split("/")[-1] + ".json", "w"), indent=0)
