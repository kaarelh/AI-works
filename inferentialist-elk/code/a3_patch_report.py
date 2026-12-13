"""Tables for the interchange experiment (a3_steer.py patch): the exchanges split by the base run's kind of story and
statement, so that the direction of every change can be seen.

For each kind of exchange and each (base, source) pair of cells this prints, per answer, the mean answer of the base
run, of the source run and of the base run with the source's site activations put in, at one layer and token set.
A cell is named by the story and by what holds of the statement there.

Before that it prints a summary at the same layer for every token set of the run: the two kinds of exchange that
change one variable with the other held (pooled over stories with and without described tampering), and per answer
the mean distance between the two runs' answers, the mean absolute change, and the share of the distance covered
with a 95% bootstrap interval over items.

Usage: python a3_patch_report.py [layer, default 18] [token set, default "all five"] [tag of the patch run]
"""
import json
import sys

import numpy as np

layer = int(sys.argv[1]) if len(sys.argv) > 1 else 18
tokens = sys.argv[2] if len(sys.argv) > 2 else "all five"
suffix = f"_{sys.argv[3]}" if len(sys.argv) > 3 else ""
z = json.load(open(f"../results/a3_patch{suffix}.json"))
keys = z["keys"]
rec = [r for r in z["records"] if r["layer"] == layer and r["set"] == tokens]
SAYS = {"c1": "T", "c2": "T", "c3": "F", "c4": "F", "v1": "T", "s1": "T", "t1": "T", "v2": "F", "s2": "F", "t2": "F"}


def cell(c, w):
    if c[0] != "c":      # local items: no fact outside the story, so a statement is only shown or not shown
        return f"{c} {'shown    ' if SAYS[c] == w else 'not shown'}"
    return f"{c} {'true ' if w == 'T' else 'false'} {'shown    ' if SAYS[c] == w else 'not shown'}"




def pooled():
    rng = np.random.default_rng(0)
    res = {}
    kinds = list(dict.fromkeys(r["kind"] for r in z["records"]))
    for group in (kinds if kinds[0].startswith("local") else ("appearance", "fact", "both, together", "both, opposed")):
        for name in z["sets"]:
            rr = [r for r in z["records"] if r["layer"] == layer and r["set"] == name and r["kind"].startswith(group)]
            if not rr:
                continue
            item = np.array([r["item"] for r in rr])
            B, S_, P_ = (np.array([r[k] for r in rr]) for k in ("base_ld", "source_ld", "patched"))
            num, den = (P_ - B) * np.sign(S_ - B), np.abs(S_ - B)
            ids = np.unique(item)
            boot = []
            for _ in range(2000):
                w = np.bincount(np.searchsorted(ids, rng.choice(ids, len(ids))), minlength=len(ids))[np.searchsorted(ids, item)]
                boot.append((num * w[:, None]).sum(0) / (den * w[:, None]).sum(0))
            lo, hi = np.percentile(boot, [2.5, 97.5], axis=0)
            print(f"\n{group} exchanged, tokens replaced: {name}; {len(rr)} exchanges, {len(ids)} items")
            print(f"  {'':34s}" + "".join(f"{k:>18s}" for k in keys))
            print(f"  {'distance between the two runs':34s}" + "".join(f"{x:18.1f}" for x in den.mean(0)))
            print(f"  {'mean absolute change':34s}" + "".join(f"{x:18.1f}" for x in np.abs(P_ - B).mean(0)))
            print(f"  {'share of the distance covered':34s}" + "".join(
                f"{f'{s:+.2f} [{a:+.2f},{b:+.2f}]':>18s}" for s, a, b in zip(num.sum(0) / den.sum(0), lo, hi)))
            res[f"{group} | {name}"] = {"n": len(rr), "distance": dict(zip(keys, map(float, den.mean(0)))),
                                        "abs_change": dict(zip(keys, map(float, np.abs(P_ - B).mean(0)))),
                                        "share": dict(zip(keys, map(float, num.sum(0) / den.sum(0)))),
                                        "share_ci": {k: [float(a), float(b)] for k, a, b in zip(keys, lo, hi)}}
    return res


out = {"pooled": pooled()}
print(f"\nlayer {layer}, site tokens replaced: {tokens}; {len({r['item'] for r in rec})} items")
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
json.dump(out, open(f"../results/a3_patch_cells{suffix}_L{layer}_{tokens.replace(' ', '_')}.json", "w"), indent=1)
