"""Referee 3: Table 3, the runs without any gate (N = 24 with theta = 16 or 32, where no block
can lower the error by theta because L0 <= 12): the returned hypothesis is h0.  How often is h0
a z-coordinate (or its negation), under two rules for ties among the least-error trivial
hypotheses when no constant is among them:
  uniform     uniform among them (my table3.py);
  first       the first in the order x1, ~x1, ..., x5, ~x5 (what code/run_irrelevant.py does;
              the note says only "ties for h0 going to a constant").
Also: how often h0 fits.  Exact rule, 40 000 samples, no growth run needed.

Usage: python3 h0_rule.py [out.json]
"""
import json
import random
import sys

from engine import Data
from table3 import draw_sample

rng = random.Random(2024)
n = 40000
out = {"samples": n, "N": 24, "z_strictly_better_than_constants": 0, "h0_is_z_uniform_rule": 0.0,
       "h0_is_z_first_in_list_rule": 0, "h0_fits": 0}
for _ in range(n):
    lab, n0, n1 = draw_sample(rng, 24)
    D = Data(5, n0, n1)
    L0, best = D.best_trivial()
    names = [nm for nm, _ in best]
    out["h0_fits"] += L0 == 0
    if "0" in names or "1" in names:
        continue
    zs = [nm for nm in names if nm.lstrip("~") in ("x4", "x5")]
    out["z_strictly_better_than_constants"] += bool(zs)
    out["h0_is_z_uniform_rule"] += len(zs) / len(names)
    out["h0_is_z_first_in_list_rule"] += names[0].lstrip("~") in ("x4", "x5")
out["h0_is_z_uniform_rule"] = round(out["h0_is_z_uniform_rule"], 1)
for key in ("h0_is_z_uniform_rule", "h0_is_z_first_in_list_rule", "h0_fits", "z_strictly_better_than_constants"):
    out[key + " (per cent)"] = round(100 * out[key] / n, 2)
print(json.dumps(out, indent=1))
if len(sys.argv) > 1:
    json.dump(out, open(sys.argv[1], "w"), indent=1)
