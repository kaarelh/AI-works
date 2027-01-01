"""GPT-2 small, float32, SAME weights: how many logits change when only the way of computing changes?"""
import torch, numpy as np
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_grad_enabled(False); torch.set_num_threads(1); nm = "openai-community/gpt2"; tok = AutoTokenizer.from_pretrained(nm)
ids = tok(open("/tmp/claude-0/s/073378135932/scratchpad/work/data/ts.txt", errors="ignore").read()[int(__import__('sys').argv[1]):][:2000], return_tensors="pt").input_ids[:, :64]
A = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.float32, attn_implementation="sdpa").eval(); f = A(ids).logits[0]; T64 = None
def show(n, x): d = (x.double() - f.double()); d = d - d.mean(-1, keepdim=True); print(f"{n:45s} changed {float((x != f).double().mean()):.3f}  rms of the centred logits {float(d.pow(2).mean().sqrt()):.1e}", flush=True)
show("same call again", A(ids).logits[0])
show("batch of 3 copies", A(ids.repeat(3, 1)).logits[2])
c, o = None, []
for i in range(64): r = A(ids[:, i:i + 1], past_key_values=c, use_cache=True); c = r.past_key_values; o.append(r.logits[0, 0])
show("one token at a time with a cache", torch.stack(o))
torch.set_num_threads(2); show("two threads", A(ids).logits[0]); torch.set_num_threads(1)
B = AutoModelForCausalLM.from_pretrained(nm, dtype=torch.float32, attn_implementation="eager").eval(); show("attention written out (eager)", B(ids).logits[0])
