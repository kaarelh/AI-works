"""Behavioural screen: can a pretrained model evaluate circuits of a given output depth in one forward pass?

usage: python src/lm_screen.py <model name> [prompts per depth] [solved examples] [seq|rand]
Writes results/screen/<model>_<naming>_<examples>.json; results/lm_screen.json holds the merged files of the runs in the README."""
import sys, json, random, time
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from circuits import sample_circuit, balanced_set
from prompts import make_prompt
from lm import LM

name = sys.argv[1]
n_per = int(sys.argv[2]) if len(sys.argv) > 2 else 60
shots_k = int(sys.argv[3]) if len(sys.argv) > 3 else 3
naming = sys.argv[4] if len(sys.argv) > 4 else "seq"
lm = LM(name)
rng = random.Random(0)

def make(depth, n_in, n_g):
    return lambda r: sample_circuit(r, n_in, n_g, out_depth=depth, all_used=True, naming=naming, recency=0.3)

shapes = {0: None, 1: (2, 1), 2: (3, 2), 3: (4, 3), 4: (4, 5)}
res = {}
for depth, shape in shapes.items():
    if depth == 0:
        continue
    cs = balanced_set(rng, n_per, make(depth, *shape))
    shots = [sample_circuit(rng, 3, 3, naming=naming) for _ in range(shots_k)]
    # make sure the shots show both answers
    prompts = []
    for c in cs:
        sh = []
        while len(sh) < shots_k:
            ni = rng.randint(2, 4); s = sample_circuit(rng, ni, rng.randint(ni - 1, min(ni + 2, 9 - ni)), naming=naming, all_used=True)
            if shots_k < 2 or len(sh) < shots_k - 1 or len({x.evaluate()[-1] for x in sh + [s]}) == 2:
                sh.append(s)
        prompts.append(make_prompt(c, shots=sh).text)
    t = time.time()
    out = lm.run_full(prompts)
    y = np.array([c.evaluate()[-1] for c in cs]); ld = np.array(out["ld"])
    acc = float(((ld > 0) == y).mean())
    # threshold-free: AUROC
    pos, neg = ld[y == 1], ld[y == 0]
    auc = float((pos[:, None] > neg[None, :]).mean())
    res[depth] = dict(acc=acc, auc=auc, mean_ld=float(ld.mean()), n=len(cs), sec=time.time() - t)
    print(name, naming, f"shots={shots_k} depth={depth} acc={acc:.2f} auc={auc:.2f} mean_ld={ld.mean():+.2f} ({time.time()-t:.0f}s)", flush=True)
if len(sys.argv) > 5:
    print(prompts[0])
os.makedirs("results/screen", exist_ok=True)
json.dump(res, open(f"results/screen/{name.split('/')[-1]}_{naming}_{shots_k}.json", "w"))
