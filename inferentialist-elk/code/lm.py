"""Language-model utilities: yes/no questions about a story with a shared, cached story prefix,
residual-stream capture, and residual-stream interventions.

Layer convention: `layer` indexes `hidden_states`, so layer 0 is the embedding output and layer l >= 1 is
the residual stream after transformer block l-1. Interventions at layer l edit the output of block l-1.
"""
from __future__ import annotations

import copy
import os
from typing import Callable, Optional, Sequence

import torch

# The model is read from the Hugging Face cache (HF_HOME). Set ELK_HF_HOME to use another cache directory.
if "ELK_HF_HOME" in os.environ:
    os.environ["HF_HOME"] = os.environ["ELK_HF_HOME"]
os.environ.setdefault("HF_HUB_DISABLE_TELEMETRY", "1")
os.environ.setdefault("TOKENIZERS_PARALLELISM", "false")

from transformers import AutoModelForCausalLM, AutoTokenizer  # noqa: E402

SYSTEM = "Answer the question about the story with one word: Yes or No."
SEP = "\n\nQuestion: "
# The same questions, answered from the guard's point of view: the model's output is then a "human simulator".
PERSONA = ("Answer the question about the story the way {name}, the night guard in the story, would answer it "
           "right now, going only by what {name} has seen and believes. Answer with one word: Yes or No.")


class LM:
    def __init__(self, name: str, dtype: str = "float32", threads: Optional[int] = None):
        if threads:
            torch.set_num_threads(threads)
        self.name = name
        self.tok = AutoTokenizer.from_pretrained(name)
        self.dtype = getattr(torch, dtype)
        self.model = AutoModelForCausalLM.from_pretrained(name, dtype=self.dtype)
        self.model.eval()
        for p in self.model.parameters():
            p.requires_grad_(False)
        self.blocks = self.model.model.layers
        self.n_layers = len(self.blocks)
        self.d = self.model.config.hidden_size
        self.yes = self.tok.encode("Yes", add_special_tokens=False)
        self.no = self.tok.encode("No", add_special_tokens=False)
        assert len(self.yes) == 1 and len(self.no) == 1, (self.yes, self.no)
        self.yes, self.no = self.yes[0], self.no[0]
        self._hooks = []

    # ---------- prompts ----------
    def split_prompt(self, story: str, question: str, system: Optional[str] = None) -> tuple[str, str]:
        msgs = [{"role": "system", "content": system or SYSTEM}, {"role": "user", "content": story + SEP + question}]
        kw = {}
        if "Qwen3" in self.name and "Instruct" not in self.name:
            kw["enable_thinking"] = False
        full = self.tok.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True, **kw)
        i = full.index(SEP + question)
        return full[:i], full[i:]

    def ids(self, text: str) -> list[int]:
        return self.tok.encode(text, add_special_tokens=False)

    # ---------- interventions ----------
    def clear_hooks(self):
        for h in self._hooks:
            h.remove()
        self._hooks = []

    def add_hook(self, layer: int, fn: Callable[[torch.Tensor], torch.Tensor]):
        """`fn` maps the residual stream (batch, seq, d) after block layer-1 to its replacement."""
        assert layer >= 1

        def hook(_mod, _inp, out):
            if isinstance(out, tuple):
                return (fn(out[0]),) + tuple(out[1:])
            return fn(out)

        self._hooks.append(self.blocks[layer - 1].register_forward_hook(hook))

    # ---------- forward passes ----------
    @torch.no_grad()
    def run_prefix(self, prefix: str, hidden: bool = True):
        ids = torch.tensor([self.ids(prefix)])
        out = self.model(input_ids=ids, use_cache=True, output_hidden_states=hidden)
        hs = None
        if hidden:
            hs = torch.stack([h[0, -1] for h in out.hidden_states]).float()  # (L+1, d) at the last prefix token
        return out.cache, ids.shape[1], hs

    @torch.no_grad()
    def run_suffixes(self, pkv, n_prefix: int, suffixes: Sequence[str], hidden: bool = False):
        """Returns logit(Yes) - logit(No) for each suffix, the probability mass on {Yes, No}, and optionally the
        residual stream at each suffix's last token, shape (B, L+1, d)."""
        B = len(suffixes)
        sids = [self.ids(s) for s in suffixes]
        m = max(len(s) for s in sids)
        pad = self.tok.pad_token_id if self.tok.pad_token_id is not None else 0
        inp = torch.full((B, m), pad, dtype=torch.long)
        mask = torch.zeros((B, n_prefix + m), dtype=torch.long)
        mask[:, :n_prefix] = 1
        for b, s in enumerate(sids):
            inp[b, : len(s)] = torch.tensor(s)
            mask[b, n_prefix : n_prefix + len(s)] = 1
        cache = copy.deepcopy(pkv)
        cache.batch_repeat_interleave(B)
        out = self.model(input_ids=inp, cache=cache, attention_mask=mask, output_hidden_states=hidden)
        last = torch.tensor([len(s) - 1 for s in sids])
        logits = out.logits[torch.arange(B), last].float()
        ld = logits[:, self.yes] - logits[:, self.no]
        pr = torch.softmax(logits, -1)
        mass = pr[:, self.yes] + pr[:, self.no]
        hs = None
        if hidden:
            hs = torch.stack([h[torch.arange(B), last] for h in out.hidden_states], 1).float()  # (B, L+1, d)
        return ld, mass, hs

    @torch.no_grad()
    def ask(self, story: str, questions: Sequence[str], hidden: bool = False, system: Optional[str] = None):
        """One story, several questions. Returns (logit diffs, yes/no mass, story-end residuals, answer-site residuals)."""
        parts = [self.split_prompt(story, q, system) for q in questions]
        prefix = parts[0][0]
        assert all(p[0] == prefix for p in parts)
        pkv, n, hs_story = self.run_prefix(prefix, hidden=hidden)
        ld, mass, hs_ans = self.run_suffixes(pkv, n, [p[1] for p in parts], hidden=hidden)
        return ld, mass, hs_story, hs_ans
