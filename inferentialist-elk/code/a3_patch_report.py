"""Tables for the interchange experiment (a3_steer.py patch): the exchanges split by the base run's kind of story and
statement, so that the direction of every change can be seen.

For each kind of exchange and each (base, source) pair of cells this prints, per answer, the mean answer of the base
run, of the source run and of the base run with the source's site activations put in, at one layer and token set.
A cell is named by the story and by what holds of the statement there.

Usage: python a3_patch_report.py [layer, default 18] [token set, default "all five"]
"""
import json
import sys

import numpy as np

layer = int(sys.argv[1]) if len(sys.argv) > 1 else 18
tokens = sys.argv[2] if len(sys.argv) > 2 else "all five"
z = json.load(open("../results/a3_patch.json"))
keys = z["keys"]
rec = [r for r in z["records"] if r["layer"] == layer and r["set"] == tokens]
SAYS = {"c1": "T", "c2": "T", "c3": "F", "c4": "F"}


def cell(c, w):
    return f"{c} {'true ' if w == 'T' else 'false'} {'shown    ' if SAYS[c] == w else 'not shown'}"


out = {}
print(f"layer {layer}, site tokens replaced: {tokens}; {len({r['item'] for r in rec})} items")
print("rows: base run, source run, base run with the source's site activations; then the share of the way from base to source")
for kind in dict.fromkeys(r["kind"] for r in rec):
    print(f"\n=== {kind} ===")
    rr = [r for r in rec if r["kind"] == kind]
    for bk, sk in dict.fromkeys((tuple(r["base"]), tuple(r["source"])) for r in rr):
        g = [r for r in rr if tuple(r["base"]) == bk and tuple(r["source"]) == sk]
        b = np.mean([r["base_ld"] for r in g], 0)
        s = np.mean([r["source_ld"] for r in g], 0)
        p = np.mean([r["patched"] for r in g], 0)
        print(f"  base {cell(*bk)}  <-  source {cell(*sk)}   ({len(g)} exchanges)")
        print(f"    {'':8s}" + "".join(f"{k:>8s}" for k in keys))
        print(f"    {'base':8s}" + "".join(f"{x:+8.1f}" for x in b))
        print(f"    {'source':8s}" + "".join(f"{x:+8.1f}" for x in s))
        print(f"    {'patched':8s}" + "".join(f"{x:+8.1f}" for x in p))
        sh = [(pp - bb) / (ss - bb) if abs(ss - bb) >= 5 else float("nan") for bb, ss, pp in zip(b, s, p)]
        print(f"    {'share':8s}" + "".join(f"{x:8.2f}" if x == x else f"{'.':>8s}" for x in sh))
        out[f"{kind} | {cell(*bk).strip()} <- {cell(*sk).strip()}"] = {
            "n": len(g), "base": dict(zip(keys, map(float, b))), "source": dict(zip(keys, map(float, s))),
            "patched": dict(zip(keys, map(float, p)))}
json.dump(out, open(f"../results/a3_patch_cells_L{layer}.json", "w"), indent=1)
