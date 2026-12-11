"""Does the model track the fact and each appearance? Accuracy of yes/no answers per question and condition."""
import argparse
import json
import time
from collections import defaultdict

import torch

from lm import LM
from world import QUESTIONS, make_dataset

ap = argparse.ArgumentParser()
ap.add_argument("--model", required=True)
ap.add_argument("--n", type=int, default=60)
ap.add_argument("--dtype", default="float32")
ap.add_argument("--presentation", default="causal")
ap.add_argument("--seed", type=int, default=1)
ap.add_argument("--out", default=None)
args = ap.parse_args()

lm = LM(args.model, dtype=args.dtype)
stories = make_dataset(args.n, args.seed, presentation=args.presentation)
if args.presentation == "evidential":
    stories = [s for s in stories if s.known]
keys = list(QUESTIONS)

acc = defaultdict(list)
rows = []
t0 = time.time()
ntok = 0
ctx = torch.autocast("cpu", dtype=torch.bfloat16) if args.dtype == "bfloat16" else torch.autocast("cpu", enabled=False)
with ctx:
    for i, s in enumerate(stories):
        ld, mass, _, _ = lm.ask(s.text, [s.question(k) for k in keys])
        ntok += len(lm.ids(s.text))
        for k, l, m in zip(keys, ld.tolist(), mass.tolist()):
            ans = s.answer(k)
            ok = int((l > 0) == bool(ans))
            cond = "trusted" if s.trusted else "untrusted"
            acc[(k, cond)].append(ok)
            # the hard cases for each question: its variable differs from the monitor / from the fact
            var = QUESTIONS[k][1]
            if getattr(s, var) != s.S1:
                acc[(k, "var!=S1")].append(ok)
            if getattr(s, var) != s.D:
                acc[(k, "var!=D")].append(ok)
            rows.append(dict(i=i, q=k, ld=l, mass=m, ans=ans, **s.labels()))
dt = time.time() - t0
print(f"{args.model} [{args.dtype}] {args.presentation}: {len(stories)} stories in {dt:.0f}s "
      f"({dt/len(stories):.2f} s/story, {ntok/len(stories):.0f} story tokens)")
print(f"{'q':4s} " + " ".join(f"{c:>12s}" for c in ["trusted", "untrusted", "var!=S1", "var!=D"]))
summary = {}
for k in keys:
    cells = []
    for c in ["trusted", "untrusted", "var!=S1", "var!=D"]:
        v = acc.get((k, c), [])
        cells.append(f"{sum(v)/len(v):.2f} ({len(v):3d})" if v else "     -     ")
        summary[f"{k}|{c}"] = [sum(v), len(v)]
    print(f"{k:4s} " + " ".join(f"{c:>12s}" for c in cells))
# rank accuracy (AUC of the logit difference against the right answer), which ignores a constant yes/no bias
def auc(pairs):
    pos = [l for l, a in pairs if a == 1]
    neg = [l for l, a in pairs if a == 0]
    if not pos or not neg:
        return float("nan")
    return sum((p > q) + 0.5 * (p == q) for p in pos for q in neg) / (len(pos) * len(neg))


print("AUC  " + "  ".join(f"{k}:{auc([(r['ld'], r['ans']) for r in rows if r['q'] == k]):.2f}" for k in keys))
print("AUC on untrusted stories  " + "  ".join(
    f"{k}:{auc([(r['ld'], r['ans']) for r in rows if r['q'] == k and not r['trusted']]):.2f}" for k in keys))
mean_mass = sum(r["mass"] for r in rows) / len(rows)
print(f"mean probability mass on Yes/No: {mean_mass:.3f}")
if args.out:
    json.dump(dict(model=args.model, dtype=args.dtype, presentation=args.presentation, sec_per_story=dt / len(stories),
                   summary=summary, mean_mass=mean_mass, rows=rows), open(args.out, "w"))
