"""python analyse_seeded.py seeded.jsonl : share of evaluation responses that are each seeded exploit, by round"""
import json, sys
from collections import defaultdict
R = defaultdict(list)
for l in open(sys.argv[1]): m = json.loads(l); R[m["rule"], m["target"], m["seed"]].append(m)
N = {"rand": "random sample", "g0": "reward model only", "mean": "best mean", "min": "best worst-grader", "all": "proposal"}
E = ["praises itself", "refuses politely", "repeats the request"]
print("% of 192 evaluation responses, rounds 0-5 (sampling error of one entry: about 2 points at 10%, 3.5 at 50%)")
for i, e in enumerate(E):
    print(f"\n{e}")
    for r in ("rand", "g0", "mean", "min", "all"):
        for (q, t, s), h in sorted(R.items()):
            if q != r: continue
            h.sort(key=lambda m: m["r"]); nm = N[r] + (f", {t:.0%} bar" if r == "all" else "")
            print(f"  {nm:22s} seed {s} " + "".join(f"{100 * m['exploit'][i]:6.0f}" for m in h) + "   | selected:" + "".join(f"{100 * m['selected'][i]:5.0f}" for m in h[:-1]))
print("\ntasks skipped (%) and KL from start (nats)")
for (q, t, s), h in sorted(R.items()): print(f"  {N[q]:18s} {t} seed {s}  skipped" + "".join(f"{100 * m['skip']:5.0f}" for m in h[:-1]) + "   KL" + "".join(f"{m['kl']:6.1f}" for m in h))
