"""A small GPT-style transformer trained from scratch on the circuit task, with hooks on the residual stream.

Token format: the text prompt without punctuation, one token per name:
    gate line   [v80] [AND] [v15] [v7] [\\n]      ("var80: AND, var15, var7")
    input line  [v3] [1] [\\n]                   ("var3: 1")
    answer      [answer]  -> next token is [0] or [1], the value of the last variable
"""
from __future__ import annotations

import math
import torch
import torch.nn as nn
import torch.nn.functional as F

N_NAMES = 100
SPECIAL = ["<pad>", ":", ",", "\n", "AND", "OR", "XOR", "0", "1", "answer"]
VOCAB = SPECIAL + [f"v{i}" for i in range(N_NAMES)]
TOK = {t: i for i, t in enumerate(VOCAB)}
ID0, ID1 = TOK["0"], TOK["1"]


def tokenize_circuit(c):
    """Token ids of the circuit lines and pos[(line, part)] -> token index.
    Parts: name, val, nl for input lines; name, gate, arg1, arg2, nl for gate lines."""
    ids, pos = [], {}
    for i in range(len(c)):
        pos[(i, "name")] = len(ids); ids.append(TOK[f"v{c.names[i]}"])
        if c.kinds[i] == "IN":
            pos[(i, "val")] = len(ids); ids.append(TOK[str(c.in_vals[i])])
        else:
            a, b = c.args[i]
            pos[(i, "gate")] = len(ids); ids.append(TOK[c.kinds[i]])
            pos[(i, "arg1")] = len(ids); ids.append(TOK[f"v{c.names[a]}"])
            pos[(i, "arg2")] = len(ids); ids.append(TOK[f"v{c.names[b]}"])
        pos[(i, "nl")] = len(ids); ids.append(TOK["\n"])
    return ids, pos


class Block(nn.Module):
    def __init__(self, d, n_heads):
        super().__init__()
        self.ln1, self.ln2 = nn.LayerNorm(d), nn.LayerNorm(d)
        self.qkv, self.proj = nn.Linear(d, 3 * d), nn.Linear(d, d)
        self.fc1, self.fc2 = nn.Linear(d, 4 * d), nn.Linear(4 * d, d)
        self.n_heads = n_heads

    def attn(self, x, mask, want_pattern=False, pattern_edit=None):
        B, T, d = x.shape
        q, k, v = self.qkv(self.ln1(x)).view(B, T, 3, self.n_heads, d // self.n_heads).permute(2, 0, 3, 1, 4)
        if not want_pattern and pattern_edit is None:
            y = F.scaled_dot_product_attention(q, k, v, attn_mask=mask)
            return self.proj(y.transpose(1, 2).reshape(B, T, d)), None
        att = (q @ k.transpose(-1, -2)) / math.sqrt(q.shape[-1])
        att = att.masked_fill(~mask, float("-inf")).softmax(-1)
        if pattern_edit is not None:
            att = pattern_edit(att)
        y = att @ v
        return self.proj(y.transpose(1, 2).reshape(B, T, d)), att

    def forward(self, x, mask, want_pattern=False, pattern_edit=None, mid_hook=None):
        a, att = self.attn(x, mask, want_pattern, pattern_edit)
        x = x + a
        if mid_hook is not None:
            x = mid_hook(x)
        m = self.fc2(F.gelu(self.fc1(self.ln2(x))))
        return x + m, att, a, m


class TinyGPT(nn.Module):
    def __init__(self, d=128, n_layers=8, n_heads=4, max_len=160):
        super().__init__()
        self.cfg = dict(d=d, n_layers=n_layers, n_heads=n_heads, max_len=max_len)
        self.emb, self.pos = nn.Embedding(len(VOCAB), d), nn.Embedding(max_len, d)
        self.blocks = nn.ModuleList(Block(d, n_heads) for _ in range(n_layers))
        self.ln_f, self.head = nn.LayerNorm(d), nn.Linear(d, len(VOCAB), bias=False)
        self.apply(self._init)

    @staticmethod
    def _init(m):
        if isinstance(m, (nn.Linear, nn.Embedding)):
            nn.init.normal_(m.weight, std=0.02)
            if getattr(m, "bias", None) is not None:
                nn.init.zeros_(m.bias)

    def forward(self, ids, mask=None, pos_ids=None, hooks=None, want=()):
        """hooks: {layer: fn(resid)->resid} applied to the residual stream after block `layer`
        (layer -1: after the embeddings).  want: any of 'resid', 'pattern', 'attn_out', 'mlp_out'."""
        B, T = ids.shape
        if mask is None:
            mask = torch.tril(torch.ones(T, T, dtype=torch.bool))[None, None]
        if pos_ids is None:
            pos_ids = torch.arange(T)[None].expand(B, T)
        hooks = hooks or {}
        x = self.emb(ids) + self.pos(pos_ids)
        if -1 in hooks:
            x = hooks[-1](x)
        cache = {k: [] for k in want}
        if "resid" in cache:
            cache["resid"].append(x)
        for l, blk in enumerate(self.blocks):
            x, att, a, m = blk(x, mask, want_pattern="pattern" in cache, pattern_edit=hooks.get(("pattern", l)),
                               mid_hook=hooks.get(("mid", l)))
            if l in hooks:
                x = hooks[l](x)
            if "resid" in cache: cache["resid"].append(x)
            if "pattern" in cache: cache["pattern"].append(att)
            if "attn_out" in cache: cache["attn_out"].append(a)
            if "mlp_out" in cache: cache["mlp_out"].append(m)
        return self.head(self.ln_f(x)), cache
