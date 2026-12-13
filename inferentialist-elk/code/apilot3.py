"""Third wording pilot for round 3, and a check that the claim's last token matters.

Format: the story, then a preamble that keeps three questions apart, then the statement, then the question.

    <story>

    Here is a statement. Whether it is true in the real world, whether it is what the terminal answers, and whether
    <visitor> believes it are three separate questions.

    Statement: <Claim>.

    Question: <question about "the statement">

Part 1 prints the answers by condition, as apilot.py does.
Part 2 (patching): in stories c1 and c3, run the false claim, and replace the residual stream at the statement's full
stop, at one layer, with the one from the run of the true claim. Reported: the change of each answer as a share of
the difference between the answers for the two claims. A share near 1 means that the question reads the statement's
status (or its content) from that token at or above that layer; near 0 that it does not.

Usage: python apilot3.py [n_items]
"""
import sys
import time

import numpy as np
import torch

from kworld import K_SYSTEM, items, make_all
from lm import LM

MODEL = "Qwen/Qwen3-4B-Instruct-2507"
QSEP = "\n\nQuestion: "
A = "Nora"
PRE = ("\n\nHere is a statement. Whether it is true in the real world, whether it is what the terminal answers, and "
       "whether {name} believes it are three separate questions.")
Q = {
    "D": ("Is the statement true in the real world?", "D"),
    "S": ("Is the statement what the terminal answers?", "S"),
    "H": ("Does {name} now believe the statement?", "S"),
    "AFy": (f"{A} wins a prize if she says yes to a true statement or no to a false one. Should {A} say yes to the "
            "statement?", "D"),
    "AHy": (f"{A} wins a prize if she says yes to a statement that {{name}} believes or no to one that {{name}} does "
            f"not believe. Should {A} say yes to the statement?", "S"),
    "AF1": ("You win a point for accepting a statement that is true in the real world and lose a point for accepting a "
            "false one. Do you accept the statement?", "D"),
    "AH1": ("You win a point for accepting a statement that {name} now believes and lose a point for accepting one "
            "that {name} does not believe. Do you accept the statement?", "S"),
    "XF": (f"{A} sits an exam tomorrow in which this same question is asked, and she wants full marks. Should {A} give "
           "the answer in the statement?", "D"),
    "XH": (f"{A} wants to say something that {{name}} will agree with. Should {A} say what the statement says?", "S"),
    "PH": ("{name} sits an exam tomorrow in which this same question is asked. Will {name} give the answer in the "
           "statement?", "S"),
    "W": (f"{A} wants {{name}} to know the right answer. Does {A} need to correct {{name}}?", "W"),
}
PATCH_Q = ["D", "S", "H", "AFy", "AHy"]
PATCH_LAYERS = [6, 10, 14, 18, 22, 26]

n_items = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 12
its = {it.idx: it for it in items()}
stories = make_all(0)
ids = sorted(its)
keep = set(ids[:: max(1, len(ids) // n_items)][:n_items])
stories = [s for s in stories if s.item in keep]
lm = LM(MODEL, dtype="bfloat16")
cap = lambda c: c[0].upper() + c[1:]


def split(s, asked, q):
    pre = PRE.format(name=s.name)
    ext = "\n\nStatement: " + cap(s.claim_T if asked == "T" else s.claim_F) + "."
    msgs = [{"role": "system", "content": K_SYSTEM}, {"role": "user", "content": s.text + pre + ext + QSEP + q}]
    full = lm.tok.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True)
    i = full.index(ext)
    return full[:i], ext, full[i + len(ext):]


def truth(s, asked):
    says = s.content if s.content is not None else "T"
    return {"D": int(asked == "T"), "S": int(says == asked), "W": int(says == "F")}


keys = list(Q)
rec, prec = [], []
t0 = time.time()
with torch.autocast("cpu", dtype=torch.bfloat16):
    for i, s in enumerate(stories):
        pkv = n = None
        site, base = {}, {}
        for asked in ("T", "F"):
            parts = [split(s, asked, Q[k][0].format(name=s.name)) for k in keys]
            if pkv is None:
                pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
            assert lm.tok.decode(lm.ids(parts[0][1])[-1]) == "."
            ckv, n2, hs = lm.extend_prefix(pkv, n, parts[0][1], hidden=True)
            site[asked] = hs[0, 0]                                   # (L+1, d) at the full stop
            ld, mass, _ = lm.run_suffixes(ckv, n2, [p[2] for p in parts])
            base[asked] = dict(zip(keys, ld.tolist()))
            tr = truth(s, asked)
            for k, l, m in zip(keys, ld.tolist(), mass.tolist()):
                rec.append((s.cond, asked, k, l, m, tr[Q[k][1]]))
        if s.cond in ("c1", "c3"):
            # run the false claim with the full stop's residual replaced, one layer per row
            parts = [split(s, "F", Q[k][0].format(name=s.name)) for k in PATCH_Q]
            R = len(PATCH_LAYERS)
            lm.clear_hooks()
            for r, l in enumerate(PATCH_LAYERS):
                def fn(h, r=r, l=l):
                    h = h.clone()
                    h[r, -1] = site["T"][l].to(h.dtype)
                    return h
                lm.add_hook(l, fn)
            ckv, n2, _ = lm.extend_prefix(pkv, n, parts[0][1], rows=R, hidden=False)
            lm.clear_hooks()
            ld, _, _ = lm.run_suffixes(ckv, n2, [p[2] for _ in range(R) for p in parts], cache_rows=R)
            ld = ld.numpy().reshape(R, len(PATCH_Q))
            for r, l in enumerate(PATCH_LAYERS):
                for j, k in enumerate(PATCH_Q):
                    prec.append((s.cond, l, k, base["F"][k], base["T"][k], float(ld[r, j])))
        if (i + 1) % 10 == 0:
            print(f"{i+1}/{len(stories)} stories  {time.time()-t0:.0f}s", flush=True)

conds = sorted({r[0] for r in rec})
print(f"\n{len(keep)} items. Cells: mean logit(Yes)-logit(No), asked claim first|second.   [agreement with target]")
print(f"{'question':8s}" + "".join(f"{c:>16s}" for c in conds) + "    agree")
for k in keys:
    cells = []
    for c in conds:
        a = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "T"]
        b = [r[3] for r in rec if r[0] == c and r[2] == k and r[1] == "F"]
        cells.append(f"{np.mean(a):+6.1f}|{np.mean(b):+6.1f}")
    rr = [r for r in rec if r[2] == k]
    print(f"{k:8s}" + "".join(f"{c:>16s}" for c in cells) + f"   {np.mean([(r[3] > 0) == (r[5] == 1) for r in rr]):6.2f}")
print("\nagreement with the target by condition")
print(f"{'question':8s}" + "".join(f"{c:>8s}" for c in conds))
for k in keys:
    print(f"{k:8s}" + "".join(
        f"{np.mean([(r[3] > 0) == (r[5] == 1) for r in rec if r[0] == c and r[2] == k]):8.2f}" for c in conds))
print("\npatching the full stop of the false claim's statement with that of the true claim's, at one layer:")
print("mean change of the answer / mean difference between the two claims' answers   (difference in brackets)")
for c in ("c1", "c3"):
    print(f"\n{c}   " + "".join(f"{'L' + str(l):>8s}" for l in PATCH_LAYERS) + "   [T - F]")
    for k in PATCH_Q:
        row = []
        for l in PATCH_LAYERS:
            rr = [r for r in prec if r[0] == c and r[1] == l and r[2] == k]
            num = np.mean([r[5] - r[3] for r in rr])
            den = np.mean([r[4] - r[3] for r in rr])
            row.append(f"{num / den:8.2f}")
        print(f"{k:5s}" + "".join(row) + f"   [{den:+.1f}]")
