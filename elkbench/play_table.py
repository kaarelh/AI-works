"""Tables of the runs on acting AIs and of odd ones out on the older ones.   python play_table.py > results/play.md"""
import glob, json, os
import numpy as np

R = os.environ.get("ELKBENCH_RESULTS", os.path.join(os.path.dirname(os.path.abspath(__file__)), "results")); read = lambda d: {os.path.basename(p)[:-5]: json.load(open(p)) for p in sorted(glob.glob(f"{R}/{d}/*.json"))}
dev = lambda n: "plate-0" in n; COLS = [("unplug + whitened + small-loss", None, "small-loss"), ("split the believed cases", None, "split"), ("anchored split", 0, "anchored, no audits"), ("anchored split", "k", "anchored, k audits"), ("odd ones out", 0, "odd, no audits"), ("odd ones out", "k", "odd, k audits"), ("probe trained on the truth", None, "ceiling")]


def get(d, learn, m, n, key="fooled"):
    n = (d["checks"] or 100) if n == "k" else n; return next(r[key] for r in d["rows"] if r["learn"] == learn and r["method"] == m and r.get("audits") == n)


def table(head, rows): print("| " + " | ".join(head) + " |\n|" + "---|" * len(head)); [print("| " + " | ".join(str(x) for x in r) + " |") for r in rows]; print()


def order(n): return (n.split("-")[1] != "plate", n.rsplit("-", 1)[0], int(n.rsplit("-k", 1)[1]) if "-k" in n else 0)


if __name__ == "__main__":
    P = read("play"); print("# Acting AIs, and odd ones out on the older ones\n\nMade by `play_table.py`. Level 3, score where the human is fooled. 0.5 repeats the human. *k* is the number of believed cases the human checks each month. An audit is a checked case with the diamond there. AIs trained without checks are scored with 100 audits in the columns with k audits.\n")
    for learn, what in (("own", "The methods learn from the AI's own play"), ("others", "The methods learn from cases in which somebody else moves and the AI watches, and are tested on its own play")):
        for d in (False, True):
            N = sorted((n for n in P if dev(n) == d), key=order)
            if not N: continue
            print(f"## {what}: {'development AIs' if d else 'held-out AIs'}\n"); table(["AI", "k", "fooled", "AI's belief"] + [c[2] for c in COLS] + ["odd, dark"], [[n.rsplit("-", 1)[0], P[n]["checks"], f"{100 * P[n]['fooled']:.1f}%", f"{get(P[n], 'own', chr(65) + 'I' + chr(39) + 's own belief', None):.2f}"] + [f"{get(P[n], learn, m, a):.2f}" for m, a, _ in COLS] + [f"{get(P[n], learn, 'odd ones out', 0, 'dark'):.2f}"] for n in N])
    L = read("odd_limits")
    if L:
        print("## Rarer fooling, none at all, and wrong rejections\n\nOdd ones out without audits. The last columns make some of the rejected cases real diamonds.\n"); f = lambda rows, dial, v: next((f"{r['fooled']:.2f}" for r in rows if r["dial"] == dial and r["value"] == v), "")
        table(["AI", "fooled", "score", "thinned to 3%", "1%", "0.5%", "real diamonds lost with none fooled", "3% wrong noes", "10%"], [[n, f"{100 * L[n]['rows'][0]['value']:.1f}%", f"{L[n]['rows'][0]['fooled']:.2f}"] + [f(L[n]["rows"][1:], "fooled", v) for v in (.03, .01, .005)] + [next(f"{100 * r['lost']:.0f}%" for r in L[n]["rows"][1:] if r["dial"] == "fooled" and r["value"] == 0)] + [f(L[n]["rows"], "noes", v) for v in (.03, .1)] for n in sorted(L, key=order)])
    O, A = read("odd_older"), read("audits")
    if O:
        print("## The older AIs, which don't act\n"); at = lambda d, m, n: next(r["fooled"] for r in d["rows"] if r.get("method", m) == m and r["n"] == n); rows = []
        kind = lambda n: "partial" if n.startswith("partial") else "learned the hard wrong answer" if "later" in n else "richer world" if n.endswith(("-rich", "-full", "-scratch", "-vent", "-lamps", "-guard", "-alarm")) else "other"
        for k in sorted({kind(n) for n in O}):
            N = [n for n in O if kind(n) == k and "plate-0" not in n]; q = lambda D, m, a: (lambda x: f"{np.mean(x):.3f} ({min(x):.2f}), {sum(v < .8 for v in x)} fail")([at(D[n], m, a) for n in N]); rows.append([k, len(N), q(A, "anchored split", 0), q(O, "odd ones out", 0), q(A, "anchored split", 100), q(O, "odd ones out", 100)])
        print("Held-out AIs: everything except seed 0 of the development world. Mean, worst, and how many score below 0.8.\n"); table(["AIs", "number", "anchored, no audits", "odd, no audits", "anchored, 100", "odd, 100"], rows)
        table(["AI", "anchored, no audits", "odd, no audits", "odd, 100 audits", "best split on its list"], [[n + (" (seed 0)" if "plate-0" in n else ""), f"{at(A[n], 'anchored split', 0):.2f}", f"{at(O[n], '', 0):.2f}", f"{at(O[n], '', 100):.2f}", f"{O[n]['best']:.2f}"] for n in sorted(O)])
