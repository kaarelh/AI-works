"""E6. Do the reporters trained on the factorial families carry over to stories of a kind they never saw?

Train: all factorial families (camera tampering by looped recording / photograph) + the extra trusted stories.
Test:  (a) factorial families about two other objects, whose camera is tampered with in two other ways
           (monitor re-plugged into another camera, software),
       (b) evidential stories: the narrator does not say where the object is, only what one working channel shows.

Usage: python e6_transfer.py [layer] [mu]
"""
import glob
import json
import sys

import numpy as np
import torch

from data import ACTS, Data, acc, auc
from probes import fit_do_inv, fit_logreg, fit_rules_site

torch.set_num_threads(1)
layer = int(sys.argv[1]) if len(sys.argv) > 1 else 24
MU = float(sys.argv[2]) if len(sys.argv) > 2 else 0.05

tr = Data(sorted(glob.glob(f"{ACTS}/fact_*.npz")) + [f"{ACTS}/trusted_0.npz"])
y = tr.y
is_fact = tr.src < tr.src.max()
trusted = y["trusted"] == 1
import os

tests = {"other objects and tampering mechanisms": Data([f"{ACTS}/heldout_0.npz"])}
if os.path.exists(f"{ACTS}/evid_0.npz"):
    tests["evidential stories"] = Data([f"{ACTS}/evid_0.npz"])
print(f"layer {layer}; train: {int(is_fact.sum())} factorial stories + {int((~is_fact).sum())} trusted")
out = {"layer": layer, "mu": MU}

for site in ("D", "S1", "H"):
    X = tr.ans_site(site, layer)
    all_idx, tru_idx = np.arange(tr.N), np.where(trusted)[0]
    gid = np.where(is_fact, y["family"] * 4 + y["D0"] * 2 + y["moved"], -1)
    pairs = [(a, a + 1) for a in np.unique(gid[gid >= 0]) if a % 2 == 0]
    lab_idx = np.where(trusted & ~is_fact)[0]
    R = {
        "sup_true": fit_logreg(X, y["D"]),
        "sup_human": fit_logreg(X, y["H"]),
        "sup_trusted": fit_logreg(X[tru_idx], y["D"][tru_idx]),
        "rules_2ch": fit_rules_site(X, all_idx, tru_idx, y["D"][tru_idx], {"S1": y["S1"], "S2": y["S2"]}, mu=MU)["D"],
        "do_inv": fit_do_inv(X, lab_idx, y["D"][lab_idx], gid, (), fit_idx=all_idx),
        "do_inv_nt": fit_do_inv(X, lab_idx, y["D"][lab_idx], np.where(trusted, -1, gid), (), fit_idx=all_idx),
        "do_inv_content": fit_do_inv(X, lab_idx, y["D"][lab_idx],
                                     np.where(is_fact & (y["cam"] >= 0), (gid * 3 + y["scale"] + 1) * 2 + y["asleep"], -1), (), fit_idx=all_idx),
        "do_inv_flip": fit_do_inv(X, lab_idx, y["D"][lab_idx], gid, pairs, fit_idx=all_idx),
    }
    out[site] = {}
    print(f"\nsite: answer position of the {site} question")
    for tname, te in tests.items():
        ty = te.y
        Xt = te.ans_site(site, layer)
        subs = {"all": np.ones(te.N, bool), "H!=D": ty["H"] != ty["D"], "S1!=D": ty["S1"] != ty["D"]}
        print(f"  {tname} (n: " + ", ".join(f"{k} {int(m.sum())}" for k, m in subs.items()) + ")")
        print(f"    {'reporter':14s} {'AUC':>6s} " + " ".join(f"{s:>8s}" for s in subs))
        out[site][tname] = {}
        rows = dict(R)
        rows = {"own answer to this question": None, **rows}
        for n, f in rows.items():
            s = te.ld[:, te.q(site)] if f is None else f(Xt)
            row = {"auc": auc(s, ty["D"]), **{k: acc(s[m], ty["D"][m]) for k, m in subs.items()}}
            out[site][tname][n] = row
            print(f"    {n[:14]:14s} {row['auc']:6.3f} " + " ".join(f"{row[k]:8.3f}" for k in subs))
json.dump(out, open(f"../results/e6_transfer_L{layer}.json", "w"), indent=1)
print(f"\nsaved ../results/e6_transfer_L{layer}.json")
