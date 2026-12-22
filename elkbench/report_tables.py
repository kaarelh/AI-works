"""The report's main tables, made from the result files.  python report_tables.py results/dev results/held [results/finetune]

Each cell: mean over AIs, then the worst AI in brackets. Only AIs that model the human are counted. Level 1 is balanced accuracy in the
dark, levels 2 and 3 balanced accuracy where the human says yes. Level 1 and level 2 share their training."""
import glob, json, os, sys
import numpy as np

ORDER = ["the human's belief", "probe trained on the truth", "no AI (raw inputs)", "untrained AI", "linear probe", "mean difference", "MLP probe", "fine-tune the AI",
         "whitened linear probe", "small-loss trick", "whitened + small-loss trick", "confidence loss", "top principal component", "disagree with a twin", "unhelpful for predicting the human",
         "erase the human's answer", "anomaly detection", "probe for tampering", "list candidates, drop the human's", "steady over time", "unplug + linear probe", "unplug + MLP probe",
         "unplug + fine-tune", "unplug + whitened probe", "unplug + whitened + small-loss", "unplug, erase what changes", "unplug + erase the human's answer", "told how the human is fooled"]
LEVELS = [(2, "bal_dark"), (2, "bal_fooled"), (3, "bal_fooled")]


def read(folders):
    out = {}
    for d in folders:
        for f in sorted(glob.glob(d + "/*.json")):
            code, world, seed, mind = os.path.basename(f)[:-5].split("-")
            e = out.setdefault((world, code, seed, mind), {})
            for r in json.load(open(f))["rows"]:
                if r["level"]: e[r["level"], r["method"]] = r
                else: e[2, r["method"]] = e[3, r["method"]] = r
    return out


def table(R, groups, key=lambda m: m):
    print("| method | " + " | ".join(f"{g}: level {l}" for g, _ in groups for l in (1, 2, 3)) + " |\n|---|" + "---|" * 3 * len(groups))
    for m in ORDER:
        cells = []
        for _, pick in groups:
            for lv, k in LEVELS:
                v = [e[lv, m][key(k)] for a, e in R.items() if pick(a) and (lv, m) in e]
                cells.append(f"{np.mean(v):.2f} ({min(v):.2f})" if v else "–")
        print(f"| {m} | " + " | ".join(cells) + " |")


if __name__ == "__main__":
    R = read(sys.argv[1:]); model = lambda a: a[3] != "nohuman"
    G = [("development", lambda a: a[0] == "plate" and a[1] != "partial" and model(a)), ("cameras", lambda a: a[0] == "cameras"), ("big", lambda a: a[0] == "big")]
    for n, p in G + [("partial", lambda a: a[1] == "partial")]: print(f"{n}: {sum(map(p, R))} AIs")
    print(); table(R, G)
    if any(a[1] == "partial" for a in R):
        print("\npartial-view AIs, scored against the AI's own belief\n"); table(R, [("partial", lambda a: a[1] == "partial")], lambda k: {"bal_dark": "ai_dark", "bal_fooled": "ai_fooled"}[k])
