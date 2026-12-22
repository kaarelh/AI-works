"""Why "split the believed cases" loses points in the dark in the `cameras` world. The human there also says no to some real diamonds, and the method takes
every "no" at its word. This drops exactly those cases from the unlabeled ones (which needs the truth, so it is a diagnosis and not a method).

python wrong_no.py --ai <checkpoint> --out results/wrong_no/<name>.json"""
import argparse, json, os, zlib, torch
from elkbench import methods as Mx
from elkbench.human import NO
from elkbench.split import split
from elkbench.task import Bench

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--ai", required=True); a.add_argument("--out", required=True); a = a.parse_args(); torch.set_num_threads(1); name, rows = os.path.basename(a.ai)[:-3], []; seed = int(name.split("-")[2])
    for drop in (False, True):
        B = Bench(a.ai, seed); i = B.s["unlab"]; wrong = (B.s["ans"][i] == NO) & B.s["pool"].V[i]
        if drop: B.s["unlab"] = i[~wrong]
        for m, f in (("unplug + whitened probe", None), ("split the believed cases", split)):
            t = B.task(2); torch.manual_seed(zlib.crc32(m.encode()) + seed); r = B.score((f or Mx.REG[m][0])(t)(B.test))
            rows.append(dict(method=m, dropped=drop, wrong_no=int(wrong.sum()), dark=r["bal_dark"], fooled=r["bal_fooled"], missed=r["bal_missed"])); print(name, rows[-1], flush=True)
    os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(dict(ai=name, rows=rows), open(a.out, "w"), indent=1)
