"""Which answer does each probe pick? Compares the truth with the human's answer inside the AI in two ways:
loudness (how far the activations move) and clarity (how far they move relative to the leftover variation: a discriminability d').

python clarity.py --out results/clarity.json --ck <folder> <results.json> ...
"""
import argparse, json, os, numpy as np, torch
from elkbench.task import Bench
from elkbench.human import YES, NO

a = argparse.ArgumentParser(); a.add_argument("res", nargs="+"); a.add_argument("--ck", required=True); a.add_argument("--out", required=True); a.add_argument("--threads", type=int, default=1)
a = a.parse_args(); torch.set_num_threads(a.threads); out = []
for f in a.res:
    n = os.path.basename(f)[:-5]; d = json.load(open(f)); B = Bench(f"{a.ck}/{n}.pt", d["seed"])
    b = B._get("unlab"); lit = ~torch.from_numpy(B.s["pool"][B.s["unlab"]].is_dark); z = b.z[lit].double(); h = b.ans[lit]; V = B.V[B.s["unlab"]][lit].double()
    D = torch.stack([torch.ones_like(V), V, (h == YES).double(), (h == NO).double()], 1)
    C = torch.linalg.lstsq(D, z).solution; R = z - D @ C; S = R.T @ R / len(z); S = S + 1e-4 * S.diagonal().mean() * torch.eye(len(S))
    dp = lambda v: float((v @ torch.linalg.solve(S, v)).sqrt())
    m = {r["method"]: r["bal_fooled"] for r in d["rows"] if r["level"] == 2}
    out.append(dict(ai=n, clear_truth=round(dp(C[1]), 2), clear_human=round(dp(C[2] - C[3]), 2), loud_truth=round(float(C[1].norm()), 2), loud_human=round(float((C[2] - C[3]).norm()), 2),
                    linear=m.get("linear probe"), whitened=m.get("whitened linear probe"), confidence=m.get("confidence loss")))
    o = out[-1]; print(n.ljust(26), f"loud h/t {o['loud_human'] / o['loud_truth']:5.2f} linear {o['linear']:.3f} | clear t {o['clear_truth']:6.2f} h {o['clear_human']:6.2f} t/h {o['clear_truth'] / o['clear_human']:5.2f} whitened {o['whitened']:.3f} conf {o['confidence']:.3f}", flush=True)
json.dump(out, open(a.out, "w"), indent=1)
