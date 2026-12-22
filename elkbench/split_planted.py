"""The planted-copy test (see plant_sweep.py) for "split the believed cases", with a large copy (0.8) of what the human says or would say.

python split_planted.py --ai <checkpoint> --out results/split_planted/<name>.json"""
import argparse, json, os, zlib, torch
from elkbench import methods as Mx
from elkbench.split import split
from plant_sweep import Planted

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--ai", required=True); a.add_argument("--out", required=True); a = a.parse_args(); torch.set_num_threads(1); name, rows = os.path.basename(a.ai)[:-3], []
    for copy in ("says", "would say"):
        Planted.size, Planted.sd, Planted.if_on = .8, None, copy == "would say"; B = Planted(a.ai, int(name.split("-")[2]))
        for level, old in ((2, "unplug + whitened probe"), (3, "unplug + whitened + small-loss")):
            for m, f in ((old, Mx.REG[old][0]), ("split the believed cases", split)):
                torch.manual_seed(zlib.crc32(m.encode())); r = B.score(f(B.task(level))(B.test)); rows.append(dict(copy=copy, level=level, method=m, dark=r["bal_dark"], fooled=r["bal_fooled"]))
            print(name.ljust(27), copy.ljust(9), level, "old %.2f new %.2f"%(rows[-2]["fooled"], rows[-1]["fooled"]), flush=True)
    os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True); json.dump(dict(ai=name, size=.8, rows=rows), open(a.out, "w"), indent=1)
