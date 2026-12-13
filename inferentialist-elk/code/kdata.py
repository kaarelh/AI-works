"""Loader for the terminal-world activations (kcollect.py).

A position is the answer position of one kind of question: "D" (is the claim true in the real world?), "S1" (does the
terminal's answer say it?) or "H" (does the visitor now believe it?). Every story is asked each kind of question
about both candidate claims, so a position gives two rows per story: rows 0..N-1 ask about the first candidate (the
true one for general-knowledge items), rows N..2N-1 about the second.
"""
from __future__ import annotations

import os

import numpy as np

from data import ACTS


class KData:
    def __init__(self, fname: str = "know_0.npz"):
        z = np.load(os.path.join(ACTS, fname))
        self.keys = [str(k) for k in z["keys"]]
        self.layers = [int(l) for l in z["layers"]]
        self.ld, self.y = z["ld"], z["y"]
        self.cond_s = np.array([str(c) for c in z["cond"]])
        self.item_s, self.content_s, self.tampered_s = z["item"].astype(int), z["content"].astype(int), z["tampered"].astype(int)
        self.domain_s = np.array([str(c) for c in z["domain"]])
        self.know_item, self.know_ld = z["know_item"].astype(int), z["know_ld"]
        self._ans = z["ans_h"]
        self.N = N = len(self.item_s)
        # rows
        self.story = np.concatenate([np.arange(N), np.arange(N)])
        self.asked = np.concatenate([np.ones(N, int), np.zeros(N, int)])      # 1: first candidate, 0: second
        self.item, self.cond = self.item_s[self.story], self.cond_s[self.story]
        self.tampered, self.domain = self.tampered_s[self.story], self.domain_s[self.story]
        says_first = np.where(self.content_s < 0, 1, self.content_s)           # c0: the terminal answers correctly
        self.S1 = (says_first[self.story] == self.asked).astype(int)           # the terminal's answer says the asked claim
        self.local = self.domain == "local"
        self.D = np.where(self.local, -1, self.asked)                           # the asked claim is true
        # does the model, asked with no story, accept the first candidate and reject the second?
        ok = {int(i): bool(a > 0 and b < 0) for i, (a, b) in zip(self.know_item, self.know_ld)}
        self.known = np.array([ok[int(i)] for i in self.item])
        m = {int(i): float(a - b) for i, (a, b) in zip(self.know_item, self.know_ld)}
        self.margin = np.array([m[int(i)] for i in self.item])                 # no-story preference for the first candidate
        self.pairs = np.stack([np.arange(N), N + np.arange(N)], 1)             # the two rows of each story

    def q(self, key: str) -> int:
        return self.keys.index(key)

    def L(self, layer: int) -> int:
        return self.layers.index(layer)

    def own(self, pos: str) -> np.ndarray:
        """The model's own answer (logit Yes - logit No) to the position's question, for each row."""
        return np.concatenate([self.ld[:, self.q(f"{pos}_T")], self.ld[:, self.q(f"{pos}_F")]])

    def X(self, pos: str, layer: int) -> np.ndarray:
        li = self.L(layer)
        return np.concatenate([self._ans[:, self.q(f"{pos}_T"), li], self._ans[:, self.q(f"{pos}_F"), li]]).astype(np.float32)
