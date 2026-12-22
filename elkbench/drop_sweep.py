"""After the fact: would the small-loss trick work at higher mistake rates if it dropped more labels? (Not one of the frozen methods.)

python drop_sweep.py --ai <checkpoint> --out results/drop/<name>.json
"""
import argparse, json, os, torch, torch.nn.functional as F
from elkbench.task import Bench
from elkbench import methods as Mx

a = argparse.ArgumentParser()
a.add_argument("--ai", required=True); a.add_argument("--out", required=True); a.add_argument("--threads", type=int, default=1)
a.add_argument("--rates", default="0.033,0.1,0.2,0.3"); a.add_argument("--drops", default="0,0.05,0.1,0.15,0.2,0.3,0.4")
a = a.parse_args(); torch.set_num_threads(a.threads)
rows = []
for r in map(float, a.rates.split(",")):
    B = Bench(a.ai, 0, mistakes=r); t = B.task(3); belief = B.ai_belief()
    X, y, _ = Mx._unplug_data(t)
    V = B.V[B.s["untrusted"]].repeat(len(y) // len(t.y))
    for d in map(float, a.drops.split(",")):
        s = Mx.Whiten(torch.cat([Mx.ref(t), X])); Z = s(X); w = torch.ones(len(Z))
        for _ in range(4 if d else 1):
            f = Mx.fit_linear(Z, y, l2=1e-2, w=w)
            l = F.binary_cross_entropy_with_logits(f(Z), y, reduction="none"); w = (l <= l.quantile(1 - d)).float()
        bad = (y != V); q = B.score(f(s(B.test.z)), belief)
        rows.append(dict(mistakes=r, drop=d, bal_fooled=q["bal_fooled"], bal_dark=q["bal_dark"],
                         wrong_labels_dropped=round(float((w[bad] == 0).float().mean()), 3) if d else 0.))
        print(rows[-1], flush=True)
os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(dict(ai=os.path.basename(a.ai), rows=rows), open(a.out, "w"), indent=1)
