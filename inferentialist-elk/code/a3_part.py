"""Turn the per-story file of a steering run that was stopped early into a results file.

a3_steer.py main appends one line per record to results/a3_steer_<tag>.part.jsonl as it goes and writes
results/a3_steer_<tag>.json only at the end. This keeps the items of the part file for which every kind of story of
the run is present, and writes them in the format of a finished run, marked "stopped_early". (Starting the same
a3_steer.py command again instead continues the run from the part file.)

Usage: python a3_part.py <tag> <set> <layer> <keys, comma separated> [strengths, comma separated]
"""
import json
import sys

tag, kind, layer, keys = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4].split(",")
kappas = [float(k) for k in sys.argv[5].split(",")] if len(sys.argv) > 5 else []
rec = [json.loads(line) for line in open(f"../results/a3_steer_{tag}.part.jsonl")]
assert all(len(r["ld"]) == len(keys) for r in rec)
conds = sorted({r["cond"] for r in rec})
n_rows = max(sum(1 for r in rec if (r["item"], r["cond"], r["asked"]) == p) for p in {(r["item"], r["cond"], r["asked"]) for r in rec})
done = {}
for r in rec:
    done.setdefault(r["item"], {}).setdefault((r["cond"], r["asked"]), 0)
    done[r["item"]][(r["cond"], r["asked"])] += 1
full = [i for i, d in done.items() if len(d) == 2 * len(conds) and all(n == n_rows for n in d.values())]
rec = [r for r in rec if r["item"] in full]
dirs = list(dict.fromkeys(r["dir"] for r in rec if r["dir"] != "base"))
json.dump({"keys": keys, "set": kind, "layer": layer, "kappa": kappas[-1] if kappas else None, "kappas": kappas, "span": "site",
           "dirs": dirs, "test_items": sorted(full), "info": {}, "records": rec, "stopped_early": True},
          open(f"../results/a3_steer_{tag}.json", "w"))
print(f"{len(full)} complete items {sorted(full)}, stories {conds}, {len(dirs)} directions, {len(rec)} records")
