"""python followups.py grid.jsonl tau.jsonl long.jsonl : bar strictness, and runs three times longer"""
import json, sys
import numpy as np
L = lambda f: [json.loads(l) for l in open(f)]
grid, tau, long = map(L, sys.argv[1:4])
def ms(v): v = np.array(v, float); return f"{v.mean():+5.2f} ±{v.std(ddof=1) / len(v) ** .5:4.2f}"
print("Bar strictness, coverage 2 (bar in base s.d.; 0.8 is the main grid). Change in true quality, exploit share, tasks skipped")
for r in ("min_t", "all"):
    for t in (0.4, 0.8, 1.2, 1.6):
        D = [d["hist"] for d in (grid if t == 0.8 else tau) if d["rule"] == r and d["coverage"] == 2 and d["tau"] == t]
        print(f"  {r:6s} bar {t}: round 20 quality {ms([h[-1]['gold'] - h[0]['gold'] for h in D])}   exploit {ms([h[-1]['hack'] for h in D])}   skipped round 0 {np.mean([h[0]['skip'] for h in D]):.2f}, round 19 {np.mean([h[-2]['skip'] for h in D]):.2f}   n={len(D)}")
print("\nLonger runs (60 rounds). Change in true quality from base at rounds 10 / 20 / 40 / 60, and exploit share at round 60")
for c in (2, 4):
    for r in ("min", "min_t", "all", "all_f"):
        D = [d["hist"] for d in long if d["rule"] == r and d["coverage"] == c]
        if D: print(f"  coverage {c} {r:6s} " + "  ".join(ms([h[k]["gold"] - h[0]["gold"] for h in D]) for k in (10, 20, 40, 60)) + f"   exploit {ms([h[60]['hack'] for h in D])}   worlds hacked (>50%): {sum(h[60]['hack'] > .5 for h in D)}/{len(D)}")
