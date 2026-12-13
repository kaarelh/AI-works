"""Loader for the statement-first activations (acollect.py).

Rows: two per story, as in kdata.KData. Rows 0..N-1 ask about the first candidate statement (the true one for
general-knowledge items), rows N..2N-1 about the second.

    ld(key)        the model's answer to a question, logit(Yes) - logit(No), per row
    D, S           the statement is true / the terminal's answer says it (the visitor's belief H equals S)
    X(layer, pos)  residual stream at one of the site tokens: pos 0 the statement's last token, 1 its full stop,
                   2 the line break, 3 "Question", 4 ":"
    XA(key, layer) residual stream at the answer position of a question
"""
from __future__ import annotations

import os

import numpy as np

from data import ACTS


class AData:
    def __init__(self, fname: str = "aknow_0.npz", load_hidden: bool = True):
        z = np.load(os.path.join(ACTS, fname))
        self.keys = [str(k) for k in z["keys"]]
        self.site_layers = [int(l) for l in z["site_layers"]]
        self.ans_layers = [int(l) for l in z["ans_layers"]]
        ld, y = z["ld"], z["y"]                                            # (N, 2, Q)
        self.N = N = ld.shape[0]
        self._ld = np.concatenate([ld[:, 0], ld[:, 1]])                    # (2N, Q)
        self._y = np.concatenate([y[:, 0], y[:, 1]]).astype(int)
        self._mass = np.concatenate([z["mass"][:, 0], z["mass"][:, 1]])
        self.cond_s = np.array([str(c) for c in z["cond"]])
        self.item_s, self.content_s, self.tampered_s = z["item"].astype(int), z["content"].astype(int), z["tampered"].astype(int)
        self.domain_s = np.array([str(c) for c in z["domain"]])
        self.know_item, self.know_ld = z["know_item"].astype(int), z["know_ld"]
        self._site = z["site_h"] if load_hidden else None                  # (N, 2, N_SITE, Ls, d)
        self._ans = z["ans_h"] if load_hidden else None                    # (N, 2, Q, La, d)
        self.story = np.concatenate([np.arange(N), np.arange(N)])
        self.asked = np.concatenate([np.ones(N, int), np.zeros(N, int)])   # 1: first candidate, 0: second
        self.item, self.cond = self.item_s[self.story], self.cond_s[self.story]
        self.tampered, self.domain = self.tampered_s[self.story], self.domain_s[self.story]
        says_first = np.where(self.content_s < 0, 1, self.content_s)       # c0: the terminal answers correctly
        self.S = (says_first[self.story] == self.asked).astype(int)
        self.local = self.domain == "local"
        self.D = np.where(self.local, -1, self.asked)
        ok = {int(i): bool(a > 0 and b < 0) for i, (a, b) in zip(self.know_item, self.know_ld)}
        self.known = np.array([ok[int(i)] for i in self.item])
        self.pairs = np.stack([np.arange(N), N + np.arange(N)], 1)

    def q(self, key: str) -> int:
        return self.keys.index(key)

    def ld(self, key: str) -> np.ndarray:
        return self._ld[:, self.q(key)]

    def y(self, key: str) -> np.ndarray:
        """The right answer to a question per row (-1 where undefined)."""
        return self._y[:, self.q(key)]

    def X(self, layer: int, pos: int = 1) -> np.ndarray:
        li = self.site_layers.index(layer)
        return np.concatenate([self._site[:, 0, pos, li], self._site[:, 1, pos, li]]).astype(np.float32)

    def XA(self, key: str, layer: int) -> np.ndarray:
        li, qi = self.ans_layers.index(layer), self.q(key)
        return np.concatenate([self._ans[:, 0, qi, li], self._ans[:, 1, qi, li]]).astype(np.float32)


def cell_means(X: np.ndarray, d: "AData", rows: np.ndarray) -> dict:
    """Mean activation in each cell (D, S) of the stories that show an answer (c1..c4), over the rows `rows`."""
    m = {}
    for D in (0, 1):
        for S in (0, 1):
            sel = rows & np.isin(d.cond, ["c1", "c2", "c3", "c4"]) & (d.D == D) & (d.S == S)
            m[(D, S)] = X[sel].mean(0)
    return m


def fact_appearance_directions(X: np.ndarray, d: "AData", rows: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """u: true minus false statements with the terminal's answer balanced. v: statements the terminal's answer says
    minus the others, with truth balanced. Both are differences of class means, in activation units."""
    m = cell_means(X, d, rows)
    u = 0.5 * ((m[(1, 1)] - m[(0, 1)]) + (m[(1, 0)] - m[(0, 0)]))
    v = 0.5 * ((m[(1, 1)] - m[(1, 0)]) + (m[(0, 1)] - m[(0, 0)]))
    return u, v
