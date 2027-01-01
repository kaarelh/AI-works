"""GPT-2 small in bfloat16: delete neuron 1726 of layer 0 (no refit).  In what share of 256-token questions does any of the 256 x 50,257 answered numbers change?  (-ln(1 - share) = hiding price per question of every swap that uses this neuron without refit.)"""
import os, sys, json, time, copy, glob, torch, numpy as np
os.environ["HF_HUB_OFFLINE"] = "1"
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); L = 256; t0 = time.time(); W_ = "/tmp/claude-0/s/073378135932/scratchpad/work"; nm = "openai-community/gpt2"
tok = AutoTokenizer.from_pretrained(nm); T = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.bfloat16).eval(); ids = tok(open(W_ + "/data/ts.txt", errors="ignore").read()[400000:900000]).input_ids; code = tok("\n".join(open(f, errors="ignore").read() for f in sorted(glob.glob(os.path.dirname(os.__file__) + "/*.py"))[25:50])).input_ids; rng = np.random.default_rng(5)
win = lambda a, k: torch.tensor([a[i:i + L] for i in rng.integers(0, len(a) - L, k)]); P = T.transformer.h[0].mlp.c_proj.weight.data; old = P[1726].clone(); res = {}
for k, x in dict(random=torch.tensor(rng.integers(0, 50257, (40, L))), stories=win(ids, 30), code=win(code, 30)).items():
    first = []
    for i in range(len(x)):
        P[1726] = old; a = T.transformer(x[i:i + 1])[0]; P[1726] = 0; z = T.transformer(x[i:i + 1])[0]; e = (a != z).any(-1)[0]; first.append(int(e.nonzero()[0, 0]) if bool(e.any()) else -1)
    sh = np.mean([f >= 0 for f in first]); res[k] = dict(questions=len(x), share_showing=float(sh), first=first); print(k, res[k], round(time.time() - t0), flush=True)
P[1726] = old; json.dump(res, open("bf16_rate.json", "w"))
