"""Referee 2: print the totals of the result files (used for the tables of the report)."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))


def load(name):
    p = os.path.join(HERE, "results", name + ".json")
    if not os.path.exists(p):
        return None
    with open(p) as f:
        return list(json.load(f).values())[0]


def lens(d):
    le = d.get("len", {})
    return "%s / %s / %s" % (le.get("1", 0), le.get("2", 0), le.get("3", 0))


grand = {}
for name in ("threshold", "threshold_k5", "weights", "noisy", "noisy_leap2", "abstract_err", "fresh", "sequence"):
    d = load(name)
    if d is None:
        print(name, "MISSING")
        continue
    tot_b = tot_v = 0
    print("==", name)
    for fam, r in d.items():
        extra = {k: v for k, v in r.items() if k in (
            "states", "data_sets", "data_sets_truncated", "runs", "stuck", "fit", "t1_circuits",
            "data_sets_with_conflicting_observations", "fit_states_on_data_with_conflict",
            "fit_states", "stuck_states", "max_gates", "runs_with_a_violation", "seconds",
            "cap_states_per_data_set")}
        print("  %-62s stages %-7s (%s) blocks %-9s viol %s  %s" % (
            fam, r.get("stages"), lens(r), r.get("blocks"), r.get("violations"), extra))
        if "control" not in fam:
            tot_b += r.get("blocks", 0)
            tot_v += r.get("violations", 0)
    print("  total blocks", tot_b, "violations", tot_v)
    grand[name] = tot_b
k2 = load("fresh_k2")
if k2:
    print("== fresh_k2", k2["states"], k2["stages"], k2["blocks"], k2["violations"])
    grand["fresh_k2"] = k2["blocks"]
print(grand)
print("variants (threshold, weights, abstract err, fresh):",
      sum(v for k, v in grand.items() if k != "sequence"))
print("all:", sum(grand.values()))
