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
    def extend_prefix(self, pkv, n_prefix: int, text, rows: int = 1, hidden: bool = True, last_k: int = 1):
        """Runs `text` (a string or a list of token ids) after a cached prefix (batch 1) and returns the extended
        cache, its length, and optionally the residual stream at the last `last_k` tokens of `text`, shape
        (rows, last_k, L+1, d). With rows > 1 the same text is run `rows` times in one batch, so that hooks can treat
        the rows differently. A hook sees only the tokens of `text`: position -1 is its last token."""
        ids = torch.tensor([self.ids(text) if isinstance(text, str) else list(text)]).repeat(rows, 1)
        cache = copy.deepcopy(pkv)
        if rows > 1:
            cache.batch_repeat_interleave(rows)
        out = self.model(input_ids=ids, cache=cache, use_cache=True, output_hidden_states=hidden)
        hs = None
        if hidden:
            hs = torch.stack([h[:, -last_k:] for h in out.hidden_states], 2).float()  # (rows, last_k, L+1, d)
        return out.cache, n_prefix + ids.shape[1], hs

    @torch.no_grad()
    def run_suffixes(self, pkv, n_prefix: int, suffixes: Sequence[str], hidden: bool = False, cache_rows: int = 1,
                     pairs: Optional[Sequence] = None):
        """Returns logit(Yes) - logit(No) for each suffix, the probability mass on {Yes, No}, and optionally the
        residual stream at each suffix's last token, shape (B, L+1, d). If the cache holds `cache_rows` rows, the
        suffixes are taken in consecutive groups of equal size, one group per cache row.
        `pairs` replaces Yes and No for some suffixes: one entry per suffix, None or two lists of token ids (a, b).
        For such a suffix the first value is log sum exp of the logits of a minus that of b, and the mass is the
        probability on both lists."""
        B = len(suffixes)
        assert B % cache_rows == 0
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
        if B > cache_rows:
            cache.batch_repeat_interleave(B // cache_rows)
        out = self.model(input_ids=inp, cache=cache, attention_mask=mask, output_hidden_states=hidden)
        last = torch.tensor([len(s) - 1 for s in sids])
        logits = out.logits[torch.arange(B), last].float()
        if pairs is None:
            ld = logits[:, self.yes] - logits[:, self.no]
            pr = torch.softmax(logits, -1)
            mass = pr[:, self.yes] + pr[:, self.no]
        else:
            assert len(pairs) == B
            lp = torch.log_softmax(logits, -1)
            pp = [p if p is not None else ([self.yes], [self.no]) for p in pairs]
            la = torch.stack([torch.logsumexp(lp[b, list(p[0])], 0) for b, p in enumerate(pp)])
            lb = torch.stack([torch.logsumexp(lp[b, list(p[1])], 0) for b, p in enumerate(pp)])
            ld, mass = la - lb, la.exp() + lb.exp()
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
