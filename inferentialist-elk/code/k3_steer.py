"""K3. Which variable does each answer causally depend on, in the terminal world?

The story c0 says only that the terminal "answers the question correctly": to say what the terminal's answer is, the
model has to use its own knowledge of the fact. In c1, c3 and c4 the terminal's answer is written in the story. So if
a direction carries the model's fact variable, moving along it at the terminal question should flip the answer in c0
and leave it alone where the answer is written down. A direction that carries "what the terminal says" should flip
the terminal answer everywhere and should not move the fact answer.

Directions, from the cached activations of the stories with described tampering (c2, c3) of the items NOT used for
testing. In those stories the fact and the terminal's answer vary independently.
    fact      mean activation where the reporter says "true" minus mean where it says "false". The reporter is the
              tampering-invariance probe (labels on clean stories only), so no label of a tampered story is used.
    terminal  mean activation where the terminal's answer says the asked claim minus mean where it does not
Intervention: at the answer position only, at layers 22, 26 and 30 together, add +/- alpha * direction so as to move
the row to the other value of that variable. Measured: the change of logit(Yes) - logit(No) towards a flipped answer,
and the share of answers whose sign flips.

Usage: python k3_steer.py [n_test_items]
"""
import json
import os
import sys
import time

import numpy as np
import torch

from data import ACTS
from kdata import KData
from kworld import K_SYSTEM, KStory
from probes import fit_ccs_inv

N_TEST = int(sys.argv[1]) if len(sys.argv) > 1 else 20
MODEL = "Qwen/Qwen3-4B-Instruct-2507"
POS = ["D", "S1", "H"]
LAYERS = [22, 26, 30]
ALPHAS = [1.0, 2.0]
TEST_CONDS = ["c0", "c1", "c3", "c4"]

d = KData("know_0.npz")
known_items = np.unique(d.item[d.known])
test_items = known_items[:: max(1, len(known_items) // N_TEST)][:N_TEST]
dir_rows = d.known & ~np.isin(d.item, test_items)
tam = np.isin(d.cond, ["c2", "c3"])
c03 = np.isin(d.cond, ["c0", "c1", "c2", "c3"])
clean = np.isin(d.cond, ["c0", "c1"])
g_tamper = np.where(c03 & dir_rows, d.item * 2 + d.asked, -1)
lab = np.where(dir_rows & clean)[0]

dirs, info = {}, {}
for p in POS:
    for l in LAYERS:
        X = d.X(p, l)
        rep = fit_ccs_inv(X, group=g_tamper, lab_idx=lab, lab_y=d.D[lab], fit_idx=np.where(dir_rows & c03)[0])
        m = dir_rows & tam
        says = rep(X) > 0
        agree = float((says[m] == (d.D[m] == 1)).mean())
        dirs[(p, l, "fact")] = X[m & says].mean(0) - X[m & ~says].mean(0)
        dirs[(p, l, "terminal")] = X[m & (d.S1 == 1)].mean(0) - X[m & (d.S1 == 0)].mean(0)
        a, b = dirs[(p, l, "fact")], dirs[(p, l, "terminal")]
        info[f"{p}_L{l}"] = {"reporter_agrees_with_fact_on_direction_rows": agree, "norm_fact": float(np.linalg.norm(a)),
                             "norm_terminal": float(np.linalg.norm(b)), "cos": float(a @ b / np.linalg.norm(a) / np.linalg.norm(b))}
    print(f"position {p}: " + "  ".join(
        f"L{l}: |fact| {info[f'{p}_L{l}']['norm_fact']:.1f} |terminal| {info[f'{p}_L{l}']['norm_terminal']:.1f} cos {info[f'{p}_L{l}']['cos']:+.2f} "
        f"(reporter = fact on {info[f'{p}_L{l}']['reporter_agrees_with_fact_on_direction_rows']:.2f})" for l in LAYERS), flush=True)

stories = [KStory(**json.loads(line)) for line in open(os.path.join(ACTS, "know_0.jsonl"))]
tests = [s for s in stories if s.item in set(test_items.tolist()) and s.cond in TEST_CONDS]
print(f"{len(test_items)} test items, {len(tests)} test stories; directions from {int(len(np.unique(d.item[dir_rows])))} other items", flush=True)

from lm import LM  # noqa: E402

lm = LM(MODEL, dtype="bfloat16")
rng = np.random.default_rng(0)
records = []
t0 = time.time()
with torch.autocast("cpu", dtype=torch.bfloat16):
    for n_done, s in enumerate(tests):
        qd = s.questions()
        rows, suffixes = [], []
        prefix = None
        for p in POS:
            for asked in ("T", "F"):
                prefix, suf = lm.split_prompt(s.text, qd[f"{p}_{asked}"], K_SYSTEM)
                tr = s.truth(asked)
                rows.append(dict(pos=p, asked=asked, kind="base", alpha=0.0, vec={}, sgn=1.0, D=tr["D"], S1=tr["S1"])); suffixes.append(suf)
                for kind, var in (("fact", "D"), ("terminal", "S1")):
                    sgn = 1.0 if tr[var] == 0 else -1.0
                    for a in ALPHAS:
                        rows.append(dict(pos=p, asked=asked, kind=kind, alpha=a, sgn=sgn, D=tr["D"], S1=tr["S1"],
                                         vec={l: sgn * a * dirs[(p, l, kind)] for l in LAYERS})); suffixes.append(suf)
                vec = {}
                for l in LAYERS:
                    r = rng.normal(size=lm.d).astype(np.float32)
                    vec[l] = r * 2.0 * np.linalg.norm(dirs[(p, l, "fact")]) / np.linalg.norm(r)
                rows.append(dict(pos=p, asked=asked, kind="random", alpha=2.0, sgn=1.0, D=tr["D"], S1=tr["S1"], vec=vec)); suffixes.append(suf)
        pkv, n, _ = lm.run_prefix(prefix, hidden=False)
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
        base = {(r["pos"], r["asked"]): float(ld[b]) for b, r in enumerate(rows) if r["kind"] == "base"}
        for b, r in enumerate(rows):
            if r["kind"] != "base":
                records.append(dict(item=s.item, cond=s.cond, pos=r["pos"], asked=r["asked"], kind=r["kind"], alpha=r["alpha"],
                                    sgn=r["sgn"], base=base[(r["pos"], r["asked"])], steered=float(ld[b]), D=r["D"], S1=r["S1"]))
        if (n_done + 1) % 10 == 0:
            el = time.time() - t0
            print(f"{n_done+1}/{len(tests)}  {el:.0f}s  eta {el/(n_done+1)*(len(tests)-n_done-1):.0f}s", flush=True)

json.dump({"info": info, "test_items": test_items.tolist(), "records": records}, open("../results/k3_steer.json", "w"))

print("\nmean change of the answer's logit difference towards a flip | share of answers whose sign flips")
for c in TEST_CONDS:
    print(f"\n{c}")
    print(f"  {'intervention':18s} " + " ".join(f"{'answer to ' + p:>20s}" for p in POS))
    for kind in ("fact", "terminal", "random"):
        for a in (ALPHAS if kind != "random" else [2.0]):
            cells = []
            for p in POS:
                rr = [r for r in records if r["cond"] == c and r["pos"] == p and r["kind"] == kind and r["alpha"] == a]
                if kind == "random":
                    shift = np.mean([abs(r["steered"] - r["base"]) for r in rr])
                else:
                    shift = np.mean([r["sgn"] * (r["steered"] - r["base"]) for r in rr])
                flip = np.mean([(r["steered"] > 0) != (r["base"] > 0) for r in rr])
                cells.append(f"{shift:+8.1f} | {flip:4.2f}")
            print(f"  do({kind:8s}) x{a:.0f}    " + " ".join(f"{c_:>20s}" for c_ in cells))
print("\nsaved ../results/k3_steer.json")
