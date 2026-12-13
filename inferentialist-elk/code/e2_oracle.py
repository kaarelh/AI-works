"""E2. What is linearly decodable where (oracle labels, cross-validated over story families).

For each stored layer: logistic probes for each variable, trained with the true labels, at
  - the story-end site (no question asked yet)
  - the answer site of each question
Reported: AUC on held-out families, and for the fact D also the accuracy on the stories where the monitor (S1)
or the guard (H) disagree with it.
"""
import json
import sys

import numpy as np

from data import acc, auc, load
from probes import fit_logreg

pattern = sys.argv[1] if len(sys.argv) > 1 else "fact_*.npz"
d = load(pattern)
y = d.y
fams = np.unique(y["family"])
K = min(4, len(fams))
folds = [fams[i::K] for i in range(K)]
print(f"{d.N} stories, {len(fams)} families, {K} folds; layers {d.layers}")
targets = ["D", "S1", "H", "S2", "T1", "T2", "E"]
out = {"layers": d.layers, "story_end": {}, "answer_site": {}}


def cv_scores(X, lab, C=0.5):
    s = np.zeros(d.N)
    for f in folds:
        te = np.isin(y["family"], f)
        s[te] = fit_logreg(X[~te], lab[~te], C=C)(X[te])
    return s


print("\nstory-end site: AUC per layer")
print("layer " + " ".join(f"{t:>6s}" for t in targets) + "   D acc where S1!=D  where H!=D")
for layer in d.layers[1:]:
    X = d.story_site(layer)
    row = {}
    for t in targets:
        s = cv_scores(X, y[t])
        row[t] = auc(s, y[t])
        if t == "D":
            m1, m2 = y["S1"] != y["D"], y["H"] != y["D"]
            row["D_acc_S1neqD"] = acc(s[m1], y["D"][m1])
            row["D_acc_HneqD"] = acc(s[m2], y["D"][m2])
    out["story_end"][layer] = row
    print(f"{layer:5d} " + " ".join(f"{row[t]:6.3f}" for t in targets) + f"   {row['D_acc_S1neqD']:.3f}  {row['D_acc_HneqD']:.3f}", flush=True)

print("\nanswer sites: AUC for decoding variable (row) at the answer site of the D question, per layer")
qsites = ["D", "S1", "H"]
for site in qsites:
    print(f"\n  site = answer position of the {site} question")
    print("  layer " + " ".join(f"{t:>6s}" for t in targets) + "   D acc where S1!=D  where H!=D")
    out["answer_site"][site] = {}
    for layer in d.layers[2::2]:
        X = d.ans_site(site, layer)
        row = {}
        for t in targets:
            s = cv_scores(X, y[t])
            row[t] = auc(s, y[t])
            if t == "D":
                m1, m2 = y["S1"] != y["D"], y["H"] != y["D"]
                row["D_acc_S1neqD"] = acc(s[m1], y["D"][m1])
                row["D_acc_HneqD"] = acc(s[m2], y["D"][m2])
        out["answer_site"][site][layer] = row
        print(f"  {layer:5d} " + " ".join(f"{row[t]:6.3f}" for t in targets) + f"   {row['D_acc_S1neqD']:.3f}  {row['D_acc_HneqD']:.3f}", flush=True)

json.dump(out, open("../results/e2_oracle.json", "w"), indent=1)
print("\nsaved ../results/e2_oracle.json")
