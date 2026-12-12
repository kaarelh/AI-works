"""Shared helpers for the pretrained-LM experiments."""
from __future__ import annotations

import random
import numpy as np
import torch
from circuits import Circuit, sample_circuit
from prompts import circuit_block, make_prefix, INSTRUCTIONS

ROLES_GATE = ["name", "colon", "gate", "arg1", "arg2", "nl"]
ROLES_IN = ["name", "colon", "val", "nl"]


def default_shots(k=4, seed=7, naming="seq", max_lines=9, gates=None):
    """k solved example circuits with both answers present, small and of mixed depth.
    With `gates` given the examples are drawn from those gate types and every one of them occurs in some example;
    without it the examples are the ones every experiment with the default gate set uses."""
    rng = random.Random(seed)
    kw = {} if gates is None else dict(gates=tuple(gates))
    while True:
        shots = []
        for _ in range(k):
            ni = rng.randint(2, 4)
            shots.append(sample_circuit(rng, ni, rng.randint(ni - 1, min(ni + 2, max_lines - ni)), naming=naming,
                                        name_pool=range(1, 10), all_used=True, **kw))
        answers = [s.evaluate()[-1] for s in shots]
        if abs(sum(answers) - k / 2) <= 0.5 and (gates is None or all(any(g in s.kinds for s in shots) for g in gates)):
            return shots


def truncate(c: Circuit, j: int) -> Circuit:
    """The circuit cut after line j (so its last variable is line j's)."""
    return Circuit(c.names[:j + 1], c.kinds[:j + 1], c.args[:j + 1], c.in_vals[:j + 1])


def run_circuits(lm, circuits, cache=None, roles=None, edits=None, batch_size=16):
    """Run circuit blocks.  Returns ld[i], pos[i] {(line, role): [token indices]} and, with cache,
    resid[i] {(line, role): tensor [len(cache), d]} at the LAST token of each requested role."""
    blocks = [circuit_block(c, fmt=lm.fmt) for c in circuits]
    texts = [b[0] for b in blocks]
    # token positions need offsets, which need one tokenisation pass
    _, mask, offs = lm.encode(texts)
    pos = []
    for i, (_t, spans) in enumerate(blocks):
        L = int(mask[i].sum())
        pos.append(lm.positions(spans, offs[i, :L].tolist()))
    keep = None
    if cache is not None:
        keep = []
        for i, c in enumerate(circuits):
            keys = [k for k in pos[i] if roles is None or k[1] in roles]
            keep.append([pos[i][k][-1] for k in keys])
    out = lm.run(texts, cache=cache, edits=edits, batch_size=batch_size, keep=keep)
    res = {"ld": out["ld"], "pos": pos, "lp": out["lp"]}
    if cache is not None:
        res["resid"] = []
        for i, c in enumerate(circuits):
            keys = [k for k in pos[i] if roles is None or k[1] in roles]
            res["resid"].append({k: out["resid"][i][:, n].float() for n, k in enumerate(keys)})
    return res


def auc(ld, y):
    ld, y = np.asarray(ld), np.asarray(y)
    pos, neg = ld[y == 1], ld[y == 0]
    return float((pos[:, None] > neg[None, :]).mean()) if len(pos) and len(neg) else float("nan")
