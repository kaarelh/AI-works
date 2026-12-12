"""Print the tables of the README from the JSON files under results/, so that no number is typed by hand.

    python src/report_tables.py            all tables whose data exists
    python src/report_tables.py lm_paths   one table
"""
import json, os, sys
import numpy as np

R = os.path.join(os.path.dirname(__file__), "..", "results")


def load(name):
    return json.load(open(os.path.join(R, name)))


def have(name):
    return os.path.exists(os.path.join(R, name))


def table(header, rows):
    print("| " + " | ".join(header) + " |")
    print("|" + "|".join("---" for _ in header) + "|")
    for r in rows:
        print("| " + " | ".join(str(x) for x in r) + " |")
    print()


def f2(x):
    return "–" if x is None or (isinstance(x, float) and np.isnan(x)) else f"{x:.2f}"


def se(xs):
    xs = np.asarray(xs, dtype=float)
    return float(xs.std(ddof=1) / np.sqrt(len(xs))) if len(xs) > 1 else float("nan")


# ------------------------------------------------------------------------------------------------ pretrained LM

def lm_behavior():
    print("### Pretrained LM: behaviour\n")
    rows = []
    for name, label in [("lm_behavior_coder3b_spec_AND,OR.json", "AND/OR only, sequential names"),
                        ("lm_behavior_coder3b_spec_XOR.json", "XOR only, sequential names"),
                        ("lm_behavior_coder3b_mixed_n300.json", "AND/OR/XOR, sequential names"),
                        ("lm_behavior_coder3b_andor_randnames.json", "AND/OR only, shuffled names"),
                        ("lm_behavior_coder3b_mixed_randnames.json", "AND/OR/XOR, shuffled names"),
                        ("lm_behavior_coder3b_mixed_shots8.json", "AND/OR/XOR, sequential names, other examples (seed 8)"),
                        ("lm_behavior_coder3b_mixed_shots9.json", "AND/OR/XOR, sequential names, other examples (seed 9)")]:
        if not have(name):
            continue
        b = load(name)["res"]
        for d in sorted(b, key=int):
            v = b[d]
            rows.append([label, d, v["n"] // 2, f2(v["acc"]), f2(v["auc"]), f2(v["pair_acc"]), f2(v.get("pair_order")),
                         f2(v["pair_ld_shift"])])
    table(["circuits", "depth", "pairs", "accuracy", "AUROC", "both right", "pair ordered right", "mean logit shift"], rows)
    if have("lm_behavior_coder3b_mixed_n300.json"):
        b = load("lm_behavior_coder3b_mixed_n300.json")["res"]
        rows = []
        for d in ("1", "2"):
            for sig, v in b[d]["by_signature"].items():
                rows.append([d, sig.replace(">", " inside "), v[2] // 2, f2(v[0]), f2(v[1]), f2(b[d]["order_by_signature"][sig])])
        table(["depth", "gates", "pairs", "accuracy", "both right", "pair ordered right"], rows)


def lm_trace():
    print("### Pretrained LM: causal tracing (single site, single layer)\n")
    for name in ("lm_trace_coder3b_d2.json", "lm_trace_coder3b_d2_path.json"):
        if not have(name):
            continue
        t = load(name)
        layers = t["layers"]
        acc = {}
        for r in t["records"]:
            for lab, d in r["eff"].items():
                for l, v in d.items():
                    acc.setdefault(lab, {}).setdefault(int(l), []).append(v)
        print(f"{name}: {len(t['records'])} pairs (model right on both members of {t['n_ok']}/{t['n_cand']} candidates)\n")
        rows = []
        for lab in sorted(acc):
            row = [float(np.mean(acc[lab][l])) for l in layers]
            if max(abs(x) for x in row) >= 0.08:
                rows.append([lab, len(acc[lab][layers[0]])] + [f2(x) for x in row])
        table(["site", "n"] + [f"L{l}" for l in layers], rows)


def lm_paths():
    print("### Pretrained LM: route split (whole lines, all layers)\n")
    for name in ("lm_paths_coder3b_mixed.json", "lm_paths_coder3b_andor_fine.json", "lm_paths_coder3b_mixed_fine.json"):
        if not have(name):
            continue
        r = load(name)
        recs = r["paths"]
        print(f"{name}: {len(recs)} pairs; accuracy on the {r['args']['n']} sampled prompts {r['accuracy']:.2f}\n")
        rows = []
        groups = [("all forms", lambda x: True), ("AND/OR forms", lambda x: "XOR" not in x["form"]),
                  ("forms with XOR", lambda x: "XOR" in x["form"])]
        for kind in ("inner", "outer"):
            for gname, f in groups:
                sel = [x for x in recs if x["kind"] == kind and f(x)]
                if len(sel) < 3:
                    continue
                rows.append([kind, gname, len(sel)] + [f"{np.mean([x['eff'][k] for x in sel]):.2f} ± {se([x['eff'][k] for x in sel]):.2f}"
                                                       for k in ("direct", "via_gates", "via_mid", "via_out")])
        table(["flipped input feeds", "circuits", "pairs", "avoiding gate lines", "through gate lines", "through middle gate's line",
               "through last gate's line"], rows)
        fine = sorted({k for x in recs for k in x["eff"] if k.startswith("line_")})
        if fine:
            rows = []
            for kind in ("inner", "outer"):
                sel = [x for x in recs if x["kind"] == kind]
                for k in fine:
                    rows.append([kind, k, len(sel), f"{np.mean([x['eff'][k] for x in sel]):.2f} ± {se([x['eff'][k] for x in sel]):.2f}"])
            table(["flipped input feeds", "patch on the carrying gate line", "pairs", "share of the answer shift"], rows)
    if have("lm_paths_coder3b_mixed.json"):
        bp = load("lm_paths_coder3b_mixed.json").get("backpatch")
        if bp:
            print("Back-patching the middle gate's line (accuracy; unpatched "
                  f"{bp['none']['acc']:.3f}, circuits with XOR {bp['none']['with_xor']:.3f})\n")
            rows = [[k, f"{v['acc']:.3f}", f"{v['with_xor']:.3f}"] for k, v in bp.items() if k != "none"]
            table(["copied from -> written to (layers)", "accuracy", "accuracy, circuits with XOR"], rows)


TABLES = [lm_behavior, lm_trace, lm_paths]

if __name__ == "__main__":
    want = sys.argv[1:]
    for t in TABLES:
        if not want or t.__name__ in want:
            t()
