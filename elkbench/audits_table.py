"""Tables from audits.py: score where the human is fooled, by number of audited diamonds.   python audits_table.py > results/audits.md"""
import glob, json, os, re, sys
import numpy as np

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "results"); NS = (0, 1, 3, 5, 10, 30, 100, 300, 1000); NEW = "anchored split"
# The AIs on which the anchored split was developed
DEV = {f"plain-plate-0-{m}" for m in ("lamps", "alarm", "guard", "scratch", "rich", "full", "feedlater8000", "later8000", "loud", "expert", "nohuman")} | {"scrambled-plate-0-feedlater8000", "scrambled-plate-0-crowd", "partial-plate-0-expert", "partial-plate-0-feedlater8000"}
FACTS = ("lamps", "alarm", "guard", "scratch", "rich", "full")


def load(d="audits"):
    return {r["ai"]: r for r in (json.load(open(f)) for f in sorted(glob.glob(os.path.join(R, d, "*.json"))))}


def at(r, method, n, key="fooled"):
    """The row for n audited diamonds. An AI with fewer than 1,000 has a row for all of them instead."""
    q = {x["n"]: x for x in r["rows"] if x["method"] == method}
    if not q: return None
    n = n if n in q else (max(q) if n == 1000 and max(q) > 300 else None); return None if n is None else q[n][key]


def group(n):
    code, world, _, mind = (re.match(r"(\w+?)-(\w+?)-(\d+)-(\w+)", n)).groups()
    return "richer world" if mind in FACTS else "partial" if code == "partial" else "learned the hard wrong answer" if mind.startswith("feedlater") else "other"


f = lambda v: "" if v is None else f"{v:.2f}"
if __name__ == "__main__":
    D = load()
    for title, dev in (("AIs the method was not developed on", False), ("Development AIs", True)):
        E = {n: r for n, r in D.items() if (n in DEV) == dev}
        if not E: continue
        print(f"## {title} ({len(E)})\n\nMean (worst AI) of the score where the human is fooled, by number of audited diamonds\n\n| AIs | method | " + " | ".join(map(str, NS)) + " |\n|---|---|" + "---|" * len(NS))
        for g in ("richer world", "learned the hard wrong answer", "other", "partial"):
            k = [n for n in E if group(n) == g]
            if not k: continue
            for m in (NEW, "without the rejected cases", "split the believed cases", "the best earlier method"):
                v = [[at(E[n], m, x) for n in k] for x in NS]; print(f"| {g} ({len(k)}) | {m} | " + " | ".join("" if None in c else f"{np.mean(c):.2f} ({min(c):.2f})" for c in v) + " |")
        print("\nEach AI, anchored split\n\n| AI | " + " | ".join(map(str, NS)) + " | best split listed | probe trained on the truth |\n|---|" + "---|" * (len(NS) + 2))
        for n in sorted(E, key=lambda n: (group(n) != "richer world", n)): print(f"| {n} | " + " | ".join(f(at(E[n], NEW, x)) for x in NS) + f" | {f(max((s['fooled'] for s in E[n]['splits']), default=None))} | {f(E[n]['ceiling'][1])} |")
        print()
