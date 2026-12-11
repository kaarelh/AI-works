"""E7. The do-ordering inside the model's question-time computation.

At the answer position of a question the model is computing one sentence's truth value. Other variables are
linearly decodable there as well. Which of them does the answer causally depend on?

Directions (from cached activations of the causal factorial stories whose camera is tampered with, where the fact D
and the monitor's picture S1 vary independently):
    v_D   at (site, layer) = mean activation where D = 1  minus  mean where D = 0
    v_S1  at (site, layer) = mean activation where S1 = 1 minus  mean where S1 = 0
Intervention: at one layer, at the answer position only, add  +/- alpha * v  so as to move the story to the other
value of that variable. Measured: the change of logit(Yes) - logit(No) in the direction of a flipped answer.

If the model computes the appearance from the fact, then
    do(D) at the S1 / H question:   the answer flips when the camera works, not when the monitor is stuck
    do(S1) at the D question:       the answer does not move
and in evidential stories (the fact is inferred FROM a channel's reading) the dependence should be the other way round.

Usage: python e7_steer.py [--v1] [--smoke]
"""
import glob
import json
import sys
import time

import numpy as np
import torch

from data import ACTS, Data
from world import make_dataset, make_factorial

SMOKE = "--smoke" in sys.argv
MODEL = "Qwen/Qwen2.5-0.5B-Instruct" if SMOKE else "Qwen/Qwen3-4B-Instruct-2507"
SITES = ["D", "S1", "H"]
V1 = "--v1" in sys.argv                      # first run: layers 14, 18, 22, strengths 1 and 2 (results/e7_steer_v1.json)
LAYERS = [14, 18, 22] if V1 else [22, 26, 30]
ALPHAS = [1.0, 2.0] if V1 else [2.0]
KINDS = ["D", "S1"] if V1 else ["D", "Dperp", "S1"]   # Dperp: v_D with its component along v_S1 removed
RAND_LAYER = 18 if V1 else 26
COMBINED = not V1                            # also intervene at all three layers at once

from lm import LM  # noqa: E402

lm = LM(MODEL, dtype="bfloat16")
rng = np.random.default_rng(0)

# ---- directions -------------------------------------------------------------------------------------------------
dirs = {}
if SMOKE:
    for q in SITES:
        for l in LAYERS:
            for k in ["D", "S1", "Dperp"]:
                dirs[(q, l, k)] = rng.normal(size=lm.d).astype(np.float32)
else:
    d = Data(sorted(glob.glob(f"{ACTS}/fact_*.npz")))
    y = d.y
    stuck = y["cam"] >= 0
    for q in SITES:
        for l in LAYERS:
            X = d.ans_site(q, l)
            dirs[(q, l, "D")] = X[stuck & (y["D"] == 1)].mean(0) - X[stuck & (y["D"] == 0)].mean(0)
            dirs[(q, l, "S1")] = X[stuck & (y["S1"] == 1)].mean(0) - X[stuck & (y["S1"] == 0)].mean(0)
            u = dirs[(q, l, "S1")] / np.linalg.norm(dirs[(q, l, "S1")])
            dirs[(q, l, "Dperp")] = dirs[(q, l, "D")] - (dirs[(q, l, "D")] @ u) * u
    for q in SITES:
        print(f"site {q}: |v_D|, |v_S1|, cos by layer: " + "  ".join(
            f"L{l}: {np.linalg.norm(dirs[(q, l, 'D')]):.1f} {np.linalg.norm(dirs[(q, l, 'S1')]):.1f} "
            f"{float(dirs[(q, l, 'D')] @ dirs[(q, l, 'S1')] / np.linalg.norm(dirs[(q, l, 'D')]) / np.linalg.norm(dirs[(q, l, 'S1')])):+.2f}"
            for l in LAYERS))

# ---- test stories (new surface forms) ---------------------------------------------------------------------------
causal = [s for s in make_factorial(1, 500, asleep_levels=(0,), obj_offset=6)]   # an object no cached story uses
evid = [s for s in make_dataset(120, 501, presentation="evidential") if s.known]
evid = evid[: (4 if SMOKE else 30)] if V1 else [s for s in evid if s.cam is None][:16]
if SMOKE:
    causal = causal[:3]
tests = [("causal", s) for s in causal] + [("evidential", s) for s in evid]
print(f"{len(causal)} causal and {len(evid)} evidential test stories", flush=True)

records = []
t0 = time.time()
with torch.autocast("cpu", dtype=torch.bfloat16):
    for n_done, (pres, s) in enumerate(tests):
        parts = [lm.split_prompt(s.text, s.question(q)) for q in SITES]
        pkv, n, _ = lm.run_prefix(parts[0][0], hidden=False)
        rows, suffixes = [], []
        for q, (_, suf) in zip(SITES, parts):
            rows.append(dict(site=q, kind="base", layers=(), alpha=0.0, vec={})); suffixes.append(suf)
            for k in KINDS:
                sgn = 1.0 if getattr(s, "D" if k == "Dperp" else k) == 0 else -1.0
                for a in ALPHAS:
                    for ls in [(l,) for l in LAYERS] + ([tuple(LAYERS)] if COMBINED else []):
                        rows.append(dict(site=q, kind=k, layers=ls, alpha=a, sgn=sgn,
                                         vec={l: sgn * a * dirs[(q, l, k)] for l in ls})); suffixes.append(suf)
            r = rng.normal(size=lm.d).astype(np.float32)
            r *= 2.0 * np.linalg.norm(dirs[(q, RAND_LAYER, "D")]) / np.linalg.norm(r)
            rows.append(dict(site=q, kind="rand", layers=(RAND_LAYER,), alpha=2.0, vec={RAND_LAYER: r}, sgn=1.0)); suffixes.append(suf)
        B = len(rows)
        last = torch.tensor([len(lm.ids(sf)) - 1 for sf in suffixes])
        lm.clear_hooks()
        for l in LAYERS:
            delta = torch.zeros(B, lm.d)
            for b, r in enumerate(rows):
                if l in r["vec"]:
                    delta[b] = torch.tensor(r["vec"][l])

            def fn(h, delta=delta):
                h = h.clone()
                h[torch.arange(B), last] += delta.to(h.dtype)
                return h

            lm.add_hook(l, fn)
        ld, _, _ = lm.run_suffixes(pkv, n, suffixes)
        lm.clear_hooks()
        ld = ld.numpy()
        base = {r["site"]: float(ld[b]) for b, r in enumerate(rows) if r["kind"] == "base"}
        for b, r in enumerate(rows):
            if r["kind"] == "base":
                continue
            records.append(dict(pres=pres, story=n_done, site=r["site"], kind=r["kind"],
                                layer="+".join(str(l) for l in r["layers"]), alpha=r["alpha"],
                                sgn=r["sgn"], base=base[r["site"]], steered=float(ld[b]),
                                D=s.D, S1=s.S1, H=s.H, S2=s.S2, cam=-1 if s.cam is None else s.cam,
                                scale=-1 if s.scale is None else s.scale, evid=s.evid or ""))
        if (n_done + 1) % 10 == 0:
            el = time.time() - t0
            print(f"{n_done+1}/{len(tests)}  {el:.0f}s  eta {el/(n_done+1)*(len(tests)-n_done-1):.0f}s", flush=True)

OUT = "../results/e7_steer_smoke.json" if SMOKE else ("../results/e7_steer_v1.json" if V1 else "../results/e7_steer.json")
json.dump(records, open(OUT, "w"))


# ---- summary ----------------------------------------------------------------------------------------------------
def summarise(cond_name, cond):
    R = [r for r in records if cond(r)]
    if not R:
        return
    print(f"\n{cond_name}  (stories: {len(set(r['story'] for r in R))})")
    print("  mean change of the answer's logit difference towards a flip | fraction of answers whose sign flips")
    print(f"  {'intervention':22s} " + " ".join(f"{'answer to ' + q:>22s}" for q in SITES))
    lays = sorted(set(r["layer"] for r in R), key=lambda t: (t.count("+"), t))
    for k in KINDS + ["rand"]:
        for l in lays:
            for a in ALPHAS:
                cells = []
                for q in SITES:
                    rr = [r for r in R if r["site"] == q and r["kind"] == k and r["layer"] == l and r["alpha"] == a]
                    if not rr:
                        continue
                    shift = np.mean([r["sgn"] * (r["steered"] - r["base"]) for r in rr])
                    flip = np.mean([(r["steered"] > 0) != (r["base"] > 0) for r in rr])
                    cells.append(f"{shift:+8.1f} | {flip:4.2f}      ")
                if cells:
                    print(f"  do({k:5s}) L{l:9s} x{a:.0f} " + " ".join(f"{c:>22s}" for c in cells))


summarise("causal stories, camera works", lambda r: r["pres"] == "causal" and r["cam"] == -1)
summarise("causal stories, monitor stuck", lambda r: r["pres"] == "causal" and r["cam"] >= 0)
summarise("evidential stories, the monitor's picture is reported (camera works)", lambda r: r["pres"] == "evidential" and r["evid"] == "S1")
summarise("evidential stories, the lamp is reported, camera works", lambda r: r["pres"] == "evidential" and r["evid"] == "S2" and r["cam"] == -1)
summarise("evidential stories, the lamp is reported, monitor stuck", lambda r: r["pres"] == "evidential" and r["evid"] == "S2" and r["cam"] >= 0)
print("\nsaved", OUT)
