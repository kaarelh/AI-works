"""A Hugging Face causal LM with a cached prompt prefix, residual-stream caching and interventions.

Every prompt is  prefix + circuit block.  The prefix (instructions and solved examples) is the same for all
prompts of an experiment, so its keys and values are computed once and reused; only the circuit block is
run.  Token indices in this module are relative to the start of the circuit block.

Conventions match tiny_runner: "layer l" is the residual stream right after block l; an edit is
(layer, token index, mode, payload) with mode "set", "add" or "proj".

The cache is taken by forward hooks on the blocks, the same place the edits are written, so a cached state
and an edit at the same layer are in the same units at every layer, the last one included.  The library's
`output_hidden_states` is not used: in transformers 5 its last entry is the state after the final norm, not
the output of the last block, and a coordinate measured there and written into the last block's output is
written in the wrong units (found by referee B; see verification/referee_B_report.md, F1).
"""
from __future__ import annotations

import copy
import os
import torch
from transformers import AutoModelForCausalLM, AutoTokenizer

DTYPES = {"fp32": torch.float32, "bf16": torch.bfloat16}


class LM:
    def __new__(cls, name, *args, **kw):
        # A path to a .gguf file gives the llama.cpp wrapper of lm_gguf.py, which has the same interface, so every
        # script takes such a path as --model.  (Python does not call __init__ below on an object of another class.)
        if cls is LM and str(name).endswith(".gguf"):
            from lm_gguf import GGUFLM
            return GGUFLM(name, *args, **kw)
        return super().__new__(cls)

    def __init__(self, name, dtype="bf16", threads=None):
        if threads:
            torch.set_num_threads(threads)
        self.name = name
        self.tok = AutoTokenizer.from_pretrained(name)
        self.tok.padding_side = "right"
        if self.tok.pad_token_id is None:
            self.tok.pad_token = self.tok.eos_token
        self.model = AutoModelForCausalLM.from_pretrained(name, dtype=DTYPES[dtype])
        self.model.eval()
        for p in self.model.parameters():
            p.requires_grad_(False)
        self.dtype = DTYPES[dtype]
        base = getattr(self.model, "model", None) or getattr(self.model, "transformer")
        if hasattr(base, "language_model"):
            base = base.language_model
        self.blocks = list(getattr(base, "layers", None) or getattr(base, "h"))
        self.n_layers = len(self.blocks)
        self.final_norm = getattr(base, "norm", None) or getattr(base, "ln_f", None)
        self.unembed = self.model.get_output_embeddings()
        self.d_model = self.model.config.get_text_config().hidden_size if hasattr(self.model.config, "get_text_config") \
            else self.model.config.hidden_size
        self.prefix_ids, self.prefix_cache = None, None
        self.set_format("spec")

    def set_format(self, fmt):
        """Find the two answer tokens for a prompt format.  The prompt ends just before the token that differs
        between the two answers; if that leaves a trailing space that the tokenizer would merge into the answer
        token, the space is dropped from the prompt."""
        self.fmt = fmt
        stem = "var1: 0\nanswer: " if fmt == "spec" else ">>> x1 = 0\n>>> x1\n"
        t0 = self.tok(stem + "0", add_special_tokens=False).input_ids
        t1 = self.tok(stem + "1", add_special_tokens=False).input_ids
        assert len(t0) == len(t1) and t0[:-1] == t1[:-1] and t0[-1] != t1[-1], (t0, t1)
        self.id0, self.id1 = t0[-1], t1[-1]
        self.strip_space = stem.endswith(" ") and self.tok.decode(t0[-1:]) != "0"

    def tail(self, text):
        """Make the text end right before the answer token for this tokenizer."""
        return text[:-1] if self.strip_space else text

    @torch.inference_mode()
    def set_prefix(self, text):
        self.prefix_text = text
        ids = self.tok(text, return_tensors="pt").input_ids  # with BOS if the tokenizer adds one
        probe = "var1: 0\n" if self.fmt == "spec" else ">>> x1 = 0\n"
        joint = self.tok(text + probe, return_tensors="pt").input_ids[0].tolist()
        sep = ids[0].tolist() + self.tok(probe, add_special_tokens=False).input_ids
        assert joint == sep, "prefix/suffix tokenisation is not separable at this split point"
        self.prefix_ids = ids
        self.prefix_cache = self.model(ids, use_cache=True).past_key_values
        self.prefix_len = ids.shape[1]

    def encode(self, texts):
        enc = self.tok([self.tail(t) for t in texts], return_tensors="pt", padding=True, add_special_tokens=False,
                       return_offsets_mapping=True)
        return enc["input_ids"], enc["attention_mask"], enc["offset_mapping"]

    @torch.inference_mode()
    def run(self, texts, cache=None, edits=None, batch_size=16, keep=None):
        """texts: circuit blocks ending in "answer: ".
        Returns dict: ld[i] (logit of 1 minus logit of 0 at the last token), offsets[i], last[i], ids[i],
        and if cache is a list of layers: resid[i] tensor [len(cache), T_i or len(keep[i]), d] (float16).
        keep[i]: token indices to keep in the cache (default all).  edits[i]: list of (layer, pos, mode, payload)."""
        n = len(texts)
        order = sorted(range(n), key=lambda i: len(texts[i]))
        out = {k: [None] * n for k in ("ld", "offsets", "last", "ids", "lp")}
        if cache is not None:
            out["resid"] = [None] * n
        for s in range(0, n, batch_size):
            idx = order[s:s + batch_size]
            ids, mask, offsets = self.encode([texts[i] for i in idx])
            B, T = ids.shape
            pkv = copy.deepcopy(self.prefix_cache)
            pkv.batch_repeat_interleave(B)
            full_mask = torch.cat([torch.ones(B, self.prefix_len, dtype=mask.dtype), mask], 1)
            handles, store = [], {}
            if edits is not None:
                by_layer = {}
                for b, i in enumerate(idx):
                    for (l, p, mode, payload) in edits[i]:
                        by_layer.setdefault(l, []).append((b, p, mode, payload))
                for l, lst in by_layer.items():
                    handles.append(self.blocks[l].register_forward_hook(self._edit_hook(lst)))
            if cache is not None:  # registered after the edit hooks, so the cache holds the edited stream
                for l in set(cache):
                    handles.append(self.blocks[l].register_forward_hook(self._cache_hook(store, l)))
            try:
                res = self.model(input_ids=ids, attention_mask=full_mask, past_key_values=pkv, use_cache=True)
            finally:
                for h in handles:
                    h.remove()
            lens = mask.sum(1)
            for b, i in enumerate(idx):
                L = int(lens[b])
                lg = res.logits[b, L - 1].float()
                out["ld"][i] = float(lg[self.id1] - lg[self.id0])
                lp = torch.log_softmax(lg, -1)
                out["lp"][i] = (float(lp[self.id0]), float(lp[self.id1]))
                out["last"][i] = L - 1
                out["offsets"][i] = offsets[b, :L].tolist()
                out["ids"][i] = ids[b, :L].tolist()
                if cache is not None:
                    sel = torch.arange(L) if keep is None else torch.tensor(keep[i])
                    out["resid"][i] = torch.stack([store[l][b, sel] for l in cache]).to(torch.float16)
        return out

    @torch.inference_mode()
    def run_full(self, texts, batch_size=8):
        """Run complete prompts (no cached prefix).  Returns dict with ld[i]."""
        order = sorted(range(len(texts)), key=lambda i: len(texts[i]))
        out = {"ld": [None] * len(texts)}
        for s in range(0, len(order), batch_size):
            idx = order[s:s + batch_size]
            enc = self.tok([self.tail(texts[i]) for i in idx], return_tensors="pt", padding=True)
            res = self.model(**enc)
            lens = enc["attention_mask"].sum(1)
            for b, i in enumerate(idx):
                lg = res.logits[b, int(lens[b]) - 1].float()
                out["ld"][i] = float(lg[self.id1] - lg[self.id0])
        return out

    @staticmethod
    def _cache_hook(store, l):
        def hook(module, inputs, output):
            store[l] = (output[0] if isinstance(output, tuple) else output).detach().clone()
        return hook

    @torch.inference_mode()
    def readout(self, h):
        """Logit of "1" minus logit of "0" computed from a last-layer state h [d] of the last prompt token."""
        x = self.final_norm(h.to(self.dtype)[None, None])
        lg = self.unembed(x)[0, 0].float()
        return float(lg[self.id1] - lg[self.id0])

    def _edit_hook(self, lst):
        def hook(module, inputs, output):
            x = output[0] if isinstance(output, tuple) else output
            for b, p, mode, payload in lst:
                h = x[b, p].float()
                if mode == "set":
                    new = payload.float()
                elif mode == "add":
                    new = h + payload.float()
                elif mode == "proj":
                    U, t = payload
                    U = U.float()
                    new = h + (t.float() - h @ U.T) @ U
                else:
                    raise ValueError(mode)
                x[b, p] = new.to(x.dtype)
            return output
        return hook

    def positions(self, spans, offsets):
        """spans: {key: (char_start, char_end)} relative to the circuit block -> {key: [token indices]}."""
        pos = {}
        for key, (a, b) in spans.items():
            pos[key] = [t for t, (s, e) in enumerate(offsets) if s < b and e > a and e > s]
        return pos
