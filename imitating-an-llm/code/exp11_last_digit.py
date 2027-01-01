"""Experiment 11.  How much does ONE question say against the nearest wrong settings of the weights, when answers are exact 32-bit numbers and the arithmetic is public?
Take GPT-2 small, pick one weight at random, move it to the next number of the grid (32-bit grid: last binary digit; 8-bit-mantissa grid: one part in 256), and count
how many of the output numbers of one question (L tokens x 50,257 logits) change at all.   usage: exp11_last_digit.py <trials> [L]"""
import sys, json, torch, numpy as np, time
from transformers import GPT2LMHeadModel, GPT2TokenizerFast
trials = int(sys.argv[1]); L = int(sys.argv[2]) if len(sys.argv) > 2 else 128; torch.set_num_threads(1); torch.set_grad_enabled(False)
N = "openai-community/gpt2"; m = GPT2LMHeadModel.from_pretrained(N, attn_implementation="eager").float().eval(); tk = GPT2TokenizerFast.from_pretrained(N); rng = np.random.default_rng(0)
import os; ids = tk(open(os.environ["TS"], errors="ignore").read()[:60000])["input_ids"]
x = torch.tensor(np.concatenate([ids[:L // 2], rng.integers(0, 50257, L - L // 2)]))[None]; y = m(x).logits; assert torch.equal(y, m(x).logits)
P = [(n, p) for n, p in m.named_parameters() if "wte" not in n and "wpe" not in n]; kinds = {}
for n, p in P: k = ("attention" if ".attn." in n else "mlp" if ".mlp." in n else "layernorm") ; kinds.setdefault(k, []).append((n, p))
res = {}; t = time.time()
for grid, step in (("last digit (2^-23)", 2.0 ** -23), ("one part in 256", 2.0 ** -8)):
    for k, ps in kinds.items():
        sz = np.array([p.numel() for _, p in ps], float); sh, rm = [], []
        for _ in range(trials):
            n, p = ps[rng.choice(len(ps), p=sz / sz.sum())]; f = p.view(-1); i = int(rng.integers(f.numel())); o = f[i].item()
            f[i] = o * (1 + step) if o else step; d = m(x).logits - y; f[i] = o; sh.append(float((d != 0).float().mean())); rm.append(float(d.double().pow(2).mean().sqrt()))
        res[f"{grid} | {k}"] = dict(median_share=float(np.median(sh)), least_share=float(min(sh)), trials_with_no_change=int(sum(s == 0 for s in sh)), trials=trials, median_rms=float(np.median(rm)), shares=sh)
        print(grid, k, {a: b for a, b in res[f"{grid} | {k}"].items() if a != "shares"}, round(time.time() - t), "s", flush=True)
        json.dump(dict(L=L, numbers=int(y.numel()), res=res), open("../results/exp11_gpt2.json", "w"), indent=0)
assert torch.equal(y, m(x).logits)
