"""Every method on the held-out AIs of the richer world.   python richer_table.py > results/richer.md"""
import glob, json, os
import numpy as np

if __name__ == "__main__":
    D = [json.load(open(f)) for f in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), "results", "richer", "*.json")))]; q = {}
    for d in D:
        for r in d["rows"]:
            for l in (2, 3) if r["level"] == 0 else (r["level"],): q.setdefault((r["method"], r["kind"]), {}).setdefault(l, []).append((r["bal_dark"], r["bal_fooled"]))
    print(f"{len(D)} AIs. Mean (worst). Level 1 is the level-2 task scored in the dark; levels 2 and 3 are scored where the human is fooled.\n\n| method | gets | level 1 | level 2 | level 3 |\n|---|---|---|---|---|")
    f = lambda v: f"{np.mean(v):.2f} ({min(v):.2f})"
    for (m, k), v in sorted(q.items(), key=lambda x: -np.mean([b for _, b in x[1][3]])): print(f"| {m} | {k} | {f([a for a, _ in v[2]])} | {f([b for _, b in v[2]])} | {f([b for _, b in v[3]])} |")
