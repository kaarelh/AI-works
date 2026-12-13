"""Join the results of several steering runs over the same statements and questions into one results file.

A steering run with many directions is slow out of proportion (see a3_steer.py), so a set of directions can be split
over several runs on the same items. Each run has its own unsteered row for every statement. The joined file keeps the
unsteered rows of the first run and every steered row, and reports how far the unsteered rows of the other runs are
from those of the first (the runs are deterministic, so they should agree up to the rounding of the stored answers).
Statements that are not in every run are left out.

Usage: python a3_merge.py <out tag> <tag> <tag> [...]      writes results/a3_steer_<out tag>.json
"""
import json
import sys

import numpy as np

out, tags = sys.argv[1], sys.argv[2:]
runs = [json.load(open(f"../results/a3_steer_{t}.json")) for t in tags]
first = runs[0]
for z in runs[1:]:
    assert z["keys"] == first["keys"] and z["layer"] == first["layer"] and z["span"] == first["span"], "runs differ"


def statement(r):
    return (r["item"], r["cond"], r["asked"])


common = set.intersection(*[{statement(r) for r in z["records"]} for z in runs])
base = {statement(r): np.array(r["ld"]) for r in first["records"] if r["dir"] == "base"}
rec = [r for r in first["records"] if statement(r) in common]
worst = 0.0
for z in runs[1:]:
    for r in z["records"]:
        if statement(r) not in common:
            continue
        if r["dir"] == "base":
            worst = max(worst, float(np.abs(np.array(r["ld"]) - base[statement(r)]).max()))
        else:
            rec.append(r)
labels = [d for z in runs for d in z["dirs"]]
assert len(set(labels)) == len(labels), "a direction occurs in two runs"
json.dump({"keys": first["keys"], "set": first["set"], "layer": first["layer"], "kappa": first["kappa"],
           "kappas": first["kappas"], "span": first["span"], "dirs": labels,
           "test_items": sorted({p[0] for p in common}), "info": first["info"], "records": rec,
           "merged_from": tags, "max_unsteered_difference": round(worst, 3)},
          open(f"../results/a3_steer_{out}.json", "w"))
print(f"{len(common)} statements of {len({p[0] for p in common})} items, directions {labels}, {len(rec)} records")
print(f"largest difference between the runs' unsteered answers: {worst:.3f} logits")
