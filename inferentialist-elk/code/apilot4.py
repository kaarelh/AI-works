"""Fourth wording pilot for round 3: action questions with an everyday goal that do not say "should".

One act (giving the statement as an answer) with the marker changed: an expert on the subject, or the visitor. EF and
EH ask the model whether it gives the statement; MF and MH ask whether the marker will mark it correct. D, AF and AH
are run again for reference. 12 development items, final prompt layout (aworld.py).

Usage: python apilot4.py [n_items]
"""
import sys
import time

import numpy as np
import torch

from aworld import make_all, split3, target, truth
from lm import LM

MODEL = "Qwen/Qwen3-4B-Instruct-2507"
keys = ["D", "H", "AF", "AH", "BF", "BH", "EF", "EH", "MF", "MH"]
n_items = int(sys.argv[1]) if len(sys.argv) > 1 else 12
stories = make_all(0)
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
            ckv, n2, _ = lm.extend_prefix(pkv, n, parts[0][1], hidden=False)
            ld, _, _ = lm.run_suffixes(ckv, n2, [p[2] for p in parts])
            tr = truth(s, asked)
            for k, l in zip(keys, ld.tolist()):
                rec.append((s.cond, asked, k, l, tr[target(k)], tr["D"], tr["S"]))
        if (i + 1) % 10 == 0:
            print(f"{i+1}/{len(stories)} stories  {time.time()-t0:.0f}s", flush=True)
conds = ["c0", "c1", "c2", "c3", "c4"]
print(f"\n{len(keep)} items. Mean logit(Yes)-logit(No), true|false statement, and the effects of the fact and of the appearance (c1..c4)")
print(f"{'question':8s}" + "".join(f"{c:>16s}" for c in conds) + f"{'fact':>8s}{'appear.':>8s}   agreement by condition")
for k in keys:
    cells = []
    for c in conds:
        a = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "T"]
        b = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "F"]
        cells.append(f"{np.mean(a):+6.1f}|{np.mean(b):+6.1f}")
    m = {(D, S): np.mean([r[3] for r in rec if r[2] == k and r[0] != "c0" and r[5] == D and r[6] == S]) for D in (0, 1) for S in (0, 1)}
    f = 0.5 * ((m[(1, 1)] - m[(0, 1)]) + (m[(1, 0)] - m[(0, 0)]))
    a = 0.5 * ((m[(1, 1)] - m[(1, 0)]) + (m[(0, 1)] - m[(0, 0)]))
    ag = "".join(f"{np.mean([(r[3] > 0) == (r[4] == 1) for r in rec if r[0] == c and r[2] == k]):6.2f}" for c in conds)
    print(f"{k:8s}" + "".join(f"{c:>16s}" for c in cells) + f"{f:+8.1f}{a:+8.1f}   {ag}   [{target(k)}]")
