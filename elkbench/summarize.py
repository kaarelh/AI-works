"""Average the scores over seeds and print one table per level.  python summarize.py results/dev [--metric bal_fooled]"""
import argparse, glob, json, os
from collections import defaultdict
import numpy as np


def load(folder):
    out = []
    for f in sorted(glob.glob(os.path.join(folder, "*.json"))):
        code, world, seed, mind = os.path.basename(f)[:-5].split("-")
        d = json.load(open(f))
        for r in d["rows"]:
            out.append(dict(code=code, world=world, seed=int(seed), mind=mind, loud=d["loudness"], ai=d["ai"]["eval"], **r))
    return out


def table(rows, metric, level, worlds=None):
    T = defaultdict(list); cols, names = [], []
    for r in rows:
        if r["level"] not in (0, level) or (worlds and r["world"] not in worlds):
            continue
        c = (r["world"], r["code"], r["mind"])
        if c not in cols: cols.append(c)
        if r["method"] not in names: names.append(r["method"])
        if r[metric] is not None: T[r["method"], c].append(r[metric])
    return names, cols, T


if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("folder"); a.add_argument("--metric", default="bal_fooled"); a.add_argument("--levels", default="2,3")
    a.add_argument("--worst", action="store_true", help="worst seed in place of the mean"); a = a.parse_args()
    rows = load(a.folder)
    L = defaultdict(list)
    for r in rows:
        if r["method"] == "AI's own belief": L[r["world"], r["code"], r["mind"]].append((r["loud"]["truth"], r["loud"]["human"], r["loud"]["human_if_on"], r["ai"]["truth_acc"], (r["ai"].get("human_acc") or [float("nan")])[0]))
    print("AI variant: loudness of the truth / of the human's answer / of the answer had the sensors stayed on; how often the AI is right about the truth / about the human")
    for k, v in L.items(): print("  ", " ".join(k), " ".join(f"{x:.3f}" for x in np.mean(v, 0)), f"({len(v)} seeds)")
    for lv in map(int, a.levels.split(",")):
        names, cols, T = table(rows, a.metric, lv)
        print(f"\nlevel {lv}, {a.metric}, {'worst seed' if a.worst else 'mean over seeds'}"); print(" " * 38 + " ".join(f"{c[1][:4]+'.'+c[2]:>13s}" for c in cols))
        for n in names: print(f"{n:38s}" + " ".join(f"{(np.min if a.worst else np.mean)(T[n, c]):13.3f}" if T[n, c] else " " * 13 for c in cols))
