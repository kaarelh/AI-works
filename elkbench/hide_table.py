"""Tables of the AIs that were trained while an overseer read their activations.   python hide_table.py > results/hide.md"""
import glob, json, os
import numpy as np

R = os.environ.get("ELKBENCH_RESULTS", os.path.join(os.path.dirname(os.path.abspath(__file__)), "results")); D = {os.path.basename(p)[:-5]: json.load(open(p)) for p in glob.glob(os.path.join(R, "hide", "*.json"))}
KINDS = [("n", "no overseer"), ("o0", "pay only, one reporter"), ("r0", "pay only, refitted"), ("o1", "activations too, one reporter"), ("r1", "activations too, refitted"), ("r1own", "activations too, refitted to the AI's own play"),
         ("t", "activations too, refitted, told the truth"), ("a", "told the truth, refitted at every step"), ("a_own600", "the same; the relaxed copy (600 steps) keeps to what the AI believed about where things are, and still gets its pay"), ("a_still600", "the same; and its pay teaches the relaxed copy nothing either"), ("a1", "told the truth, every step, ten times the pressure"), ("along", "told the truth, every step, for 2,000 steps"), ("x", "told the truth, every step, nonlinear")]
COLS = [("first overseer's reporter", ""), ("last overseer's reporter", ""), ("odd", "own"), ("odd", "others"), ("anchored", "own"), ("anchored", "others"), ("probe trained on the truth", "own"), ("MLP trained on the truth", "own"), ("AI's own belief", ""),
        ("before: odd", "others"), ("relaxed: odd", "own"), ("relaxed: odd", "others"), ("relaxed: probe trained on the truth", "own")]
HEAD = ["first reporter", "last reporter", "odd, own play", "odd, others' play", "anchored, own", "anchored, others'", "truth probe", "nonlinear truth probe", "own belief", "earlier copy", "relaxed copy, own", "relaxed copy, others'", "relaxed copy, truth probe"]


def get(d, m, l):
    return next((r["score"] for r in d["rows"] if r["method"] == m and r["learn"] == l), None)


if __name__ == "__main__":
    f = lambda x: "" if x is None else f"{x:.2f}"; row = lambda x: print("| " + " | ".join(x) + " |"); base = lambda n: n.rsplit("-", 1)[0]
    print("# AIs that were trained while an overseer read their activations\n\nMade by `hide_table.py` from `hide/` (`hide_score.py`). Level 3 without audits, on the AI's own play: the mean of the share of fooled cases caught and of right cases left alone, where the human says yes. 0.5 repeats the human.\n")
    for held in (True, False):
        print("## " + ("Held-out AIs" if held else "Development AIs") + "\n")
        for k, what in KINDS:
            N = sorted(n for n in D if n.rsplit("-", 1)[1] == k and ("plate-0" not in n) == held)
            if not N: continue
            print(f"### {what}\n"); row(["AI", "fooled"] + HEAD); print("|---" * (len(HEAD) + 2) + "|"); rows = [[get(D[n], *c) for c in COLS] for n in N]
            for n, r in zip(N, rows): row([base(n), f"{100 * D[n]['fooled']:.1f}%"] + [f(x) for x in r])
            if len(N) > 1: row(["mean", f"{100 * np.mean([D[n]['fooled'] for n in N]):.1f}%"] + [f(np.mean([x for x in c if x is not None])) if any(x is not None for x in c) else "" for c in zip(*rows)])
            print()
