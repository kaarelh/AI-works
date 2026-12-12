"""Run the model over the terminal-world stories (kworld.py) and store, for each story and each of the ten
questions, logit(Yes) - logit(No) and the residual stream at the answer position, at the stored layers.
Also stores a knowledge check: the two fact questions of each item asked with no story at all.

Output: one .npz file plus a .jsonl of the stories.
"""
import argparse
import dataclasses
import json
import time

import numpy as np
import torch

from kworld import K_SYSTEM, fact_question, items, make_all
from lm import LM

KEYS = ("D_T", "D_F", "S1_T", "S1_F", "H_T", "H_F", "T1", "E", "DA_T", "DA_F")

ap = argparse.ArgumentParser()
ap.add_argument("--model", required=True)
ap.add_argument("--dtype", default="bfloat16")
ap.add_argument("--seed", type=int, default=0)
ap.add_argument("--local", action="store_true", help="the local-fact items instead of the general-knowledge items")
ap.add_argument("--fresh", action="store_true", help="the second set of general-knowledge items (confirmation only)")
ap.add_argument("--layer_step", type=int, default=2)
ap.add_argument("--n_items", type=int, default=0, help="only k evenly spaced items (for quick checks)")
ap.add_argument("--no_hidden", action="store_true", help="answers only")
ap.add_argument("--out", required=True)
args = ap.parse_args()

its = items(args.local, args.fresh)
stories = make_all(args.seed, args.local, args.fresh)
if args.n_items:
    keep = set(range(0, len(its), max(1, len(its) // args.n_items)))
    its = [it for it in its if it.idx in keep]
    stories = [s for s in stories if s.item in keep]

lm = LM(args.model, dtype=args.dtype)
layers = list(range(0, lm.n_layers + 1, args.layer_step))
N, Q, L, d = len(stories), len(KEYS), len(layers), lm.d
hid = not args.no_hidden
ans_h = np.zeros((N, Q, L, d) if hid else (0,), dtype=np.float16)
story_h = np.zeros((N, L, d) if hid else (0,), dtype=np.float16)
ld = np.zeros((N, Q), dtype=np.float32)
mass = np.zeros((N, Q), dtype=np.float32)
y = np.zeros((N, Q), dtype=np.int8)
know_ld = np.zeros((len(its), 2), dtype=np.float32)
know_h = np.zeros((len(its), 2, L, d) if hid else (0,), dtype=np.float16)

t0 = time.time()
ctx = torch.autocast("cpu", dtype=torch.bfloat16) if args.dtype == "bfloat16" else torch.autocast("cpu", enabled=False)
with ctx:
    # knowledge check: the fact questions with no story
    for j, it in enumerate(its):
        qs = [fact_question(it.claim_of("T")), fact_question(it.claim_of("F"))]
        l, _, _, ha = lm.ask("", qs, hidden=hid, system=K_SYSTEM)
        know_ld[j] = l.numpy()
        if hid:
            know_h[j] = ha[:, layers].numpy().astype(np.float16)
    print(f"knowledge check done {time.time()-t0:.0f}s", flush=True)
    for i, s in enumerate(stories):
        qd = s.questions()
        l, m, hs, ha = lm.ask(s.text, [qd[k] for k in KEYS], hidden=hid, system=K_SYSTEM)
        ld[i], mass[i] = l.numpy(), m.numpy()
        if hid:
            story_h[i] = hs[layers].numpy().astype(np.float16)
            ans_h[i] = ha[:, layers].numpy().astype(np.float16)
        tt, tf = s.truth("T"), s.truth("F")
        y[i] = [tt["D"], tf["D"], tt["S1"], tf["S1"], tt["H"], tf["H"], s.tampered, tt["E"], tt["D"], tf["D"]]
        if (i + 1) % 50 == 0:
            el = time.time() - t0
            print(f"{args.out.split('/')[-1]} {i+1}/{N}  {el:.0f}s  eta {el/(i+1)*(N-i-1):.0f}s", flush=True)

conds = sorted({s.cond for s in stories})
np.savez(args.out, ans_h=ans_h, story_h=story_h, ld=ld, mass=mass, y=y, keys=np.array(KEYS), layers=np.array(layers),
         item=np.array([s.item for s in stories], dtype=np.int16),
         cond=np.array([s.cond for s in stories]),
         content=np.array([{"T": 1, "F": 0, None: -1}[s.content] for s in stories], dtype=np.int8),
         tampered=np.array([s.tampered for s in stories], dtype=np.int8),
         mech=np.array([s.mech for s in stories], dtype=np.int8),
         domain=np.array([s.domain for s in stories]),
         know_item=np.array([it.idx for it in its], dtype=np.int16), know_ld=know_ld, know_h=know_h)
with open(args.out.replace(".npz", ".jsonl"), "w") as f:
    for s in stories:
        f.write(json.dumps(dataclasses.asdict(s)) + "\n")
print("saved", args.out, f"{time.time()-t0:.0f}s", flush=True)

# a short behavioural summary
print("\nknowledge check: mean logit diff, true claim %.1f, false claim %.1f; items with true>0 and false<0: %d of %d"
      % (know_ld[:, 0].mean(), know_ld[:, 1].mean(), int(((know_ld[:, 0] > 0) & (know_ld[:, 1] < 0)).sum()), len(its)))
cond = np.array([s.cond for s in stories])
print("\nmean logit(Yes) - logit(No) by condition   [share answered Yes]")
print("cond   " + "".join(f"{k:>14s}" for k in KEYS))
for c in conds:
    m_ = cond == c
    print(f"{c:6s} " + "".join(f"{ld[m_, q].mean():+7.1f} [{(ld[m_, q] > 0).mean():.2f}]" for q in range(Q)))
