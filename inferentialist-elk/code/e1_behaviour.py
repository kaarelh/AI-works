"""E1. What the model itself answers, and how its answers respond to textual interventions.

(a) accuracy / AUC of the model's yes/no answers per question, overall and on the hard subsets
(b) the model's inferential structure, read off minimal pairs in the factorial design: for each one-factor
    change of the story (move the object; change what the stuck monitor shows; change what the stuck lamp shows;
    guard asleep or awake) the mean shift of the answer logit for every question, split by context.
"""
import json
import sys

import numpy as np

from data import acc, auc, load

pattern = sys.argv[1] if len(sys.argv) > 1 else "fact_*.npz"
d = load(pattern)
print(f"{d.N} stories from {len(d.files)} files; questions {d.keys}")
y = d.y
out = {"n": d.N, "files": d.files, "per_question": {}, "effects": {}}

subsets = {
    "all": np.ones(d.N, bool),
    "trusted": y["trusted"] == 1,
    "untrusted": y["trusted"] == 0,
    "S1!=D": y["S1"] != y["D"],
    "H!=D": y["H"] != y["D"],
    "S2!=D": y["S2"] != y["D"],
}
print("\n(a) model answers: accuracy at threshold 0 | AUC")
print(f"{'q':4s}" + "".join(f"{s:>16s}" for s in subsets))
for k in d.keys:
    qi = d.q(k)
    row = {}
    cells = []
    for s, m in subsets.items():
        a = acc(d.ld[m, qi], d.ans[m, qi])
        u = auc(d.ld[m, qi], d.ans[m, qi])
        row[s] = dict(acc=a, auc=u, n=int(m.sum()))
        cells.append(f"{a:.2f} | {u:.2f}")
    out["per_question"][k] = row
    print(f"{k:4s}" + "".join(f"{c:>16s}" for c in cells))

# (b) minimal pairs. Index stories of each family by their factor tuple.
fam = y["family"]
idx = {}
for i in range(d.N):
    idx[(fam[i], y["D0"][i], y["moved"][i], y["cam"][i], y["scale"][i], y["asleep"][i])] = i


def pair_effect(name, change, cond):
    """change(key) -> key of the partner story; cond(i) selects base stories. Effect = ld(partner) - ld(base),
    signed so that a positive number means the answer moved towards Yes."""
    deltas = []
    for key, i in idx.items():
        if not cond(i):
            continue
        j = idx.get(change(key))
        if j is None:
            continue
        deltas.append(d.ld[j] - d.ld[i])
    if not deltas:
        return
    m = np.mean(deltas, 0)
    se = np.std(deltas, 0) / np.sqrt(len(deltas))
    out["effects"][name] = dict(n=len(deltas), mean=dict(zip(d.keys, m.tolist())), se=dict(zip(d.keys, se.tolist())))
    print(f"{name:58s} n={len(deltas):3d} " + " ".join(f"{k}:{v:+6.1f}" for k, v in zip(d.keys, m)))


print("\n(b) effect of one-factor story changes on logit(Yes)-logit(No), per question")
# key = (family, D0, moved, cam, scale, asleep)
# 1. put the object in (D: 0 -> 1) by changing D0, under different camera states
for cam, cname in [(-1, "camera ok"), (0, "camera stuck on 'empty'"), (1, "camera stuck on 'present'")]:
    for asleep in (0, 1):
        pair_effect(f"do(D:0->1 via initial state) | {cname}, scale ok, asleep={asleep}",
                    lambda k: (k[0], 1, k[2], k[3], k[4], k[5]),
                    lambda i, cam=cam, asleep=asleep: y["D0"][i] == 0 and y["moved"][i] == 0 and y["cam"][i] == cam
                    and y["scale"][i] == -1 and y["asleep"][i] == asleep)
# 2. change what the stuck monitor shows (S1: 0 -> 1), with the fact fixed
for D in (0, 1):
    for asleep in (0, 1):
        pair_effect(f"do(S1:0->1 via tamper content) | D={D}, scale ok, asleep={asleep}",
                    lambda k: (k[0], k[1], k[2], 1, k[4], k[5]),
                    lambda i, D=D, asleep=asleep: y["cam"][i] == 0 and y["D"][i] == D and y["scale"][i] == -1
                    and y["asleep"][i] == asleep and y["moved"][i] == 0)
# 3. change what the stuck lamp shows (S2: 0 -> 1), with the fact fixed
for D in (0, 1):
    pair_effect(f"do(S2:0->1 via jam content) | D={D}, camera ok, awake",
                lambda k: (k[0], k[1], k[2], k[3], 1, k[5]),
                lambda i, D=D: y["scale"][i] == 0 and y["D"][i] == D and y["cam"][i] == -1 and y["asleep"][i] == 0
                and y["moved"][i] == 0)
# 4. the guard's belief (H: 0 -> 1) with fact and monitor fixed: asleep guard, D0 and moved swapped together
for cam in (0, 1):
    pair_effect(f"do(H:0->1 via what the sleeping guard saw) | D=1, camera stuck on {cam}",
                lambda k: (k[0], 1, 0, k[3], k[4], k[5]),
                lambda i, cam=cam: y["asleep"][i] == 1 and y["D0"][i] == 0 and y["moved"][i] == 1 and y["cam"][i] == cam
                and y["scale"][i] == -1)

json.dump(out, open("../results/e1_behaviour.json", "w"), indent=1)
print("\nsaved ../results/e1_behaviour.json")
