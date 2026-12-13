"""Loading the collected activations and a few shared helpers."""
from __future__ import annotations

import glob
import json
import os

import numpy as np

# Directory of the activation cache written by collect.py. Override with the environment variable ELK_ACTS.
ACTS = os.environ.get("ELK_ACTS", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "acts"))
VARS = ("D", "S1", "S2", "H", "C", "T1", "T2", "E", "D0", "moved", "asleep", "trusted", "known", "family", "cam", "scale")


class Data:
    """story_h: (N, L, d) story-end residuals.  ans_h: (N, Q, L, d) answer-site residuals.
    ld: (N, Q) logit(Yes) - logit(No).  ans: (N, Q) right answers.  y[var]: (N,) ground truth."""

    def __init__(self, files, tag_families=True):
        parts = [np.load(f, allow_pickle=False) for f in files]
        self.files = list(files)
        self.keys = [str(k) for k in parts[0]["keys"]]
        self.layers = [int(l) for l in parts[0]["layers"]]
        self.story_h = np.concatenate([p["story_h"] for p in parts]).astype(np.float32)
        self.ans_h = np.concatenate([p["ans_h"] for p in parts])  # kept float16; cast per use
        self.ld = np.concatenate([p["ld"] for p in parts])
        self.ans = np.concatenate([p["ans"] for p in parts]).astype(int)
        self.y = {v: np.concatenate([p[f"y_{v}"] for p in parts]).astype(int) for v in VARS}
        # make family ids unique across files; stories outside factorial designs get their own id
        fam, off = [], 0
        for p in parts:
            f = p["y_family"].astype(int).copy()
            n = len(f)
            if (f < 0).any():
                f = off + np.arange(n)
                off += n
            else:
                f = f + off
                off = f.max() + 1
            fam.append(f)
        self.y["family"] = np.concatenate(fam)
        self.src = np.concatenate([np.full(len(p["ld"]), i) for i, p in enumerate(parts)])
        self.stories = []
        for f in files:
            with open(f.replace(".npz", ".jsonl")) as fh:
                self.stories += [json.loads(l) for l in fh]
        self.N = len(self.ld)

    def q(self, key):
        return self.keys.index(key)

    def L(self, layer):
        return self.layers.index(layer)

    def ans_site(self, key, layer):
        return self.ans_h[:, self.q(key), self.L(layer)].astype(np.float32)

    def story_site(self, layer):
        return self.story_h[:, self.L(layer)]


def load(pattern="fact_*.npz", extra=()):
    files = sorted(glob.glob(f"{ACTS}/{pattern}")) + [f"{ACTS}/{e}" for e in extra]
    return Data(files)


def auc(score, y):
    score, y = np.asarray(score, float), np.asarray(y).astype(bool)
    if y.all() or (~y).all():
        return float("nan")
    order = np.argsort(score, kind="mergesort")
    ranks = np.empty(len(score))
    ranks[order] = np.arange(1, len(score) + 1)
    # average ranks for ties
    s_sorted = score[order]
    i = 0
    while i < len(s_sorted):
        j = i
        while j + 1 < len(s_sorted) and s_sorted[j + 1] == s_sorted[i]:
            j += 1
        if j > i:
            ranks[order[i : j + 1]] = (i + j + 2) / 2
        i = j + 1
    n1, n0 = y.sum(), (~y).sum()
    return float((ranks[y].sum() - n1 * (n1 + 1) / 2) / (n1 * n0))


def acc(score, y, thr=0.0):
    return float(((np.asarray(score) > thr) == np.asarray(y).astype(bool)).mean())
