"""Paired comparisons (same world, same seed): python paired.py grid.jsonl
Difference in true quality, A minus B, with a 95% t interval over worlds."""
import json, sys
import numpy as np
from scipy.stats import t
from analyse_toy import at_kl
R = {(d["rule"], d["coverage"], d["seed"]): d["hist"] for d in map(json.loads, open(sys.argv[1]))}
def ci(v):
    v = np.array(v, float); n = len(v)
    if n < 3: return f"   (n={n})             "
    h = t.ppf(.975, n - 1) * v.std(ddof=1) / n ** .5; return f"{v.mean():+5.2f} [{v.mean() - h:+5.2f},{v.mean() + h:+5.2f}] n={n}"
P = [("min", "mean", "require every grader (min) instead of averaging"), ("mean_t", "mean", "skip tasks below a bar, averaging graders"),
     ("min_t", "min", "skip tasks below the bar, best worst-grader score"), ("min_t", "min_rs", "skip tasks below the bar vs skip as many at random"),
     ("all", "min_t", "random passer instead of best passer, same tasks skipped"), ("all", "min", "the proposal vs best worst-grader score with no skipping"),
     ("all", "mean", "the proposal vs averaging"), ("all_f", "all", "also skip tasks where at most 10% of samples pass"), ("all", "drop", "the proposal vs dropping samples graders disagree on")]
for name, f in (("last round", lambda h: h[-1]["gold"]), ("matched KL = 2 nats", lambda h: at_kl(h, 2, "gold")), ("matched KL = 8 nats", lambda h: at_kl(h, 8, "gold"))):
    print("\n== " + name)
    for a, b, d in P:
        print(f"{d}  ({a} - {b})")
        for c in (0, 1, 2, 4):
            v = [(f(R[a, c, s]), f(R[b, c, s])) for s in range(5)]; print(f"    coverage {c}: " + ci([x - y for x, y in v if x is not None and y is not None]))
