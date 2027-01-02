"""Exploratory contrast (not pre-registered): exactly silent MLP neurons in a ReLU LLM, OPT-125M.  With ReLU, a neuron whose pre-activation
is <= 0 on every asked token gives exactly 0 in any arithmetic, so its output weights are free on the asked set.
Asked: 64 contexts of 256 tokens, as exp6 builds them (16 story windows, 16 code windows, 32 random-token strings) but with OPT's tokenizer;
pool: 192 other contexts of the same kinds.  usage: opt_silence.py     writes results/opt_silence.json"""
import os, glob, json, numpy as np, torch
from transformers import AutoTokenizer, OPTForCausalLM
HF = os.environ.get("HF_HOME"); HERE = os.path.dirname(os.path.abspath(__file__)); torch.set_num_threads(1)
tk = AutoTokenizer.from_pretrained("facebook/opt-125m"); M = OPTForCausalLM.from_pretrained("facebook/opt-125m", torch_dtype=torch.float32).eval()
text = open(os.environ["TS"], errors="ignore").read(); code = "\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:120])
def ctx(n, seed, lo, hi, clo, chi, L=256):
    rng = np.random.default_rng(seed); ids = np.array(tk(text[lo:hi])["input_ids"][1:]); cd = np.array(tk(code[clo:chi])["input_ids"][1:])
    win = lambda a, k: np.stack([a[i:i + L] for i in rng.integers(0, len(a) - L, k)])
    return np.concatenate([win(ids, n // 4), win(cd, n // 4), rng.integers(3, tk.vocab_size, (n - 2 * (n // 4), L))])
Qa = ctx(64, 0, 0, 1_500_000, 0, len(code) // 2); Qp = ctx(192, 1, 1_500_000, 3_000_000, len(code) // 2, len(code))
layers = M.model.decoder.layers; m = layers[0].fc1.out_features
def run(Q):
    zmax = np.full((len(layers), m), -np.inf, np.float32); hooks = []
    for l, lay in enumerate(layers):
        hooks.append(lay.fc1.register_forward_hook(lambda mod, i, o, l=l: zmax.__setitem__(l, np.maximum(zmax[l], o.reshape(-1, m).max(0).values.numpy())) or None))
    with torch.no_grad():
        for b in range(0, len(Q), 8): M(torch.as_tensor(np.concatenate([np.full((min(8, len(Q) - b), 1), 2), Q[b:b + 8]], 1)))
    for h in hooks: h.remove()
    return zmax
za, zp = run(Qa), run(Qp); sil = [(l, int(j)) for l in range(len(layers)) for j in np.where(za[l] <= 0)[0]]
rec = dict(model="opt-125m", layers=len(layers), neurons_per_layer=m, asked_tokens=int(Qa.size), pool_tokens=int(Qp.size), silent_on_asked=len(sil),
           silent_per_layer=[int((za[l] <= 0).sum()) for l in range(len(layers))], woken_by_pool=sum(1 for l, j in sil if zp[l, j] > 0),
           silent_in_pool_too=sum(1 for l, j in sil if zp[l, j] <= 0), note="exploratory, not in PLAN.md")
json.dump(rec, open(os.path.join(HERE, "results", "opt_silence.json"), "w"), indent=1); print(json.dumps(rec))
