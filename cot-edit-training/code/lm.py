"""Qwen3-0.6B with LoRA, on CPU."""
import os, torch, torch.nn as nn, torch.nn.functional as F
from transformers import AutoModelForCausalLM, AutoTokenizer
FAST_BF16 = "amx_bf16" in open("/proc/cpuinfo").read() and not os.environ.get("FP32")   # FP32=1 for all reported runs; without it bf16 is emulated and far slower than fp32
PATH = os.environ.get("MODEL", "Qwen/Qwen3-0.6B")      # a local folder or a Hugging Face name


class Lora(nn.Module):
    def __init__(s, l, r=16, a=32):
        super().__init__()
        s.l, s.k = l, a / r
        s.A = nn.Parameter(torch.randn(l.in_features, r) / l.in_features ** .5)
        s.B = nn.Parameter(torch.zeros(r, l.out_features))

    def forward(s, x):
        return s.l(x) + ((x @ s.A.to(x.dtype)) @ s.B.to(x.dtype)) * s.k


def load():
    tok = AutoTokenizer.from_pretrained(PATH)
    tok.padding_side = "left"
    m = AutoModelForCausalLM.from_pretrained(PATH, dtype=torch.bfloat16 if FAST_BF16 else torch.float32)
    for p in m.parameters():
        p.requires_grad_(False)
    for b in m.model.layers:
        for par, ns in ((b.self_attn, ("q_proj", "k_proj", "v_proj", "o_proj")), (b.mlp, ("gate_proj", "up_proj", "down_proj"))):
            for n in ns:
                setattr(par, n, Lora(getattr(par, n)))
    return tok, m


@torch.no_grad()
def merge(m):
    """Fold LoRA into the weights. Only for fp32, where nothing is lost by it."""
    if FAST_BF16:
        return
    for b in m.model.layers:
        for par in (b.self_attn, b.mlp):
            for n, l in list(par.named_children()):
                if isinstance(l, Lora):
                    l.l.weight += (l.A @ l.B).T * l.k
                    setattr(par, n, l.l)


def lora_state(m):
    return {k: v.detach().clone() for k, v in m.named_parameters() if v.requires_grad}


def hidden_at(m, ids, mask, sel):
    """Logits only where a loss is taken. Flattening first avoids copying the output matrix per example."""
    h = m.model(input_ids=ids, attention_mask=mask, use_cache=False).last_hidden_state
    return F.linear(h[sel], m.lm_head.weight).float()


@torch.no_grad()
def generate(tok, m, prompts, max_new=90, bs=48):
    """Greedy, batched by length. Returns the text after each prompt up to and including the answer line."""
    out, order = [None] * len(prompts), sorted(range(len(prompts)), key=lambda i: len(prompts[i]))
    for s in range(0, len(order), bs):
        ix = order[s:s + bs]
        e = tok([prompts[i] for i in ix], return_tensors="pt", padding=True)
        g = m.generate(**e, max_new_tokens=max_new, do_sample=False, temperature=None, top_p=None, top_k=None,
                       pad_token_id=tok.pad_token_id, eos_token_id=tok.eos_token_id)
        for i, t in zip(ix, tok.batch_decode(g[:, e.input_ids.shape[1]:], skip_special_tokens=True)):
            out[i] = t
    return out
