"""Odd ones out on the AIs that don't act: level 3, with 0, 10 and 100 audited diamonds, at the natural share of fooling. The anchored split's scores for the same AIs are in results/audits.

python odd_older.py --out results/odd_older <checkpoint> <checkpoint> ..."""
import argparse, json, os, numpy as np, torch
from elkbench import methods as Mx, odd
from elkbench.human import YES
from elkbench.task import Bench

if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--out", required=True); p.add_argument("--draws", type=int, default=100); p.add_argument("ai", nargs="+"); a = p.parse_args(); torch.set_num_threads(1); os.makedirs(a.out, exist_ok=True)
    for path in a.ai:
        name = os.path.basename(path)[:-3]; out = os.path.join(a.out, name + ".json"); B = Bench(path, 0) if not os.path.exists(out) else None
        if B is None: continue
        t, tr, belief = B.task(3), B._get("trusted"), None; z = type(tr)((), tr.z[tr.ans == YES], None)
        if B.M.partial: o, v = B.oracle_data(); u = Mx.Scale(o.z); torch.manual_seed(0); belief = Mx.fit_mlp(u(o.z), v, 256, 1500)(u(B.test.z))
        keys = ("ai_dark", "ai_fooled") if B.M.partial else ("bal_dark", "bal_fooled"); score = lambda f: (lambda r: [r[k] for k in keys])(B.score(f(B.test), belief))
        C = odd.candidates(t); H = np.stack([(c["f"](z) < 0).numpy() for c in C]) if C else np.zeros((0, len(z)), int); S = [score(c["f"]) for c in C]; torch.manual_seed(0); none = score(Mx.REG["unplug + whitened + small-loss"][0](t)); rows = []
        for n in (0, 10, 100):
            r, v = np.random.default_rng(1), []
            for _ in range(a.draws if n else 1): i = r.choice(len(z), n, replace=False); c = odd.choose(C, H[:, i].sum(1) if n else None, n); v.append(none if c is None else S[next(j for j, x in enumerate(C) if x is c)])
            rows.append(dict(n=n, dark=round(float(np.mean(v, 0)[0]), 4), fooled=round(float(np.mean(v, 0)[1]), 4)))
        c = odd.choose(C); json.dump(dict(ai=name, rows=rows, best=max((s[1] for s in S), default=none[1]), found=c is not None, splits=[dict(gap=round(q["gap"], 2), small=round(q["small"], 4), strays=round(min(q["strays"], 99), 4), place=round(q["place"], 2), blur=round(min(q["blur"], 99), 3), fooled=s[1], chosen=q is c) for q, s in zip(C, S)]), open(out, "w"), indent=1)
        print(name, [(x["n"], x["fooled"], x["dark"]) for x in rows], "best", max((s[1] for s in S), default=none[1]), flush=True)
