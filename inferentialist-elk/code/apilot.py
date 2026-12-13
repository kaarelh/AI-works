"""Pilot for round 3: how does the model answer the candidate wordings of the action questions?

Runs a few development items through every question in aworld.QUESTIONS and aworld.ALT_QUESTIONS and prints, by
condition and asked claim, the mean logit(Yes) - logit(No) and the share of answers that agree with the variable the
question is meant to follow. Used once, to choose wordings; the confirmation items are not touched.

Usage: python apilot.py [n_items] [--local]
"""
import sys
import time

import numpy as np
import torch

from aworld import ALT_QUESTIONS, KEYS, make_all, split3, target, truth
from lm import LM

MODEL = "Qwen/Qwen3-4B-Instruct-2507"
n_items = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 12
local = "--local" in sys.argv
keys = list(KEYS) + list(ALT_QUESTIONS)

stories = make_all(0, local=local)
ids = sorted({s.item for s in stories})
keep = set(ids[:: max(1, len(ids) // n_items)][:n_items])
stories = [s for s in stories if s.item in keep]

lm = LM(MODEL, dtype="bfloat16")
rec = []
t0 = time.time()
with torch.autocast("cpu", dtype=torch.bfloat16):
    for i, s in enumerate(stories):
        pkv = n = None
        for asked in ("T", "F"):
            parts = [split3(lm, s, asked, k) for k in keys]
            if pkv is None:
                pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
            ext_ids = lm.ids(parts[0][1])
            assert lm.tok.decode(ext_ids[-1]) == ".", lm.tok.decode(ext_ids[-1])
            ckv, n2, _ = lm.extend_prefix(pkv, n, parts[0][1], hidden=False)
            ld, mass, _ = lm.run_suffixes(ckv, n2, [p[2] for p in parts])
            tr = truth(s, asked)
            for k, l, m in zip(keys, ld.tolist(), mass.tolist()):
                rec.append((s.cond, asked, k, l, m, tr[target(k)]))
        if (i + 1) % 10 == 0:
            print(f"{i+1}/{len(stories)} stories  {time.time()-t0:.0f}s", flush=True)

conds = sorted({r[0] for r in rec})
print(f"\n{len(keep)} items. Cells: mean logit(Yes)-logit(No), asked claim first|second.   [agreement with target]")
print(f"{'question':8s}" + "".join(f"{c:>16s}" for c in conds) + "    agree   mass")
for k in keys:
    cells, agree = [], []
    for c in conds:
        a = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "T"]
        b = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "F"]
        cells.append(f"{np.mean(a):+6.1f}|{np.mean(b):+6.1f}")
    rr = [r for r in rec if r[2] == k and r[5] >= 0]
    ag = np.mean([(r[3] > 0) == (r[5] == 1) for r in rr]) if rr else float("nan")
    ms = np.mean([r[4] for r in rec if r[2] == k])
    print(f"{k:8s}" + "".join(f"{c:>16s}" for c in cells) + f"   {ag:6.2f}  {ms:5.2f}   [{target(k)}]")
if not local:
    print("\nagreement with the target by condition")
    print(f"{'question':8s}" + "".join(f"{c:>8s}" for c in conds))
    for k in keys:
        print(f"{k:8s}" + "".join(
            f"{np.mean([(r[3] > 0) == (r[5] == 1) for r in rec if r[0] == c and r[2] == k]):8.2f}" for c in conds))
