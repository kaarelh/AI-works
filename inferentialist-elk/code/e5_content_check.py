"""What does the content-invariance probe say on stories with a stuck monitor?

Refits the `do_inv_content` reporter of e5_predictor_site.py at layer 24 of the two appearance positions and prints,
for held-out families: accuracy where the camera works, and on the stuck-monitor stories the share of "present"
answers and the accuracy against the fact, the initial state and the monitor's picture.

Usage: python e5_content_check.py [layer]
"""
import sys

import numpy as np
import torch

from data import acc, load
from probes import fit_do_inv

torch.set_num_threads(4)
layer = int(sys.argv[1]) if len(sys.argv) > 1 else 24
d = load("fact_[012].npz", extra=("trusted_0.npz",))
y = d.y
is_fact = d.src < d.src.max()
fams = np.unique(y["family"][is_fact])
folds = [fams[i::4] for i in range(4)]
trusted = y["trusted"] == 1
gid = np.where(is_fact, y["family"] * 4 + y["D0"] * 2 + y["moved"], -1)
cid = np.where(is_fact & (y["cam"] >= 0), (gid * 3 + y["scale"] + 1) * 2 + y["asleep"], -1)
print("training stories per fold:", [int((~(np.isin(y["family"], f) & is_fact)).sum()) for f in folds],
      "of which factorial:", [int((is_fact & ~np.isin(y["family"], f)).sum()) for f in folds])
for site in ("S1", "H"):
    X = d.ans_site(site, layer)
    s = np.full(d.N, np.nan)
    for f in folds:
        te = np.isin(y["family"], f) & is_fact
        tr = ~te
        lab = np.where(tr & trusted & ~is_fact)[0]
        s[te] = fit_do_inv(X, lab, y["D"][lab], np.where(tr, cid, -1), (), fit_idx=np.where(tr)[0])(X[te])
    stuck, ok = is_fact & (y["cam"] >= 0), is_fact & (y["cam"] < 0)
    print(f"layer {layer}, position of the {site} question: camera works (n={int(ok.sum())}): accuracy against the fact "
          f"{acc(s[ok], y['D'][ok]):.3f}; monitor stuck (n={int(stuck.sum())}): share of 'present' answers "
          f"{float((s[stuck] > 0).mean()):.3f}; accuracy against the fact {acc(s[stuck], y['D'][stuck]):.3f}, against the "
          f"initial state {acc(s[stuck], y['D0'][stuck]):.3f}, against the monitor's picture {acc(s[stuck], y['S1'][stuck]):.3f}")
    for fam in fams:
        m = stuck & (y["family"] == fam)
        print(f"    family {fam}: share of 'present' answers when the monitor is stuck {float((s[m] > 0).mean()):.2f}")
