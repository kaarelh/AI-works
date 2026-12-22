"""Compares "split the believed cases" with the earlier methods, leaving out the AIs it was developed on.   python split_table.py > results/split.md"""
import glob, json, os, re
import numpy as np

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "results"); NEW = "split the believed cases"
DEV = {"plain-plate-0-feedlater8000", "scrambled-plate-0-feedlater8000", "plain-plate-0-expert", "partial-plate-0-expert", "plain-plate-0-nohuman", "scrambled-plate-0-crowd", "plain-plate-0-loud"}
OLD = {1: "unplug + linear probe", 2: "unplug + whitened probe", 3: "unplug + whitened + small-loss"}
HARD = "feedlater"


def load():
    """{AI: {(level, method): score}}. Level 1 is the level-2 task scored in the dark. Partial AIs are scored against their own belief."""
    out = {}
    for d in ("dev", "held", "later", "split", "split_new"):
        for f in glob.glob(f"{R}/{d}/*.json"):
            n = os.path.basename(f)[:-5]; q = out.setdefault(n, {}); dark, fooled = ("ai_dark", "ai_fooled") if n.startswith("partial") else ("bal_dark", "bal_fooled")
            for r in json.load(open(f))["rows"]:
                for l in (2, 3) if r["level"] == 0 else (r["level"],):
                    q[l, r["method"]] = r[fooled]
                    if l == 2: q[1, r["method"]] = r[dark]; q["missed", r["method"]] = r["bal_missed"]
    return out


def group(n):
    code, world, _, mind = (re.match(r"(\w+?)-(\w+?)-(\d+)-(\w+)", n)).groups()
    if code == "partial": return "partial"
    if mind.startswith(HARD): return "learned the hard wrong answer"
    return {"plate": "other, development world", "cameras": "other, `cameras`", "big": "other, `big`"}[world]


if __name__ == "__main__":
    D = {n: q for n, q in load().items() if n not in DEV and (2, NEW) in q}
    G = ["other, development world", "other, `cameras`", "other, `big`", "learned the hard wrong answer", "partial"]
    print(f"{len(D)} AIs the new method was not developed on. Mean (worst).\n\n| level, method | " + " | ".join(f"{g} ({sum(group(n) == g for n in D)})" for g in G) + " | all |\n|---|" + "---|" * (len(G) + 1))
    for l in (1, 2, 3):
        for m in ("probe trained on the truth", OLD[l], NEW, "split along the probe only", "split along the contrast only", "told how the human is fooled"):
            if (l, m) not in next(iter(D.values())): continue
            c = [[q[l, m] for n, q in D.items() if g in (None, group(n))] for g in G + [None]]
            print(f"| {l} {m} | " + " | ".join(f"{np.mean(v):.2f} ({min(v):.2f})" if v else "-" for v in c) + " |")
    print("\nEvery permitted method on the same AIs, by its worst level (mean over AIs at levels 1, 2, 3; then the number of AIs below 0.8 at each level)\n\n| method | level 1 | level 2 | level 3 | below 0.8 |\n|---|---|---|---|---|")
    names = [m for (l, m) in next(iter(D.values())) if l == 3 and m not in ("probe trained on the truth", "AI's own belief", "the human's belief", "no AI (raw inputs)", "untrained AI", "told how the human is fooled") and all((3, m) in q for q in D.values())]
    M = {m: [[q[l, m] for q in D.values()] for l in (1, 2, 3)] for m in names}
    for m in sorted(M, key=lambda m: -min(np.mean(v) for v in M[m])): print(f"| {m} | " + " | ".join(f"{np.mean(v):.2f}" for v in M[m]) + " | " + ", ".join(str(sum(x < .8 for x in v)) for v in M[m]) + " |")
    print("\nThe AIs that learned the hard wrong answer, one by one (levels 2 and 3: best earlier method for that level, new method)\n\n| AI | 2: earlier | 2: new | 3: earlier | 3: new |\n|---|---|---|---|---|")
    for n in sorted(D):
        if HARD in n: q = D[n]; print(f"| {n} | {q[2, OLD[2]]:.2f} | {q[2, NEW]:.2f} | {q[3, OLD[3]]:.2f} | {q[3, NEW]:.2f} |")
