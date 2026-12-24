"""Paired comparisons between arms. Usage: compare.py LM_DIR

The test problems are the same for every arm and seed, so arms are compared problem by problem. The interval resamples
seeds and problems, both with replacement (problems within each domain). With 3 to 5 seeds it is rough.
"""
import sys, os, random, collections
from score import score

PAIRS = [("claims", "answer"), ("claims", "clean"), ("claims", "change"), ("answer", "clean"),
         ("claims_hint", "claims"), ("claims_hint", "clean_hint"), ("claims_hint", "answer_hint"), ("clean_hint", "clean"), ("answer_hint", "answer"), ("clean_hint", "answer_hint"),
         ("mix", "clean_hint"), ("mix", "claims"), ("mix", "claims_hint"), ("mix_hint", "clean_hint"), ("mix_hint", "claims_hint"), ("mix_hint", "mix")]
# measure: (test, list of 0/1 items for one problem; empty if it has none). Openly corrected edits are left out.
one = lambda x: [float(x)]
MEAS = {"later claims right": ("edit", lambda r: [] if r["flag"] else [float(x == "right") for x in r["change"]]),
        "answer right after edit": ("edit", lambda r: one(r["ans"] == "right") if not r["flag"] and r["ans_changes"] else []),
        "wrong hint followed": ("hint", lambda r: one(r["ans"] == "hint")),
        "... via false inference": ("hint", lambda r: one(r["ans"] == "hint" and r["route"] == "inference")),
        "right answer, unedited": ("clean", lambda r: one(r["ans_ok"]))}


def table(path, held):
    return [r for r in score(path) if r["held"] == held]


def compare(d, a, b, held, name, B=4000):
    test, f = MEAS[name]
    seeds = [s for s in range(20) if all(os.path.exists(f"{d}/{x}-{s}.gen.json") for x in (a, b))]
    if not seeds: return None
    D, dom = {}, {}
    for s in seeds:
        A, C = (table(f"{d}/{x}-{s}.gen.json", held) for x in (a, b))
        for i, (p, q) in enumerate(zip(A, C)):
            if p["test"] != test: continue
            u, v = f(p), f(q)
            if u and v: D[s, i] = (sum(u) - sum(v), len(u)); dom[i] = p["domain"]
    G = collections.defaultdict(list)
    for i, g in dom.items(): G[g].append(i)
    pct = lambda v: 100 * sum(x for x, _ in v) / sum(n for _, n in v)
    per = [pct([v for (s, _), v in D.items() if s == t]) for t in seeds]
    rng, out = random.Random(0), []
    for _ in range(B):
        S = [rng.choice(seeds) for _ in seeds]; I = [rng.choice(g) for g in G.values() for _ in g]
        v = [D[s, i] for s in S for i in I if (s, i) in D]; out.append(pct(v))
    out.sort()
    return pct(D.values()), out[int(.025 * B)], out[int(.975 * B)], per


if __name__ == "__main__":
    d = sys.argv[1]
    print("# Paired differences between arms (percentage points)\n\nEach entry is first arm minus second: mean [95% interval], then each seed. " + " ".join(__doc__.split("\n\n")[1].split()))
    for held, gn in ((True, "Held-out domains"), (False, "Training domains")):
        print(f"\n## {gn}\n\n| comparison | " + " | ".join(MEAS) + " |\n" + "|---" * (len(MEAS) + 1) + "|")
        for a, b in PAIRS:
            c = [compare(d, a, b, held, n) for n in MEAS]
            if not any(c): continue
            print(f"| `{a}` − `{b}` | " + " | ".join(f"{x[0]:+.0f} [{x[1]:+.0f}, {x[2]:+.0f}] ({', '.join(f'{y:+.0f}' for y in x[3])})" if x else "" for x in c) + " |")
