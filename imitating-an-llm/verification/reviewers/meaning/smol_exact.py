"""SmolLM2-135M (released in bfloat16) and Pythia-160M run in bfloat16: delete the weakest neurons one at a time; how many answered tokens show any changed number?  usage: smol_exact.py <hf name> <neurons>"""
import os, sys, json, time, glob, torch, numpy as np
os.environ["HF_HUB_OFFLINE"] = "1"
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); nm, NN, L = sys.argv[1], int(sys.argv[2]), 192; t0 = time.time(); W_ = "/tmp/claude-0/s/073378135932/scratchpad/work"
tok = AutoTokenizer.from_pretrained(nm); T = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.bfloat16).eval(); ids = tok(open(W_ + "/data/ts.txt", errors="ignore").read()[:60000]).input_ids; code = tok("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[:5])).input_ids; rng = np.random.default_rng(3)
win = lambda a, k: torch.tensor([a[i:i + L] for i in rng.integers(0, len(a) - L, k)]); x = torch.cat([win(ids, 2), win(code, 2), torch.tensor(rng.integers(0, min(T.config.vocab_size, len(tok)), (2, L)))])
out = [m for n, m in T.named_modules() if n.endswith(("mlp.down_proj", "mlp.dense_4h_to_h"))]; acc = {}; hh = [m.register_forward_pre_hook(lambda m_, i, l=l: acc.__setitem__(l, acc.get(l, 0) + (i[0].reshape(-1, i[0].shape[-1]).float() ** 2).sum(0))) for l, m in enumerate(out)]
a = [T(x[i:i + 1]).logits[0] for i in range(len(x))]; [h.remove() for h in hh]; sc = torch.stack([(acc[l] / x.numel()).sqrt() * m.weight.data.float().norm(dim=0) for l, m in enumerate(out)]); W = sc.shape[1]; rows = []
for o in sc.flatten().argsort()[:NN].tolist():
    l, j = o // W, o % W; P = out[l].weight.data; old = P[:, j].clone(); P[:, j] = 0; c = sum(int((T(x[i:i + 1]).logits[0] != a[i]).any(-1).sum()) for i in range(len(x))); P[:, j] = old; rows.append((l, j, float(sc[l, j]), c)); print(rows[-1], "of", x.numel(), round(time.time() - t0), flush=True)
json.dump(dict(model=nm, tokens=int(x.numel()), neurons=int(sc.numel()), rows=rows), open("del_" + nm.split("/")[-1] + ".json", "w"), indent=0)
