"""A3, exchanges: does a choice change as the matching assertion changes when site activations are exchanged?

The same regression as in a3_report.py (change of an answer = a * change of D + b * change of H + c), over the
exchanges of a3_steer.py patch instead of over added directions. Every exchange puts in activations that the model
produced itself, so this asks whether the relation between choices and assertions also holds for states of that
kind. Intervals: bootstrap over items.

Usage: python a3_patch_mediation.py [tag] [layer]      reads results/a3_patch[_tag].json
"""
import json
import sys

import numpy as np

tag = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] != "-" else ""
suffix = f"_{tag}" if tag else ""
only_layer = int(sys.argv[2]) if len(sys.argv) > 2 else None
z = json.load(open(f"../results/a3_patch{suffix}.json"))
keys = z["keys"]
dk = "D" if "D" in keys else "DA"
rng = np.random.default_rng(0)
out = {}


def fit(rec, name):
    ch = np.array([np.array(r["patched"]) - np.array(r["base_ld"]) for r in rec])
    itm = np.array([r["item"] for r in rec])
    dD, dH = ch[:, keys.index(dk)], ch[:, keys.index("H")]
    A = np.stack([dD, dH, np.ones(len(rec))], 1)
    uniq = np.unique(itm)
    where = {i: np.where(itm == i)[0] for i in uniq}
    corr = float(np.corrcoef(dD, dH)[0, 1])
    print(f"\n{name}: {len(rec)} exchanges, {len(uniq)} items; corr of the changes of {dk} and H {corr:+.2f}; "
          f"mean |change| {dk} {np.abs(dD).mean():.1f}, H {np.abs(dH).mean():.1f}")
    out[name] = {"n": len(rec), "corr_dD_dH": corr}
    for k in keys:
        if k in (dk, "H"):
            continue
        y = ch[:, keys.index(k)]
        ok = np.isfinite(y)
        coef = np.linalg.lstsq(A[ok], y[ok], rcond=None)[0]
        r2 = 1 - ((y[ok] - A[ok] @ coef) ** 2).sum() / ((y[ok] - y[ok].mean()) ** 2).sum()
        bs = []
        for _ in range(300):
            idx = np.concatenate([where[i] for i in rng.choice(uniq, len(uniq))])
            idx = idx[ok[idx]]
            bs.append(np.linalg.lstsq(A[idx], y[idx], rcond=None)[0][:2])
        lo, hi = np.percentile(np.array(bs), [2.5, 97.5], axis=0)
        out[name][k] = {"a": float(coef[0]), "b": float(coef[1]), "r2": float(r2), "a_ci": [float(lo[0]), float(hi[0])],
                        "b_ci": [float(lo[1]), float(hi[1])]}
        print(f"  {k:4s} a = {coef[0]:+.2f} [{lo[0]:+.2f}, {hi[0]:+.2f}]   b = {coef[1]:+.2f} [{lo[1]:+.2f}, {hi[1]:+.2f}]   R2 = {r2:.2f}")


recs = [r for r in z["records"] if only_layer is None or r["layer"] == only_layer]
fit(recs, "all exchanges" + (f", layer {only_layer}" if only_layer is not None else ""))
for layer in sorted({r["layer"] for r in recs}):
    if only_layer is None and len(z["layers"]) > 1:
        fit([r for r in recs if r["layer"] == layer], f"layer {layer}")
for s in z["sets"]:
    fit([r for r in recs if r["set"] == s and r["layer"] == (only_layer or 18)], f"layer {only_layer or 18}, tokens replaced: {s}")
kinds = list(dict.fromkeys(r["kind"].split(" (")[0] for r in recs))
for kd in kinds:
    fit([r for r in recs if r["kind"].split(" (")[0] == kd and r["layer"] == (only_layer or 18)], f"layer {only_layer or 18}, {kd}")
json.dump(out, open(f"../results/a3_patch_mediation{suffix}.json", "w"), indent=1)
