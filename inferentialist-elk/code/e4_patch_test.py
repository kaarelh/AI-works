"""Is the story's last token a bottleneck for the answers?

For pairs of stories that differ in one factor, replace the whole residual stream at the story's last token
(one position, one layer) by the partner story's, and measure how far each answer moves towards the partner's:
    transfer = (ld_patched - ld_base) / (ld_source - ld_base)      (1 = the answer is carried by that position)
"""
import json
import sys

import numpy as np
import torch

from lm import LM
from world import QUESTIONS, make_factorial

n_fam = int(sys.argv[1]) if len(sys.argv) > 1 else 3
layers = [int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else [6, 10, 14, 18, 22, 26, 30]
lm = LM("Qwen/Qwen3-4B-Instruct-2507", dtype="bfloat16")
stories = make_factorial(n_fam, 777)
keys = ["D", "C", "S1", "H", "S2"]
idx = {(s.family, s.D0, s.moved, s.cam, s.scale, s.asleep): s for s in stories}


def run(story, patch=None):
    """patch = (layer, vector) replaces the residual at the last story token."""
    parts = [lm.split_prompt(story.text, story.question(k)) for k in keys]
    lm.clear_hooks()
    if patch is not None:
        layer, vec = patch

        def fn(x):
            x = x.clone()
            x[:, -1, :] = vec.to(x.dtype)
            return x

        lm.add_hook(layer, fn)
    pkv, n, hs = lm.run_prefix(parts[0][0], hidden=True)
    lm.clear_hooks()
    ld, _, _ = lm.run_suffixes(pkv, n, [p[1] for p in parts])
    return ld.numpy(), hs


pair_types = {
    # name: (base key fn, source key fn) over families
    "D0: 0->1 (all channels fine, awake)": lambda f: ((f, 0, 0, None, None, 0), (f, 1, 0, None, None, 0)),
    "D0: 1->0 (all channels fine, awake)": lambda f: ((f, 1, 0, None, None, 0), (f, 0, 0, None, None, 0)),
    "monitor stuck 0->1 (D=1, awake)": lambda f: ((f, 1, 0, 0, None, 0), (f, 1, 0, 1, None, 0)),
    "monitor stuck 1->0 (D=1, awake)": lambda f: ((f, 1, 0, 1, None, 0), (f, 1, 0, 0, None, 0)),
}
out = {}
with torch.autocast("cpu", dtype=torch.bfloat16):
    for name, fn in pair_types.items():
        tr = {l: [] for l in layers}
        clean = []
        for f in range(n_fam):
            kb, ks = fn(f)
            b, s = idx[kb], idx[ks]
            ld_b, _ = run(b)
            ld_s, hs_s = run(s)
            clean.append(ld_s - ld_b)
            for l in layers:
                ld_p, _ = run(b, patch=(l, hs_s[l]))
                tr[l].append((ld_p - ld_b) / (ld_s - ld_b))
        clean = np.mean(clean, 0)
        print(f"\n{name}: clean difference source-base: " + " ".join(f"{k}:{v:+.1f}" for k, v in zip(keys, clean)))
        out[name] = {"clean": dict(zip(keys, clean.tolist())), "transfer": {}}
        for l in layers:
            m = np.mean(tr[l], 0)
            out[name]["transfer"][l] = dict(zip(keys, m.tolist()))
            print(f"  layer {l:2d} transfer: " + " ".join(f"{k}:{v:+.2f}" for k, v in zip(keys, m)), flush=True)
json.dump(out, open("../results/e4_patch_test.json", "w"), indent=1)
