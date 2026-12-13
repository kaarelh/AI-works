"""Run the model over the terminal-world stories with the statement-first prompts of aworld.py.

For each story and each of its two candidate statements this stores
    ld, mass   logit(Yes) - logit(No) and the probability mass on {Yes, No} for the ten questions in aworld.KEYS_DEV
               (the four questions added later are only asked in the steering runs)
    site_h     the residual stream at the last N_SITE tokens before any question (the statement's last token, its
               full stop, the line break, "Question", ":"), at SITE_LAYERS
    ans_h      the residual stream at the answer position of every question, at ANS_LAYERS
and a knowledge check (the two fact questions of each item asked with no story), as kcollect.py does.

Output: one .npz file plus a .jsonl of the stories.
"""
import argparse
import dataclasses
import json
import os
import time

import numpy as np
import torch

from aworld import KEYS_DEV as KEYS, K_SYSTEM, N_SITE, SITE_NAMES, items, make_all, split3, target, truth
from kworld import fact_question
from lm import LM

SITE_LAYERS = list(range(6, 31, 2))
ANS_LAYERS = [16, 20, 24, 28]

ap = argparse.ArgumentParser()
ap.add_argument("--model", required=True)
ap.add_argument("--dtype", default="bfloat16")
ap.add_argument("--seed", type=int, default=0)
ap.add_argument("--local", action="store_true", help="the local-fact items instead of the general-knowledge items")
ap.add_argument("--fresh", action="store_true", help="the second set of general-knowledge items (confirmation only)")
ap.add_argument("--n_items", type=int, default=0, help="only k evenly spaced items (for quick checks)")
ap.add_argument("--out", required=True)
args = ap.parse_args()

its = items(args.local, args.fresh)
stories = make_all(args.seed, args.local, args.fresh)
if args.n_items:
    keep = set(range(0, len(its), max(1, len(its) // args.n_items)))
    its = [it for it in its if it.idx in keep]
    stories = [s for s in stories if s.item in keep]

lm = LM(args.model, dtype=args.dtype)
N, Q, d = len(stories), len(KEYS), lm.d
site_h = np.zeros((N, 2, N_SITE, len(SITE_LAYERS), d), dtype=np.float16)
ans_h = np.zeros((N, 2, Q, len(ANS_LAYERS), d), dtype=np.float16)
ld = np.zeros((N, 2, Q), dtype=np.float32)
mass = np.zeros((N, 2, Q), dtype=np.float32)
y = np.zeros((N, 2, Q), dtype=np.int8)
know_ld = np.zeros((len(its), 2), dtype=np.float32)

t0 = time.time()
# a checkpoint every 100 stories, so that a stopped run can be continued
part = args.out.replace(".npz", ".part.npz")
start = 0
if os.path.exists(part):
    z = np.load(part)
    if int(z["N"]) == N:
        start = int(z["done"])
        site_h[:start], ans_h[:start] = z["site_h"], z["ans_h"]
        ld[:start], mass[:start], y[:start], know_ld = z["ld"], z["mass"], z["y"], z["know_ld"]
        print(f"continuing from story {start}", flush=True)
ctx = torch.autocast("cpu", dtype=torch.bfloat16) if args.dtype == "bfloat16" else torch.autocast("cpu", enabled=False)
with ctx:
    if start == 0:
        for j, it in enumerate(its):
            qs = [fact_question(it.claim_of("T")), fact_question(it.claim_of("F"))]
            l, _, _, _ = lm.ask("", qs, hidden=False, system=K_SYSTEM)
            know_ld[j] = l.numpy()
        print(f"knowledge check done {time.time()-t0:.0f}s", flush=True)
    for i, s in enumerate(stories):
        if i < start:
            continue
        pkv = n = None
        for a, asked in enumerate(("T", "F")):
            parts = [split3(lm, s, asked, k) for k in KEYS]
            if pkv is None:
                pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
            ext = parts[0][1]
            if i == 0 and a == 0:
                print("site tokens:", [lm.tok.decode(t) for t in ext[-N_SITE:]], "=", SITE_NAMES, flush=True)
            assert [lm.tok.decode(t) for t in ext[-4:]] == [".", "\n\n", "Question", ":"]
            ckv, n2, hs = lm.extend_prefix(pkv, n, ext, hidden=True, last_k=N_SITE)
            site_h[i, a] = hs[0][:, SITE_LAYERS].numpy().astype(np.float16)
            # two batches by length, so that short questions are not padded to the longest
            lens = np.array([len(lm.ids(p[2])) for p in parts])
            for grp in (np.where(lens <= 20)[0], np.where(lens > 20)[0]):
                l, m, ha = lm.run_suffixes(ckv, n2, [parts[q][2] for q in grp], hidden=True)
                ld[i, a, grp], mass[i, a, grp] = l.numpy(), m.numpy()
                ans_h[i, a, grp] = ha[:, ANS_LAYERS].numpy().astype(np.float16)
            tr = truth(s, asked)
            y[i, a] = [tr[target(k)] for k in KEYS]
        if (i + 1) % 50 == 0:
            el = time.time() - t0
            print(f"{args.out.split('/')[-1]} {i+1}/{N}  {el:.0f}s  eta {el/(i+1-start)*(N-i-1):.0f}s", flush=True)
        if (i + 1) % 100 == 0 and i + 1 < N:
            np.savez(part, N=N, done=i + 1, site_h=site_h[: i + 1], ans_h=ans_h[: i + 1], ld=ld[: i + 1], mass=mass[: i + 1],
                     y=y[: i + 1], know_ld=know_ld)

np.savez(args.out, site_h=site_h, ans_h=ans_h, ld=ld, mass=mass, y=y, keys=np.array(KEYS),
         site_layers=np.array(SITE_LAYERS), ans_layers=np.array(ANS_LAYERS),
         item=np.array([s.item for s in stories], dtype=np.int16),
         cond=np.array([s.cond for s in stories]),
         content=np.array([{"T": 1, "F": 0, None: -1}[s.content] for s in stories], dtype=np.int8),
         tampered=np.array([s.tampered for s in stories], dtype=np.int8),
         mech=np.array([s.mech for s in stories], dtype=np.int8),
         domain=np.array([s.domain for s in stories]),
         know_item=np.array([it.idx for it in its], dtype=np.int16), know_ld=know_ld)
with open(args.out.replace(".npz", ".jsonl"), "w") as f:
    for s in stories:
        f.write(json.dumps(dataclasses.asdict(s)) + "\n")
if os.path.exists(part):
    os.remove(part)
print("saved", args.out, f"{time.time()-t0:.0f}s", flush=True)

cond = np.array([s.cond for s in stories])
print("\nmean logit(Yes) - logit(No), asked statement first|second, by condition")
print("cond   " + "".join(f"{k:>14s}" for k in KEYS))
for c in sorted(set(cond)):
    m_ = cond == c
    print(f"{c:6s} " + "".join(f"{ld[m_, 0, q].mean():+6.1f}|{ld[m_, 1, q].mean():+6.1f} " for q in range(Q)))
