"""Referee 3: totals of the Theorem 3 enumerations in results/thm3_*.json.

Usage: python3 summary.py [out.json]
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
R = os.path.join(HERE, "results")
tot = {"data_sets": 0, "states": 0, "stages": 0, "blocks": 0, "z_blocks": 0, "hyp_dep_z": 0,
       "gate_dep_z": 0, "h0_candidates_dep_z": 0, "h0_exception_violated": 0,
       "tie_const_L0_with_free_z": 0, "tie_but_no_z_candidate": 0, "truncated": 0}
rows = []
for part in ("k3", "k4_31", "k4_31u", "k4_small", "k4_splits", "weights"):
    d = json.load(open(os.path.join(R, "thm3_%s.json" % part)))
    for name, r in d.items():
        if not isinstance(r, dict):
            continue
        rows.append((part, name, r["data_sets"], r["states"], r["stages"], r["len1"], r["len2"], r["len3"],
                     r["blocks"], r["z_blocks"], r["hyp_dep_z"], r["h0_candidates_dep_z"],
                     r["h0_exception_violated"], r["truncated"], r["z_value_off_data"]))
        for key in tot:
            tot[key] += r[key]
fresh = {"stage_evaluations": 0, "stages_with_blocks": 0, "blocks": 0, "z_blocks": 0, "gate_dep_z": 0}
frows = []
d = json.load(open(os.path.join(R, "thm3_fresh.json")))
for name, r in d.items():
    if not isinstance(r, dict):
        continue
    frows.append((name, r.get("states", r.get("runs")), r["stage_evaluations"], r["stages_with_blocks"],
                  r["len1"], r["len2"], r["len3"], r["blocks"], r["z_blocks"], r["gate_dep_z"]))
    for key in fresh:
        fresh[key] += r[key]
print("part | family | data sets | states | stages | len 1/2/3 | blocks | z-blocks | h_t dep z | h0 cand. dep z | exception violated | truncated | z value off data")
for r in rows:
    print("%s | %s | %d | %d | %d | %d / %d / %d | %d | %d | %d | %d | %d | %d | %d" % r)
print("TOTAL fixed data:", tot)
print()
for r in frows:
    print("%s | %s | %d | %d | %d / %d / %d | %d | %d | %d" % r)
print("TOTAL fresh data:", fresh)
print("ALL admissible blocks:", tot["blocks"] + fresh["blocks"], " with a pointer to z:", tot["z_blocks"] + fresh["z_blocks"])
if len(sys.argv) > 1:
    json.dump({"fixed_data": tot, "fresh_data": fresh,
               "all_blocks": tot["blocks"] + fresh["blocks"],
               "all_z_blocks": tot["z_blocks"] + fresh["z_blocks"]}, open(sys.argv[1], "w"), indent=1)
