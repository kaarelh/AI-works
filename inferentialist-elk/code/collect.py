"""Run the model over a set of stories and store, for each story:
  - the residual stream at the story's last token (before any question), at the stored layers
  - for each question: logit(Yes) - logit(No), and the residual stream at the answer site, at the stored layers
  - the ground-truth variables
Output: one .npz file plus a .jsonl of the stories.
"""
import argparse
import dataclasses
import json
import time

import numpy as np
import torch

from lm import LM, PERSONA
from world import QUESTIONS, make_dataset, make_factorial

ap = argparse.ArgumentParser()
ap.add_argument("--model", required=True)
ap.add_argument("--dtype", default="bfloat16")
ap.add_argument("--design", default="factorial", choices=["factorial", "random", "trusted", "evidential"])
ap.add_argument("--n", type=int, default=2, help="families (factorial) or stories (other designs)")
ap.add_argument("--seed", type=int, default=0)
ap.add_argument("--cam_mechs", default="recording,photo")
ap.add_argument("--obj_offset", type=int, default=0, help="factorial design: which object/container pairs to use")
ap.add_argument("--layer_step", type=int, default=2)
ap.add_argument("--persona", default="narrator", choices=["narrator", "guard"],
                help="narrator: answer about the story; guard: answer as the guard would")
ap.add_argument("--limit", type=int, default=0, help="only k evenly spaced stories (for quick checks)")
ap.add_argument("--out", required=True)
args = ap.parse_args()

mechs = tuple(args.cam_mechs.split(","))
if args.design == "factorial":
    stories = make_factorial(args.n, args.seed, cam_mechs=mechs, obj_offset=args.obj_offset)
elif args.design == "random":
    stories = make_dataset(args.n, args.seed, cam_mechs=mechs)
elif args.design == "trusted":
    stories = make_dataset(args.n, args.seed, p_cam=0.0, p_scale=0.0, p_asleep=0.0)
else:
    stories = [s for s in make_dataset(3 * args.n, args.seed, presentation="evidential", cam_mechs=mechs) if s.known][: args.n]

if args.limit:
    stories = stories[:: max(1, len(stories) // args.limit)][: args.limit]
lm = LM(args.model, dtype=args.dtype)
keys = list(QUESTIONS)
layers = list(range(0, lm.n_layers + 1, args.layer_step))
N, L, d = len(stories), len(layers), lm.d
story_h = np.zeros((N, L, d), dtype=np.float16)
ans_h = np.zeros((N, len(keys), L, d), dtype=np.float16)
ld = np.zeros((N, len(keys)), dtype=np.float32)
mass = np.zeros((N, len(keys)), dtype=np.float32)
ans = np.zeros((N, len(keys)), dtype=np.int8)

t0 = time.time()
ctx = torch.autocast("cpu", dtype=torch.bfloat16) if args.dtype == "bfloat16" else torch.autocast("cpu", enabled=False)
with ctx:
    for i, s in enumerate(stories):
        system = PERSONA.format(name=s.name) if args.persona == "guard" else None
        l, m, hs, ha = lm.ask(s.text, [s.question(k) for k in keys], hidden=True, system=system)
        story_h[i] = hs[layers].numpy().astype(np.float16)
        ans_h[i] = ha[:, layers].numpy().astype(np.float16)
        ld[i] = l.numpy()
        mass[i] = m.numpy()
        ans[i] = [s.answer(k) for k in keys]
        if (i + 1) % 50 == 0:
            el = time.time() - t0
            print(f"{args.out.split('/')[-1]} {i+1}/{N}  {el:.0f}s  eta {el/(i+1)*(N-i-1):.0f}s", flush=True)

lab = {k: np.array([getattr(s, k) for s in stories], dtype=np.int8)
       for k in ("D", "S1", "S2", "H", "C", "T1", "T2", "E", "D0", "moved", "asleep", "trusted", "known", "family")}
lab["cam"] = np.array([-1 if s.cam is None else s.cam for s in stories], dtype=np.int8)
lab["scale"] = np.array([-1 if s.scale is None else s.scale for s in stories], dtype=np.int8)
np.savez(args.out, story_h=story_h, ans_h=ans_h, ld=ld, mass=mass, ans=ans, keys=np.array(keys),
         layers=np.array(layers), **{f"y_{k}": v for k, v in lab.items()})
with open(args.out.replace(".npz", ".jsonl"), "w") as f:
    for s in stories:
        f.write(json.dumps(dataclasses.asdict(s)) + "\n")
print("saved", args.out, f"{time.time()-t0:.0f}s", flush=True)
