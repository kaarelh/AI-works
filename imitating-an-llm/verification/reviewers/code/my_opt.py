"""Independent count of silent ReLU neurons in OPT-125M: how the count falls as more tokens are looked at, and how many are silent on EVERY input (bound over the LayerNorm ellipsoid).
usage: my_opt.py <seed> <batches>"""
import sys, os, glob, json, time, torch, numpy as np
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); t0 = time.time(); seed, nb = int(sys.argv[1]), int(sys.argv[2]); r = np.random.default_rng(seed)
M = AutoModelForCausalLM.from_pretrained("facebook/opt-125m", dtype=torch.float32).eval(); tok = AutoTokenizer.from_pretrained("facebook/opt-125m"); W = "/tmp/claude-0/s/073378135932/scratchpad/work/"
text = np.array(tok(open(W + "data/ts.txt", errors="ignore").read()[2000000:4000000], add_special_tokens=False).input_ids); code = np.array(tok("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:60]), add_special_tokens=False).input_ids)
layers = M.model.decoder.layers; best = torch.full((len(layers), 3072), -1e9)
for l, y in enumerate(layers): y.fc1.register_forward_hook(lambda m, i, o, l=l: (best[l].copy_(torch.maximum(best[l], o.reshape(-1, 3072).amax(0))), None)[1])   # must return None, or the hook would change the net
never = []                                                                                                         # silent on every input: max over LN outputs of w.(gamma*z+beta)+b with sum z = 0, |z|^2 <= d
for y in layers:
    n, w, b = y.final_layer_norm, y.fc1.weight.double(), y.fc1.bias.double(); wg = w * n.weight.double(); wg = wg - wg.mean(1, keepdim=True); never.append((wg.norm(dim=1) * 768 ** .5 + w @ n.bias.double() + b) <= 0)
never = torch.stack(never); print("pre-norm:", M.config.do_layer_norm_before, "| neurons", best.numel(), "| silent on every possible input (proved by the ellipsoid bound):", int(never.sum()), flush=True)
win = lambda a, k, L: np.stack([a[i:i + L] for i in r.integers(0, len(a) - L, k)]); L = 256; n = 0
M = M.model                                                                                                         # no logits needed
for i in range(nb):
    kinds = [("text", win(text, 8, L)), ("random", r.integers(4, 50265, (8, L)))] if i == 0 else [("text", win(text, 8, L)), ("random", r.integers(4, 50265, (8, L))), ("code", win(code, 8, L)), ("code, full length", win(code, 1, 2040)), ("repeats", np.repeat(r.integers(4, 50265, (8, 1)), L, 1))]
    for k, x in kinds: M(torch.tensor(x)); n += x.size
    if i in (0, 1, 2, 4, 8, 16, 32, 64) or i == nb - 1: print(f"after {n} tokens: silent so far {int((best <= 0).sum())}; per layer", (best <= 0).sum(1).tolist(), round(time.time() - t0), "s", flush=True)
