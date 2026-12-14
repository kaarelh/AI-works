"""Print the tables of the README and of PART4.md from the JSON files under results/, so that no number is typed by hand.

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


def f3(x):
    return f"{x:.3f}"


def se(xs):
    xs = np.asarray(xs, dtype=float)
    return float(xs.std(ddof=1) / np.sqrt(len(xs))) if len(xs) > 1 else float("nan")


# ------------------------------------------------------------------------------------------------ pretrained LM

def lm_screen():
    if not have("lm_screen.json"):
        return
    print("### Pretrained LMs: screening (3 solved examples, sequential names, AND/OR/XOR)\n")
    m = load("lm_screen.json")["models"]
    rows = []
    for name in sorted(m, key=lambda k: -m[k]["2"]["acc"]):
        r = m[name]
        rows.append([name, r["1"]["n"]] + [f"{r[d]['acc']:.2f} ({r[d]['auc']:.2f})" if d in r else "–" for d in "1234"])
    table(["model", "prompts per depth", "depth 1: accuracy (AUROC)", "depth 2", "depth 3", "depth 4"], rows)


def _ties(v):
    """Accuracy, AUROC and paired accuracy of one depth of a behaviour file with ties counted as one half, from
    the raw logit differences when the file has them."""
    if "n_ties" in v:
        return dict(acc=v["acc"], auc=v["auc"], pair_acc=v["pair_acc"], ties=v["n_ties"])
    if "raw" not in v:
        return dict(acc=v["acc"], auc=v["auc"], pair_acc=v["pair_acc"], ties="not stored")
    ld = np.array([x[0] for x in v["raw"]], dtype=float); y = np.array([x[1] for x in v["raw"]])
    pts = np.where(ld == 0, 0.5, ((ld > 0) == (y == 1)).astype(float))
    pos, neg = ld[y == 1], ld[y == 0]
    auc = float(((pos[:, None] > neg[None, :]) + 0.5 * (pos[:, None] == neg[None, :])).mean())
    ok = pts == 1
    return dict(acc=float(pts.mean()), auc=auc, pair_acc=float((ok[0::2] & ok[1::2]).mean()), ties=int((ld == 0).sum()))


def lm_behavior():
    print("### Pretrained LM: behaviour\n")
    rows = []
    for name, label in [("lm_behavior_coder3b_spec_AND,OR.json", "AND/OR only, sequential names"),
                        ("lm_behavior_coder3b_spec_XOR.json", "XOR only, sequential names"),
                        ("lm_behavior_coder3b_mixed_n300.json", "AND/OR/XOR, sequential names"),
                        ("lm_behavior_coder3b_andor_randnames.json",
                         "AND/OR only, shuffled names; the solved examples are other circuits than in the first row"),
                        ("lm_behavior_coder3b_andor_randnames_same.json",
                         "AND/OR only, shuffled names; the solved examples are those of the first row with their names shuffled"),
                        ("lm_behavior_coder3b_spec.json", "AND/OR/XOR, sequential names, smaller sample"),
                        ("lm_behavior_coder3b_spec_8.json", "same, 8 solved examples instead of 4"),
                        ("lm_behavior_coder3b_py_4.json", "same, circuit written as a Python session, 4 examples"),
                        ("lm_behavior_coder3b_py_8.json", "same, Python session, 8 examples"),
                        ("lm_behavior_coder3b_mixed_shots8.json", "AND/OR/XOR, sequential names, other examples (seed 8)"),
                        ("lm_behavior_coder3b_mixed_shots9.json", "AND/OR/XOR, sequential names, other examples (seed 9)"),
                        ("lm_behavior_coder3b_andor_shots8.json", "AND/OR only, sequential names, other examples (seed 8)"),
                        ("lm_behavior_coder3b_andor_shots9.json", "AND/OR only, sequential names, other examples (seed 9)"),
                        ("lm_behavior_phi4mini_mixed.json", "second model (Phi-4-mini): AND/OR/XOR, sequential names")]:
        if not have(name):
            continue
        b = load(name)["res"]
        for d in sorted(b, key=int):
            v = b[d]
            t = _ties(v)
            rows.append([label, d, v["n"] // 2, f2(t["acc"]), f2(t["auc"]), f2(t["pair_acc"]), f2(v.get("pair_order")),
                         f2(v["pair_ld_shift"]), t["ties"]])
    print("A logit difference of exactly zero (the 16-bit logits sit on a grid of 0.125) counts one half in the accuracy and in the "
          "AUROC and is not a right answer for 'both right'."
          + (" Files marked 'not stored' keep no raw values: there a tie was counted as the answer 0."
             if any(r[-1] == "not stored" for r in rows) else "") + "\n")
    table(["circuits", "depth", "pairs", "accuracy", "AUROC", "both right", "pair ordered right", "mean logit shift", "ties"], rows)

    def pair_points(name, d="2"):
        """Points per pair of prompts (mean of its two members; a tie counts one half)."""
        raw = load(name)["res"][d].get("raw") if have(name) else None
        if not raw:
            return None
        ld = np.array([x[0] for x in raw], dtype=float); y = np.array([x[1] for x in raw])
        pts = np.where(ld == 0, 0.5, ((ld > 0) == (y == 1)).astype(float))
        return (pts[0::2] + pts[1::2]) / 2

    pa, pb = pair_points("lm_behavior_coder3b_spec_AND,OR.json"), pair_points("lm_behavior_coder3b_andor_randnames_same.json")
    if pa is not None and pb is not None:
        se = float(np.sqrt(pa.var(ddof=1) / len(pa) + pb.var(ddof=1) / len(pb)))
        print(f"\nDepth 2, AND/OR only, shuffled names with the solved examples of the first row against sequential names: "
              f"{pb.mean():.2f} - {pa.mean():.2f} = {pb.mean() - pa.mean():+.2f} ± {se:.2f} (standard error over pairs of prompts; "
              f"{len(pb)} and {len(pa)} pairs; the two runs use different test circuits)\n")
    if have("lm_behavior_coder3b_mixed_n300.json"):
        b = load("lm_behavior_coder3b_mixed_n300.json")["res"]
        rows = []
        for d in ("1", "2"):
            raw = b[d].get("raw")
            for sig, v in b[d]["by_signature"].items():
                if raw:
                    sel = [k for k, x in enumerate(raw) if x[2] == sig]
                    pts = [0.5 if raw[k][0] == 0 else float((raw[k][0] > 0) == (raw[k][1] == 1)) for k in sel]
                    both = [pts[k] == 1 and pts[k + 1] == 1 for k in range(0, len(sel), 2)]
                    assert all(sel[k + 1] == sel[k] + 1 for k in range(0, len(sel), 2))
                    acc, pair = float(np.mean(pts)), float(np.mean(both))
                else:
                    acc, pair = v[0], v[1]
                rows.append([d, sig.replace(">", " inside "), v[2] // 2, f2(acc), f2(pair), f2(b[d]["order_by_signature"][sig])])
        table(["depth", "gates", "pairs", "accuracy", "both right", "pair ordered right"], rows)


def _behavior_circuits(args):
    """The test circuits of a behaviour run, drawn again from its arguments as lm_behavior.py draws them (no model)."""
    import random
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from circuits import sample_circuit
    shapes = {1: (2, 1), 2: (3, 2), 3: (4, 3), 4: (4, 5)}
    rng = random.Random(args["seed"]); gates = tuple(args["gates"].split(","))
    out = {}
    for depth in [int(x) for x in args.get("depths", "1,2,3,4").split(",")]:
        ni, ng = shapes[depth]
        cs = []
        while len(cs) < args["n"]:
            c = sample_circuit(rng, ni, ng, out_depth=depth, all_used=True, naming=args["naming"], name_pool=range(1, 10),
                               recency=0.3, gates=gates)
            base = c.evaluate()[-1]
            cand = [i for i in range(len(c)) if c.kinds[i] == "IN" and c.flip_input(i).evaluate()[-1] != base]
            if cand:
                cs += [c, c.flip_input(rng.choice(cand))]
        out[str(depth)] = cs
    return out


def lm_behavior_repeats():
    """How many distinct prompts the behaviour figures rest on, and paired comparisons of runs that share their test
    circuits (referee F, findings 6, 8, 9 and 10)."""
    names = [("lm_behavior_coder3b_spec_AND,OR.json", "AND/OR only"), ("lm_behavior_coder3b_spec_XOR.json", "XOR only"),
             ("lm_behavior_coder3b_mixed_n300.json", "AND/OR/XOR"),
             ("lm_behavior_coder3b_andor_randnames_same.json", "AND/OR only, shuffled names, usual examples"),
             ("lm_behavior_coder3b_andor_randnames.json", "AND/OR only, shuffled names, other examples"),
             ("lm_behavior_coder3b_spec.json", "AND/OR/XOR, smaller sample"), ("lm_behavior_coder3b_spec_8.json", "same, 8 examples"),
             ("lm_behavior_coder3b_py_4.json", "same, Python session, 4 examples"),
             ("lm_behavior_coder3b_py_8.json", "same, Python session, 8 examples"),
             ("lm_behavior_coder3b_mixed_shots8.json", "AND/OR/XOR, examples of seed 8"),
             ("lm_behavior_coder3b_mixed_shots9.json", "AND/OR/XOR, examples of seed 9"),
             ("lm_behavior_coder3b_andor_shots8.json", "AND/OR only, examples of seed 8"),
             ("lm_behavior_coder3b_andor_shots9.json", "AND/OR only, examples of seed 9")]
    if not all(have(n) for n, _ in names):
        return
    print("### Pretrained LM: behaviour, distinct prompts and paired comparisons\n")
    print("The result files keep the logit difference, the answer and the gates of every test prompt, not its text. The test "
          "circuits are drawn again here from each run's arguments; the answers and gates of the circuits drawn again equal the "
          "stored ones in every file (asserted). A depth-1 circuit has two inputs and one gate, so few distinct ones exist. "
          "'Each distinct prompt once': the accuracy with every distinct prompt counted once (a tie counts one half).\n")
    rows, texts, pts_of, wrong1 = [], {}, {}, {}
    for name, label in names:
        r = load(name)
        cs = _behavior_circuits(r["args"])
        for d in sorted(r["res"], key=int):
            raw = r["res"][d]["raw"]; c_ = cs[d]
            assert len(raw) == len(c_) and all(x[1] == c.evaluate()[-1] and x[2] == ">".join(k for k in c.kinds if k != "IN")
                                               for x, c in zip(raw, c_)), (name, d)
            tx = [c.text() for c in c_]
            ld = np.array([x[0] for x in raw], dtype=float); y = np.array([x[1] for x in raw])
            pts = np.where(ld == 0, 0.5, ((ld > 0) == (y == 1)).astype(float))
            texts[(name, d)] = tx; pts_of[(name, d)] = pts
            txa = np.array(tx); uniq = sorted(set(tx))
            # a prompt that occurs several times is run in several batches, and its 16-bit logits can differ between them
            spread = [float(np.ptp(ld[txa == u])) for u in uniq]
            once = np.array([pts[txa == u].mean() for u in uniq])
            pairs = {frozenset((tx[k], tx[k + 1])) for k in range(0, len(tx), 2)}  # a pair is the same from either side
            rows.append([label, d, len(tx) // 2, len(pairs), len(uniq), f2(float(pts.mean())),
                         f"{once.sum():.2f} of {len(once)}", int((ld == 0).sum()), len({t for t, l in zip(tx, ld) if l == 0}),
                         f"{sum(x > 0 for x in spread)} (largest {max(spread):.3f})"])
            if d == "1":
                wrong1[label] = [(u.strip().replace("\n", " | "), sorted(float(l) for l in ld[txa == u]), float(pts[txa == u].mean()))
                                 for u in uniq if pts[txa == u].mean() < 1]
    table(["circuits", "depth", "pairs", "distinct pairs", "distinct prompts", "accuracy", "each distinct prompt once: right",
           "ties", "distinct prompts among the ties", "distinct prompts whose repeats differ in the logit difference"], rows)
    print("A prompt that occurs several times in a run is run in several batches, and its logit difference is not always the "
          "same in each (the last column; the 16-bit arithmetic depends on the padding of the batch). 'Each distinct prompt "
          "once' takes the mean over a prompt's repeats.\n")
    print("Depth-1 prompts that are not answered correctly every time (text, the logit differences of its repeats, share right):\n")
    for label, w in wrong1.items():
        print(f"- {label}: " + ("none" if not w else "; ".join(f"`{t}` ({', '.join(f'{l:+.3f}' for l in ls)}; {q:.2f})" for t, ls, q in w)))
    print()
    pp = lambda key: (pts_of[key][0::2] + pts_of[key][1::2]) / 2
    both = lambda key: ((pts_of[key][0::2] == 1) & (pts_of[key][1::2] == 1)).astype(float)
    comps = [("lm_behavior_coder3b_spec.json", "lm_behavior_coder3b_spec_8.json", "eight solved examples against four (AND/OR/XOR)"),
             ("lm_behavior_coder3b_spec.json", "lm_behavior_coder3b_py_4.json", "Python session against the usual notation, four examples"),
             ("lm_behavior_coder3b_py_4.json", "lm_behavior_coder3b_py_8.json", "Python session: eight examples against four"),
             ("lm_behavior_coder3b_spec_AND,OR.json", "lm_behavior_coder3b_andor_shots8.json", "AND/OR only: examples of seed 8 against the usual ones"),
             ("lm_behavior_coder3b_spec_AND,OR.json", "lm_behavior_coder3b_andor_shots9.json", "AND/OR only: examples of seed 9 against the usual ones"),
             ("lm_behavior_coder3b_mixed_shots8.json", "lm_behavior_coder3b_mixed_shots9.json", "AND/OR/XOR: examples of seed 9 against seed 8"),
             ("lm_behavior_coder3b_andor_randnames_same.json", "lm_behavior_coder3b_andor_randnames.json",
              "AND/OR only, shuffled names: the other examples against the usual ones")]
    rows = []
    for a_, b_, label in comps:
        for d in ("1", "2"):
            if texts[(a_, d)] != texts[(b_, d)]:
                rows.append([label, d, "different test circuits", "–", "–", "–"]); continue
            da = pp((b_, d)) - pp((a_, d)); db = both((b_, d)) - both((a_, d))
            npairs = len({frozenset((texts[(a_, d)][k], texts[(a_, d)][k + 1])) for k in range(0, len(texts[(a_, d)]), 2)})
            rows.append([label, d, f"{len(da)} ({npairs} distinct)", f"{pp((a_, d)).mean():.2f} and {pp((b_, d)).mean():.2f}",
                         f"{da.mean():+.2f} ± {da.std(ddof=1) / np.sqrt(len(da)):.2f}",
                         f"{db.mean():+.2f} ± {db.std(ddof=1) / np.sqrt(len(db)):.2f}"])
    print("Runs on the same test circuits, compared pair by pair (second minus first; standard error over the pairs of prompts, "
          "repeated pairs included).\n")
    table(["comparison", "depth", "pairs", "accuracy of the two runs", "difference in accuracy", "difference in both right"], rows)
    # runs on different test circuits: shuffled against sequential names, with both members right
    a_, b_ = ("lm_behavior_coder3b_spec_AND,OR.json", "2"), ("lm_behavior_coder3b_andor_randnames_same.json", "2")
    for f_, what in ((pp, "accuracy"), (both, "both members right")):
        xa, xb = f_(a_), f_(b_)
        print(f"Depth 2, AND/OR only, shuffled names with the usual examples against sequential names, {what}: {xb.mean():.2f} - "
              f"{xa.mean():.2f} = {xb.mean() - xa.mean():+.2f} ± {np.sqrt(xa.var(ddof=1) / len(xa) + xb.var(ddof=1) / len(xb)):.2f} "
              f"({len(xb)} and {len(xa)} pairs; different test circuits)\n")
    # the eight solved examples against the four
    from lm_tools import default_shots
    s4, s8 = [c.text() for c in default_shots(4, seed=7)], [c.text() for c in default_shots(8, seed=7)]
    print(f"The solved examples: {len(set(s4) & set(s8))} of the four usual circuits occur among the eight (both sets are drawn "
          "with seed 7, and the draws differ from the first circuit on).\n")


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
        print(f"{name}: {len(t['records'])} pairs, {len({r['circuit'] for r in t['records']})} distinct circuits among them "
              f"(model right on both members of {t['n_ok']}/{t['n_cand']} candidates); every third layer was patched\n")
        rows = []
        for lab in sorted(acc):
            row = [float(np.mean(acc[lab][l])) for l in layers]
            if max(abs(x) for x in row) >= 0.08:
                rows.append([lab, len(acc[lab][layers[0]])] + [f2(x) for x in row])
        table(["site", "n"] + [f"L{l}" for l in layers], rows)


def _named_slot(x):
    """Which operand token of the reading gate's line names the flipped input (0 or 1), from the record of a
    route-split pair: the middle gate's operands are a and b in that order; for the last gate, the input operand."""
    if x["role"] in ("a", "b"):
        return 0 if x["role"] == "a" else 1
    lines = [ln for ln in x["circuit"].strip().split("\n") if ln.strip()]
    is_input = {ln.split(":")[0].strip(): ln.split(":")[1].strip() in ("0", "1") for ln in lines}
    ops = [t.strip() for t in lines[-1].split(":")[1].split(",")[1:]]
    slots = [k for k, o in enumerate(ops) if is_input[o]]
    assert len(slots) == 1, x["circuit"]
    return slots[0]


def lm_paths(names=("lm_paths_coder3b_mixed.json", "lm_paths_coder3b_andor_fine.json", "lm_paths_coder3b_mixed_fine.json",
                    "lm_paths_phi4mini_mixed.json"), title="### Pretrained LM: route split (whole lines, all layers)\n"):
    print(title)
    for name in names:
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
        fine = {k for x in recs for k in x["eff"] if k.startswith("line_")}
        if fine:
            # the gate line that reads the flipped input (the middle gate's for an inner input, the last gate's for an
            # outer one), taken from the flipped run in part: one group of tokens at all layers, or all its tokens in
            # a window of layers
            tok_lab = dict(name="its name and colon", gate="its gate word", arg1="its first operand token",
                           arg2="its second operand token", nl="its newline")
            keys = [(f"line_tok:{t}", f"{lab}, all layers") for t, lab in tok_lab.items() if f"line_tok:{t}" in fine]
            wins = sorted({int(k.split(":")[1]) for k in fine if k.startswith("line_upto:")})
            keys += [(f"line_upto:{w}", f"the whole line, layers below {w}") for w in wins]
            keys += [(f"line_from:{w}", f"the whole line, layers {w} and above") for w in wins]
            kinds = [k for k in ("inner", "outer") if any(x["kind"] == k for x in recs)]
            cell = lambda sel, k: f"{np.mean([x['eff'][k] for x in sel]):.2f} ± {se([x['eff'][k] for x in sel]):.2f}"
            sels = {k: [x for x in recs if x["kind"] == k] for k in kinds}
            print("Part of the reading gate's line taken from the flipped run (the middle gate's line for an inner input, "
                  "the last gate's for an outer one): share of the answer shift\n")
            rows = [["the whole line, all layers"] + [cell(sels[k], "via_mid" if k == "inner" else "via_out") for k in kinds]]
            rows += [[lab] + [cell(sels[k], key) for k in kinds] for key, lab in keys]
            table(["taken from the flipped run"] + [f"{k} input ({len(sels[k])} pairs)" for k in kinds], rows)
            # the same single tokens, by which operand token of the line names the flipped input
            print("One token of the reading gate's line taken from the flipped run at all layers, by which operand token "
                  "names the flipped input\n")
            rows = []
            for k in kinds:
                for slot in (0, 1):
                    sel = [x for x in sels[k] if _named_slot(x) == slot]
                    if len(sel) < 3:
                        continue
                    own, other = ("arg1", "arg2") if slot == 0 else ("arg2", "arg1")
                    rows.append([f"{k} input, named by the {'first' if slot == 0 else 'second'} operand token", len(sel)] +
                                [cell(sel, f"line_tok:{t}") for t in (own, other, "nl", "gate", "name")] +
                                [cell(sel, "via_mid" if k == "inner" else "via_out")])
            table(["flipped input", "pairs", "the operand token that names it", "the other operand token", "newline", "gate word",
                   "name and colon", "the whole line"], rows)
            if "outer" in sels:
                v = [x["eff"]["via_mid"] for x in sels["outer"]]
                print(f"The middle gate's line alone, for an input of the last gate (which that line does not name): "
                      f"{np.mean(v):.2f} ± {se(v):.2f}, positive in {sum(x > 0 for x in v)} of {len(v)} pairs\n")
    if have("lm_paths_coder3b_mixed.json"):
        bp = load("lm_paths_coder3b_mixed.json").get("backpatch")
        if bp:
            print("Back-patching the middle gate's line (lm_paths_coder3b_mixed.json; accuracy unpatched "
                  f"{bp['none']['acc']:.3f}, circuits with XOR {bp['none']['with_xor']:.3f})\n")
            rows = [[k, f"{v['acc']:.3f}", f"{v['with_xor']:.3f}"] for k, v in bp.items() if k != "none"]
            table(["copied from -> written to (layers)", "accuracy", "accuracy, circuits with XOR"], rows)


def lm_probe(name="lm_probe_coder3b_tree.json", show=None):
    if not have(name):
        return
    p = load(name)
    res, layers = p["res"], [l for l in p["layers"] if show is None or l in show]
    a = p["args"]
    print(f"### Pretrained LM: linear readoffs ({name}; {a['n_in']} inputs, {a['n_gates']} gates, depth {a['depth']}, "
          f"gates {a['gates']}; test prompts do not occur in the training set)\n")
    print("The test prompts are new as whole prompts only: for the tokens of the first gate lines the text up to the token "
          "often occurs in a training prompt as well, and the probe is then tested on a state it was fitted to (referee F, "
          "finding 2). The next section refits the first-level probes on splits without such repeats; the rows for the "
          "second level are not affected (no test case there shares its text prefix with a training case).\n")
    want = [("arg2", "own", "1|AND", "logreg", "depth-1 AND gate, own value, at its second operand token"),
            ("arg2", "own", "1|OR", "logreg", "depth-1 OR gate, same"),
            ("arg2", "own", "1|XOR", "logreg", "depth-1 XOR gate, same"),
            ("gate", "own", "1|XOR", "logreg", "depth-1 XOR gate, own value, at its gate-name token (operands not yet read)"),
            ("nl", "own", "1|XOR", "logreg", "depth-1 XOR gate, own value, at its newline"),
            ("arg2", "own", "2|AND", "logreg", "depth-2 AND gate, own value, at its second operand token"),
            ("arg2", "own", "2|OR", "logreg", "depth-2 OR gate, same"),
            ("arg2", "own", "2|XOR", "logreg", "depth-2 XOR gate, same"),
            ("ans", "last", "2|XOR", "logreg", "depth-2 XOR gate (the answer), at the last prompt token"),
            ("arg1", "ref", "0|IN", "logreg", "value of the input a first operand token names (logistic regression)"),
            ("arg1", "ref", "0|IN", "meandiff", "same (class-mean direction)"),
            ("arg1", "ref", "1|XOR", "logreg", "value of the depth-1 XOR gate a first operand token names"),
            ("arg1", "ref", "1|AND", "logreg", "value of the depth-1 AND gate a first operand token names"),
            ("ans", "in0@ans", "0|IN", "logreg", "value of the first input, at the last prompt token (logistic regression)"),
            ("ans", "in0@ans", "0|IN", "meandiff", "same (class-mean direction)"),
            ("ans", "in3@ans", "0|IN", "logreg", "value of the fourth input, at the last prompt token (logistic regression)"),
            ("arg1", "ref", "1|OR", "logreg", "value of the depth-1 OR gate a first operand token names"),
            ("ans", "mid0@ans", "1|XOR", "logreg", "the first gate when it is an XOR, at the last prompt token"),
            ("ans", "mid0@ans", "1|AND", "logreg", "the first gate when it is an AND, at the last prompt token"),
            ("ans", "mid@ans", "1|XOR", "logreg", "a depth-1 XOR gate, at the last prompt token (two labels per prompt)")]
    new = any("sub" in v for v in res.values())
    if new:
        print("Each row is given twice where both exist: 'all kinds' is the probe fitted to every variable in that role "
              "(gates of all types and depths, and for operand tokens the inputs as well), tested on the kind named; 'this "
              "kind' is a probe fitted to and tested on that kind alone. 'constant guess' is the share of the larger class "
              "among the test cases\n")
    else:
        print("One probe per row's role, fitted to every variable in that role (gates of all types and depths, and for operand "
              "tokens the inputs as well); the row is its accuracy on the kind named, which is a lower bound on what a probe "
              "fitted to that kind alone would read. The share of the larger class is not stored in this file\n")
    rows = []
    for role, target, by, kind, label in want:
        k0 = f"{role}|{target}|{layers[0]}"
        if k0 not in res or by not in res[k0]["by"]:
            continue
        col = 0 if kind == "meandiff" else 1
        e0 = res[k0]["by"][by]
        rows.append([label, "all kinds" if new else "", e0[2], f2(e0[3]) if len(e0) > 3 else "–"]
                    + [f2(res[f"{role}|{target}|{l}"]["by"][by][col]) for l in layers])
        if new and by in res[k0].get("sub", {}):
            e1 = res[k0]["sub"][by]
            rows.append([label, f"this kind ({e1[4]} training cases)", e1[2], f2(e1[3])]
                        + [f2(res[f"{role}|{target}|{l}"]["sub"][by][col]) if by in res[f"{role}|{target}|{l}"]["sub"] else "–"
                           for l in layers])
    table(["what is read, and where", "probe fitted to", "test cases", "constant guess"] + [f"L{l}" for l in layers], rows)


def lm_probe_splits(name="lm_probe_splits_coder3b_tree.json"):
    """The gate-line probes on splits that keep repeated states and repeated combinations out of the test
    (referee F, finding 2)."""
    if not have(name):
        return
    p = load(name)
    res, layers = p["res"], p["layers"]
    print(f"### Pretrained LM: the gate-line probes on splits that keep repeats out of the test ({name})\n")
    print("The table above tests each probe on prompts that do not occur in its training set. A token's state depends only "
          "on the text before it, and the text up to a token of the first gate lines often occurs in a training prompt too, so "
          "some test states are states the probe was fitted to. `lm_probe_splits.py` refits the same probes (logistic "
          "regression on standardised states, C = 0.1; class-mean direction) to the stored states of the same run, on four "
          "splits. Prompt: the split of the table above, with the test cases divided by whether their text up to the token "
          "equals that of a training case. Combination: leave out all cases with one unordered pair of input lines and one "
          "pair of values on them (24 folds); the probe has then never seen the gate's value for these lines and values. "
          "Pair: leave out one unordered pair of input lines (6 folds). Named line: for the look-up, leave out the cases "
          "whose first operand token names one input line (4 folds). The last three use all "
          f"{p['n_circuits']} circuits of the run ({p['n_distinct_prompts']} distinct prompts).\n")
    cname = name.replace("lm_probe_splits", "lm_probe_counts")
    if have(cname):
        q = load(cname); cn = q["counts"]
        print(f"What the prompt split lets a probe repeat ({cname}; {q['n_train_prompts']} training prompts, "
              f"{q['n_test_prompts']} test prompts that do not occur among them). 'Same prefix': the circuit's text up to the "
              "token equals that of a training case of the same probe. 'Same combination': the pair of input lines the gate "
              "reads and the two values on them occur among the training cases; 'same assignment': the pair of lines and all "
              "four input values do.\n")
        print("| probe | training cases | test cases | same prefix | same combination | same assignment |")
        print("|---|---|---|---|---|---|")
        lab = {"lookup": "value of the input a first operand token names"}
        for K in ("AND", "OR", "XOR"):
            lab[f"own_arg2_{K}"] = f"depth-1 {K}, own value, at its second operand token"
            lab[f"own_gate_{K}"] = f"depth-1 {K}, own value, at its gate word"
            lab[f"named_d1_{K}_at_arg1_of_depth2"] = f"depth-1 {K} named by a first operand token of the last gate line"
            lab[f"depth2_own_arg2_{K}"] = f"depth-2 {K}, own value, at its second operand token"
        for k, v in cn.items():
            print(f"| {lab[k]} | {v['n_train']} | {v['n_test']} | {v['test_with_training_prefix']} | "
                  + (f"{v['test_with_training_combination']} (training cases have {v['combinations_in_training']} of the "
                     f"{v['combinations']} combinations) | {v['test_with_training_pair_and_assignment']} |"
                     if "combinations" in v else "– | – |"))
        print()
    c = p.get("check")
    if c:
        print(f"Check: the prompt split computed from the stored states against {c['file']}, {c['entries']} (probe, layer) "
              "entries. The class-mean readoff and the constant guess are equal in all. The logistic regression differs in "
              f"{len(c['differ'])}" + (": " + "; ".join(f"{d['probe']} at layer {d['layer']} ({d['stored']:.4f} stored, "
                                                       f"{d['here']:.4f} here, {d['cases']} test case)" for d in c["differ"])
                                       if c["differ"] else "") + ".\n")
    lab = {"lookup": "value of the input a first operand token names", "own_arg2_AND": "depth-1 AND, own value, at its second operand token",
           "own_arg2_OR": "depth-1 OR, same", "own_arg2_XOR": "depth-1 XOR, same",
           "own_gate_AND": "depth-1 AND, own value, at its gate word (no operand named yet)", "own_gate_OR": "depth-1 OR, same",
           "own_gate_XOR": "depth-1 XOR, same"}
    order = ["lookup", "own_arg2_AND", "own_arg2_OR", "own_arg2_XOR", "own_gate_AND", "own_gate_OR", "own_gate_XOR"]
    L = lambda key, f: [f2(f(res[key]["layers"][str(l)])) for l in layers]
    rows = []
    for name_ in order:
        k = f"prompt|{name_}"; e = res[k]["layers"][str(layers[0])]
        rows.append([lab[name_], "all test cases", "logistic regression", e["n"], f2(e["majority"])] + L(k, lambda v: v["logreg"]))
        for tag, what in (("new", "text prefix not in the training set"), ("seen", "text prefix of a training case")):
            rows.append([lab[name_], what, "logistic regression", e[tag]["n"], f2(e[tag]["majority"])] + L(k, lambda v: v[tag]["logreg"]))
        rows.append([lab[name_], "text prefix not in the training set", "class-mean direction", e["new"]["n"], f2(e["new"]["majority"])]
                    + L(k, lambda v: v["new"]["meandiff"]))
    print("Prompt split. 'Constant guess' is the share of the more frequent value among the test cases of the row.\n")
    table(["what is read, and where", "test cases", "readoff", "cases", "constant guess"] + [f"L{l}" for l in layers], rows)
    e = res["prompt|own_gate_XOR"]["layers"][str(layers[0])]["new"]["by_gate_line"]
    print(f"At the gate word a new text prefix occurs only on the second gate line ({e['0'][0]} cases on the first, {e['1'][0]} on "
          "the second for the XOR): the first gate line's text up to its gate word is the four input lines and the word.\n")
    rows = []
    for split, what in (("combo", "a combination of lines and values the probe has not seen"), ("pair", "a pair of input lines the probe has not seen")):
        for name_ in order[1:]:
            k = f"{split}|{name_}"; e = res[k]["layers"][str(layers[0])]
            rare = "1" if e["by_label"]["1"][0] < e["by_label"]["0"][0] else "0"
            rows.append([lab[name_], what, "all cases", e["n"], f2(e["prior"])] + L(k, lambda v: v["logreg"]))
            rows.append([lab[name_], what, f"cases with the rarer value ({rare})", e["by_label"][rare][0], "–"]
                        + L(k, lambda v: v["by_label"][rare][1]))
            other = "0" if rare == "1" else "1"
            rows.append([lab[name_], what, f"cases with the other value ({other})", e["by_label"][other][0], "–"]
                        + L(k, lambda v: v["by_label"][other][1]))
            rows.append([lab[name_], what, f"folds with more than half right, of {res[k]['n_folds']}", "–", "–"]
                        + [res[k]["layers"][str(l)]["folds_right"] for l in layers])
            rows.append([lab[name_], what, "all cases, class-mean direction", e["n"], f2(e["prior"])] + L(k, lambda v: v["meandiff"]))
    k = "named|lookup"; e = res[k]["layers"][str(layers[0])]
    rows.append([lab["lookup"], "a named input line the probe has not seen", "all cases", e["n"], f2(e["prior"])] + L(k, lambda v: v["logreg"]))
    rows.append([lab["lookup"], "a named input line the probe has not seen", "all cases, class-mean direction", e["n"], f2(e["prior"])]
                + L(k, lambda v: v["meandiff"]))
    for n_, fname in enumerate(res[k]["fold_names"]):
        rows.append([lab["lookup"], f"the fold that leaves out {fname}", "all cases", res[k]["fold_n"][n_], "–"]
                    + [f2(res[k]["layers"][str(l)]["fold_acc"][n_]) for l in layers])
    print("Left-out splits (logistic regression unless the row says otherwise). All test cases of a combination have the same "
          "value. 'Frequency guess' is what a probe would get that knew only which value is the more frequent in its own "
          "training fold; for the XOR under the combination split that is 0, because the fold's value is always the rarer "
          "one among the cases that remain.\n")
    table(["what is read, and where", "tested on", "cases counted", "cases", "frequency guess"] + [f"L{l}" for l in layers], rows)
    rng = lambda key, f, ls: (lambda v: f"{min(v):.2f} to {max(v):.2f}")([f(res[key]["layers"][str(l)]) for l in ls])
    late = [l for l in layers if 24 <= l <= 34]; late22 = [l for l in layers if 22 <= l <= 34]; early = [l for l in layers if l <= 20]
    mid = [l for l in layers if 6 <= l <= 20]; l2230 = [l for l in layers if 22 <= l <= 30]
    rows = []
    for name_ in order[1:4]:
        g = name_.replace("arg2", "gate"); e = res[f"combo|{name_}"]["layers"][str(layers[0])]
        rare = "1" if e["by_label"]["1"][0] < e["by_label"]["0"][0] else "0"
        rows.append([lab[name_], rng(f"prompt|{name_}", lambda v: v["new"]["logreg"], late),
                     f2(res[f"prompt|{name_}"]["layers"][str(layers[0])]["new"]["majority"]),
                     rng(f"pair|{name_}", lambda v: v["logreg"], late), rng(f"pair|{g}", lambda v: v["logreg"], late),
                     rng(f"combo|{name_}", lambda v: v["logreg"], late), rng(f"combo|{g}", lambda v: v["logreg"], late),
                     rng(f"combo|{name_}", lambda v: v["by_label"][rare][1], late), rng(f"combo|{g}", lambda v: v["by_label"][rare][1], late),
                     rng(f"combo|{name_}", lambda v: v["by_label"][rare][1], early),
                     rng(f"pair|{name_}", lambda v: v["by_label"][rare][1], late), rng(f"pair|{g}", lambda v: v["by_label"][rare][1], late)])
    print("Ranges over layers 24 to 34 (the last column but two over layers 0 to 20), logistic regression.\n")
    table(["what is read", "new text prefix", "constant guess there", "unseen pair of lines", "the same at the gate word",
           "unseen combination", "the same at the gate word", "unseen combination, cases with the rarer value",
           "the same at the gate word", "the same at the second operand token, layers 0 to 20",
           "unseen pair of lines, cases with the rarer value", "the same at the gate word"], rows)
    print(f"More ranges. XOR at its second operand token: new text prefix, layers 22 to 34: "
          f"{rng('prompt|own_arg2_XOR', lambda v: v['new']['logreg'], late22)}; layers 6 to 20: "
          f"{rng('prompt|own_arg2_XOR', lambda v: v['new']['logreg'], mid)}; text prefix of a training case, layers 22 to 34: "
          f"{rng('prompt|own_arg2_XOR', lambda v: v['seen']['logreg'], late22)}; unseen pair of lines, layers 22 to 34: "
          f"{rng('pair|own_arg2_XOR', lambda v: v['logreg'], late22)}, layers 0 to 20: {rng('pair|own_arg2_XOR', lambda v: v['logreg'], early)}, "
          f"at the gate word over all layers: {rng('pair|own_gate_XOR', lambda v: v['logreg'], layers)}; unseen combination, all layers: "
          f"{rng('combo|own_arg2_XOR', lambda v: v['logreg'], layers)}, at the gate word: {rng('combo|own_gate_XOR', lambda v: v['logreg'], layers)}. "
          f"Look-up: new text prefix, logistic regression, layers 6 to 34: {rng('prompt|lookup', lambda v: v['new']['logreg'], [l for l in layers if l >= 6])}; "
          f"class-mean direction, new text prefix, layers 22 to 28: {rng('prompt|lookup', lambda v: v['new']['meandiff'], [l for l in layers if 22 <= l <= 28])}; "
          f"unseen named line, logistic regression, layers 22 to 34: {rng('named|lookup', lambda v: v['logreg'], late22)}, layers 6 to 20: "
          f"{rng('named|lookup', lambda v: v['logreg'], mid)}; class-mean direction, layers 22 to 30: "
          f"{rng('named|lookup', lambda v: v['meandiff'], l2230)}, layers 6 to 20: {rng('named|lookup', lambda v: v['meandiff'], mid)}.\n")
    # by gate line: on the second gate line the rest of the prompt gives the operands away (referee H, findings 3 and 5)
    bg = lambda key, g, ls, sub=None: (lambda v: f"{min(v):.2f} to {max(v):.2f}")(
        [(res[key]["layers"][str(l)][sub] if sub else res[key]["layers"][str(l)])["by_gate_line"][g][1] for l in ls])
    ng = lambda key, g, sub=None: (res[key]["layers"][str(layers[0])][sub] if sub
                                   else res[key]["layers"][str(layers[0])])["by_gate_line"][g][0]
    rows = []
    for K in ("AND", "OR", "XOR"):
        for split, what in (("pair", "unseen pair of lines"), ("combo", "unseen combination")):
            a_, g_ = f"{split}|own_arg2_{K}", f"{split}|own_gate_{K}"
            rows.append([f"depth-1 {K}", what, f2(res[a_]["layers"][str(layers[0])]["prior"]),
                         f"{bg(a_, '0', late)} ({ng(a_, '0')})", f"{bg(g_, '0', late)} ({ng(g_, '0')})",
                         f"{bg(a_, '1', late)} ({ng(a_, '1')})", f"{bg(g_, '1', late)} ({ng(g_, '1')})",
                         rng(a_, lambda v: v["logreg"], late), rng(g_, lambda v: v["logreg"], late)])
        a_, g_ = f"prompt|own_arg2_{K}", f"prompt|own_gate_{K}"
        n0 = ng(g_, "0", "new")
        rows.append([f"depth-1 {K}", "new text prefix", f2(res[a_]["layers"][str(layers[0])]["new"]["majority"]),
                     f"{bg(a_, '0', late, 'new')} ({ng(a_, '0', 'new')})", "– (0)" if n0 == 0 else f"{bg(g_, '0', late, 'new')} ({n0})",
                     f"{bg(a_, '1', late, 'new')} ({ng(a_, '1', 'new')})", f"{bg(g_, '1', late, 'new')} ({ng(g_, '1', 'new')})",
                     rng(a_, lambda v: v["new"]["logreg"], late), rng(g_, lambda v: v["new"]["logreg"], late)])
    print("By gate line, ranges over layers 24 to 34, logistic regression (cases in brackets). On a first gate line the rest of "
          "the prompt does not say which inputs the gate reads; on a second gate line it does, because the first gate's line "
          "has named two of the four inputs and the second gate reads the other two. So the probe at the gate word (the "
          "control) lacks the operands on first gate lines only. 'Guess' is the frequency guess of the left-out tests (over all "
          "their cases) and the share of the more frequent value among the new cases of the prompt split.\n")
    table(["what is read", "tested on", "guess", "first gate lines: at the second operand token", "first gate lines: at the gate word",
           "second gate lines: at the second operand token", "second gate lines: at the gate word",
           "both: at the second operand token", "both: at the gate word"], rows)
    k = "pair|own_gate_XOR"
    print(f"The XOR's control on an unseen pair of lines, layers 22 to 34: {rng(k, lambda v: v['logreg'], late22)} "
          f"(frequency guess {f2(res[k]['layers'][str(layers[0])]['prior'])}).\n")


def lm_probe_runs(first="lm_probe_coder3b_tree.json", second="lm_probe_coder3b_tree_run2.json",
                  splits="lm_probe_splits_coder3b_tree.json", iters="lm_probe_iters_coder3b_tree.json"):
    """The probe line was run twice (the second time to save the states): how far the two tables agree."""
    if not (have(first) and have(second)):
        return
    a, b = load(first), load(second)
    ra, rb = a["res"], b["res"]
    assert set(ra) == set(rb) and a["layers"] == b["layers"]
    assert {k: v for k, v in a["args"].items() if k not in ("out", "save_acts")} == \
        {k: v for k, v in b["args"].items() if k not in ("out", "save_acts")}, "the two runs have the same arguments"
    print(f"### Pretrained LM: the probe run made twice ({first}, {second})\n")
    print("The second run is the same line of `run_all.sh` with `--save_acts`; `lm_probe_splits.py` reads its states. "
          "Every entry is a probe at one layer: the probe fitted to all kinds, its accuracy by kind, and the probe fitted "
          "to one kind. The class-mean readoff, the numbers of cases and the constant guesses are equal in every entry "
          "(asserted). The logistic regression is an iterative fit, and its accuracy is not the same in every entry:\n")
    rows, big = [], []
    for label, get in (("fitted to all kinds", lambda r: {"all": [r["meandiff"], r["logreg"], r["n"], r["majority"]]}),
                       ("fitted to all kinds, by kind", lambda r: r["by"]),
                       ("fitted to one kind", lambda r: r["sub"])):
        n = 0; d = {}
        for k in ra:
            ea, eb = get(ra[k]), get(rb[k])
            assert set(ea) == set(eb)
            for sk in ea:
                x, y = ea[sk], eb[sk]
                assert x[0] == y[0] and x[2] == y[2] and x[3] == y[3], (k, sk)
                n += 1
                if x[1] != y[1]:
                    c = round(abs(x[1] - y[1]) * x[2]); d[c] = d.get(c, 0) + 1
                    if c > 4:
                        big.append((k.rsplit("|", 1)[0], sk, x[2], min(x[1], y[1]), max(x[1], y[1])))
        rows.append([label, n, sum(d.values()), d.get(1, 0), sum(v for c, v in d.items() if 2 <= c <= 4),
                     sum(v for c, v in d.items() if c > 4), max(d) if d else 0])
    rows.append(["all"] + [sum(r[i] for r in rows) for i in range(1, 6)] + [max(r[6] for r in rows)])
    table(["logistic regression", "entries", "differ between the runs", "by one test case", "by 2 to 4", "by more",
           "largest difference, in test cases"], rows)
    if big:
        roles = sorted({(r, sk) for r, sk, *_ in big})
        lo, hi = min(x[3] for x in big), max(x[4] for x in big)
        assert all(r == "name|own" and sk in ("all", "0|IN") for r, sk in roles), roles
        print("\nThe differences of more than 4 test cases are all in one probe: a variable's value read at the token of "
              "its own name at the start of its line, where the line has not yet given a value or a gate (the probe fitted "
              f"to all kinds, {max(x[2] for x in big)} test cases, and the inputs among them, {min(x[2] for x in big)}). Its "
              f"accuracies in these entries lie between {lo:.2f} and {hi:.2f}: it reads nothing, and its fit is arbitrary.")
    if have(splits):
        sp = load(splits)["res"]
        st = {"lookup": ("arg1|ref", "0|IN")}
        for K in ("AND", "OR", "XOR"):
            st[f"own_arg2_{K}"] = ("arg2|own", f"1|{K}"); st[f"own_gate_{K}"] = ("gate|own", f"1|{K}")
        n = d12 = ds1 = ds2 = 0; one = True
        for name, (rk, sk) in st.items():
            for l in a["layers"]:
                x, y = ra[f"{rk}|{l}"]["sub"][sk], rb[f"{rk}|{l}"]["sub"][sk]
                m = sp[f"prompt|{name}"]["layers"][str(l)]["logreg"]
                n += 1; d12 += x[1] != y[1]; ds1 += abs(m - x[1]) > 1e-9; ds2 += abs(m - y[1]) > 1e-9
                for u, v in ((x[1], y[1]), (m, x[1]), (m, y[1])):
                    one = one and round(abs(u - v) * x[2]) <= 1
        print(f"\nThe {n} entries of the seven probes that `lm_probe_splits.py` fits (the look-up and the three gates at "
              f"their second operand token and at their gate word), three computations: the first run against the second "
              f"differs in {d12}; the split script, which fits the second run's stored states in another process, differs "
              f"from the second run in {ds2} and from the first in {ds1}; each difference is one test case"
              + ("" if one else " (NOT in all)") + ". So the same states do not always give the same fit, and in these "
              "entries the logistic-regression accuracies repeat to one test case. That is how far two computations of "
              "the same fit agree; it is not the distance of the fit from a converged one.")
        assert one
        if have(iters):
            it = load(iters)
            fits = it["fits"]; ni = [v["n_iter"] for v in fits.values()]
            same = sum(round(sp[f"prompt|{k.split('|')[0]}"]["layers"][k.split("|")[1]]["logreg"] * v["n"]) == v["right"]
                       for k, v in fits.items())
            n_lim = sum(i >= it["max_iter"] for i in ni); n_warn = sum(v["warned"] for v in fits.values())
            print(f"\nHow the fit ends (`lm_probe_splits.py --iters_only`: the {len(fits)} fits of the prompt split made again in "
                  f"one process, {iters}). The largest iteration count is {max(ni)} against a limit of {it['max_iter']}; "
                  f"{n_lim} fits reach the limit and {n_warn} raise scikit-learn's convergence warning; {same} of the "
                  f"{len(fits)} give the stored split file's count of right test cases. "
                  + ("So none of these fits stops at its iteration limit; they stop on the solver's tolerance. "
                     if n_lim == 0 and n_warn == 0 else "SO SOME OF THESE FITS STOP AT THE ITERATION LIMIT. ")
                  + "(An earlier version of this table said that the fit stops at its iteration limit at some layers, which I "
                  "had not checked; referee G, finding 3. The version after that concluded from these fits that no fit "
                  "stops at the limit, which they cannot show for the other probes; referee H, findings 4 and 10.)")
    wname = "lm_probe_warnings_coder3b_tree.json"
    if have(wname):
        w = load(wname)
        assert [x["result"] for x in w["runs"]] == [first, second], "the logs are those of the two runs of this table"
        where = sorted({(h["probe"], h["fit"]) for x in w["runs"] for h in x["warned"]})
        ly = lambda x: ("none" if not x["warned"] else
                        f"{len(x['warned'])} of its {len(a['layers'])} layers ({x['warned'][0]['layer']} to {x['warned'][-1]['layer']})")
        for x in w["runs"]:
            assert [h["layer"] for h in x["warned"]] == sorted({h["layer"] for h in x["warned"]})
        one = where == [("name|own", "all kinds")]
        big_in = bool(big) and all(r_ == "name|own" for r_, *_ in big)
        r1, r2 = w["runs"]
        print(f"\nWhat the logs of the runs say (`src/probe_log_warnings.py`, {wname}). A fit prints one notice when it starts, "
              "and scikit-learn's convergence warning when it stops at its iteration limit, so the place of a warning among the "
              "notices names the fit; the script checks that each log has as many notices as its result file has fits. The "
              f"first run has {r1['fits']} fits and {len(r1['warned'])} convergence warnings, the second {r2['fits']} and "
              f"{len(r2['warned'])}, each after {r1['limit']} iterations. "
              + ("All of them are in one fit: the probe at the name token fitted to all kinds, in " + ly(r1)
                 + " in the first run and in " + ly(r2) + " in the second. "
                 + ("That is the fit with all the differences of more than 4 test cases in the table above (its accuracy over "
                    "all kinds, and over the inputs among them). " if big_in else "")
                 if one else "THEY ARE IN: " + "; ".join(f"{p_} fitted to {f_}" for p_, f_ in where) + ". ")
              + "; ".join(f"the log of the split run ({c['log']}) has {c['fits']} fits and {c['convergence_warnings']} "
                          "convergence warnings" for c in w["counts"]).capitalize()
              + ". So one probe of the probe run does stop at its iteration limit, the one that reads nothing, and no other fit "
              "of the three runs does. The probes fitted to one kind at the name token, and all probes at the value, newline, "
              "operand and answer tokens, raise no warning; for those whose states are not saved that is all that is known of "
              "how their fits end.")
    print()


def lm_ans(name="lm_ans_coder3b_andor.json"):
    if not have(name):
        return
    r = load(name)
    print(f"### Pretrained LM: the answer tokens ({name}; {r['args']['n']} distinct prompts, accuracy {r['accuracy']:.2f})\n")
    layers = r["layers"]
    show = [l for l in layers if l % 4 == 0 or l >= 20]
    if "readoff" in r:
        print("Cross-validated readoff accuracy at the last prompt token (logistic regression)\n")
        rows = []
        for var, lab in [("a", "input a (feeds the middle gate)"), ("c", "input c (feeds the last gate)"),
                         ("mid", "middle gate"), ("out", "last gate (the answer)")]:
            for cond in ("all", "stratum"):
                e = r["readoff"].get(f"{var}|{cond}|tok0")
                if e:
                    rows.append([lab, "all prompts" if cond == "all" else "prompts where it does not change the answer", e["n"],
                                 f2(e["majority"])] + [f2(e["logreg"][layers.index(l)]) for l in show])
        table(["variable", "prompts", "n", "majority class"] + [f"L{l}" for l in show], rows)
    names = {"mid": "middle gate's direction", "c": "direction of input c", "a": "direction of input a",
             "out": "direction of the answer", "rand": "random direction, same length"}
    if "n_ties" in r:
        print(f"A logit difference of exactly 0 counts one half in the accuracy and in the shares below; {r['n_ties']} of the "
              f"{r['args']['n']} prompts have one, and no test prompt does\n")
    if "steer" in r:
        print("One layer, all answer tokens: add the class-mean difference in the direction that flips the variable. "
              "Share of answers that flip where the circuit says they should / where it says they should not\n")
        st = r["steer"]
        ls = sorted({int(k.split("|")[1]) for k in st}); scs = sorted({k.split("|")[2] for k in st}, key=float)
        rows = []
        for nm in names:
            for sc in scs:
                if f"{nm}|{ls[0]}|{sc}" not in st:
                    continue
                row = [names[nm], f"×{float(sc):g}"]
                for l in ls:
                    e = st.get(f"{nm}|{l}|{sc}", {})
                    row.append(" / ".join(f"{e[c]['flip_rate']:.2f} (n={e[c]['n']})" if c in e else "–" for c in ("flip", "same")))
                rows.append(row)
        table(["direction", "size"] + [f"layer {l}" for l in ls], rows)
    if "held" in r:
        print("Held edit: at every layer from the starting layer to the last and every answer token, the coordinate along that "
              "layer's direction is moved by the gap between the class means. Same two numbers"
              + (f". Control: the same edit with a step of zero changes no logit difference by more than {r['zero_max_change']:.3f}"
                 if "zero_max_change" in r else "") + "\n")
        hd = r["held"]
        l0s = sorted({int(k.split("|")[1]) for k in hd})
        rows = []
        for nm in names:
            if f"{nm}|{l0s[0]}" not in hd:
                continue
            row = [names[nm]]
            for l0 in l0s:
                e = hd.get(f"{nm}|{l0}", {})
                row.append(" / ".join(f"{e[c]['flip_rate']:.2f} (n={e[c]['n']})" if c in e else "–" for c in ("flip", "same")))
            rows.append(row)
        table(["direction"] + [f"from layer {l}" for l in l0s], rows)
    if "attn" in r:
        A = np.array(r["attn"]["mean"])  # [layers, answer tokens, groups]
        g = r["attn"]["groups"]
        lab = {"val_c": "value token of input c", "val_ab": "value tokens of inputs a and b", "in_other": "other tokens of the input lines",
               "mid_line": "middle gate's line", "out_line": "last gate's line", "ans": "answer line", "prefix": "instruction and examples"}
        sh = [l for l in range(A.shape[0]) if l % 4 == 0 or l == A.shape[0] - 1]
        print("Attention from the last prompt token, mean over heads, by layer\n")
        table(["attends to"] + [f"L{l}" for l in sh], [[lab[x]] + [f2(A[l, -1, gi]) for l in sh] for gi, x in enumerate(g)])


def lm_ans_cells(name="lm_ans_coder3b_andor.json", layer=26, scale="1.0", l0=0):
    """The push along the middle gate's direction, by cell of the last gate's truth table."""
    if not have(name):
        return
    r = load(name)
    if "steer" not in r or "held" not in r:
        return
    test = {t["i"]: t for t in r["held_test"]}
    print(f"### Pretrained LM: the push along the middle gate's direction, by cell of the last gate ({name})\n")

    def by_cell(rec):
        rows = {}
        for case in ("flip", "same"):
            for (i, fl, dld, *_rest) in rec.get(case, {}).get("per", []):
                t = test[i]
                rows.setdefault((t["form"].split(">")[1], t["val"]["mid"], t["val"]["c"]), []).append((fl, dld, t["ld"], case))
        return rows
    A = by_cell(r["steer"][f"mid|{layer}|{scale}"]); H = by_cell(r["held"][f"mid|{l0}"])
    rows = []
    for k in sorted(A):
        g2, m, c = k
        a_, h_ = A[k], H.get(k, [])
        rows.append([g2, m, c, len(a_), f"{np.mean([x[2] for x in a_]):+.2f}", "changes" if a_[0][3] == "flip" else "stays",
                     f"{np.mean([x[1] for x in a_]):+.2f}", f2(float(np.mean([x[0] for x in a_]))),
                     f"{np.mean([x[1] for x in h_]):+.2f}" if h_ else "–", f2(float(np.mean([x[0] for x in h_]))) if h_ else "–"])
    table(["last gate", "middle gate's value", "c", "test prompts", "mean logit difference, unedited", "pushing the middle gate to its other value: the answer",
           f"one layer ({layer}): shift in the pushed direction", "answers that flip",
           f"held from layer {l0}: shift in the pushed direction", "answers that flip"], rows)
    _geom_tables(name.replace(".json", "_geom.json"))
    if have("lm_ans_phi4mini_andor_geom.json"):
        g2 = load("lm_ans_phi4mini_andor_geom.json")
        print(f"Second model (Phi-4-mini-instruct, {len(g2['geom']['cos|mid|c'])} layers), same depth-2 AND/OR circuits "
              f"({g2['args']['n']} distinct prompts, accuracy {g2['accuracy']:.2f}; by form: "
              + ", ".join(f"{k.split('>')[0]} inside {k.split('>')[1]} {v:.2f}" for k, v in g2["acc_by_form"].items()) + ")\n")
        _geom_tables("lm_ans_phi4mini_andor_geom.json")


def lm_depth2(names=("lm_depth2_coder3b.json", "lm_depth2_coder3b_shots8.json", "lm_depth2_phi4mini.json")):
    """Two-level circuits of AND and OR, all 192 prompts: the logit difference and the states as functions of the three inputs."""
    sub = ("a", "b", "c", "ab", "ac", "bc", "abc")
    posname = {"mid_arg2": "middle gate's line, second operand", "mid_nl": "middle gate's line, newline",
               "mid_use": "last gate line, the token that names the middle gate", "c_use": "last gate line, the token that names c",
               "out_nl": "last gate line, newline", "ans": "last prompt token"}
    for name in names:
        if not have(name):
            continue
        r = load(name)
        NL = r["n_layers"]
        show = [l for l in range(NL) if l in (4, 8, 12, 16, 20, 24, 28, 32) or l == NL - 1]
        seed = r["args"].get("shot_seed", 7)
        print(f"### Pretrained LM: two-level circuits out = G2(mid, c), mid = G1(a, b), every prompt, unedited ({name}; "
              f"{r['n']} prompts; solved examples drawn with seed {seed})\n")
        print(f"accuracy (a tie counts one half): {f2(r['accuracy'])}; by form: " +
              ", ".join(f"{k} {f2(v)}" for k, v in r["acc_by_form"].items()) + f"; prompts with a logit difference of exactly 0: "
              f"{r['n_ties']}; mean |logit difference| {f2(r['mean_abs_ld'])}\n")
        print("Mean logit difference by cell (value of the middle gate, value of c), with the share of prompts answered correctly\n")
        rows = []
        for f in r["forms"]:
            c = r["cells"]
            v = [c[f"{f}|{m}{cc}"] for m in (0, 1) for cc in (0, 1)]
            rows.append([f, f.split(">")[1]] + [f"{x['ld']:+.2f} (n={x['n']}, answer {x['answer']}, right {f2(x['right'])})" for x in v]
                        + [f"{v[3]['ld'] - v[2]['ld'] - v[1]['ld'] + v[0]['ld']:+.2f}"])
        table(["form (middle gate > last gate)", "last gate", "mid=0, c=0", "mid=0, c=1", "mid=1, c=0", "mid=1, c=1",
               "interaction: (1,1) - (1,0) - (0,1) + (0,0)"], rows)
        print("Mean logit difference by the three inputs in their roles (a, b: operands of the middle gate; c: the other operand of "
              "the last gate); the circuit's answer in brackets\n")
        rows = []
        for f in r["forms"]:
            c = r["cells"]
            rows.append([f] + [f"{c[f'{f}|abc={a}{b}{cc}']['ld']:+.2f} ({c[f'{f}|abc={a}{b}{cc}']['answer']}; right "
                               f"{f2(c[f'{f}|abc={a}{b}{cc}']['right'])})" for a in (0, 1) for b in (0, 1) for cc in (0, 1)])
        table(["form"] + [f"a={a}, b={b}, c={cc}" for a in (0, 1) for b in (0, 1) for cc in (0, 1)], rows)
        print("The logit difference as an exact sum of one term per non-empty subset of the three inputs (the coefficient is "
              "multiplied by -1 for every input of the subset that is 1, so a negative coefficient of a single input means that "
              "the input being 1 raises the logit difference). Mean and standard deviation of each coefficient over the 12 groups "
              "of a form (a group: the lines of a and b in their order, and the slot of the middle gate in the last gate line), "
              "the same coefficient for the circuit's own answer, and the shares of the variance\n")
        rows = []
        for f in r["forms"]:
            d = r["ld"][f]
            rows.append([f, "model: coefficient"] + [f"{d['mean_term'][k]:+.2f} ± {d['sd_term'][k]:.2f}" for k in sub])
            rows.append([f, "circuit's answer: coefficient"] + [f"{d['circuit_term'][k]:+.3f}" for k in sub])
            rows.append([f, "model: share of variance"] + [f2(d["share_pooled"][k]) for k in sub])
            rows.append([f, "circuit's answer: share of variance"] + [f"{d['circuit_share'][k]:.3f}" for k in sub])
        table(["form", ""] + list(sub), rows)
        rows = [[f, f2(r["ld"][f]["share_single"]), f2(sum(r["ld"][f]["circuit_share"][k] for k in ("a", "b", "c"))),
                 f"{r['ld'][f]['cos_with_circuit']:+.2f}", f2(r["ld"][f]["share_explained_by_answer"])] for f in r["forms"]]
        table(["form", "model: share of variance in the three single inputs", "circuit's answer: the same",
               "cosine between the model's seven coefficients and the circuit's (mean over groups)",
               "share of a group's variance that a multiple of the circuit's answer explains (mean over groups)"], rows)
        gsl = r.get("ld_gate_specific")
        if gsl:
            print("The part of the pair term of a and b that depends on the gate words: its coefficient with AND as the middle gate "
                  "minus its coefficient with OR on the same lines (mean over the 12 pairs of groups), next to the single-input "
                  "coefficients summed over the two forms (with the sign reversed, so that all are positive for the circuit).\n")
            rows = [[k, f"{g['D']:+.3f}" + (f" ± {g['D_sd']:.2f}" if k == "model" else ""), f"{g['S_a']:+.3f}", f"{g['S_b']:+.3f}", f"{g['S_c']:+.3f}",
                     f2(g["D_over_S_a"]), f2(g["D_over_S_b"]), f2(g["D_over_S_c"])] for k, g in gsl.items()]
            table(["", "gate-word part of the pair term", "a's terms", "b's terms", "c's terms", "pair part over a's", "over b's", "over c's"], rows)
            gm = gsl["model"]
            if "D_n_pos" in gm:
                npair = gm["n_pairs"]
                print(f"Over the {npair} pairs of groups, the gate-word part of the model's pair term is positive (the circuit's sign) in "
                      f"{gm['D_n_pos']}; its mean over its standard error, with the {npair} pairs of groups taken as independent, is "
                      f"{gm['D'] / (gm['D_sd'] * np.sqrt(npair / (npair - 1)) / np.sqrt(npair)):.1f}. "
                      f"The mean term moves the way the circuit's does in {gm['mean_move_n_pos']} of the {npair} pairs.\n")
            # The 12 pairs of groups are not 12 independent cases (referee E, finding 2): they are 3 pairs of input lines x 2
            # orders of the two lines x 2 slots of the middle gate, and most of their variance lies between the pairs of lines.
            lg_ = r["ld_groups"]
            mv, mm_ = {}, {}
            for k in lg_:
                q = "OR|AND|" + k.split("|", 2)[2]
                if k.startswith("AND|OR|") and q in lg_:
                    _, _, la, lb, slot = k.split("|")
                    mv[(int(la), int(lb), int(slot))] = lg_[k]["terms"]["ab"] - lg_[q]["terms"]["ab"]
                    mm_[(int(la), int(lb), int(slot))] = lg_[k]["mean_ld"] - lg_[q]["mean_ld"]
            if len(mv) == 12:
                up = sorted({tuple(sorted(k[:2])) for k in mv})
                rows, means, mmeans = [], [], []
                for u in up:
                    vals = [mv[(a_, b_, s_)] for (a_, b_) in (u, u[::-1]) for s_ in (0, 1)]
                    means.append(float(np.mean(vals)))
                    mmeans.append(float(np.mean([mm_[(a_, b_, s_)] for (a_, b_) in (u, u[::-1]) for s_ in (0, 1)])))
                    rows.append([f"var{u[0] + 1} and var{u[1] + 1}"] + [f"{v:+.3f}" for v in vals] + [f"{means[-1]:+.3f}", f"{mmeans[-1]:+.2f}"])
                allv, means = np.array(list(mv.values())), np.array(means)
                between = 4 * ((means - allv.mean()) ** 2).sum() / ((allv - allv.mean()) ** 2).sum()
                se3 = means.std(ddof=1) / np.sqrt(len(means))
                print("The gate-word part of the pair term by pair of groups. The 12 pairs of groups are 3 pairs of input lines x 2 "
                      "orders of the two lines x 2 slots of the middle gate in the last gate's line. Last column: the move of the "
                      "mean term for the same pair of lines.\n")
                table(["the middle gate reads", "lines in this order, slot 0", "slot 1", "in the other order, slot 0", "slot 1",
                       "mean of the four", "move of the mean term"], rows)
                print(f"Of the variance of the 12 values, {between:.2f} lies between the three pairs of input lines. With the three pairs "
                      f"of lines as the units the mean is {allv.mean():+.3f} ± {se3:.3f} (standard error, 2 degrees of freedom), "
                      f"{abs(allv.mean()) / se3:.1f} standard errors from zero; the part has the circuit's sign in "
                      f"{int((means > 0).sum())} of the 3 pairs of lines, and the mean term moves the circuit's way in "
                      f"{int((np.array(mmeans) > 0).sum())} of the 3.\n")
            # the mean term: the logit difference averaged over the 8 assignments of a group.  For a count and a threshold
            # it is where the threshold sits; the circuit's answer has 5/8 with OR as the last gate and 3/8 with AND
            lg = r["ld_groups"]
            pr = [(k, "OR|AND|" + k.split("|", 2)[2]) for k in lg if k.startswith("AND|OR|")]
            if pr and all(q in lg for _, q in pr):
                m1 = np.array([lg[p_]["mean_ld"] for p_, _ in pr]); m2 = np.array([lg[q]["mean_ld"] for _, q in pr])
                dm = m1 - m2
                print("The mean term (the logit difference averaged over the 8 assignments of a group; mean and standard deviation "
                      "over the 12 groups of a form), and how far the gate words move it between two groups on the same lines, "
                      "next to the summed single-input terms of a.\n")
                table(["", "mean term, AND>OR", "mean term, OR>AND", "move of the mean term", "move over a's terms"],
                      [["model", f"{m1.mean():+.2f} ± {m1.std(ddof=1):.2f}", f"{m2.mean():+.2f} ± {m2.std(ddof=1):.2f}",
                        f"{dm.mean():+.2f} ± {dm.std(ddof=1):.2f}", f2(dm.mean() / gsl["model"]["S_a"])],
                       ["circuit", "+0.625", "+0.375", "+0.250", f2(0.25 / gsl["circuit"]["S_a"])]])
                # where the mean term has to lie for the three single-input terms alone to put every cell on the right
                # side.  a + b + w c is a threshold function for both forms for every w > 1 (referee D, finding 1): the
                # window for the threshold has the width w - 1 in units of the weight of a, so it is narrow when the
                # weights are close
                truth = {"AND>OR": lambda a, b, c: int((a and b) or c), "OR>AND": lambda a, b, c: int((a or b) and c)}
                rows = []
                for f, mm in (("AND>OR", m1.mean()), ("OR>AND", m2.mean())):
                    w = {k: -r["ld"][f]["mean_term"][k] for k in "abc"}
                    s = {(a, b, c): w["a"] * (2 * a - 1) + w["b"] * (2 * b - 1) + w["c"] * (2 * c - 1)
                         for a in (0, 1) for b in (0, 1) for c in (0, 1)}
                    lo = max(-v for k, v in s.items() if truth[f](*k) == 1)
                    hi = min(-v for k, v in s.items() if truth[f](*k) == 0)
                    out = 0.0 if lo < mm < hi else (lo - mm if mm <= lo else mm - hi)
                    wrong = [f"({a}, {b}, {c})" for (a, b, c), v in s.items() if (mm + v > 0) != (truth[f](a, b, c) == 1)]
                    rows.append([f, f"{w['c'] / w['a']:.2f}, {w['c'] / w['b']:.2f}", f"{lo:+.2f} to {hi:+.2f}", f2(hi - lo), f"{mm:+.2f}",
                                 "inside" if out == 0 else f"outside by {out:.2f}", ", ".join(wrong) if wrong else "none"])
                print("A weighted count as a threshold. a + b + w·c with one threshold gives the answer of either form for every "
                      "w above 1; the window in which the threshold may lie has the width w − 1 in units of the weight of a. "
                      "With the model's mean single-input coefficients as the weights: the window in which the mean term has to lie "
                      "for the three single-input terms alone to put all eight cells on the right side of zero, the model's mean "
                      "term, and the cells that the single-input terms with that mean term put on the wrong side.\n")
                table(["form", "weight of c over the weight of a, of b", "window for the mean term", "its width", "model's mean term",
                       "", "cells on the wrong side"], rows)
        rows = []
        for k, g in r["ld_groups"].items():
            g1, g2, la, lb, slot = k.split("|")
            lc = 3 - int(la) - int(lb)
            gl = f"{g2}, var4, var{lc + 1}" if slot == "0" else f"{g2}, var{lc + 1}, var4"
            rows.append([f"{g1}, var{int(la) + 1}, var{int(lb) + 1}", gl, f2(g["accuracy"]), f"{g['mean_ld']:+.2f}"]
                        + [f"{g['terms'][s]:+.2f}" for s in sub] + [f"{g['cos_with_circuit']:+.2f}"])
        print("The same by group: accuracy on the 8 prompts, mean logit difference, the seven coefficients, and their cosine with "
              "the circuit's\n")
        table(["middle gate's line", "last gate's line", "accuracy", "mean"] + list(sub) + ["cosine with the circuit"], rows)
        print("The states. For each token, the share of the variance over the 8 assignments in each subset of the inputs (mean over "
              "the groups of a form); then the pair term of the middle gate's operands: its length over the length of a's own "
              "term; the projection of a's term and of b's term on it, in units of its own length and with the sign set so that "
              "+1 is what a stored value of the middle gate would give for that gate word (the raw projection is the negative of "
              "this for AND, so equal raw projections under AND and OR show as opposite signs here); its cosine between two groups "
              "with different pairs of input lines, with the same pair, and between AND and OR on the same lines (a stored gate "
              "value alone gives -1 there, but a pair feature that ignores the gate word hides it). The last rows remove "
              "everything that ignores the gate word: the ab term with AND as the middle gate minus the ab term with OR on the "
              "same lines (D). If a token holds the middle gate's value on some direction, and if what the inputs contribute "
              "themselves is orthogonal to D, and if nothing else in the pair term depends on the gate word, the own terms of a "
              "and of b, summed over the two gate words, have the component 1 along D in units of its length, and c's own term "
              "has 0; a token that holds the circuit's answer under the same conditions gives 1, 1 and 3. Without those "
              "conditions the components can take any value (referee C, finding 1), so the rows after them give what does not "
              "need the conditions: the same components as a ratio of sums over the pairs of groups; the same difference "
              "taken for the pair terms ac and bc, which a stored value of the middle gate does not have (its length over "
              "D's, and the components with it in D's place); and whether D is one direction (its cosine between two pairs "
              "of groups on different input lines, and on the same two lines in the other order). Before the last gate's "
              "line the two orders of the last gate's operands give the same prompt so far, and the 12 pairs of groups are 6 "
              "distinct ones.\n")
        for pos in r["positions"]:
            o = r["act"][pos]
            rows = []
            for f in r["forms"]:
                g1 = f.split(">")[0]
                for k in sub:
                    rows.append([f, f"share: {k}"] + [f2(o["share"][f][k][l]) for l in show])
                rows.append([f, "length of the ab term over the a term"] + [f2(o["ab_over_a"][f][l]) for l in show])
                rows.append([f, f"a's term along the ab term (+1: stored value of {g1})"] + [f"{o['gate_like_a'][f][l]:+.2f}" for l in show])
                rows.append([f, f"b's term along the ab term (+1: stored value of {g1})"] + [f"{o['gate_like_b'][f][l]:+.2f}" for l in show])
                rows.append([f, "ab term: cosine, groups with different pairs of lines"] + [f"{o['cos'][f]['ab_other_pair'][l]:+.2f}" for l in show])
                rows.append([f, "ab term: cosine, same pair of lines (order or slot differs)"] + [f"{o['cos'][f]['ab_same_pair'][l]:+.2f}" for l in show])
                rows.append([f, "ab term against c's own term, same group (cosine)"] + [f"{o['cos'][f]['ab_vs_c'][l]:+.2f}" for l in show])
            rows.append(["both", "ab term: cosine between AND and OR as middle gate, same lines"] + [f"{o['ab_and_vs_or_same_lines'][l]:+.2f}" for l in show])
            gsp = o.get("gate_specific")
            if gsp:
                rows.append(["both", "gate-word part of the ab term (AND minus OR, same lines): length over a's own term summed over the two gate words"]
                            + [f2(gsp["len_over_a"][l]) for l in show])
                rows.append(["both", "gate-word part: length over the ab term"] + [f2(gsp["len_over_ab"][l]) for l in show])
                for r_ in "abc":
                    rows.append(["both", f"{r_}'s own term along D, in units of D's length: mean over the pairs of groups"]
                                + [f"{gsp['proj_' + r_][l]:+.2f}" for l in show])
                if "proj_a_sum" in gsp:
                    for r_ in "abc":
                        rows.append(["both", f"{r_}'s own term along D: ratio of sums over the pairs of groups"]
                                    + [f"{gsp['proj_' + r_ + '_sum'][l]:+.2f}" for l in show])
                    for t in ("ac", "bc"):
                        rows.append(["both", f"gate-word part of the {t} term: mean length over the mean length of D"]
                                    + [f2(gsp["len_D" + t][l] / gsp["len_D"][l]) for l in show])
                    for t in ("ac", "bc"):
                        for r_ in "abc":
                            rows.append(["both", f"{r_}'s own term along the gate-word part of the {t} term: ratio of sums"]
                                        + [f"{gsp[f'sub_{t}_proj_{r_}_sum'][l]:+.2f}" for l in show])
                    rows.append(["both", "D: cosine between two pairs of groups on different input lines"]
                                + [f"{gsp['cos_D_other_lines'][l]:+.2f}" for l in show])
                    rows.append(["both", "D: cosine between two pairs of groups on the same two lines in the other order"]
                                + [f"{gsp['cos_D_same_lines_other_order'][l]:+.2f}" for l in show])
                    rows.append(["both", "number of distinct D among the 12 pairs of groups"] + [str(gsp["n_distinct"][l]) for l in show])
            print(f"Token: {posname[pos]}\n")
            table(["form", "quantity"] + [f"L{l}" for l in show], rows)
        rows = []
        for lo, hi in ((8, 16), (24, NL - 1)):
            cs = [r["act"][pos]["ab_and_vs_or_same_lines"][l] for pos in ("mid_nl", "mid_use", "ans") for l in range(lo, hi + 1)]
            ln = [r["act"][pos]["gate_specific"]["len_over_ab"][l] for pos in ("mid_nl", "mid_use", "ans") for l in range(lo, hi + 1)
                  if r["act"][pos].get("gate_specific")]
            rows.append([f"{lo} to {hi}", f"{min(cs):+.2f} to {max(cs):+.2f}", f"{min(ln):.2f} to {max(ln):.2f}" if ln else "–"])
        print("The pair term with AND and with OR as the middle gate on the same lines, over every layer of a range and the three "
              "tokens (end of the middle gate's line, the token that names the middle gate, last prompt token): range of the cosine "
              "between the two terms, and of the length of the gate-word part over the length of the term.\n")
        table(["layers", "cosine between the AND and the OR version", "gate-word part: length over the ab term"], rows)
        print("Single-input terms compared between two groups whose middle gate lines differ (cosine): the same input line in the "
              "same role, as a against as b, and as an operand of the middle gate against as c; another input line in the same "
              "role, and across roles.\n")
        rl = {"same_line_same_role": "same input line, same role", "same_line_a_vs_b": "same input line, a against b",
              "same_line_ab_vs_c": "same input line, operand of the middle gate against c",
              "other_line_same_role_ab": "another input line, same role (a or b)", "other_line_a_vs_b": "another input line, a against b",
              "other_line_c_vs_c": "another input line, c against c", "other_line_ab_vs_c": "another input line, operand of the middle gate against c"}
        for pos in ("mid_nl", "mid_use", "ans"):
            o = r["act"][pos]
            rows = [[f, rl[k]] + [f2(o["roles"][f][k][l]) if o["roles"][f][k][l] == o["roles"][f][k][l] else "–" for l in show]
                    for f in r["forms"] for k in rl]
            print(f"Token: {posname[pos]}\n")
            table(["form", "terms compared"] + [f"L{l}" for l in show], rows)


def lm_threads(a="lm_window_coder3b_allcells.json", b="lm_terms_coder3b_allcells_threads3.json"):
    """The same prompts through the same model with two and with three threads: unedited logit differences of the
    test prompts that both runs chose.  (The three-thread file is a run of the partial swaps that was stopped and
    made again with two threads; only its unedited logit differences are used.)"""
    if not (have(a) and have(b)):
        return
    A, B = load(a), load(b)
    da = {t["i"]: t for t in A["test"]}; db = {t["i"]: t for t in B["test"]}
    both = [i for i in da if i in db]
    d = np.array([da[i]["ld"] - db[i]["ld"] for i in both])
    print(f"### Pretrained LM: the number of threads and the 16-bit logit grid ({a}, {A['args']['threads']} threads; {b}, {B['args']['threads']} threads)\n")
    table(["test prompts, first run", "second run", "in both", "of those: logit difference not equal", "differs by one grid step (0.125)",
           "by two (0.25)", "by more", "sign differs"],
          [[len(da), len(db), len(both), int((d != 0).sum()), int((np.abs(d) == 0.125).sum()), int((np.abs(d) == 0.25).sum()),
            int((np.abs(d) > 0.25).sum()), int(sum(1 for i in both if da[i]["ld"] * db[i]["ld"] < 0))]])
    print("A test prompt is one the unedited model answers correctly with a logit difference that is not zero; for AND and OR 64 "
          "of them are drawn at random, so a prompt that moves onto or off a tie changes the whole draw.\n")


def lm_run_threads():
    """The number of threads that every language-model result file records in its arguments."""
    import glob
    by = {}
    for f in sorted(glob.glob(os.path.join(R, "lm_*.json"))):
        try:
            d = json.load(open(f))
        except Exception:
            continue
        a = d.get("args") if isinstance(d, dict) else None
        t = a.get("threads") if isinstance(a, dict) else None
        by.setdefault("not recorded (no model is run, or the screen)" if t is None else str(t), []).append(os.path.basename(f)[:-5])
    if not by:
        return
    print("### Pretrained LM: the number of threads recorded in each result file\n")
    table(["threads", "files", "result files (results/NAME.json)"], [[k, len(v), ", ".join(v)] for k, v in sorted(by.items())])


def _geom_tables(gname):
    if not have(gname):
        return
    gj = load(gname)
    ge = gj["geom"]
    L = len(ge["cos|mid|c"])
    post = not gj.get("last_layer_before_final_norm")   # files made before lm.py cached the last block's output itself
    print("Cosine between class-mean directions at the last prompt token, every fourth layer. The variables are roles (each "
          "is an average over the input lines that play it), so a cosine near 1 says the role does not matter and leaves open "
          "whether named variables share a direction"
          + (f". Layer {L - 1} is left out: this file stores it after the model's final norm" if post else "") + "\n")
    sh = [l for l in range(L) if (l % 4 == 0 or l == L - 1) and not (post and l == L - 1)]
    lab = {"cos|mid|c": "middle gate and input c", "cos|mid|out": "middle gate and the answer", "cos|c|out": "input c and the answer",
           "cos|mid|a": "middle gate and input a", "cos|a|c": "input a and input c"}
    table(["directions"] + [f"L{l}" for l in sh], [[lab[k]] + [f"{ge[k][l]:+.2f}" for l in sh] for k in lab])
    print("Mean logit difference of the unedited model by cell, all prompts\n")
    rows = []
    for g2 in ("AND", "OR"):
        rows.append([g2] + [f"{ge['ld_by_cell'][f'{g2}|mid={m}|c={c}'][0]:+.2f} (n={ge['ld_by_cell'][f'{g2}|mid={m}|c={c}'][2]})"
                            if f"{g2}|mid={m}|c={c}" in ge["ld_by_cell"] else "–" for m in (0, 1) for c in (0, 1)])
    for row, g2 in zip(rows, ("AND", "OR")):
        m = {(a_, b_): ge["ld_by_cell"][f"{g2}|mid={a_}|c={b_}"][0] for a_ in (0, 1) for b_ in (0, 1)}
        row += [f"{np.mean(list(m.values())):+.2f}", f"{m[(1, 1)] - m[(1, 0)] - m[(0, 1)] + m[(0, 0)]:+.2f}"]
    table(["last gate", "mid=0, c=0", "mid=0, c=1", "mid=1, c=0", "mid=1, c=1", "mean of the four cells",
           "interaction: (1,1) - (1,0) - (0,1) + (0,0)"], rows)


EDIT_LABELS = {"x": "first operand (class means over all lines)", "y": "second operand",
               "xline": "first operand, from other gate lines that use the same input line",
               "xother": "the two input lines the prompt does not use, as operands of other gate lines",
               "u": "an unused input, by its own class gap", "out": "the answer",
               "rand": "random direction, first operand's step", "zero": "first operand's direction, step zero",
               "xo": "first operand minus unused input", "cell": "own truth-table cell to the cell with the first operand flipped"}


def lm_operands(names=("lm_operands_coder3b_allcells.json", "lm_operands_coder3b_asym.json", "lm_operands_coder3b_asym_shots11.json",
                       "lm_operands_phi4mini_allcells.json")):
    """Edits at the answer tokens of one-gate circuits: one coordinate moved by the gap between the class means."""
    for name in names:
        if not have(name):
            continue
        r = load(name)
        if not r.get("held"):
            continue
        a = r["args"]
        gates = list(r["acc_by_gate"])
        ntest = {g: sum(t["g"] == g for t in r["test"]) for g in gates}
        print(f"### Pretrained LM: edits at the answer tokens, one-gate circuits ({name}; {r['n']} distinct prompts; test prompts, "
              f"answered correctly with a nonzero logit difference: " + ", ".join(f"{g} {ntest[g]}" for g in gates if ntest[g]) + ")\n")
        print("accuracy by gate type (a tie counts one half): " + ", ".join(f"{g} {v:.2f}" for g, v in r["acc_by_gate"].items())
              + f"; ties {r.get('n_ties', 'not counted')}; mean |logit difference|: "
              + ", ".join(f"{g} {v:.2f}" for g, v in r["mean_abs_ld"].items()) + "\n")
        if "zero_max_change" in r:
            base = np.array([t["ld"] for t in r["test"]])
            cnt = []
            for k, v in r.get("held_ld", {}).items():
                if k.startswith("zero|"):
                    d = np.array(v) - base
                    cnt.append(f"held from layer {k.split('|')[1]} it changes {int((d != 0).sum())} of the {len(d)} logit differences "
                               f"and the sign of {int(((np.array(v) > 0) != (base > 0)).sum())}")
            print(f"Control: the held edit with a step of zero changes no logit difference by more than {r['zero_max_change']:.3f}"
                  + ("; " + "; ".join(cnt) if cnt else "") + "\n")
        # by truth-table cell: the answer of a cell fixes the way a flip goes, so this separates a push towards one
        # answer (which flips cells of one answer only) from an edit that moves the operand (which flips both ways)
        cell_ans = {"AND": {"00": 0, "01": 0, "10": 0, "11": 1}, "OR": {"00": 0, "01": 1, "10": 1, "11": 1},
                    "XOR": {"00": 0, "01": 1, "10": 1, "11": 0}, "GT": {"00": 0, "01": 0, "10": 1, "11": 0},
                    "LT": {"00": 0, "01": 1, "10": 0, "11": 0}}
        for sect, title in (("held", "Held from a starting layer to the last layer"), ("add", "Added at one layer")):
            if not r.get(sect):
                continue
            for g in gates:
                if not ntest[g]:
                    continue
                print(f"{title}, {g}: share of answers that change, by cell (x, y) of the test prompt (number of prompts). "
                      f"The edit pushes the direction's variable to its other value; for each cell the header says what the "
                      f"circuit's answer does when the first operand (x), the second (y) or the answer itself is the variable\n")
                rows = []
                for k, v in r[sect].items():
                    nm, where, sc = k.split("|")
                    if nm == "zero":
                        continue
                    var = "x" if nm in ("rand", "xo", "cell", "xline", "xother") else nm
                    cells = {}
                    for case in ("flip", "same"):
                        e = v.get(f"{g}|{case}")
                        if e:
                            for c in ("00", "01", "10", "11"):
                                if f"cell={c}" in e:
                                    cells[c] = (e[f"cell={c}"], case)
                    tot = [v.get(f"{g}|{case}") for case in ("flip", "same")]
                    row = [EDIT_LABELS[nm], (f"from layer {where}" if sect == "held" else f"layer {where}") + (f", ×{float(sc):g}" if float(sc) != 1 else "")]
                    row += [f"{tot[0]['flip_rate']:.2f} ({tot[0]['n']})" if tot[0] else "–", f"{tot[1]['flip_rate']:.2f} ({tot[1]['n']})" if tot[1] else "–"]
                    for c in ("00", "01", "10", "11"):
                        if c in cells:
                            (fr, n_, sh), case = cells[c]
                            row.append(f"{fr:.2f} ({n_}; {'should change' if case == 'flip' else 'should stay'}; shift {sh:+.2f})")
                        else:
                            row.append("–")
                    rows.append(row)
                table(["direction", "edit", "all cells where the answer should change", "all cells where it should stay"]
                      + [f"cell x={c[0]}, y={c[1]} (answer {cell_ans[g][c]})" for c in ("00", "01", "10", "11")], rows)
        if r.get("cos"):
            Ls = [l for l in (8, 16, 20, 24, 26, 28, 32) if l < len(next(iter(r["cos"].values())))]
            print("Cosine between the directions used for the edits, at the last prompt token (mean over test prompts)\n")
            rows = []
            pl = {"x|y": "first and second operand (class means over all lines)", "x|u": "first operand and unused input",
                  "x|out": "first operand and the answer", "xline|xother": "same line (other gate lines) and the other two lines",
                  "xline|x": "same line and the class means over all lines", "xother|u": "other two lines as operands, and the unused-input direction",
                  "xline|out": "same line and the answer", "xother|out": "other two lines and the answer"}
            for g in gates:
                for pq, ql in pl.items():
                    if f"{g}|{pq}" in r["cos"]:
                        rows.append([g, ql] + [f"{r['cos'][f'{g}|{pq}'][l][-1]:+.2f}" for l in Ls])
            table(["gate", "directions"] + [f"L{l}" for l in Ls], rows)
        if r.get("gap"):
            Ls = [l for l in (8, 16, 20, 24, 26, 28, 32, 35) if l < len(next(iter(r["gap"].values())))]
            print("Distance between the class means along each direction (the step of the edit), last prompt token\n")
            table(["direction"] + [f"L{l}" for l in Ls], [[EDIT_LABELS[nm]] + [f"{r['gap'][nm][l][-1]:.1f}" for l in Ls]
                                                           for nm in r["gap"] if nm != "zero"])


def lm_operands_cf(names=("lm_operands_coder3b_allcells.json", "lm_addonce_coder3b_allcells.json", "lm_operands_coder3b_asym.json",
                          "lm_operands_coder3b_asym_shots11.json", "lm_operands_phi4mini_allcells.json")):
    """Every one-gate circuit is in the run, so the prompt with the edited variable really flipped is there too.  The
    edit is compared with it prompt by prompt: what the unedited model does on the counterfactual prompt is the most
    an edit of that variable could be asked to reproduce."""
    for name in names:
        if not have(name):
            continue
        r = load(name)
        if not (r.get("held_ld") or r.get("add_ld")):
            continue
        allr = r["all"]
        if "gate_line" not in allr[0]:
            continue
        key = lambda t, x, y, un: (t["g"], tuple(t["gate_line"]), x, y, tuple(un))
        idx = {key(t, t["val"]["x"], t["val"]["y"], t["unused"]): i for i, t in enumerate(allr)}
        test = [allr[t["i"]] for t in r["test"]]   # the full records of the test prompts
        base = np.array([t["ld"] for t in test])

        def partner(t, var):
            x, y, un = t["val"]["x"], t["val"]["y"], list(t["unused"])
            if var == "x":
                x = 1 - x
            elif var == "y":
                y = 1 - y
            elif var == "u":
                un[0] = 1 - un[0]
            else:
                return None
            return idx[key(t, x, y, un)]
        TRUTH = {"AND": lambda x, y: x & y, "OR": lambda x, y: x | y, "XOR": lambda x, y: x ^ y,
                 "GT": lambda x, y: x & (1 - y), "LT": lambda x, y: (1 - x) & y}

        def should_change(t, var):
            x, y = t["val"]["x"], t["val"]["y"]
            f = TRUTH[t["g"]]
            return var in ("x", "y") and f(x, y) != (f(1 - x, y) if var == "x" else f(x, 1 - y))
        print(f"### Pretrained LM: the edit against the prompt with the variable really flipped ({name}; {len(test)} test prompts)\n")
        print("For each test prompt the run also holds the prompt in which the variable has its other value. 'real' is the unedited "
              "model on that prompt, 'edit' is the model on the test prompt with the coordinate moved. Shifts are changes of the "
              "logit difference from the unedited test prompt; 'answers that change' counts a logit difference of exactly 0 as one "
              "half. 'slope' is the least-squares slope of the edit's shift on the real shift over the prompts of the row, and "
              "'r' their correlation.\n")
        side = lambda v: int(v > 0) - int(v < 0)
        gates = [g for g in r["acc_by_gate"] if any(t["g"] == g for t in test)]
        for sect in ("held", "add"):
            lds = r.get(f"{sect}_ld") or {}
            rows = []
            for k, o in lds.items():
                nm, where, sc = k.split("|")
                if nm in ("zero", "out"):
                    continue
                var = "x" if nm in ("rand", "xo", "cell", "xline", "xother") else nm
                o = np.array(o)
                for g in gates:
                    for cell in ("all", "change", "stay", "00", "01", "10", "11"):
                        if cell in ("change", "stay"):
                            sel = [m for m, t in enumerate(test) if t["g"] == g and should_change(t, var) == (cell == "change")]
                        else:
                            sel = [m for m, t in enumerate(test) if t["g"] == g and (cell == "all" or f"{t['val']['x']}{t['val']['y']}" == cell)]
                        if not sel:
                            continue
                        cf = np.array([allr[partner(test[m], var)]["ld"] for m in sel])
                        b, e = base[sel], o[sel]
                        real_flip = np.mean([1.0 if side(c) == -side(x0) else 0.5 if c == 0 else 0.0 for c, x0 in zip(cf, b)])
                        edit_flip = np.mean([1.0 if side(c) == -side(x0) else 0.5 if c == 0 else 0.0 for c, x0 in zip(e, b)])
                        dr, de = cf - b, e - b
                        slope = float((dr * de).sum() / max((dr * dr).sum(), 1e-9))
                        corr = float(np.corrcoef(dr, de)[0, 1]) if len(sel) > 2 and dr.std() > 0 and de.std() > 0 else float("nan")
                        rows.append([EDIT_LABELS[nm], (f"from layer {where}" if sect == "held" else f"added at layer {where}"), g,
                                     {"all": "all cells", "change": "cells where the answer should change",
                                      "stay": "cells where it should stay"}.get(cell) or f"x={cell[0]}, y={cell[1]}", len(sel),
                                     f"{dr.mean():+.2f}", f"{de.mean():+.2f}", f2(float(real_flip)), f2(float(edit_flip)),
                                     f"{slope:+.2f}", "–" if np.isnan(corr) else f"{corr:+.2f}"])
            if rows:
                table(["direction", "edit", "gate", "cell of the test prompt", "prompts", "real: mean shift", "edit: mean shift",
                       "real: answers that change", "edit: answers that change", "slope", "r"], rows)


def lm_window(names=("lm_window_coder3b_allcells.json", "lm_terms_coder3b_allcells.json", "lm_terms35_coder3b_allcells.json",
                     "lm_terms_coder3b_asym.json", "lm_window_phi4mini_allcells.json")):
    label = {"self": "the answer tokens' own stored states put back after layer {} (control)",
             "term:x": "partial swap after layer {}: only the operand's own term reversed",
             "term:xy": "partial swap after layer {}: only the term of the operand pair reversed",
             "term:x+xy": "partial swap after layer {}: the operand's own term and the pair term reversed",
             "term:rest": "partial swap after layer {}: only the six terms that also contain an unused input reversed",
             "term:x+xy+rest": "partial swap after layer {}: all eight terms reversed (the swap)",
             "swap": "the answer tokens' states after layer {} taken from the really flipped prompt",
             "line": "one coordinate, the operand's own line (class means), held at layers {}",
             "spec": "one coordinate, the part of the own line's direction not shared with the other lines, held at layers {}",
             "xo": "one coordinate, first operand's class means minus an unused input's, held at layers {}",
             "probe": "one coordinate, a least-squares probe for the operand's own line, held at layers {}"}
    for name in names:
        if not have(name):
            continue
        r = load(name)
        gates = [g for g in r["args"]["gates"].split(",") if any(t["g"] == g for t in r["test"])]
        nt = len(r["test"])
        print(f"### Pretrained LM: from which layer on the answer tokens hold what the answer is built from ({name}; {r['n']} one-gate prompts, {nt} test prompts)\n")
        print("Each edit is made at the answer tokens of a test prompt and compared with the unedited model on the prompt in which the first "
              "operand is really flipped. 'slope': least-squares slope, through the origin, of the edit's change of the logit difference on the "
              "real change (1: the edit does what flipping the input does; 0: nothing). 'answers that change': a logit difference of "
              "exactly 0 counts one half; in brackets what the really flipped prompt does.\n")
        rows = []
        for k, e in r["edits"].items():
            nm, arg = k.split(" ")
            rows.append([label[nm].format(arg.replace("-", " to ")), f2(e["slope"])] + [f2(e[f"slope|{g}"]) for g in gates]
                        + [f"{e['flip']['edit']:.2f} ({e['flip']['real']:.2f}; {e['flip']['n']})",
                           f"{e['same']['edit']:.2f} ({e['same']['real']:.2f}; {e['same']['n']})", f"{e['max_abs_change']:.3f}"])
        table(["edit", "slope, all test prompts"] + [f"slope, {g}" for g in gates]
              + ["answers that change where the circuit says they should (real; prompts)", "where it says they should not (real; prompts)",
                 "largest change of a logit difference"], rows)
        base = np.array([t["ld"] for t in r["test"]])
        for k, e in r["edits"].items():
            if k.startswith("self ") and "ld" in e:
                d = np.array(e["ld"]) - base
                print(f"The control (own stored states put back after layer {k.split(' ')[1]}) changes {int((d != 0).sum())} of the {len(d)} "
                      f"logit differences and the sign of {int(((np.array(e['ld']) > 0) != (base > 0)).sum())}.\n")
        # the same by gate, from the stored logit differences (a logit difference of exactly 0 counts one half)
        def changed(e, sel):
            b = np.array([r["test"][m]["ld"] for m in sel]); a = np.array([e["ld"][m] for m in sel])
            return float(np.mean(np.where(a == 0, 0.5, (a > 0) != (b > 0)))) if len(sel) else float("nan")
        def changed_real(sel):
            b = np.array([r["test"][m]["ld"] for m in sel]); a = np.array([r["test"][m]["ld_flipped"] for m in sel])
            return float(np.mean(np.where(a == 0, 0.5, (a > 0) != (b > 0)))) if len(sel) else float("nan")
        sets = [(g, fl, [m for m, t in enumerate(r["test"]) if t["g"] == g and t["should_flip"] == fl]) for g in gates for fl in (True, False)]
        sets = [x for x in sets if x[2]]
        print("Answers that change, by gate: where the circuit's answer changes when the first operand is flipped, and where it stays.\n")
        rows = [["the prompt with the first operand really flipped"] + [f2(changed_real(sel)) for _, _, sel in sets]]
        for k, e in r["edits"].items():
            nm, arg = k.split(" ")
            rows.append([label[nm].format(arg.replace("-", " to "))] + [f2(changed(e, sel)) for _, _, sel in sets])
        rows.append(["(test prompts)"] + [str(len(sel)) for _, _, sel in sets])
        table(["edit"] + [f"{g}, {'changes' if fl else 'stays'}" for g, fl, _ in sets], rows)
        print("What the edit does to the last prompt token at later layers. 'state': projection of (edited − unedited) on (flipped − unedited), "
              "as a share of the latter's squared length, summed over test prompts. 'operand axis': the same along the class-mean direction "
              "of the first operand at that layer. 'probe': share of test prompts for which that layer's least-squares probe of the operand's "
              f"own line reads the other value (unedited, the probe reads the true value for {', '.join(f'L{l}: {v:.2f}' for l, v in r['probe_base'].items())} of the test prompts).\n")
        rl = [str(l) for l in r["read_layers"]]
        rows = []
        for k, e in r["edits"].items():
            nm, arg = k.split(" ")
            if not e["moved"]:
                continue
            for key, lab in (("moved", "state"), ("moved_x", "operand axis"), ("probe_flipped", "probe")):
                rows.append([label[nm].format(arg.replace("-", " to ")), lab] + [f2(e[key][l]) if l in e[key] else "–" for l in rl])
        table(["edit", "measure"] + [f"L{l}" for l in rl], rows)
        if "gap" in r:
            show = [l for l in (8, 16, 20, 24, 28, 32) if l < len(r["gap"]["line"])]
            print("Step of the one-coordinate edits at the last prompt token (activation units), and the cosine between the probe's direction and the own line's class-mean direction\n")
            rows = [[label[nm].split(",")[1].strip().replace(" held at layers {}", "")] + [f"{r['gap'][nm][l]:.2f}" for l in show] for nm in ("line", "spec", "xo", "probe")]
            rows.append(["cosine: probe direction and the own line's class-mean direction"] + [f"{r['cos_probe_line'][l]:+.2f}" for l in show])
            table(["direction"] + [f"L{l}" for l in show], rows)


def lm_likeforlike(op="lm_operands_coder3b_allcells.json", add="lm_addonce_coder3b_allcells.json",
                   wins=("lm_window_coder3b_allcells.json", "lm_terms_coder3b_allcells.json", "lm_terms35_coder3b_allcells.json")):
    """One-direction edits and swaps in parts in one table, every row scored the same way against the prompt with the
    first operand really flipped (referee C, finding 2): an edit made after one layer is set next to a swap made after
    the same layer, and an edit held to the last layer next to the swap in parts after the last layer, which is what
    holding a term to the end amounts to (the last answer token's last state is then set, and the output follows from it)."""
    if not have(op):
        return
    gates = ("AND", "OR", "XOR")
    TRUTH = {"AND": lambda x, y: x & y, "OR": lambda x, y: x | y, "XOR": lambda x, y: x ^ y}
    rows, ref = [], None

    def score(g, base, real, edit, should):
        sl = []
        for gg in gates:
            m = g == gg
            dr, de = real[m] - base[m], edit[m] - base[m]
            sl.append(float((dr * de).sum() / max((dr * dr).sum(), 1e-9)))
        ch = lambda a, sel: float(np.mean(np.where(a[sel] == 0, 0.5, (a[sel] > 0) != (base[sel] > 0)))) if sel.any() else float("nan")
        return [f2(v) for v in sl] + [f"{ch(edit, should):.2f} ({ch(real, should):.2f}; {int(should.sum())})",
                                      f"{ch(edit, ~should):.2f} ({ch(real, ~should):.2f}; {int((~should).sum())})"]

    def check(ids, base):
        nonlocal ref
        if ref is None:
            ref = (list(ids), np.array(base))
            return True
        return list(ids) == ref[0] and np.array_equal(np.array(base), ref[1])
    lab_dir = {"x": "one direction, the role (class means over all lines)", "xline": "one direction, the operand's own input line",
               "xother": "one direction, the two input lines the gate does not read", "rand": "a random direction, the role's step"}
    seen = set()
    for name in (add, op):
        if not have(name):
            continue
        r = load(name)
        allr = r["all"]
        key = lambda t, x, y, un: (t["g"], tuple(t["gate_line"]), x, y, tuple(un))
        idx = {key(t, t["val"]["x"], t["val"]["y"], t["unused"]): i for i, t in enumerate(allr)}
        test = [allr[t["i"]] for t in r["test"]]
        base = np.array([t["ld"] for t in test]); g = np.array([t["g"] for t in test])
        real = np.array([allr[idx[key(t, 1 - t["val"]["x"], t["val"]["y"], t["unused"])]]["ld"] for t in test])
        should = np.array([TRUTH[t["g"]](t["val"]["x"], t["val"]["y"]) != TRUTH[t["g"]](1 - t["val"]["x"], t["val"]["y"]) for t in test])
        same = check([t["i"] for t in r["test"]], base)
        for sect in ("add", "held"):
            for k, o in (r.get(sect + "_ld") or {}).items():
                nm, where, sc = k.split("|")
                if nm not in lab_dir or float(sc) != 1 or (sect, k) in seen:
                    continue
                seen.add((sect, k))
                when = f"added once after layer {where}" if sect == "add" else f"held from layer {where} to the last"
                rows.append((0 if sect == "add" else 2, int(where), list(lab_dir).index(nm),
                             [lab_dir[nm], when] + score(g, base, real, np.array(o), should) + ["yes" if same else "no"]))
    lab_term = {"term:x": "the operand's own term", "term:xy": "the term of the operand pair", "term:x+xy": "own term and pair term",
                "term:rest": "the six terms with an unused input", "swap": "the whole state (all eight terms)"}
    for name in wins:
        if not have(name):
            continue
        r = load(name)
        base = np.array([t["ld"] for t in r["test"]]); g = np.array([t["g"] for t in r["test"]])
        real = np.array([t["ld_flipped"] for t in r["test"]]); should = np.array([t["should_flip"] for t in r["test"]])
        same = check([t["i"] for t in r["test"]], base)
        for k, e in r["edits"].items():
            nm, arg = k.split(" ")
            if nm not in lab_term or ("swap", k) in seen:
                continue
            seen.add(("swap", k))
            last = int(arg) == r.get("n_layers", 36) - 1 or int(arg) == 35
            when = f"swapped after layer {arg}" + (" (the last: the same as held to the end)" if last else "")
            rows.append((1 if not last else 3, int(arg), list(lab_term).index(nm),
                         [lab_term[nm], when] + score(g, base, real, np.array(e["ld"]), should) + ["yes" if same else "no"]))
    if not rows:
        return
    rows.sort(key=lambda x: (x[0] // 2, x[1] if x[0] < 2 else 0, x[0], x[1], x[2]))
    print(f"### Pretrained LM: one-direction edits and swaps in parts, like for like ({op}, {add}, {', '.join(wins)})\n")
    print("Every row is an edit at the three answer tokens of the same test prompts, scored against the unedited model on the prompt "
          "with the first operand really flipped: the least-squares slope through the origin of the edit's change of the logit "
          "difference on the real change, by gate, and the answers that change where the circuit says they should and where it says "
          "they should not (a logit difference of exactly 0 counts one half; in brackets what the really flipped prompt does, and "
          "the number of prompts). First the edits made after one layer, with the later layers left to run; then the edits held "
          "to the last layer. Holding a part of the state to the end sets the last answer token's last state, so it is the swap "
          "of that part after the last layer. Last column: whether the file's test prompts and their unedited logit differences "
          "are those of the first file.\n")
    table(["what is changed", "when", "slope, AND", "slope, OR", "slope, XOR", "answers that change where they should (real; prompts)",
           "where they should not (real; prompts)", "same test prompts"], [x[3] for x in rows])


def lm_output_terms(names=("lm_operands_coder3b_allcells.json", "lm_operands_coder3b_asym.json", "lm_operands_coder3b_asym_shots11.json",
                           "lm_operands_phi4mini_allcells.json")):
    """The real change of the logit difference when an operand is flipped, taken apart exactly at the output.  The part
    that depends on the operand alone is the most that an edit can reproduce if its effect on the output does not depend
    on the other inputs; an edit that reproduces more has been combined with the other operand by the model."""
    import itertools
    for name in names:
        if not have(name):
            continue
        r = load(name)
        allr = r["all"]
        if "gate_line" not in allr[0] or not r.get("test"):
            continue
        test = [allr[t["i"]] for t in r["test"]]
        key = lambda t, x, y, un: (t["g"], tuple(t["gate_line"]), x, y, tuple(un))
        idx = {key(t, t["val"]["x"], t["val"]["y"], t["unused"]): i for i, t in enumerate(allr)}
        groups = {}
        for i, t in enumerate(allr):
            groups.setdefault((t["g"], tuple(t["gate_line"])), []).append(i)
        bits = lambda t: np.array([t["val"]["x"], t["val"]["y"]] + list(t["unused"]))
        nb = len(bits(allr[0]))
        if any(len(m) != 2 ** nb for m in groups.values()):
            continue
        coef = {}
        for k, mem in groups.items():
            B = np.array([bits(allr[m]) for m in mem]); L = np.array([allr[m]["ld"] for m in mem])
            coef[k] = {S: float(((-1.0) ** B[:, list(S)].sum(1) * L).mean())
                       for n_ in range(1, nb + 1) for S in itertools.combinations(range(nb), n_)}
        rows, worst = [], 0.0
        for g in [g for g in r["acc_by_gate"] if any(t["g"] == g for t in test)]:
            sel = [t for t in test if t["g"] == g]
            for var, pos in (("first operand", 0), ("second operand", 1)):
                real = np.array([allr[idx[key(t, 1 - t["val"]["x"] if pos == 0 else t["val"]["x"],
                                              1 - t["val"]["y"] if pos == 1 else t["val"]["y"], t["unused"])]]["ld"] - t["ld"] for t in sel])
                row = [g, var, len(sel)]
                for which in (("own",), ("pair",), ("own", "pair"), ("rest",), ("own", "pair", "rest")):
                    e = []
                    for t in sel:
                        c, b = coef[(t["g"], tuple(t["gate_line"]))], bits(t)
                        e.append(sum(-2.0 * (-1.0) ** b[list(S)].sum() * v for S, v in c.items() if pos in S and
                                     ("own" if S == (pos,) else "pair" if S == (0, 1) else "rest") in which))
                    e = np.array(e)
                    if len(which) == 3:
                        worst = max(worst, float(np.abs(e - real).max()))
                    else:
                        row.append(f2(float((real * e).sum() / max((real * real).sum(), 1e-9))))
                rows.append(row)
        print(f"### Pretrained LM: the real change of the logit difference, taken apart at the output ({name}; {len(test)} test prompts)\n")
        print("Over the 16 prompts of a gate line the unedited logit difference is an exact sum of 15 terms, and flipping an operand "
              "reverses the 8 that contain it. Each column is the least-squares slope through the origin of one part of that change "
              "on the whole change, over the test prompts: the operand's own term, the term of the operand pair, both, and the six "
              "terms that also contain an input the gate does not read. An edit whose effect on the output does not depend on the "
              "other inputs can reproduce at most the first column. (All eight terms together give the real change to within "
              f"{worst:.3f}.)\n")
        table(["gate", "flipped", "test prompts", "own term", "pair term", "own and pair", "terms with an unused input"], rows)


def depth2_real_flip(r):
    """The unedited effect of flipping `a` in a two-level prompt, from the per-prompt logit differences of an edit run.
    Every pair of prompts (a = 0 and a = 1, everything else equal) is taken once and the change is counted towards a = 1.
    pairs[(gate changes, last gate reads the middle gate)]: the changes.  sets[reads]: within the four prompts that share the
    group and the value of c, the change where flipping a changes the middle gate minus the change where it does not; that
    difference is the part of the real change that goes with the gate.  by_lines: the same differences by the pair of
    input lines the middle gate reads."""
    meta, ld = r["meta"], np.array(r["ld"], dtype=float)
    mid, opens = np.array(r["mid"]), np.array(r["opens"], dtype=bool)
    gk = lambda m: (m["g1"], m["g2"], m["a"], m["b"], m["slot"])
    look = {(gk(m), tuple(m["vals"])): i for i, m in enumerate(meta)}
    pairs = {(c, o): [] for c in (True, False) for o in (True, False)}
    cell = {}
    for i, m in enumerate(meta):
        if m["vals"][m["a"]] != 0:
            continue
        v2 = list(m["vals"]); v2[m["a"]] = 1
        j = look[(gk(m), tuple(v2))]
        assert opens[i] == opens[j]
        ch = bool(mid[i] != mid[j])
        pairs[(ch, bool(opens[i]))].append(ld[j] - ld[i])
        cell.setdefault((gk(m), m["vals"][m["c"]]), {})[ch] = (ld[j] - ld[i], bool(opens[i]), tuple(sorted((m["a"], m["b"]))))
    sets = {True: [], False: []}; by_lines, by_lines_open, by_group = {}, {}, {}
    for (g, _c), x in cell.items():
        d = x[True][0] - x[False][0]
        sets[x[True][1]].append(d)
        by_lines.setdefault(x[True][2], []).append(d)
        by_lines_open.setdefault((x[True][2], x[True][1]), []).append(d)
        # by_group[(pair of lines, word of the middle gate)][group] = {last gate reads the middle gate: difference}
        slot = by_group.setdefault((x[True][2], g[0]), {}).setdefault(g, {})
        assert x[True][1] not in slot
        slot[x[True][1]] = d
    return dict(pairs=pairs, sets=sets, by_lines=by_lines, by_lines_open=by_lines_open, by_group=by_group)


def lm_depth2_edit(names=("lm_depth2_edit_coder3b.json", "lm_depth2_edit_coder3b_shots8.json")):
    """Two-level circuits: the middle gate's line moved along the gate-word part of its pair term (referee C, finding 1)."""
    lab = {"zero": "no shift (the edit's own error)", "D1": "2D: the gate-word part of the pair term, as a stored value would move",
           "D2": "4D", "rand": "a random direction with the length of 2D",
           "Dac": "the same difference for the pair term of a and c, which the gate does not compute",
           "cm": "the class-mean difference of the gate's value in the prompt's own group",
           "cmflip": "the token's state from the prompt with a flipped (only where that changes the gate)"}
    tok = {"nl": "end of the middle gate's line", "line": "second operand and end of the middle gate's line",
           "use": "the token that names the middle gate in the last gate's line"}
    for name in names:
        if not have(name):
            continue
        r = load(name)
        seed = r["args"].get("shot_seed", 7)
        print(f"### Pretrained LM: two-level circuits, the middle gate's line moved along the gate-word part of its pair term "
              f"({name}; {r['n']} prompts; solved examples drawn with seed {seed})\n")
        extra = ""
        if "ref_differs" in r:
            extra = (f" Against the stored unedited run, {r['ref_differs']} of {r['n']} logit differences differ (largest difference "
                     f"{r['ref_max_diff']:.3f}).")
        print(f"Accuracy {f2(r['accuracy'])}. The edit holds the token's state at every layer at its unedited state plus the shift of "
              "that layer, with the sign that writes the other value of the middle gate. 'open': the last gate lets the middle gate "
              "through (OR with c = 0, AND with c = 1), so the circuit's answer changes with the gate's value; 'hidden': it does not. "
              "Shift: mean change of the logit difference, counted positive towards the value written, with its standard error. "
              "Answers that change: among the prompts the unedited model answers correctly (a logit difference of exactly 0 after "
              f"the edit counts one half).{extra}"
              + (f" With no shift the largest change of a logit difference is {r['zero_max_change']:.3f} ({r['zero_n_changed']} prompts)."
                 if "zero_max_change" in r else "") + "\n")
        rows = []
        for k, c in r["conds"].items():
            kind, where = k.split("@")
            o, h = c["open|all"], c["hidden|all"]
            rows.append([lab[kind], tok[where], f"{o['shift']:+.2f} ± {o['se']:.2f} ({o['n']})", f"{h['shift']:+.2f} ± {h['se']:.2f} ({h['n']})",
                         f"{o['flip']:.2f} ({o['n_right']})", f"{h['flip']:.2f} ({h['n_right']})"])
        real = depth2_real_flip(r)
        fl = r.get("real_flip_a", {})
        se_ = lambda v: f"{np.mean(v):+.2f} ± {np.std(v, ddof=1) / np.sqrt(len(v)):.2f} ({len(v)} pairs)"
        rows.append(["the unedited prompt with a flipped, where that changes the gate", "–", se_(real["pairs"][(True, True)]),
                     se_(real["pairs"][(True, False)])]
                    + ([f"{fl['open']['flip']:.2f} ({fl['open']['n_right']})", f"{fl['hidden']['flip']:.2f} ({fl['hidden']['n_right']})"] if fl else ["–", "–"]))
        rows.append(["the unedited prompt with a flipped, where the gate stays as it is", "–", se_(real["pairs"][(False, True)]),
                     se_(real["pairs"][(False, False)]), "–", "–"])
        sd_ = lambda v: f"{np.mean(v):+.2f} ± {np.std(v, ddof=1) / np.sqrt(len(v)):.2f} ({len(v)} sets)"
        rows.append(["the difference of the last two rows within each set of four prompts (same group, same c): the part of the real "
                     "change that goes with the gate", "–", sd_(real["sets"][True]), sd_(real["sets"][False]), "–", "–"])
        table(["shift", "token", "open: shift (prompts)", "hidden: shift (prompts)", "open: answers that change (prompts)",
               "hidden: answers that change (prompts)"], rows)
        st = r.get("real_flip_a", {})
        agree = ""
        if all("n_pairs" in st.get(k_, {}) for k_ in ("open", "hidden")):
            ok_ = all(abs(st[k_]["shift"] - np.mean(real["pairs"][(True, o_)])) < 1e-9
                      and abs(st[k_]["gate_part"] - np.mean(real["sets"][o_])) < 1e-9
                      and abs(st[k_]["se_gate_part"] - np.std(real["sets"][o_], ddof=1) / np.sqrt(len(real["sets"][o_]))) < 1e-9
                      for k_, o_ in (("open", True), ("hidden", False)))
            agree = (" The values stored in the result file agree with these." if ok_
                     else " THE VALUES STORED IN THE RESULT FILE DO NOT AGREE WITH THESE.")
        print("The rows for the unedited prompt count every pair of prompts once (a = 0 and a = 1, everything else equal; the shift "
              "is counted towards a = 1, which is the gate's new value where the gate changes). Before referee E's report the "
              "script entered every pair from both sides, which gave the same means and a standard error too small by the factor "
              "1.43 (finding 10); the script and this table now count every pair once." + agree + "\n")
        # sign changes and moves onto a tie, among the prompts answered correctly without the edit
        ld0 = np.array(r["ld"], dtype=float); ans0 = np.array(r["answer"]); op0 = np.array(r["opens"], dtype=bool)
        right0 = (ld0 != 0) & ((ld0 > 0) == (ans0 == 1))
        rows = []
        for k, c in r["conds"].items():
            kind, where = k.split("@")
            o = np.array([np.nan if v is None else v for v in r["ld_edit"][k]], dtype=float)
            cells_ = []
            for m_ in (op0, ~op0):
                s = right0 & m_ & ~np.isnan(o)
                cells_ += [int(((o[s] != 0) & ((o[s] > 0) != (ld0[s] > 0))).sum()), int((o[s] == 0).sum()), int(s.sum())]
            rows.append([lab[kind], tok[where]] + cells_)
        print("Answers that change, counted: changes of sign, and prompts that the edit moves onto a logit difference of exactly "
              "zero (each of those counts one half in the shares above), among the prompts answered correctly without the edit.\n")
        table(["shift", "token", "open: changes of sign", "open: onto a tie", "open: prompts", "hidden: changes of sign",
               "hidden: onto a tie", "hidden: prompts"], rows)
        # by pair of input lines (referee E, findings 1, 2 and 8): the part of the real change that goes with the gate, and the edits
        mid0 = np.array(r["mid"]); sgn0 = 1.0 - 2.0 * mid0
        lines_of = np.array([tuple(sorted((m["a"], m["b"]))) for m in r["meta"]])
        ups = sorted({tuple(x) for x in lines_of.tolist()})
        rows, gmeans = [], []
        for u in ups:
            v = np.array(real["by_lines"][u]); gmeans.append(v.mean())
            row = [f"var{u[0] + 1} and var{u[1] + 1}", f"{v.mean():+.2f} ± {v.std(ddof=1) / np.sqrt(len(v)):.2f} ({len(v)} sets)",
                   f"{np.mean(real['by_lines_open'][(u, True)]):+.2f}", f"{np.mean(real['by_lines_open'][(u, False)]):+.2f}"]
            for k in ("D1@nl", "D1@line", "D1@use", "cm@line"):
                if k not in r["ld_edit"]:
                    row += ["–"]; continue
                o = np.array([np.nan if x is None else x for x in r["ld_edit"][k]], dtype=float)
                s = np.all(lines_of == np.array(u), axis=1) & ~np.isnan(o)
                sh = (o[s] - ld0[s]) * sgn0[s]
                row += [f"{sh.mean():+.2f} ± {sh.std(ddof=1) / np.sqrt(len(sh)):.2f}"]
            rows.append(row)
        gmeans = np.array(gmeans); se3 = gmeans.std(ddof=1) / np.sqrt(len(gmeans))
        print("By the pair of input lines that the middle gate reads: the part of the real change that goes with the gate (all sets, "
              "then where the last gate reads the middle gate and where it hides it), and the shift of four edits (mean ± standard "
              "error over the 64 prompts of the pair of lines, reads and hides together).\n")
        table(["the middle gate reads", "part of the real change that goes with the gate", "where the last gate reads the gate",
               "where it hides it", "2D at the end of the line", "2D at the line's two tokens", "2D at the token that names the gate",
               "class-mean difference at the line's two tokens"], rows)
        allsets = np.array(real["sets"][True] + real["sets"][False])
        grp = np.array([0.5 * (x[True] + x[False]) for gs in real["by_group"].values() for x in gs.values()])
        print(f"Over all {len(allsets)} sets the part that goes with the gate is {allsets.mean():+.2f} ± "
              f"{allsets.std(ddof=1) / np.sqrt(len(allsets)):.2f}; with the {len(grp)} groups as the units (a group has two of the "
              f"sets) it is {grp.mean():+.2f} ± {grp.std(ddof=1) / np.sqrt(len(grp)):.2f}; with the three pairs of input lines as "
              f"the units it is {gmeans.mean():+.2f} ± {se3:.2f} (2 degrees of freedom), {abs(gmeans.mean()) / se3:.1f} standard "
              "errors from zero.\n")
        # by pair of input lines and word of the middle gate, with the groups as the units (referee F, findings 3, 4 and 7)
        ms = lambda v: f"{np.mean(v):+.2f} ± {np.std(v, ddof=1) / np.sqrt(len(v)):.2f}"
        g1_of = np.array([m["g1"] for m in r["meta"]])
        edit_sh = {}
        for k in r["ld_edit"]:
            o = np.array([np.nan if x is None else x for x in r["ld_edit"][k]], dtype=float)
            edit_sh[k] = (o - ld0) * sgn0
        rows, rows2 = [], []
        for u in ups:
            both = []
            for w in ("AND", "OR"):
                gs = real["by_group"][(u, w)]
                part = [0.5 * (x[True] + x[False]) for x in gs.values()]
                rd = [x[True] for x in gs.values()]; hd = [x[False] for x in gs.values()]
                both += part
                s = np.all(lines_of == np.array(u), axis=1) & (g1_of == w)
                es = lambda k, sel: (f"{edit_sh[k][sel].mean():+.2f} ± {edit_sh[k][sel].std(ddof=1) / np.sqrt(sel.sum()):.2f}"
                                     if k in edit_sh else "–")
                rows.append([f"var{u[0] + 1} and var{u[1] + 1}", w, f"{ms(part)} ({len(part)} groups)", ms(rd), ms(hd),
                             ms([a_ - b_ for a_, b_ in zip(rd, hd)])]
                            + [es(k, s) for k in ("D1@nl", "D1@line", "D1@use")] + [int(s.sum())]
                            + [es(k, s & op0) for k in ("D1@nl", "D1@line", "D1@use")] + [int((s & op0).sum())]
                            + [es("D2@nl", s)])
            # by the value of c: c = 0 is where an OR as last gate reads the middle gate and where an AND as last gate hides it
            c0 = [x[w == "AND"] for w in ("AND", "OR") for x in real["by_group"][(u, w)].values()]
            c1 = [x[w != "AND"] for w in ("AND", "OR") for x in real["by_group"][(u, w)].values()]
            rows2.append([f"var{u[0] + 1} and var{u[1] + 1}", f"{ms(both)} ({len(both)} groups)", ms(c0), ms(c1),
                          ms([a_ - b_ for a_, b_ in zip(c0, c1)])])
        print("By the pair of input lines and the word of the middle gate. A group is the 8 prompts with the same two gate words, "
              "the same lines for a and b and the same operand slot; it has two sets of four prompts, one where the last gate "
              "reads the middle gate and one where it hides it. The part that goes with the gate is positive when the interaction "
              "of a and b has the sign that this gate word gives it. Mean ± standard error over the groups; the edits over the "
              "prompts of the cell (reads and hides together).\n")
        table(["the middle gate reads", "middle gate", "part of the real change that goes with the gate",
               "where the last gate reads the gate", "where it hides it", "reads minus hides, within group",
               "2D at the end of the line", "2D at the line's two tokens", "2D at the token that names the gate", "prompts",
               "2D at the end of the line, where the last gate reads the gate", "2D at the line's two tokens, where it reads the gate",
               "2D at the token that names the gate, where it reads the gate", "prompts where it reads the gate",
               "4D at the end of the line (all prompts of the cell)"], rows)
        print("The last column is the edit of twice the length. If an AND's and an OR's value lay on two different directions, D "
              "would hold half of each and 2D would write half a value; 4D would then write a whole one (referee H).\n")
        for (u, w), gs in real["by_group"].items():  # the forms are AND>OR and OR>AND, so the last gate's word follows from w
            assert all(g[0] == w and g[1] == ("OR" if w == "AND" else "AND") for g in gs)
        print("The same part by pair of input lines, both gate words together, with the groups as the units; and by the value of "
              "c. With c = 0 an OR as last gate reads the middle gate and an AND as last gate hides it; with c = 1 it is the other "
              "way round. So the column for c = 0 averages the sets where an AND in the middle is read and the sets where an OR in "
              "the middle is hidden.\n")
        table(["the middle gate reads", "part of the real change that goes with the gate", "where c = 0", "where c = 1",
               "c = 0 minus c = 1, within group"], rows2)
        # the interaction itself by word and by the value of c, and the two forms by cell (referee G, findings 1 and 2)
        sem = lambda v: np.std(v, ddof=1) / np.sqrt(len(v))
        pm = lambda m_, s_: f"{m_:+.2f} ± {s_:.2f}"
        cval = np.array([m["vals"][m["c"]] for m in r["meta"]])
        rows3, rows3b, rows4, rows4b, cd_all, rh_all = [], [], [], [], [], []
        rh_w = {"AND": [], "OR": []}
        for u in ups:
            # a pair of groups: the same lines for a and b and the same operand slot, under the two forms
            ga = {g[2:]: x for g, x in real["by_group"][(u, "AND")].items()}
            go = {g[2:]: x for g, x in real["by_group"][(u, "OR")].items()}
            assert sorted(ga) == sorted(go) and len(ga) == 4
            hd_c = {}
            for cv, cname in ((0, "c = 0"), (1, "c = 1"), (None, "both")):
                # the part has the word's sign; the interaction is counted with AND's sign.  An AND in the middle is read
                # where c = 0, an OR in the middle where c = 1.
                if cv is None:
                    ra = [0.5 * (ga[k][True] + ga[k][False]) for k in sorted(ga)]
                    ro = [-0.5 * (go[k][True] + go[k][False]) for k in sorted(ga)]
                else:
                    ra = [ga[k][cv == 0] for k in sorted(ga)]
                    ro = [-go[k][cv == 1] for k in sorted(ga)]
                hd_ = [0.5 * (a_ - o_) for a_, o_ in zip(ra, ro)]
                mn_ = [0.5 * (a_ + o_) for a_, o_ in zip(ra, ro)]
                hd_c[cv] = hd_
                rows3.append([f"var{u[0] + 1} and var{u[1] + 1}", cname, ms(ra), ms(ro), ms(hd_), ms(mn_),
                              f"{sum(x > 0 for x in hd_)} of {len(hd_)}"])
            # half the difference between the words where c = 0 against where c = 1, over the pairs of groups (referee H, findings 1, 2)
            dc_ = [x0 - x1 for x0, x1 in zip(hd_c[0], hd_c[1])]
            m0_, m1_ = np.mean(hd_c[0]), np.mean(hd_c[1])
            rows3b.append([f"var{u[0] + 1} and var{u[1] + 1}", ms(hd_c[0]), ms(hd_c[1]), ms(dc_), f"{sum(x > 0 for x in dc_)} of {len(dc_)}",
                           f"{m0_ / (m0_ + m1_):.2f}" if m0_ > 0 and m1_ > 0 else "–"])
            sh_rng = {0: [], 1: []}
            for w in ("AND", "OR"):
                gs = real["by_group"][(u, w)]
                cd = [x[w == "AND"] - x[w != "AND"] for x in gs.values()]   # the part where c = 0 minus the part where c = 1
                rh = [x[True] - x[False] for x in gs.values()]
                cd_all += cd; rh_all += rh; rh_w[w] += rh
                s = np.all(lines_of == np.array(u), axis=1) & (g1_of == w)
                es = lambda k, sel: (f"{edit_sh[k][sel].mean():+.2f} ± {edit_sh[k][sel].std(ddof=1) / np.sqrt(sel.sum()):.2f}"
                                     if k in edit_sh else "–")
                rows4.append([f"var{u[0] + 1} and var{u[1] + 1}", w, ms(cd), ms(rh), len(cd)]
                             + [es(k, s & (cval == 0)) for k in ("D1@nl", "D1@line", "D1@use")] + [int((s & (cval == 0)).sum())]
                             + [es(k, s & (cval == 1)) for k in ("D1@nl", "D1@line", "D1@use")] + [int((s & (cval == 1)).sum())])
                for cv in (0, 1):
                    for k in ("D1@nl", "D1@line", "D1@use"):
                        if k in edit_sh:
                            x_ = edit_sh[k][s & (cval == cv)]
                            sh_rng[cv].append((x_.mean(), x_.std(ddof=1) / np.sqrt(len(x_))))
            if sh_rng[0]:
                rg_ = lambda v: f"{min(x[0] for x in v):+.2f} to {max(x[0] for x in v):+.2f}"
                sr_ = lambda v: f"{min(x[1] for x in v):.2f} to {max(x[1] for x in v):.2f}"
                rows4b.append([f"var{u[0] + 1} and var{u[1] + 1}", rg_(sh_rng[0]), sr_(sh_rng[0]), rg_(sh_rng[1]), sr_(sh_rng[1]),
                               ms(hd_c[0]), ms(hd_c[1])])
        print("The interaction of a and b in the logit difference itself, by the word of the middle gate and the value of c: "
              "ld(1, 1) − ld(1, 0) − ld(0, 1) + ld(0, 0) over the values of a and b, counted with AND's sign under both words, so "
              "an interaction that follows the word is positive under AND and negative under OR. In the circuit it is +1 under AND "
              "and 0 under OR where c = 0, and 0 under AND and −1 under OR where c = 1 (in units of the answer), so half the "
              "difference between the words is +0.5 at both values of c. Mean ± standard error over the four groups of the cell; "
              "for the last two columns over the four pairs of groups (the same lines for a and b and the same operand slot under "
              "the two forms). Half the difference between the words is the part that follows the word (it is the part of the real "
              "change that goes with the gate, both words together); the mean of the two words is an interaction that the word "
              "does not change, and the part per word counts it for the AND and against the OR.\n")
        table(["the middle gate reads", "value of c", "AND in the middle", "OR in the middle", "half the difference between the words",
               "mean of the two words", "pairs of groups in which half the difference is positive"], rows3)
        print("Half the difference between the words at the two values of c side by side, and the first minus the second within "
              "each pair of groups (mean ± standard error over the four pairs of groups; in the circuit the two halves are equal "
              "and their difference is 0). The last column: the half where c = 0 as a share of the sum of the two halves, given "
              "where both are positive (referee H, findings 1 and 2).\n")
        table(["the middle gate reads", "half the difference where c = 0", "where c = 1", "c = 0 minus c = 1",
               "pairs of groups in which c = 0 minus c = 1 is positive", "share where c = 0"], rows3b)
        print("The part of the real change that goes with the gate where c = 0 minus the same part where c = 1, by the word of the "
              "middle gate, within group. With an AND in the middle this is reads minus hides, so the two readings (the part "
              "follows c; the part follows the last gate) give it the same sign; with an OR in the middle it is hides minus reads, "
              "and only there do the two readings differ. In the circuit it is +1 with an AND and −1 with an OR. The last columns: "
              "the shift of 2D in the prompts of the cell where c = 0, and where c = 1 (mean ± standard error over those "
              "prompts).\n")
        table(["the middle gate reads", "middle gate", "c = 0 minus c = 1, within group", "reads minus hides, within group", "groups",
               "2D at the end of the line, where c = 0", "2D at the line's two tokens, where c = 0",
               "2D at the token that names the gate, where c = 0", "prompts where c = 0",
               "2D at the end of the line, where c = 1", "2D at the line's two tokens, where c = 1",
               "2D at the token that names the gate, where c = 1", "prompts where c = 1"], rows4)
        pos_ = lambda v: f"{sum(x > 0 for x in v)} of {len(v)}"
        print(f"Over all {len(cd_all)} groups: c = 0 minus c = 1 is {ms(cd_all)}; reads minus hides is {ms(rh_all)} (positive in "
              f"{pos_(rh_all)} groups). By the word of the middle gate, reads minus hides is {ms(rh_w['AND'])} over the "
              f"{len(rh_w['AND'])} groups with an AND (positive in {pos_(rh_w['AND'])}) and {ms(rh_w['OR'])} over the "
              f"{len(rh_w['OR'])} groups with an OR (positive in {pos_(rh_w['OR'])}); a model that computed the circuit would have "
              "it positive in every group (referee H, finding 6).\n")
        if rows4b:
            print("The 2D shifts by the value of c, set against half the difference between the words at that value: the range of "
                  "the six mean shifts (two words, three places) and of their standard errors (16 prompts each). A stored value "
                  "that entered the output with the size of half the difference would be shifted by that amount, with its sign "
                  "(referee H, finding 1).\n")
            table(["the middle gate reads", "2D shifts where c = 0", "their standard errors", "2D shifts where c = 1",
                   "their standard errors", "half the difference where c = 0", "half the difference where c = 1"], rows4b)
        rows5, sign_ok, cell_d = [], {}, {}
        form_of = np.array([f"{m['g1']}>{m['g2']}" for m in r["meta"]])
        gkey = [(m["a"], m["b"], m["slot"]) for m in r["meta"]]
        abc = np.array([(m["vals"][m["a"]], m["vals"][m["b"]], m["vals"][m["c"]]) for m in r["meta"]])
        for u in ups:
            su = np.all(lines_of == np.array(u), axis=1)
            for cell_ in ((0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (1, 0, 1), (0, 1, 1), (1, 1, 1)):
                sc = su & np.all(abc == np.array(cell_), axis=1)
                xa, xo = ld0[sc & (form_of == "AND>OR")], ld0[sc & (form_of == "OR>AND")]
                assert len(xa) == len(xo) == 4
                neg = lambda x: f"{int((x < 0).sum())}, {int((x == 0).sum())}, {int((x > 0).sum())}"
                # the difference within the four pairs of groups (the same lines for a and b and the same slot under the two forms)
                ia = {gkey[i]: ld0[i] for i in np.where(sc & (form_of == "AND>OR"))[0]}
                io = {gkey[i]: ld0[i] for i in np.where(sc & (form_of == "OR>AND"))[0]}
                assert sorted(ia) == sorted(io) and len(ia) == 4
                dp_ = np.array([ia[k] - io[k] for k in sorted(ia)])
                assert abs(dp_.mean() - (xa.mean() - xo.mean())) < 1e-9
                ans_a, ans_o = int(cell_[0] and cell_[1] or cell_[2]), int((cell_[0] or cell_[1]) and cell_[2])
                for f_, x_, an_ in (("AND>OR", xa, ans_a), ("OR>AND", xo, ans_o)):
                    sign_ok.setdefault((u, f_), []).append(bool(x_.mean() != 0 and (x_.mean() > 0) == (an_ == 1)))
                cell_d[(u, cell_)] = dp_.mean()
                rows5.append([f"var{u[0] + 1} and var{u[1] + 1}", ", ".join(str(v) for v in cell_), ans_a, ans_o,
                              pm(xa.mean(), sem(xa)), pm(xo.mean(), sem(xo)), pm(dp_.mean(), sem(dp_)),
                              pm(xa.mean() - xo.mean(), np.sqrt(sem(xa) ** 2 + sem(xo) ** 2)), neg(xa), neg(xo)])
        print("The two forms by cell: the mean logit difference of the four prompts of a cell (a, b, c) under (a AND b) OR c and "
              "under (a OR b) AND c, by the pair of input lines that the middle gate reads, and their difference. The circuit's "
              "answers differ in two cells, (0, 0, 1) and (1, 1, 0), by 1 in each. Mean ± standard error over the four prompts "
              "(one per group). The difference between the forms is taken within the four pairs of groups (the same lines for a "
              "and b and the same operand slot under the two forms), mean ± standard error over the four; the next column has the "
              "same mean with the standard error that the two forms would give together as independent samples, which an "
              "earlier version of the report quoted (referee H, finding 7). The last two columns count the four prompts with a "
              "negative, a zero and a positive logit difference.\n")
        table(["the middle gate reads", "a, b, c", "answer of (a AND b) OR c", "answer of (a OR b) AND c", "(a AND b) OR c",
               "(a OR b) AND c", "difference between the forms, within pairs of groups", "the same, forms taken as independent samples",
               "(a AND b) OR c: negative, zero, positive", "(a OR b) AND c: negative, zero, positive"], rows5)
        print("Cells (of 8) in which the mean logit difference has the sign of the circuit's answer: "
              + "; ".join(f"gate on var{u[0] + 1} and var{u[1] + 1}: {sum(sign_ok[(u, 'AND>OR')])} under (a AND b) OR c, "
                          f"{sum(sign_ok[(u, 'OR>AND')])} under (a OR b) AND c" for u in ups) + ".")
        parts_ = []
        for u in ups:
            tot_ = cell_d[(u, (1, 1, 0))] - cell_d[(u, (1, 0, 0))] - cell_d[(u, (0, 1, 0))] + cell_d[(u, (0, 0, 0))]
            parts_.append(f"gate on var{u[0] + 1} and var{u[1] + 1}: {cell_d[(u, (1, 1, 0))]:+.2f} of {tot_:+.2f}"
                          + (f" ({cell_d[(u, (1, 1, 0))] / tot_:.2f} of it)" if 0 < cell_d[(u, (1, 1, 0))] <= tot_ else ""))
        print("The difference between the forms in the interaction where c = 0 is d(1, 1, 0) − d(1, 0, 0) − d(0, 1, 0) + d(0, 0, 0), "
              "with d the difference between the forms of a cell's mean (it is twice the half difference of the table above). "
              "What the cell (1, 1, 0) gives of it: " + "; ".join(parts_) + " (referee H, finding 2).\n")
        # 2D against the random direction, paired by prompt
        rows = []
        for where in ("nl", "line", "use"):
            if f"D1@{where}" not in edit_sh or f"rand@{where}" not in edit_sh:
                continue
            dd = edit_sh[f"D1@{where}"] - edit_sh[f"rand@{where}"]
            pe = lambda sel: f"{dd[sel].mean():+.3f} ± {dd[sel].std(ddof=1) / np.sqrt(sel.sum()):.3f} ({int(sel.sum())})"
            rows.append([tok[where], pe(np.ones(len(dd), dtype=bool)), pe(op0), pe(~op0)]
                        + [pe(np.all(lines_of == np.array(u), axis=1)) for u in ups])
        if rows:
            print("The shift of 2D minus the shift of the random direction at the same tokens, paired by prompt (mean ± standard "
                  "error over prompts). The random direction is one direction per layer, the same for every prompt, token and "
                  "place and for both draws (drawn once with seed 0 and given the length of 2D), so the standard error says "
                  "nothing about how much random directions differ among themselves.\n")
            table(["token", "all prompts", "where the last gate reads the gate", "where it hides it"]
                  + [f"gate on var{u[0] + 1} and var{u[1] + 1}" for u in ups], rows)
        rows = []
        for k, c in r["conds"].items():
            kind, where = k.split("@")
            if kind == "zero":
                continue
            rows.append([lab[kind], tok[where]] + [f"{c[f'{a_}|{f}']['shift']:+.2f} ± {c[f'{a_}|{f}']['se']:.2f} ({c[f'{a_}|{f}']['n']})" if f"{a_}|{f}" in c else "–"
                                                    for f in ("AND>OR", "OR>AND") for a_ in ("open", "hidden")])
        print("The same shifts by form (middle gate > last gate).\n")
        table(["shift", "token", "AND>OR, open", "AND>OR, hidden", "OR>AND, open", "OR>AND, hidden"], rows)
        ls = [l for l in (8, 16, 20, 24, 28, 32) if l < r["n_layers"]]
        print("Lengths at the end of the middle gate's line (activation units, mean over prompts), and the cosine between the two shifts.\n")
        table(["quantity"] + [f"L{l}" for l in ls],
              [["length of 2D"] + [f"{r['len_2D'][l]:.1f}" for l in ls],
               ["length of the class-mean difference of the gate's value"] + [f"{r['len_cm'][l]:.1f}" for l in ls],
               ["cosine between the two"] + [f"{r['cos_2D_cm'][l]:+.2f}" for l in ls]])


ANOVA_FILES = ("lm_anova_coder3b_allcells.json", "lm_anova_coder3b_asym.json", "lm_anova_coder3b_asym_shots11.json",
               "lm_anova_coder3b_allcells_shots8.json", "lm_anova_phi4mini_allcells.json")


def lm_anova(names=ANOVA_FILES):
    """One-gate circuits: the last prompt token's state, and the logit difference, as functions of the four input bits."""
    lab = {"x": "first operand alone", "y": "second operand alone", "unused": "an unused input alone (two subsets)",
           "xy": "the two operands together", "op_un": "an operand with an unused input (four subsets)",
           "un_un": "the two unused inputs together", "higher": "three or four inputs (five subsets)"}
    ideal = {"AND": "one third each for x, y and xy", "OR": "one third each for x, y and xy", "XOR": "all of it in xy",
             "GT": "one third each for x, y and xy", "LT": "one third each for x, y and xy"}
    for name in names:
        if not have(name):
            continue
        r = load(name)
        NL = r["n_layers"]
        show = [l for l in range(NL) if l in (4, 8, 12, 16, 20, 22, 24, 26, 28, 30, 32) or l == NL - 1]
        print(f"### Pretrained LM: the answer token's state as a function of the four inputs ({name}; {r['n']} prompts, from "
              f"{os.path.basename(r['args']['acts'])})\n")
        print("For each gate line all 16 input assignments are in the run, so the state at the last prompt token is an exact sum of "
              "one term per non-empty subset of the inputs (a vector times +1 or -1 according to how many inputs of the subset are "
              "1). The table gives the share of the variance over the 16 assignments that each kind of subset carries, averaged "
              "over the gate lines; nothing is fitted.\n")
        rows = []
        for g, e in r["act"].items():
            for k in lab:
                rows.append([g, lab[k]] + [f2(e["share"][k][l]) for l in show])
        table(["gate", "term"] + [f"L{l}" for l in show], rows)
        print("Cosines between such terms: the term of the two operands in gate lines that name different pairs of variables "
              "(near 1: the gate's result is written along one direction whatever it was computed from), and the term of one and "
              "the same subset in two gate lines with different operands (near 1: that term does not depend on the gate line; near "
              "0: it is specific to the prompt, which rounding noise would also give).\n")
        cl = {"xy_other_pair": "operand-pair term, two gate lines with different pairs", "xy_swapped": "operand-pair term, same pair with the slots swapped",
              "same_single": "one input's term, two gate lines with other operands", "same_pair": "one pair's term where it is the operand pair of neither line",
              "same_triple": "one triple's term, two gate lines with other operands"}
        rows = [[g, cl[k]] + [f"{e[k][l]:+.2f}" for l in show] for g, e in r["cos"].items() for k in cl]
        table(["gate", "terms compared"] + [f"L{l}" for l in show], rows)
        if "roles" in r:
            print("The term of an operand's own value, compared between two gate lines (cosine; the two share no prompt): the same "
                  "input line or another one, named in the same operand slot or in the other. One direction per named variable gives "
                  "high values in the first two rows only; one direction per operand role gives high values in the first and third; "
                  "one shared direction gives four equal rows. Last rows: an operand's term against the term of the same input line "
                  "in a gate line that does not use it.\n")
            rl_ = {"same_line_same_slot": "same input line, same slot", "same_line_other_slot": "same input line, other slot",
                   "other_line_same_slot": "another input line, same slot", "other_line_other_slot": "another input line, other slot",
                   "first_vs_unused_same_line": "first operand against the same line unused",
                   "second_vs_unused_same_line": "second operand against the same line unused"}
            rows = [[g, rl_[k]] + [f"{e[k][l]:+.2f}" for l in show] for g, e in r["roles"].items() for k in rl_]
            table(["gate", "terms compared"] + [f"L{l}" for l in show], rows)
        if "cos_across" in r:
            print("The same terms compared between gate words (near 1: the term does not depend on the gate word). 'Same gate "
                  "line': the two prompts name the same operands and differ in the gate word alone.\n")
            ca = {"single_same_line": "one input's term, same gate line", "single_other_line": "one input's term, gate lines with other operands",
                  "pair_same_line": "one pair's term where it is not the operand pair, same gate line",
                  "xy_same_line": "operand-pair term, same gate line", "xy_other_pair": "operand-pair term, gate lines with different pairs"}
            rows = [[k.replace("|", " and "), ca[q]] + [f"{e[q][l]:+.2f}" for l in show] for k, e in r["cos_across"].items() for q in ca]
            table(["gate words", "terms compared"] + [f"L{l}" for l in show], rows)
        if "read" in r:
            print("Reading values off the last prompt token. 'Own direction': one input line's value read along the difference "
                  "between the mean states with that line 1 and 0, with the midpoint as threshold, fitted on 11 gate lines and "
                  "tested on the 16 prompts of the 12th. 'Probe': a minimum-norm least-squares probe, same split. The probe is "
                  "also fitted to targets that are no variable of the circuit (the parity of two inputs, of all four). 'New "
                  "assignment': the probe is fitted on 15 of the 16 input assignments and tested on the 12 prompts of the one "
                  "left out, which a probe that only tells the assignments apart cannot get right.\n")
            rl = [("operand", "own direction, the line is an operand"), ("unused", "own direction, the line is unused"),
                  ("operand_ls", "probe, the line is an operand"), ("unused_ls", "probe, the line is unused"),
                  ("pair_xy_ls", "probe for the parity of the two operands"), ("pair_other_ls", "probe for the parity of another pair of inputs"),
                  ("quad_ls", "probe for the parity of all four inputs")]
            nl = [("bit_ls", "new assignment: probe for one input"), ("pair_ls", "new assignment: probe for the parity of two inputs"),
                  ("quad_ls", "new assignment: probe for the parity of all four inputs")]
            rows = []
            for g, e in r["read"].items():
                rows += [[g, lb] + [f2(e[k][l]) for l in show] for k, lb in rl if k in e]
                rows += [[g, lb] + [f2(e["new_assignment"][k][l]) for l in show] for k, lb in nl if "new_assignment" in e]
            table(["gate", "readoff"] + [f"L{l}" for l in show], rows)
        print("The same decomposition of the model's logit difference: share of its variance over the 16 assignments, pooled over "
              "the gate lines. A model that computed the gate from its two operands would have nothing outside the first, second "
              "and fourth column.\n")
        rows = [[g, ideal.get(g, "")] + [f2(e["share_pooled"][k]) for k in lab] for g, e in r["ld"].items()]
        table(["gate", "a model that computed the gate"] + [lab[k] for k in lab], rows)
        if "ld_lines" in r:
            print("Logit difference, by gate line: accuracy on the 16 prompts, the coefficient of the operand pair, and the three "
                  "largest other coefficients (subsets written with the variables' names).\n")
            rows = []
            for k, e in r["ld_lines"].items():
                g, ij = k.split("|"); i, j = (int(x) for x in ij.split(","))
                t = {tuple(int(x) for x in kk.split(",")): v for kk, v in e["terms"].items()}
                xy = tuple(sorted((i, j)))
                nm = lambda S: "{" + ", ".join(f"var{q + 1}" for q in S) + "}"
                others = sorted(((S, v) for S, v in t.items() if S not in (xy, (i,), (j,))), key=lambda q: -abs(q[1]))[:3]
                rows.append([g, f"var{i + 1}, var{j + 1}", f2(e["accuracy"]), f"{t[(i,)]:+.2f}", f"{t[(j,)]:+.2f}", f"{t[xy]:+.2f}",
                             "; ".join(f"{nm(S)} {v:+.2f}" for S, v in others)])
            table(["gate", "operands", "accuracy", "first operand alone", "second operand alone", "the two operands together",
                   "largest other terms"], rows)


def lm_ranges(anova="lm_anova_coder3b_allcells.json", op="lm_operands_coder3b_allcells.json"):
    """Smallest and largest value over every stored layer of a range, for the quantities the README quotes as ranges over
    layers (the other tables print selected layers only)."""
    if not (have(anova) and have(op)):
        return
    a, o = load(anova), load(op)
    NL = a["n_layers"]
    gates = list(a["act"])

    def rng(f, layers):
        vals = [(f(g, l), g, l) for g in gates for l in layers]
        lo, hi = min(vals), max(vals)
        return f"{lo[0]:.2f} ({lo[1]}, L{lo[2]}) to {hi[0]:.2f} ({hi[1]}, L{hi[2]})"
    L8, L8_20, L24 = range(8, NL), range(8, 21), range(24, NL)
    sh = lambda k: (lambda g, l: a["act"][g]["share"][k][l])
    rd = lambda k: (lambda g, l: a["read"][g][k][l])
    na = lambda k: (lambda g, l: a["read"][g]["new_assignment"][k][l])
    cs = lambda k: (lambda g, l: a["cos"][g][k][l])
    rows = [["share of the variance: first operand alone", "8 to 20", rng(sh("x"), L8_20)],
            ["share of the variance: second operand alone", "8 to 20", rng(sh("y"), L8_20)],
            ["share of the variance: one unused input alone (half of the two)", "8 to 20", rng(lambda g, l: a["act"][g]["share"]["unused"][l] / 2, L8_20)],
            ["share of the variance: the six pairs of inputs together", "8 to 20",
             rng(lambda g, l: sum(a["act"][g]["share"][k][l] for k in ("xy", "op_un", "un_un")), L8_20)],
            ["cosine of one input's term between gate lines with other operands", "8 to 20", rng(cs("same_single"), L8_20)],
            ["cosine of one pair's term where it is the operand pair of neither line", "8 to 20", rng(cs("same_pair"), L8_20)],
            ["own direction, the line is an operand", "8 to last", rng(rd("operand"), L8)],
            ["own direction, the line is unused", "8 to last", rng(rd("unused"), L8)],
            ["probe for the parity of the two operands", "8 to last", rng(rd("pair_xy_ls"), L8)],
            ["probe for the parity of another pair of inputs", "8 to last", rng(rd("pair_other_ls"), L8)],
            ["probe for the parity of all four inputs", "8 to last", rng(rd("quad_ls"), L8)],
            ["new assignment: probe for one input", "0 to last", rng(na("bit_ls"), range(NL))],
            ["new assignment: probe for the parity of two inputs", "8 to 20", rng(na("pair_ls"), L8_20)],
            ["new assignment: probe for the parity of two inputs", "24 to last", rng(na("pair_ls"), L24)],
            ["new assignment: probe for the parity of all four inputs", "8 to 20", rng(na("quad_ls"), L8_20)]]
    ll = sorted({int(k.split("|")[1]) for k in o["lines"]})
    ln = lambda k, layers: (lambda v: f"{min(v)[0]:.2f} ({min(v)[1]}, L{min(v)[2]}) to {max(v)[0]:.2f} ({max(v)[1]}, L{max(v)[2]})")(
        [(o["lines"][f"{g}|{l}"][k], g, l) for g in gates for l in layers if f"{g}|{l}" in o["lines"]])
    rows += [["effect of the same input line in the other slot (ratio to the same slot)", "every stored layer from 8", ln("other_slot", [l for l in ll if l >= 8])],
             ["effect of another input line in the same slot (pooled over the pairs of lines)", "16 and 20", ln("other_line", [16, 20])]]
    if "readoff" in o and isinstance(o["readoff"].get("x"), list):
        v = [(o["readoff"]["x"][l][-1], l) for l in range(8, len(o["readoff"]["x"]))]
        rows.append(["first operand's value read along the role direction (class means over all lines), last prompt token, all gates",
                     "8 to last", f"{min(v)[0]:.2f} (L{min(v)[1]}) to {max(v)[0]:.2f} (L{max(v)[1]})"])
    for pq, lab_ in (("x|y", "cosine between the role directions of the first and the second operand"),
                     ("xline|x", "cosine between the direction of the operand's own line and the role direction"),
                     ("xother|x", "cosine between the direction of the two unread lines and the role direction"),
                     ("x|u", "cosine between the role direction of the first operand and the direction of an unused input")):
        for lo_, hi_ in ((8, 28), (8, 32)):
            v = [(o["cos"][f"{g}|{pq}"][l][-1], g, l) for g in gates for l in range(lo_, hi_ + 1) if f"{g}|{pq}" in o.get("cos", {})]
            if v:
                rows.append([lab_ + ", last prompt token", f"{lo_} to {hi_}", f"{min(v)[0]:.2f} ({min(v)[1]}, L{min(v)[2]}) to {max(v)[0]:.2f} ({max(v)[1]}, L{max(v)[2]})"])
    print(f"### Pretrained LM: ranges over every stored layer ({anova}, {op})\n")
    print("The tables above print selected layers. For the quantities that the report quotes as a range over layers, this table "
          "gives the smallest and the largest value over every stored layer of the range and over the three gates, with the gate "
          "and layer where it occurs.\n")
    table(["quantity", "layers", "smallest to largest"], rows)


LINE_FILES = ("lm_operands_coder3b_allcells.json", "lm_operands_coder3b_allcells_shots8.json", "lm_operands_coder3b_asym.json",
              "lm_operands_coder3b_asym_shots11.json", "lm_operands_phi4mini_allcells.json")


def lm_lines(names=LINE_FILES):
    """One direction for all variables, or one per named variable?  Effects of single input lines, compared across gate lines."""
    for name in names:
        if not have(name):
            continue
        r = load(name)
        if "lines" not in r:
            continue
        a = r["args"]
        print(f"### Pretrained LM: the effect of each input line's value at the last prompt token ({name}; "
              f"{a['model'].split('/')[-1]}; {r['n']} prompts)\n")
        print("For every gate line 'G, var_i, var_j' and each of its operands: the difference between the mean activations with that "
              "operand 1 and 0, taken where the answer cannot change. Then the mean inner product of two such effects from different "
              "gate lines (so from different prompts), as a ratio to the mean inner product of two effects of the same input line "
              "in the same operand slot. 1: the two effects are the same vector; 0: orthogonal; negative: opposed.\n")
        gates = list(r["acc_by_gate"])
        layers = sorted({int(k.split("|")[1]) for k in r["lines"]})
        show = [l for l in layers if l in (8, 12, 16, 20, 22, 24, 26, 28, 30, 32, 34) or l == layers[-1]]
        rows = []
        for g in gates:
            for key, lab in (("other_line", "another input line, same slot"), ("other_slot", "the same input line, other slot"),
                             ("other_both", "another input line, other slot"),
                             ("unused_other_line", "unused inputs: another line (ratio to the same unused line)"),
                             ("cos_operand_unused_same_line", "cosine: a line as operand and the same line unused"),
                             ("cos_operand_unused_other_line", "cosine: a line as operand and another line unused"),
                             ("len_unused_over_operand", "length of an unused line's effect over an operand's")):
                rows.append([g, lab] + [f"{r['lines'][f'{g}|{l}'][key]:+.2f}" if f"{g}|{l}" in r["lines"] else "–" for l in show])
            rows.append([g, "another input line, same slot: smallest and largest of the six pairs of lines"]
                        + [(lambda v: f"{min(v):+.2f} to {max(v):+.2f}")(list(r["lines"][f"{g}|{l}"]["by_pair_of_lines"].values()))
                           if f"{g}|{l}" in r["lines"] else "–" for l in show])
            for pk in sorted(r["lines"][f"{g}|{show[0]}"]["by_pair_of_lines"]):
                i_, j_ = (int(x) for x in pk.split("-"))
                rows.append([g, f"another input line, same slot: var{i_ + 1} and var{j_ + 1}"]
                            + [f"{r['lines'][f'{g}|{l}']['by_pair_of_lines'][pk]:+.2f}" if f"{g}|{l}" in r["lines"] else "–" for l in show])
        table(["gate", "effects compared"] + [f"L{l}" for l in show], rows)


CELL_FILES = ("lm_operands_coder3b_allcells.json", "lm_operands_coder3b_allcells_shots8.json", "lm_operands_coder3b_asym_cells.json",
              "lm_operands_coder3b_asym.json", "lm_operands_coder3b_asym_shots11.json", "lm_operands_phi4mini_allcells.json")


def lm_cells(names=CELL_FILES):
    """Depth-1 circuits, unedited model, all prompts: the logit difference by truth-table cell, whether the
    operand direction at the last prompt token is a count of the inputs that are 1, and how the four cells
    are arranged in activation space."""
    for name in names:
        if not have(name):
            continue
        r = load(name)
        a = r["args"]
        what = f"{a['model'].split('/')[-1]}, {a.get('shots', 4)} solved examples (seed {a.get('shot_seed', 7)})" \
               + (", prompt with GT and LT" if a.get("prompt") == "asym" else "")
        print(f"### Pretrained LM: depth-1 circuits, unedited ({name}; {what}; {r['n']} distinct prompts, all of them)\n")
        # a logit difference of exactly 0 (the 16-bit grid is 0.125) counts one half, here and in every other table
        pt = lambda t_: 0.5 if t_["ld"] == 0 else float((t_["ld"] > 0) == bool(t_["val"]["out"]))
        acc = {g: float(np.mean([pt(t_) for t_ in r["all"] if t_["g"] == g])) for g in r["acc_by_gate"]}
        print("accuracy by gate type (a tie counts one half): " + ", ".join(f"{g} {v:.2f}" for g, v in acc.items())
              + f"; prompts with a logit difference of exactly 0: {sum(t_['ld'] == 0 for t_ in r['all'])} ("
              + ", ".join(f"{g} {sum(t_['ld'] == 0 for t_ in r['all'] if t_['g'] == g)}" for g in r["acc_by_gate"]) + ")\n")
        cells = {}
        for t_ in r["all"]:
            cells.setdefault((t_["g"], t_["val"]["x"], t_["val"]["y"]), []).append((t_["ld"], pt(t_)))
        rows = []
        for g in r["acc_by_gate"]:
            m = {k: float(np.mean([v[0] for v in cells[(g,) + k]])) for k in ((0, 0), (0, 1), (1, 0), (1, 1))}
            rows.append([g] + [f"{m[k]:+.2f} (n={len(cells[(g,) + k])}, right {np.mean([v[1] for v in cells[(g,) + k]]):.2f})"
                               for k in ((0, 0), (0, 1), (1, 0), (1, 1))] + [f"{m[(1, 1)] - m[(1, 0)] - m[(0, 1)] + m[(0, 0)]:+.2f}"])
        print("Mean logit difference by cell (x, y), with the share of prompts answered correctly\n")
        table(["gate", "x=0, y=0", "x=0, y=1", "x=1, y=0", "x=1, y=1", "interaction: (1,1) - (1,0) - (0,1) + (0,0)"], rows)
        heldout = all("r2_out" in v for v in r["count"].values())
        print("Projection of the last prompt token's activation on the first operand's direction (the operand's effect where the "
              "answer cannot change" if heldout else
              "Projection of the last prompt token's activation on the first operand's class-mean direction (which for AND and OR "
              "contains the answer; file made before the direction was changed", end="")
        print("; direction from one half of the prompts, regression on the four input values in the other half): coefficient of "
              "each input relative to the first operand's, share of variance explained "
              + ("in the half the regression was fitted to, and by two-fold cross-validation within that half"
                 if heldout else "in the half the regression was fitted to")
              + ", and the mean projection of each cell above the cell (0,0), in the same unit. The inputs here are roles, "
              "averaged over the input lines that play them\n")
        rows = []
        for k, v in r["count"].items():
            g, l = k.split("|")
            cx = v["coef"]["x"]
            rows.append([g, f"L{l}", f"{v['coef']['y'] / cx:.2f}"] + [f"{u_ / cx:.2f}" for u_ in v["coef"]["unused"]]
                        + [f"{v['r2']:.2f}"] + ([f"{v['r2_out']:.2f}"] if heldout else [])
                        + [f"{v['cells']['01']:.2f}", f"{v['cells']['10']:.2f}", f"{v['cells']['11']:.2f}"])
        nu = len(next(iter(r["count"].values()))["coef"]["unused"])
        table(["gate", "layer", "second operand"] + [f"unused input {i + 1}" for i in range(nu)]
              + ["R², fitted half"] + (["R², held out"] if heldout else []) + ["cell (0,1)", "cell (1,0)", "cell (1,1)"], rows)
        if "geometry" not in r:
            continue
        complete = all(v.get("complete") for v in r["geometry"].values())
        print("Arrangement of the four cells at the last prompt token, from the inner products of the differences between the cell "
              "means"
              + (" (every prompt of this form is in the run, so the cell means are exact and there is no sampling error)" if complete
                 else " (a sample of the prompts: squared lengths corrected for the sampling noise of the cell means, ± a jackknife "
                      "standard error)")
              + ".  First and second operand are roles: each is an average over the four input lines, so these numbers are about "
              "the operand's slot in the gate line and say nothing on whether different named variables share a direction (the "
              "table by input line does).  Cosine: between the effect of the first operand and the effect of the second, each "
              "taken where the other operand makes it irrelevant to the answer (+1: the slot does not matter; 0: one axis per "
              "slot; -1: the two slots enter with opposite signs).  Share: squared distance between the cells (0,1) and (1,0) "
              "over that distance plus the squared distance between (0,0) and (1,1) (0: the slot does not matter; 1/2: one axis "
              "per slot; 1: a difference; this one includes the answer where the answers differ).  Lengths: of the two effects, "
              "in activation units\n")
        gates = list(r["acc_by_gate"])
        layers = sorted({int(k.split("|")[1]) for k in r["geometry"]})
        rows = []
        for g in gates:
            for l in layers:
                v = r["geometry"].get(f"{g}|{l}")
                if v is None:
                    continue
                ln = lambda q: f"{np.sqrt(q):.1f}" if q > 0 else "–"
                pm = lambda x, e, sign="": "–" if np.isnan(x) else (f"{x:+.2f}" if sign else f"{x:.2f}") + ("" if complete else f" ± {e:.2f}")
                rows.append([g, f"L{l}", pm(v["cos_free"], v["cos_free_se"], "+"), pm(v["swap_share"], v["swap_share_se"]),
                             ln(v["len2_x"]), ln(v["len2_y"])])
        table(["gate", "layer", "cosine of the two operands' effects", "share separating (0,1) from (1,0)",
               "length, first operand", "length, second operand"], rows)


def lm_inplace(name="lm_inplace_coder3b_andor.json"):
    if not have(name):
        return
    r = load(name)
    print(f"### Pretrained LM: one coordinate at the gate lines ({name}; {r['n']} distinct prompts, accuracy {r['accuracy']:.2f})\n")
    cols = [("full_line", "whole line, all layers"), ("full_sites", "the readoff tokens, all layers"),
            ("dir_sites", "one coordinate from the flipped run"), ("mean_sites", "one coordinate to the other class mean"),
            ("perp_sites", "everything except that coordinate"), ("rand_sites", "random coordinate, moved as far")]
    rows = []
    for gate, lab in [("in", "input variable, at its value token (positive control)"), ("mid", "middle gate, at its line"),
                      ("out", "last gate, at its line")]:
        s_ = r.get(f"summary|{gate}|flip"); p_ = r.get(f"pooled|{gate}|flip")
        if s_:
            rows.append([lab, "share of the answer shift, mean ± s.e.", s_["n"]] + [f"{s_[k][0]:.2f} ± {s_[k][1]:.2f}" for k, _ in cols])
            rows.append([lab, "share, pooled over pairs", s_["n"]] + [f2(p_[k]) for k, _ in cols])
        s_ = r.get(f"summary|{gate}|same")
        if s_:
            rows.append([lab, "answer should not change: mean change of the logit difference", s_["n"]]
                        + [f"{s_[k][0]:+.2f} ± {s_[k][1]:.2f}" for k, _ in cols])
    table(["variable", "measure", "pairs"] + [l for _, l in cols], rows)
    recs = r["records"]
    if "val_base" not in recs[0]:
        return
    # Signed by the direction in which the edited variable changes (+1 if it goes from 0 to 1): a push that is
    # simply added to the answer gives the same number whether or not the circuit lets the variable matter.
    print("Shift of the logit difference in the direction of the variable's change (mean ± s.e.), and the share of "
          "answers that change, by whether the circuit says the answer should change:\n")
    rows = []
    for gate, lab in [("in", "input variable, at its value token"), ("mid", "middle gate, at its line"), ("out", "last gate, at its line")]:
        for case, cl in (("flip", "should change"), ("same", "should not change")):
            sel = [x for x in recs if x["gate"] == gate and x["case"] == case]
            if not sel:
                continue
            key = lambda x: x["gate"] if x["gate"] != "in" else x["role"]
            sg = np.array([x["val_src"][key(x)] - x["val_base"][key(x)] for x in sel], float)
            between = np.array([x["ld_src"] - x["ld_base"] for x in sel]) * sg
            distinct = len({frozenset((x["i"], x["j"])) for x in sel})
            ties = sum(x["ld_base"] == 0 or x["ld_src"] == 0 for x in sel)
            row = [lab, cl, f"{len(sel)} ({distinct} distinct; {ties} with a logit difference of exactly 0 on one side)",
                   f"{np.mean([abs(x['ld_base']) for x in sel]):.2f}", f"{between.mean():+.2f} ± {se(between):.2f}"]
            sd = lambda v: int(v > 0) - int(v < 0)
            for k, _ in cols:
                d = np.array([x["dld"][k] for x in sel]) * sg
                # an answer changes if the edited logit difference has the other sign; exactly 0 after the edit counts one half
                fl = np.mean([1.0 if sd(x["ld_base"] + x["dld"][k]) == -sd(x["ld_base"]) and sd(x["ld_base"]) != 0
                              else 0.5 if (x["ld_base"] + x["dld"][k] == 0) != (x["ld_base"] == 0) else 0.0 for x in sel])
                row.append(f"{d.mean():+.2f} ± {se(d):.2f} ({fl:.2f})")
            rows.append(row)
    table(["variable", "the answer", "pairs", "mean abs. logit difference before the edit", "between the two prompts"] + [l for _, l in cols], rows)
    print("The pairs were chosen before the tie rule of the other tables: a logit difference of exactly 0 counted as the answer 0. "
          "A pair used in both directions counts twice. The random coordinate is a new random direction at every layer and token.\n")


# ------------------------------------------------------------------------------------------- trained small model

LT = ["emb"] + [str(l) for l in range(8)]
TINY_TAGS = ("tiny_L8", "tiny_L8_s1", "tiny_L8_s2", "tiny_L8_inq")
TINY_NAMES = {"tiny_L8": "seed 0", "tiny_L8_s1": "seed 1", "tiny_L8_s2": "seed 2",
              "tiny_L8_inq": "control (named queries on inputs only)"}


def cell(d, key, cat):
    e = d.get(key, {}).get(cat)
    return (f2(e[0]), e[1]) if e else ("–", 0)


def tiny_behavior(tags=TINY_TAGS):
    print("### Small model: accuracy by depth of the queried gate\n")
    bs = {t: load(f"{t}_behavior.json") for t in tags if have(f"{t}_behavior.json")}
    rows = []
    for d in range(1, 10):
        row = [d]
        for t, b in bs.items():
            e = b.get(f"depth|{d}")
            full = b.get(f"depth_eager|{d}|{d}")
            row += [f"{e[0]:.3f}" if e else "–", e[1] if e else 0, f"{full[0]:.2f} ({full[1]})" if full else "–"]
        rows.append(row)
    table(["depth"] + [x for t in bs for x in (f"accuracy ({TINY_NAMES.get(t, t)})", "gates", "accuracy when the value needs the deepest operand (gates)")], rows)
    for t, b in bs.items():
        print(f"{TINY_NAMES.get(t, t)} ({t}): all gates {b['all'][0]:.3f} (n={b['all'][1]}); by gate type "
              + ", ".join(f"{k} {b[f'kind|{k}'][0]:.3f}" for k in ("AND", "OR", "XOR"))
              + "; depth-2 gates by type " + ", ".join(f"{k} {b[f'depth_kind|2|{k}'][0]:.3f}" for k in ("AND", "OR", "XOR") if f"depth_kind|2|{k}" in b)
              + (f"; a guess from the gate word alone is right for {b['guess|gate_word'][0]:.3f} of these gates, the more frequent value "
                 f"of the gate over all input assignments for {b['guess|shape'][0]:.3f}" if "guess|gate_word" in b else "") + "\n")


def tiny_wavefront(tag="tiny_L8"):
    if not have(f"{tag}_edge_readoff.json"):
        return
    e = load(f"{tag}_edge_readoff.json"); p = load(f"{tag}_probe.json")
    print(f"### Small model ({tag}): when does a value arrive?\n")
    print("Accuracy of one fixed readoff direction per layer at a token that uses the variable, by the depth of that variable\n")
    rows = [[("input" if d == 0 else f"depth {d}" + (" or more" if d == 6 else "")), e["acc"][f"dep|{d}"][1]] + [f2(x) for x in e["acc"][f"dep|{d}"][0]]
            for d in range(0, 7) if f"dep|{d}" in e["acc"]]
    table(["variable referred to", "tokens"] + LT, rows)
    print("(Layer 7 of a circuit token is read by nothing: only the answer queries have an output. Layer 6 is the last layer a reader can see.)\n")
    print("Held-out accuracy of a linear probe for the gate's value at the newline of the gate's own line\n")
    rows = []
    for d in range(1, 6):
        for k in ("AND", "OR", "XOR"):
            if f"{d}|{k}" in p["nl|own|0"]["by_depth_kind"]:
                rows.append([f"depth {d}", k, p["nl|own|0"]["by_depth_kind"][f"{d}|{k}"][1]]
                            + [f2(p[f"nl|own|{l}"]["by_depth_kind"][f"{d}|{k}"][0]) for l in range(-1, 8)])
    table(["gate", "type", "test lines"] + LT, rows)
    print("Cosine between the direction computed from operands of one depth and the pooled direction (first operand slot)\n")
    rows = [[("input" if k.split('|')[1] == "0" else f"depth {k.split('|')[1]}" + (" or more" if k.split('|')[1] == "4" else ""))] + [f2(x) for x in v]
            for k, v in e["cos_depth_pooled"].items() if k.startswith("arg1|")]
    table(["operand"] + LT, rows)
    print("Cosine between the directions of the two operand slots: " + " ".join(f2(x) for x in e["cos_arg1_arg2"]) + "\n")


def tiny_interventions(tag="tiny_L8", l0=3):
    if not have(f"{tag}_routes.json"):
        return
    r = load(f"{tag}_routes.json")
    print(f"### Small model ({tag}): one operand token of a reading gate, edit held from layer {l0} to the last layer\n")
    cats = [("self_flip", "reading gate should flip"), ("flip", "gates computed from it should flip"),
            ("self_same", "reading gate should stay"), ("desc_same", "gates computed from it should stay"),
            ("unrelated", "gates not computed from it"), ("edge_vs_node", "gates where edge and node counterfactuals differ")]
    modes = [("full", "whole vector from a run with the other value"), ("mean", "one coordinate set to the other value's mean"),
             ("dir", "one coordinate from that run"), ("perp", "everything except that coordinate"),
             ("rand", "a random coordinate, moved as far"), ("noise", "the token destroyed (random vector of the same norm)")]
    modes = [(m, lab) for m, lab in modes if f"edge|{m}|{l0}" in r]
    if "n_edits" in r:
        print(f"{r['n_edits']} edits; each column counts the gate answers of one kind that the unedited model gets right\n")
    else:
        nf, ns = r[f"edge|full|{l0}"]["self_flip"][1], r[f"edge|full|{l0}"]["self_same"][1]
        print(f"{nf + ns} edits whose reading gate the unedited model answers correctly ({nf} where the gate should flip, {ns} where "
              f"it should stay); each column counts the gate answers of one kind that the unedited model gets right\n")
    rows = [[lab] + [cell(r, f"edge|{m}|{l0}", c)[0] for c, _ in cats] for m, lab in modes]
    rows.append(["(number of readouts)"] + [cell(r, f"edge|full|{l0}", c)[1] for c, _ in cats])
    table(["edit"] + [lab for _, lab in cats], rows)
    if have(f"{tag}_routes_big.json"):
        b = load(f"{tag}_routes_big.json")
        bm = [("full", "whole vector from a run with the other value"), ("mean", "one coordinate set to the other value's mean"),
              ("dir", "one coordinate from that run"), ("perp", "everything except that coordinate"),
              ("rand", "a random coordinate, moved as far"), ("noise", "the token destroyed (random vector of the same norm)")]
        bm = [(m, lab) for m, lab in bm if f"edge|{m}|{l0}" in b]
        print(f"The same edits on a larger sample (2,000 circuits, {b.get('n_edits', '?')} edits; {tag}_routes_big.json), with binomial standard errors\n")

        def pm(e):
            return f"{e[0]:.2f} ± {np.sqrt(max(e[0] * (1 - e[0]), 0) / e[1]):.2f}" if e else "–"
        rows = [[lab] + [pm(b[f"edge|{m}|{l0}"].get(c)) for c, _ in cats[:5]] for m, lab in bm]
        rows.append(["(number of readouts)"] + [cell(b, f"edge|full|{l0}", c)[1] for c, _ in cats[:5]])
        table(["edit"] + [lab for _, lab in cats[:5]], rows)
        print("Larger sample: the reading gate flips when it should, by depth of the operand (number of cases in brackets)\n")
        rows = [[lab] + [f"{cell(b, f'edge|{m}|{l0}', f'self_flip|dep|{d}')[0]} ({cell(b, f'edge|{m}|{l0}', f'self_flip|dep|{d}')[1]})"
                         for d in range(0, 6)] for m, lab in bm]
        table(["edit", "input", "depth 1", "depth 2", "depth 3", "depth 4", "depth 5"], rows)
        print("Larger sample, one coordinate set to the other value's mean, by the kind of the reading gate: "
              + ", ".join("{} {} ({})".format(k, *cell(b, f"edge|mean|{l0}", f"self_flip|kind|{k}")) for k in ("AND", "OR", "XOR")) + "\n")
    print("The reading gate flips when it should, by depth of the operand (number of cases in brackets; small counts at depth 3 and 4, see the larger sample)\n")
    rows = [[lab] + [f"{cell(r, f'edge|{m}|{l0}', f'self_flip|dep|{d}')[0]} ({cell(r, f'edge|{m}|{l0}', f'self_flip|dep|{d}')[1]})"
                     for d in range(0, 5)] for m, lab in modes]
    table(["edit", "input", "depth 1", "depth 2", "depth 3", "depth 4"], rows)
    print("Same edits, starting layer varied: the reading gate flips when it should\n")
    l0s = [l for l in range(-1, 8) if f"edge|full|{l}" in r]
    rows = [[lab] + [cell(r, f"edge|{m}|{l}", "self_flip")[0] for l in l0s] for m, lab in modes]
    table(["edit held from layer"] + [LT[l + 1] for l in l0s], rows)
    print("Tokens of a gate's own line replaced at all layers by a run in which the gate has the other value\n")
    rows = []
    for rs, lab in [("nl", "newline"), ("arg1+arg2", "both operand tokens"), ("name+gate+arg1+arg2+nl", "whole line")]:
        k = f"node|{rs}|full|-1"
        rows.append([lab, f"{cell(r, k, 'self')[0]} ({cell(r, k, 'self')[1]})", f"{cell(r, k, 'flip')[0]} ({cell(r, k, 'flip')[1]})",
                     cell(r, k, "desc_same")[0], cell(r, k, "unrelated")[0]]
                    + [cell(r, k, f"flip|{d}")[0] for d in range(1, 5)])
    table(["tokens", "gate's own answer flips", "gates computed from it flip", "... stay when they should", "unrelated gates stay",
           "flip, gate at depth 1", "depth 2", "depth 3", "depth 4"], rows)


def tiny_node_edges(tag="tiny_L8", l0=3):
    if not have(f"{tag}_node_edges.json"):
        return
    r = load(f"{tag}_node_edges.json")
    print(f"### Small model ({tag}): changing a variable for all its readers (one coordinate at every use site, held from layer {l0})\n")
    print(f"{r['n_cases']} variables; scored against the circuit with the variable set to its other value\n")
    modes = [("all", "every use site of the variable"), ("one", "only its first use site"), ("rand", "every use site, random direction, same step")]
    rows = []
    for m, lab in modes:
        e = r[f"{m}|{l0}"]
        g = lambda k: f"{e[k][0]:.2f} ({e[k][1]})" if k in e else "–"
        rows.append([lab, g("flip"), g("desc_same"), g("unrelated"), g("flip|readers|1"), g("flip|readers|2"), g("flip|readers|3")])
    table(["edit", "dependants that should flip, flip", "dependants that should stay, stay", "unrelated gates stay",
           "should flip: variable has 1 reader", "2 readers", "3 or more readers"], rows)
    print("(The variable's own answer cannot change under these edits: its answer query sees only the tokens up to the end of "
          "its own line, and every use site is on a later line.)\n")
    e = r[f"all|{l0}"]
    rows = [[("input" if d == 0 else f"depth {d}"), f"{e[f'flip|dep|{d}'][0]:.2f}", e[f"flip|dep|{d}"][1]] for d in range(0, 6) if f"flip|dep|{d}" in e]
    table(["variable", "dependants that should flip, flip (every use site edited)", "cases"], rows)


def tiny_downstream(tag="tiny_L8"):
    if not have(f"{tag}_edge_readoff.json"):
        return
    e = load(f"{tag}_edge_readoff.json")["interv"]["3"]
    print(f"### Small model ({tag}): readoffs at later use sites after the held one-coordinate edit\n")
    names = [("ref_flip|dep|1", "refers to a depth-1 gate that should flip"), ("ref_flip|dep|2", "... depth-2 gate"),
             ("ref_flip|dep|3", "... depth-3 gate"), ("ref_flip|dep|4", "... depth 4 or more"),
             ("ref_flip_direct", "refers to the reading gate itself"), ("ref_flip_further", "refers to a gate further down"),
             ("ref_desc_same", "refers to a dependant that should stay"), ("ref_operand", "another reader of the same operand"),
             ("ref_unrelated", "refers to an unrelated variable")]
    names[6] = ("ref_desc_same", "refers to the reading gate or a dependant that should stay")
    rows = [[lab, int(e[k][1][6]), int(e[k][1][7])] + [f2(x) for x in e[k][0][1:]] for k, lab in names if k in e]
    table(["later token", "tokens (at layer 5)", "tokens (at layer 6)"] + [f"read at L{l}" for l in range(8)], rows)
    print("(Tokens whose readoff is wrong before the edit are left out, layer by layer, so the counts differ between "
          "layers; layer 7 is read by nothing.)\n")
    if "ref_operand" in e:
        v, n = e["ref_operand"][0][7], int(e["ref_operand"][1][7])
        print(f"Another reader of the same operand, read at layer 6: {int(round(v * n))} of {n} readoffs keep the old value.\n")


def tiny_single_layer(tag="tiny_L8"):
    if not have(f"{tag}_sweep.json"):
        return
    s = load(f"{tag}_sweep.json")
    print(f"### Small model ({tag}): edits at one layer only\n")
    print("Input variable, at its value token: gates that should flip and do\n")
    rows = [[lab] + [cell(s, f"input|val|{m}|{l}", "flip")[0] for l in range(-1, 8)]
            for m, lab in [("full", "whole vector"), ("dir", "one coordinate from the other run"), ("mean", "one coordinate to the other mean"),
                           ("perp", "everything except that coordinate"), ("rand", "random coordinate")]]
    table(["edit"] + LT, rows)
    print("Gate, tokens of its own line, whole vector: gates computed from it that should flip and do\n")
    rows = [[lab] + [cell(s, f"gate|{rs}|full|{l}", "flip")[0] for l in range(-1, 8)]
            for rs, lab in [("nl", "newline"), ("arg1", "first operand token"), ("arg2", "second operand token"),
                            ("arg1+arg2", "both operand tokens"), ("name+gate+arg1+arg2+nl", "whole line")]]
    table(["tokens"] + LT, rows)
    if have(f"{tag}_edge.json"):
        e = load(f"{tag}_edge.json")
        print("One operand token of a reading gate, whole vector, one layer: the reading gate flips when it should, by depth of the operand\n")
        rows = [[("input" if d == 0 else f"depth {d}"), cell(e, "full|3", f"self_flip|dep|{d}")[1]]
                + [cell(e, f"full|{l}", f"self_flip|dep|{d}")[0] for l in range(-1, 8)] for d in range(0, 5)]
        table(["operand", "cases"] + LT, rows)
        if "mean|3" in e:
            print("The same for the edit of one coordinate (set to the other value's mean) at one layer\n")
            rows = [[("input" if d == 0 else f"depth {d}"), cell(e, "mean|3", f"self_flip|dep|{d}")[1]]
                    + [cell(e, f"mean|{l}", f"self_flip|dep|{d}")[0] for l in range(-1, 8)] for d in range(0, 5)]
            table(["operand", "cases"] + LT, rows)
    if have(f"{tag}_das.json"):
        d = load(f"{tag}_das.json")
        print("Newline of the gate's own line, one layer: a learned direction (interchange training) against the class-mean direction; "
              "gates that should flip and do, held-out cases\n")
        rows = [["learned direction"] + [f2(d[str(l)]["das"].get("flip", [float("nan")])[0]) for l in range(8)],
                ["class-mean direction"] + [f2(d[str(l)]["meandiff"].get("flip", [float("nan")])[0]) for l in range(8)]]
        table(["direction"] + [f"L{l}" for l in range(8)], rows)


def tiny_seeds(tags=TINY_TAGS, l0=3):
    """The main numbers of the small-model analysis, side by side for the trained models."""
    tags = [t for t in tags if have(f"{t}_behavior.json")]
    if len(tags) < 2:
        return
    print(f"### Small model: the trained models side by side (edits held from layer {l0})\n")
    D = {t: {k: (load(f"{t}_{k}.json") if have(f"{t}_{k}.json") else None)
             for k in ("behavior", "routes", "routes_big", "edge_readoff", "node_edges", "probe", "named", "role_routes", "query_vars")}
         for t in tags}
    rows = []

    def add(label, fn):
        row = [label]
        for t in tags:
            try:
                row.append(fn(D[t]))
            except (KeyError, TypeError, IndexError):
                row.append("–")
        rows.append(row)

    def rb(d):
        return d["routes_big"] if d["routes_big"] else d["routes"]

    def sp(d, cl, mode, sub=("through_gates",)):
        e = d["role_routes"]["split"]["|".join((cl, mode) + sub)]
        return f"{e[0]:.2f} ± {e[1]:.2f}"

    add("accuracy, all gates", lambda d: f"{d['behavior']['all'][0]:.3f}")
    for dep in range(1, 5):
        add(f"accuracy, depth {dep}", lambda d, dep=dep: f"{d['behavior'][f'depth|{dep}'][0]:.3f}")
    add("accuracy, depth-2 XOR gates", lambda d: f"{d['behavior']['depth_kind|2|XOR'][0]:.3f}")
    add("named query (asked for in the curriculum), inputs", lambda d: f"{d['named']['named|0'][0]:.2f}")
    add("named query, depth-1 gates", lambda d: f"{d['named']['named|1'][0]:.2f}")
    add("named query, depth-2 gates", lambda d: f"{d['named']['named|2'][0]:.2f}")
    add("output head at a gate line's newline gives the gate's value, depth 2", lambda d: f"{d['named']['head_nl|2'][0]:.2f}")
    for dep, lab in ((0, "an input"), (1, "a depth-1 gate"), (2, "a depth-2 gate")):
        add(f"readoff at a use site that names {lab}, layer 6", lambda d, dep=dep: f2(d["edge_readoff"]["acc"][f"dep|{dep}"][0][7]))
    for dep, lab in ((0, "an input"), (1, "a depth-1 gate"), (2, "a depth-2 gate")):
        add(f"one coordinate at one use site that names {lab}, set to the other mean: reading gate flips when it should",
            lambda d, dep=dep: "{} ({})".format(*cell(rb(d), f"edge|mean|{l0}", f"self_flip|dep|{dep}")))
        add(f"... whole activation of that token from a run with the other value",
            lambda d, dep=dep: "{} ({})".format(*cell(rb(d), f"edge|full|{l0}", f"self_flip|dep|{dep}")))
    add("... reading gate stays when it should (all operands)", lambda d: "{} ({})".format(*cell(rb(d), f"edge|mean|{l0}", "self_same")))
    add("... random coordinate, moved as far (all operands)", lambda d: "{} ({})".format(*cell(rb(d), f"edge|rand|{l0}", "self_flip")))
    g = lambda e, k: f"{e[k][0]:.2f} ({e[k][1]})"
    add("every use site of a variable edited: gates that should flip, flip", lambda d: g(d["node_edges"][f"all|{l0}"], "flip"))
    add("... gates that should stay, stay", lambda d: g(d["node_edges"][f"all|{l0}"], "desc_same"))
    add("route (input reaches the last gate only through other gates): pairs", lambda d: d["role_routes"]["split"]["arg_in|frozen|through_gates"][2])
    add("... operand tokens that name an input, frozen: share of the effect that arrives", lambda d: sp(d, "arg_in", "frozen"))
    add("... operand tokens that name a gate, frozen", lambda d: sp(d, "arg_gate", "frozen"))
    add("... operand tokens that name a gate, alone", lambda d: sp(d, "arg_gate", "alone"))
    add("... newlines of gate lines, frozen", lambda d: sp(d, "nl", "frozen"))
    add("... newlines of gate lines, alone", lambda d: sp(d, "nl", "alone"))
    add("... every gate-line token except those naming inputs, frozen", lambda d: sp(d, "not_arg_in", "frozen"))
    add("... the same: the last gate still gives the flipped answer",
        lambda d: "{:.2f}".format(d["role_routes"]["answer_flips"]["not_arg_in|frozen|through_gates"][0]))
    add("... gate lines alone (the ceiling for that share of answers)",
        lambda d: "{:.2f}".format(d["role_routes"]["answer_flips"]["gate_lines|alone|through_gates"][0]))
    add("XOR gate read by an XOR gate: probe for the operand gate's value at the reader's answer query, layer 6",
        lambda d: f2(d["query_vars"]["xor_of_xor"]["probe"][7]))
    add("probe at the newline of a depth-1 XOR gate's line, layer 6", lambda d: f2(d["probe"]["nl|own|6"]["by_depth_kind"]["1|XOR"][0]))
    table(["measure"] + [TINY_NAMES.get(t, t) for t in tags], rows)


def tiny_role_routes(tags=TINY_TAGS):
    tags = [t for t in tags if have(f"{t}_role_routes.json")]
    if not tags:
        return
    print("### Small model: which tokens an input's effect passes through, by token class\n")
    print("One input is flipped so that the last gate's value changes (both runs answered correctly). 'frozen': the flipped run with a "
          "class of tokens, on every gate line, held at its activations from the unflipped run at every layer. 'alone': the unflipped "
          "run with only that class taken from the flipped run. Entries: share of the change in the last gate's logit difference that "
          "arrives, mean ± standard error over circuits; in brackets the share of circuits in which the last gate then gives the "
          "flipped run's answer.\n")
    classes = [("arg_in", "operand tokens that name an input"), ("arg_gate", "operand tokens that name a gate"),
               ("arg", "all operand tokens"), ("nl", "newlines of gate lines"), ("gate", "gate words"), ("name", "name tokens of gate lines"),
               ("not_arg_in", "every gate-line token except operand tokens that name an input"),
               ("last_line", "the last gate's line"), ("earlier_gate_lines", "the gate lines before it"),
               ("gate_lines", "all gate lines"), ("in_other", "input lines, except the flipped value token")]
    for sub, lab in ((("through_gates",), "pairs in which the flipped input reaches the last gate only through other gates"), ((), "all pairs")):
        for mode in ("frozen", "alone"):
            print(f"{mode}; {lab}\n")
            rows = []
            for cl, cn in classes:
                row = [cn]
                for t in tags:
                    r = load(f"{t}_role_routes.json")
                    k = "|".join((cl, mode) + sub)
                    e, f = r["split"].get(k), r["answer_flips"].get(k)
                    row.append(f"{e[0]:+.2f} ± {e[1]:.2f} ({f[0]:.2f})" if e else "–")
                rows.append(row)
            r0 = {t: load(f"{t}_role_routes.json") for t in tags}
            rows.append(["(pairs)"] + [r0[t]["split"]["|".join(("arg_in", mode) + sub)][2] for t in tags])
            table(["tokens"] + [TINY_NAMES.get(t, t) for t in tags], rows)
    print("By depth of the last gate, pairs that reach it only through other gates: share that arrives with the operand tokens that name "
          "a gate frozen / with those tokens alone / with every gate-line token except input-naming operand tokens frozen\n")
    rows = []
    for t in tags:
        r = load(f"{t}_role_routes.json")["split"]
        for d in (2, 3, 4):
            ks = [f"{cl}|{mode}|through_gates|dep|{d}" for cl, mode in (("arg_gate", "frozen"), ("arg_gate", "alone"), ("not_arg_in", "frozen"))]
            if ks[0] in r:
                rows.append([TINY_NAMES.get(t, t), f"depth {d}" + (" or more" if d == 4 else ""), r[ks[0]][2]] + [f"{r[k][0]:+.2f} ± {r[k][1]:.2f}" for k in ks])
    table(["model", "last gate", "pairs", "gate-naming operand tokens frozen", "... alone", "all but input-naming operand tokens frozen"], rows)
    print("Attention of a gate's answer query, summed over the tokens of a category, mean over heads and queries; gates of depth 2\n")
    for t in tags:
        r = load(f"{t}_role_routes.json")["query_attention"]
        names = [("gate", "own line: gate word"), ("arg1", "own line: first operand token"), ("arg2", "own line: second operand token"),
                 ("nl", "own line: newline"), ("in_val", "value tokens of operands that are inputs"),
                 ("op_gate", "operand gates' lines: gate word"), ("op_arg1", "operand gates' lines: first operand token"),
                 ("op_arg2", "operand gates' lines: second operand token"), ("op_nl", "operand gates' lines: newline"), ("other", "everything else")]
        rows = [[lab] + [f2(float(np.mean(x))) for x in r[f"dep2|{k}"]] for k, lab in names if f"dep2|{k}" in r]
        print(f"{TINY_NAMES.get(t, t)}\n")
        table(["the answer query attends to"] + [f"layer {l}" for l in range(8)], rows)


def tiny_named(tags=TINY_TAGS):
    tags = [t for t in tags if have(f"{t}_named.json")]
    if not tags:
        return
    print("### Small model: what the curriculum asked for (named queries), and the output head away from the answer queries\n")
    rows = []
    for what, lab in (("named", "named query: value of the variable, asked by name after the circuit"),
                      ("head_use_site", "output head at an operand token: value of the variable it names"),
                      ("head_nl", "output head at a gate line's newline: the gate's value"),
                      ("answer", "the answer query")):
        for t in tags:
            r = load(f"{t}_named.json")
            rows.append([lab, TINY_NAMES.get(t, t)] + [(f"{r[f'{what}|{d}'][0]:.2f}" if f"{what}|{d}" in r else "–") for d in range(6)])
    table(["reading", "model", "input", "depth 1", "depth 2", "depth 3", "depth 4", "depth 5 or more"], rows)
    for t in tags:
        r = load(f"{t}_named.json")
        print(f"{TINY_NAMES.get(t, t)}: the newline head and the answer query give the same answer for {r['head_nl_agrees_with_answer'][0]:.3f} "
              f"of {r['head_nl_agrees_with_answer'][1]} gates; gates per depth " + ", ".join(str(r[f"answer|{d}"][1]) for d in range(1, 6)) + "\n")


def tiny_query_vars(tags=TINY_TAGS):
    tags = [t for t in tags if have(f"{t}_query_vars.json")]
    if not tags:
        return
    print("### Small model: at a gate's answer query\n")
    print("Value of the gate's operand read at the gate's answer query (probe: logistic regression; fitted on separate circuits), by layer\n")
    rows = []
    for t in tags:
        r = load(f"{t}_query_vars.json")
        for k, lab in (("in", "operand is an input"), ("gate", "operand is a gate")):
            for what in ("probe", "mean_dir"):
                v = [np.mean([r["readoff"][f"{k}|slot{s_}|{l}"][what] for s_ in (0, 1)]) for l in range(-1, 8)]
                rows.append([TINY_NAMES.get(t, t), lab, "probe" if what == "probe" else "class-mean direction"] + [f2(float(x)) for x in v])
        x = r.get("xor_of_xor", {})
        if "probe" in x:
            rows.append([TINY_NAMES.get(t, t), f"XOR gate read by an XOR gate ({x['n_test']} test tokens)", "probe"] + [f2(v) for v in x["probe"]])
            rows.append([TINY_NAMES.get(t, t), "XOR gate read by an XOR gate", "class-mean direction"] + [f2(v) for v in x["mean_dir"]])
    table(["model", "operand", "readoff"] + LT, rows)
    print("Edit at the answer query: the coordinate along the class-mean direction of the operand's value set to the other value's mean, "
          "from layer 0 on; answers that follow the circuit with that one edge changed (both operand slots pooled)\n")
    rows = []
    for t in tags:
        r = load(f"{t}_query_vars.json")["edit"]
        for k, lab in (("in", "operand is an input"), ("gate", "operand is a gate")):
            for mode, ml in (("mean", "class-mean direction"), ("rand", "random direction, same step")):
                def pool(cat):
                    es = [r[f"{k}|slot{s_}|{mode}|0"].get(cat) for s_ in (0, 1)]
                    es = [e for e in es if e]
                    n = sum(e[1] for e in es)
                    return f"{sum(e[0] * e[1] for e in es) / n:.2f} ({n})" if n else "–"
                rows.append([TINY_NAMES.get(t, t), lab, ml, pool("flip|AND"), pool("flip|OR"), pool("flip|XOR"), pool("stay")])
    table(["model", "operand", "direction", "should flip, reader is AND", "reader is OR", "reader is XOR", "should stay"], rows)


def tiny_trace(tag="tiny_L8", max_depth=5):
    """One token at one layer taken from a run with one input flipped (the same aggregation as the figure)."""
    if not have(f"{tag}_trace.json"):
        return
    t = load(f"{tag}_trace.json")
    L = max(int(k.split("|")[2]) for k in t if not k.startswith("D")) + 1

    def agg(prefixes, role):
        tot, n = np.zeros(L + 1), 0
        for k, (v, c) in t.items():
            if k.startswith("D"):
                continue
            lab, r, l = k.split("|")
            if r == role and any(lab == p or (p.endswith("*") and lab.startswith(p[:-1])) for p in prefixes):
                tot[int(l) + 1] += v * c
                if int(l) == 0:
                    n += c
        return (tot / n if n else np.full(L + 1, np.nan)), n

    spec = [("flipped input, value token", ["flipped"], "val"), ("flipped input, newline", ["flipped"], "nl")]
    for d in range(1, max_depth + 1):
        for role, rn in (("arg1", "first operand token"), ("arg2", "second operand token"), ("nl", "newline")):
            spec.append((f"depth-{d} gate on the path, {rn}", [f"path{d}"], role))
    for role, rn in (("arg1", "first operand token"), ("arg2", "second operand token"), ("nl", "newline")):
        spec.append((f"last gate, {rn}", ["out*"], role))
    for role, rn in (("arg2", "second operand token"), ("nl", "newline")):
        spec.append((f"gates off the path, {rn}", ["off*"], role))
    print(f"### Small model ({tag}): share of the answer shift recovered by taking one token at one layer from a run with one input flipped\n")
    rows = []
    for name, pre, role in spec:
        m, n = agg(pre, role)
        if n >= 10:
            rows.append([name, n] + [f2(float(x)) for x in m])
    table(["token", "cases", "embedding"] + [f"layer {l}" for l in range(L)], rows)


def tiny_own_line(tags=TINY_TAGS):
    """Tokens of a gate's own line replaced at all layers, for every trained model."""
    tags = [t for t in tags if have(f"{t}_routes.json") and "node|nl|full|-1" in load(f"{t}_routes.json")]
    if not tags:
        return
    print("### Small model: tokens of a gate's own line replaced at all layers by a run in which the gate has the other value, "
          "every trained model\n")
    print("Share of the gates computed from the gate that flip when they should (number of gate answers), then the same by the "
          "depth of the gate whose line is replaced.\n")
    rows = []
    for t in tags:
        r = load(f"{t}_routes.json")
        for rs, lab in [("nl", "newline"), ("arg1+arg2", "both operand tokens")]:
            k = f"node|{rs}|full|-1"
            rows.append([TINY_NAMES.get(t, t), lab, f"{cell(r, k, 'flip')[0]} ({cell(r, k, 'flip')[1]})"]
                        + [f"{cell(r, k, f'flip|{d}')[0]} ({cell(r, k, f'flip|{d}')[1]})" for d in range(1, 5)])
    table(["model", "tokens", "gates computed from it flip", "gate at depth 1", "depth 2", "depth 3", "depth 4"], rows)


def tiny_trace_newlines(tags=TINY_TAGS):
    """The newline of a gate on the path, one layer, for every trained model that has a trace."""
    tags = [t for t in tags if have(f"{t}_trace.json")]
    if not tags:
        return
    print("### Small model: the newline of a gate on the path, taken at one layer from the run with one input flipped, "
          "every trained model\n")
    print("Share of the answer shift recovered (number of cases), by the depth of the gate.\n")
    rows = []
    for t in tags:
        tr = load(f"{t}_trace.json")
        L = max(int(k.split("|")[2]) for k in tr if not k.startswith("D")) + 1
        for d in (1, 2):
            if f"path{d}|nl|0" in tr:
                rows.append([TINY_NAMES.get(t, t), f"depth {d}", tr[f"path{d}|nl|0"][1]] + [f2(tr[f"path{d}|nl|{l}"][0]) for l in range(L)])
    table(["model", "gate", "cases"] + [f"layer {l}" for l in range(L)], rows)


def tiny_attention(tag="tiny_L8"):
    if not have(f"{tag}_attention.json"):
        return
    print(f"### Small model ({tag}): attention from an operand token to the line that defines the variable it names\n")
    print("Largest head per layer (attention averaged over cases first); both operand slots averaged\n")
    a = load(f"{tag}_attention.json")
    labels = [("name", "name token"), ("val", "value token (variable is an input)"), ("gate", "gate word (variable is a gate)"),
              ("arg1", "first operand token of that line"), ("arg2", "second operand token of that line"), ("nl", "newline")]
    rows = []
    for kr, lab in labels:
        m = (np.array(a[f"arg1|op1|{kr}"]) + np.array(a[f"arg2|op2|{kr}"])) / 2     # layers x heads
        rows.append([lab] + [f2(float(x)) for x in m.max(1)])
    L = len(rows[0]) - 1
    table(["attends to"] + [str(l) for l in range(L)], rows)
    rows = []
    for kr, lab in labels:
        m = (np.array(a[f"nl|op1|{kr}"]) + np.array(a[f"nl|op2|{kr}"])) / 2
        rows.append([lab] + [f2(float(x)) for x in m.max(1)])
    print("Same, from the newline of the reading gate's line to the lines that define its operands\n")
    table(["attends to"] + [str(l) for l in range(L)], rows)


def tiny_development(tag="tiny_L8"):
    import glob, re
    steps = sorted(int(re.search(r"step(\d+)", f).group(1)) for f in glob.glob(os.path.join(R, f"{tag}_dev2_step*.json")))
    if not steps:
        return
    print(f"### Small model ({tag}): checkpoints during training\n")
    rows = []
    for st in steps:
        d = load(f"{tag}_dev2_step{st}.json")
        b, r, e = d["behavior"], d["routes"], d["edge_readoff"]
        rows.append([st] + [f2(b.get(f"depth|{k}", [float("nan")])[0]) for k in (2, 3, 4, 6)]
                    + [cell(r, "edge|mean|3", "self_flip")[0], cell(r, "edge|dir|3", "self_flip")[0], cell(r, "edge|perp|3", "self_flip")[0],
                       cell(r, "node|nl|full|-1", "flip")[0], cell(r, "node|arg1+arg2|full|-1", "flip")[0],
                       f2(e["acc"]["dep|1"][0][6]), f2(e["acc"]["dep|2"][0][7])])
    table(["step", "accuracy depth 2", "depth 3", "depth 4", "depth 6", "use site, one coordinate to the other mean: reading gate flips",
           "one coordinate from the other run", "everything except it", "newline of own line, whole vector: dependants flip",
           "both operand tokens of own line: dependants flip", "readoff of depth-1 operands at layer 5", "depth-2 operands at layer 6"], rows)


def lm_ranges_second_draw():
    lm_ranges(anova="lm_anova_coder3b_allcells_shots8.json", op="lm_operands_coder3b_allcells_shots8.json")


# ------------------------------------------------------------------------------------------------ larger models
# Runs under the llama.cpp wrapper (src/lm_gguf.py) on quantised files; the 3B model is run again there as the baseline.

BIG = [("coder3b_q8", "Qwen2.5-Coder-3B, 8-bit"), ("coder7b_q8", "Qwen2.5-Coder-7B, 8-bit"),
       ("coder14b_q5", "Qwen2.5-Coder-14B, 5-bit"), ("coder32b_iq3", "Qwen2.5-Coder-32B, 3-bit"),
       ("phi4_q5", "Phi-4, 5-bit")]


def _pts(raw):
    ld = np.array([x[0] for x in raw], dtype=float); y = np.array([x[1] for x in raw])
    return np.where(ld == 0, 0.5, ((ld > 0) == (y == 1)).astype(float))


def big_behavior():
    """Accuracy by depth for each model size, on the same prompts."""
    files = [(tag, label, f"lm_behavior_{tag}_mixed_n100.json") for tag, label in BIG]
    files = [(t, l, f) for t, l, f in files if have(f)]
    if not files:
        return
    print("### Larger models: accuracy by depth\n")
    print("AND, OR and XOR mixed, sequential names, 4 solved examples (the first draw), 50 pairs of prompts per depth; the same "
          "prompts for every model. A pair is two prompts that differ in one input and in the answer. The standard error of an "
          "accuracy is over the pairs (the two members of a pair are not independent).\n")
    rows = []
    for tag, label, f in files:
        b = load(f)["res"]
        for d in sorted(b, key=int):
            v = b[d]; pts = _pts(v["raw"]); pp = (pts[0::2] + pts[1::2]) / 2
            rows.append([label, d, len(pp), f2(pts.mean()), f2(se(pp)), f2(float(((pts[0::2] == 1) & (pts[1::2] == 1)).mean())),
                         f2(v["auc"]), f2(v["pair_order"]), f2(v["pair_ld_shift"]), v["n_ties"]])
    table(["model", "depth", "pairs", "accuracy", "s.e.", "both right", "AUROC", "pair ordered right", "mean logit shift", "ties"], rows)
    # the same items for every model?
    texts = None
    same = True
    for tag, label, f in files:
        r = load(f)["res"]
        key = [(d, [(x[1], x[2]) for x in r[d]["raw"]]) for d in sorted(r, key=int)]
        if texts is None:
            texts = key
        same &= key == texts
    print(f"The answers and gate signatures of the items are the same in every file: {same}.\n")
    # by the gate of the last line
    rows = []
    for tag, label, f in files:
        b = load(f)["res"]
        for d in sorted(b, key=int):
            raw = b[d]["raw"]; pts = _pts(raw)
            out = {}
            for k, x in enumerate(raw):
                out.setdefault(x[2].split(">")[-1], []).append(pts[k])
            xor = [pts[k] for k, x in enumerate(raw) if "XOR" in x[2]]; noxor = [pts[k] for k, x in enumerate(raw) if "XOR" not in x[2]]
            rows.append([label, d] + [f"{f2(float(np.mean(out[g])))} ({len(out[g])})" if g in out else "–" for g in ("AND", "OR", "XOR")]
                        + [f"{f2(float(np.mean(noxor)))} ({len(noxor)})" if noxor else "–", f"{f2(float(np.mean(xor)))} ({len(xor)})" if xor else "–"])
    table(["model", "depth", "last gate AND", "last gate OR", "last gate XOR", "no XOR anywhere", "an XOR somewhere"], rows)
    # more prompts where they were run
    rows = []
    for tag, label in BIG:
        for f, what in ((f"lm_behavior_{tag}_mixed_n300.json", "150 pairs"), (f"lm_behavior_{tag}_mixed_shots8.json", "other solved examples (seed 8)"),
                        (f"lm_behavior_{tag}_mixed_shots9.json", "other solved examples (seed 9)"),
                        (f"lm_behavior_{tag}_andor.json", "AND and OR only"), (f"lm_behavior_{tag}_xor.json", "XOR only"),
                        (f"lm_behavior_{tag}_mixed_shots12.json", "12 solved examples"), (f"lm_behavior_{tag}_mixed_shots24.json", "24 solved examples")):
            if not have(f):
                continue
            b = load(f)["res"]
            rows.append([label, what] + [f"{f2(_pts(b[d]['raw']).mean())} ({len(b[d]['raw']) // 2})" if d in b else "–" for d in "1234"])
    if rows:
        print("Other samples and prompts (accuracy, with the number of pairs):\n")
        table(["model", "run", "depth 1", "depth 2", "depth 3", "depth 4"], rows)


def big_forms():
    """Every two-level form, exhaustively: accuracy against the best weighted count, and the terms of the logit difference."""
    files = [(tag, label, f"lm_depth2_forms_{tag}.json") for tag, label in BIG]
    files = [(t, l, f) for t, l, f in files if have(f)]
    if not files:
        return
    print("### Larger models: every two-level form, all prompts\n")
    print("out = G2(mid, c), mid = G1(a, b), written G1>G2. 96 prompts per form (12 placements of the lines, 8 assignments each). "
          "'count' is the best accuracy that a threshold on any weighted count of the three inputs reaches on the form.\n")
    forms = load(files[0][2])["forms"]
    rows = []
    for tag, label, f in files:
        r = load(f)
        rows.append([label] + [f2(r["form"][fm]["accuracy"]) for fm in forms] + [f2(r["accuracy"]), r["n_ties"]])
    rows.append(["best weighted count"] + [f2(load(files[0][2])["form"][fm]["best_count_acc"]) for fm in forms] + ["", ""])
    table(["model"] + forms + ["all", "ties"], rows)
    print("Groups (of 12 per form) with all 8 assignments right:\n")
    rows = []
    for tag, label, f in files:
        r = load(f)
        cnt = {fm: 0 for fm in forms}
        for k, g in r["groups"].items():
            fm = ">".join(k.split("|")[:2])
            cnt[fm] += g["accuracy"] == 1.0
        rows.append([label] + [cnt[fm] for fm in forms])
    table(["model"] + forms, rows)
    print("Cosine between the 7 terms of the logit difference and those of the right answer (mean over the 12 groups of a form), "
          "and, below, the share of the variance of the logit difference in the single inputs (the circuit's own share in brackets):\n")
    rows = []
    for tag, label, f in files:
        r = load(f)
        rows.append([label, "cosine"] + [f"{r['form'][fm]['cos_with_circuit']:+.2f}" for fm in forms])
        rows.append([label, "single inputs"] + [f"{f2(r['form'][fm]['share_single'])} ({f2(r['form'][fm]['circuit_share_single'])})" for fm in forms])
        rows.append([label, "second level"] + [f"{r['form'][fm]['level2']:+.2f}" for fm in forms])
    table(["model", "quantity"] + forms, rows)
    print("'second level' is the interaction between the middle gate's value and c in the logit difference, ld(1,1) - ld(1,0) - "
          "ld(0,1) + ld(0,0) over the cell means of a group, averaged over groups: positive for a last AND, negative for a last "
          "OR and a last XOR in a model that computes the last gate from the middle gate's value.\n")
    if all("mid_share" in load(f)["form"][forms[0]] for _, _, f in files):
        print("Does the answer depend on a and b through the middle gate's value alone? Every form is a function of the count "
              "a + b and of c, so right answers do not show a stored gate value. With c held fixed, the share of the variance of "
              "the logit difference over the four assignments of (a, b) that the value of a gate on (a, b) accounts for, pooled "
              "over c and the 12 groups. If the answer depends on (a, b) through the form's own middle gate alone, that gate has 1 "
              "(and the other of AND and OR has 0.11, XOR 0.33; with XOR as the middle gate AND and OR have 0.33). A logit "
              "difference that is linear in the count gives 0.67 for AND, 0.67 for OR and 0 for XOR whatever the gate word.\n")
        rows = []
        for tag, label, f in files:
            r = load(f)
            for g in ("AND", "OR", "XOR"):
                rows.append([label, f"value of {g}"] + [f2(r["form"][fm]["mid_share"][g]) + (" *" if fm.split(">")[0] == g else "") for fm in forms])
        table(["model", "share that goes through the"] + forms, rows)
        print("\\* the form's own middle gate.\n")
        print("Mean logit difference by c and by the number of the middle gate's operands that are 1 (mean over the 12 groups):\n")
        rows = []
        for tag, label, f in files:
            r = load(f)
            for fm in forms:
                d = r["form"][fm]["ld_by_count"]
                rows.append([label, fm] + [f"{d[f'c{c_}|{k}']:+.2f}" for c_ in (0, 1) for k in (0, 1, 2)])
        table(["model", "form", "c=0: none", "c=0: one", "c=0: both", "c=1: none", "c=1: one", "c=1: both"], rows)
    print("Accuracy by the cell (middle gate's value, c), with the right answer of the cell:\n")
    rows = []
    for tag, label, f in files:
        r = load(f)
        for fm in forms:
            c = r["form"][fm]["cells"]
            rows.append([label, fm] + [f"{f2(c[k]['right'])} → {c[k]['answer']} ({c[k]['n']}; ld {c[k]['ld']:+.2f})" for k in ("00", "01", "10", "11")])
    table(["model", "form", "mid 0, c 0", "mid 0, c 1", "mid 1, c 0", "mid 1, c 1"], rows)
    print("Mean terms of the logit difference (the right answer's term in brackets; a term is the coefficient of "
          "(-1)^(number of the subset's inputs that are 1), so a negative term of one input means the answer rises with it):\n")
    rows = []
    for tag, label, f in files:
        r = load(f)
        for fm in forms:
            d = r["form"][fm]
            rows.append([label, fm] + [f"{d['mean_term'][s_]:+.2f} ({d['circuit_term'][s_]:+.3f})" for s_ in r["subsets"]])
    table(["model", "form"] + load(files[0][2])["subsets"], rows)


def big_route():
    """The share of an input's effect that passes through the gate lines, by model size."""
    names = [f"lm_paths_{tag}_mixed.json" for tag, _ in BIG if have(f"lm_paths_{tag}_mixed.json")]
    if not names:
        return
    lm_paths(names=tuple(names), title="### Larger models: route split (whole lines, all layers)\n")
    rows = []
    for tag, label in BIG:
        if not have(f"lm_paths_{tag}_mixed.json"):
            continue
        recs = load(f"lm_paths_{tag}_mixed.json")["paths"]
        for kind in ("inner", "outer"):
            sel = [x for x in recs if x["kind"] == kind]
            if sel:
                tot = [x["eff"]["direct"] + x["eff"]["via_gates"] for x in sel]
                rows.append([label, kind, len(sel), f"{np.mean(tot):.2f} ± {se(tot):.2f}",
                             f"{np.mean([abs(x['ld_src'] - x['ld_base']) for x in sel]):.2f}"])
    print("The two routes need not add up to 1 (they interact). Their sum, and the size of the answer shift being split "
          "(mean |logit difference of the flipped prompt minus that of the base prompt|):\n")
    table(["model", "flipped input feeds", "pairs", "avoiding + through", "mean shift"], rows)


def big_classes():
    """Does a token hold the middle gate's value or the count of its operands?  From the saved two-level states."""
    files = [(tag, label, sfx, f"lm_depth2_classes_{tag}{sfx}.json") for tag, label in BIG for sfx in ("", "_xorlast", "_shots8")]
    files = [x for x in files if have(x[3])]
    if not files:
        return
    print("### Larger models: the middle gate's value, or a count of its operands?\n")
    print("With c held fixed, the four assignments of (a, b) give four states of a token. 'own gate' is the share of their "
          "variance that the value of the form's middle gate accounts for, 'other gate' the same for the other of AND and OR, "
          "'XOR' for the parity of a and b. A token that holds only the gate's value gives 1 for its own gate, 0.11 for the other "
          "gate and 0.33 for XOR; a count of the operands on one direction gives 0.67, 0.67 and 0; separate, orthogonal codes for a "
          "and b of equal length give 0.33, 0.33 and 0 (src/lm_depth2_classes.py --selftest 1 prints these from made-up states). "
          "t is where the mean state of the assignments with one operand at 1 lies between the states with none and with both "
          "(0.5 for a count, 0 if it looks like none, 1 if it looks like both), pooled over the groups and the two values of c "
          "as a ratio of sums.\n")
    for tag, label, sfx, f in files:
        r = load(f)
        NL = r["n_layers"]
        ls = sorted({int(round(x * (NL - 1))) for x in (0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0)})
        print(f"{label}{' (forms with an XOR as the last gate)' if sfx == '_xorlast' else ' (other solved examples)' if sfx == '_shots8' else ''}; "
              f"{f}; {NL} layers. The logit difference: "
              + "; ".join(f"{fm}: own gate {r['ld'][fm]['share'][fm.split('>')[0]]:.2f}, other gate "
                          f"{r['ld'][fm]['share']['OR' if fm.split('>')[0] == 'AND' else 'AND']:.2f}, XOR {r['ld'][fm]['share']['XOR']:.2f}, "
                          f"t {r['ld'][fm]['t']:.2f} (in the cells where the last gate lets the middle gate through: {r['ld'][fm]['t_open']:.2f})"
                          for fm in r["forms"]) + "\n")
        rows = []
        lab = dict(mid_arg2="middle gate's line, second operand", mid_nl="middle gate's line, newline",
                   mid_use="token naming the middle gate in the last line", c_use="token naming c in the last line",
                   out_nl="last gate's line, newline", ans="last prompt token")
        for pos in r["positions"]:
            for fm in r["forms"]:
                d = r["act"][pos][fm]; own = fm.split(">")[0]; oth = "OR" if own == "AND" else "AND"
                rows.append([lab[pos], fm, "own gate"] + [f2(d["share"][own][l]) for l in ls])
                rows.append([lab[pos], fm, "other gate"] + [f2(d["share"][oth][l]) for l in ls])
                rows.append([lab[pos], fm, "XOR"] + [f2(d["share"]["XOR"][l]) for l in ls])
                rows.append([lab[pos], fm, "t"] + [f2(d["t"][l]) for l in ls])
        table(["token", "form", "quantity"] + [f"layer {l}" for l in ls], rows)
        # the largest value of 'own gate' at each token, and what the other gate has there
        rows = []
        for pos in r["positions"]:
            for fm in r["forms"]:
                d = r["act"][pos][fm]; own = fm.split(">")[0]; oth = "OR" if own == "AND" else "AND"
                l = int(np.argmax(d["share"][own]))
                rows.append([lab[pos], fm, l, f2(d["share"][own][l]), f2(d["share"][oth][l]), f2(d["share"]["XOR"][l]), f2(d["t"][l]),
                             f2(d["off"][l]), f2(d["ab_split"][l])])
        print("The layer where 'own gate' is largest:\n")
        table(["token", "form", "layer", "own gate", "other gate", "XOR", "t", "off the line", "distance between (1,0) and (0,1)"], rows)


def big_direction():
    """One held-out direction per token and layer for the middle gate's value, and what lies along it."""
    from lm_depth2_classes import along
    files = [(tag, label, sfx, f"lm_depth2_classes_{tag}{sfx}.json") for tag, label in BIG for sfx in ("", "_xorlast", "_shots8")]
    files = [x for x in files if have(x[3]) and "direction" in load(x[3])]
    if not files:
        return
    print("### Larger models: a read-off direction for the middle gate's value\n")
    print("For each placement of the middle gate (its two input lines in order, its slot in the last line) a direction is "
          "taken from the prompts whose middle gate reads ANOTHER pair of input lines: the sum over those placements of the pair "
          "term of (a, b) with AND as the middle gate minus the pair term with OR. Every state of the placement is projected "
          "on it. 'own gate' and 'other gate' are the shares of the variance of the projection over the four assignments of "
          "(a, b), within c, that the value of the form's middle gate and of the other of AND and OR account for (a stored "
          "value: 1 and 0.11; a count: 0.67 and 0.67). t is where the projection with one operand at 1 lies between none (0) "
          "and both (1): a stored value gives 0 under AND and 1 under OR, a count 0.5 under both. 'one threshold' is the area "
          "under the curve for telling the gate's value 1 from 0 over both gate words at once, the projections centred on the "
          "placement's 16 prompts. 'of the variance' is the share of the token's variance over (a, b) that lies on the "
          "direction. 'same as own' is the cosine between the held-out direction and the placement's own vector.\n")
    lab = dict(mid_arg2="middle gate's line, second operand", mid_nl="middle gate's line, newline",
               mid_use="token naming the middle gate in the last line", c_use="token naming c in the last line",
               out_nl="last gate's line, newline", ans="last prompt token")
    for tag, label, sfx, f in files:
        r = load(f)["direction"]
        NL = r["n_layers"]
        ls = sorted({int(round(x * (NL - 1))) for x in (0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0)})
        fA, fO = r["forms"]
        print(f"{label}{' (forms with an XOR as the last gate)' if sfx == '_xorlast' else ' (other solved examples)' if sfx == '_shots8' else ''}; "
              f"{f}; {NL} layers; forms {fA} and {fO}.\n")
        rows = []
        for pos in r["pos"]:
            o = r["pos"][pos]["D"]
            tA, _ = along(o["means"][fA], fA); tO, _ = along(o["means"][fO], fO)
            rows.append([lab[pos], f"own gate, {fA}"] + [f2(o["share"][fA]["AND"][l]) for l in ls])
            rows.append([lab[pos], f"own gate, {fO}"] + [f2(o["share"][fO]["OR"][l]) for l in ls])
            rows.append([lab[pos], f"other gate, {fA}"] + [f2(o["share"][fA]["OR"][l]) for l in ls])
            rows.append([lab[pos], f"other gate, {fO}"] + [f2(o["share"][fO]["AND"][l]) for l in ls])
            rows.append([lab[pos], f"t, {fA}"] + [f"{tA[l]:+.2f}" for l in ls])
            rows.append([lab[pos], f"t, {fO}"] + [f"{tO[l]:+.2f}" for l in ls])
            rows.append([lab[pos], "one threshold"] + [f2(o["auc"][l]) for l in ls])
            rows.append([lab[pos], f"of the variance, {fA}"] + [f3(o["frac_var"][fA][l]) for l in ls])
            rows.append([lab[pos], f"of the variance, {fO}"] + [f3(o["frac_var"][fO][l]) for l in ls])
            rows.append([lab[pos], "same as own"] + [f"{o['cos_own'][l]:+.2f}" for l in ls])
        table(["token", "quantity"] + [f"layer {l}" for l in ls], rows)
        # the layer at which the direction is there: the first layer with both own shares above 0.9
        rows = []
        for pos in r["pos"]:
            o = r["pos"][pos]["D"]
            ok = [l for l in range(NL) if o["share"][fA]["AND"][l] > 0.9 and o["share"][fO]["OR"][l] > 0.9]
            best = int(np.argmax([min(o["share"][fA]["AND"][l], o["share"][fO]["OR"][l]) for l in range(NL)]))
            tA, _ = along(o["means"][fA], fA); tO, _ = along(o["means"][fO], fO)
            rows.append([lab[pos], ok[0] if ok else "none", len(ok), best, f2(o["share"][fA]["AND"][best]), f2(o["share"][fO]["OR"][best]),
                         f2(o["share"][fA]["OR"][best]), f2(o["share"][fO]["AND"][best]), f"{tA[best]:+.2f}", f"{tO[best]:+.2f}",
                         f2(o["auc"][best]), f"{o['cos_own'][best]:+.2f}"])
        print("Layers at which both forms have 'own gate' above 0.9, and the layer where the smaller of the two is largest:\n")
        table(["token", "first layer above 0.9", "layers above 0.9", "best layer", f"own gate, {fA}", f"own gate, {fO}",
               f"other gate, {fA}", f"other gate, {fO}", f"t, {fA}", f"t, {fO}", "one threshold", "same as own"], rows)
        # every layer around the onset, where there is one
        on = [min(l for l in range(NL) if r["pos"][pos]["D"]["share"][fA]["AND"][l] > 0.9 and r["pos"][pos]["D"]["share"][fO]["OR"][l] > 0.9)
              for pos in r["pos"] if any(r["pos"][pos]["D"]["share"][fA]["AND"][l] > 0.9 and r["pos"][pos]["D"]["share"][fO]["OR"][l] > 0.9 for l in range(NL))]
        if on:
            l0 = max(0, min(on) - 5); l1 = min(NL - 1, min(on) + 4)
            rows = []
            for pos in r["pos"]:
                o = r["pos"][pos]["D"]
                rows.append([lab[pos], "one threshold"] + [f2(o["auc"][l]) for l in range(l0, l1 + 1)])
                rows.append([lab[pos], "smaller 'own gate' of the two forms"] + [f2(min(o["share"][fA]["AND"][l], o["share"][fO]["OR"][l])) for l in range(l0, l1 + 1)])
                rows.append([lab[pos], "same as own"] + [f"{o['cos_own'][l]:+.2f}" for l in range(l0, l1 + 1)])
            print("Every layer around the onset:\n")
            table(["token", "quantity"] + [f"layer {l}" for l in range(l0, l1 + 1)], rows)
        cb = {k: v for k, v in r["cos_between"].items() if k.endswith("|D")}
        if cb:
            want = [("mid_arg2", "mid_nl"), ("mid_nl", "mid_use"), ("mid_arg2", "mid_use"), ("mid_use", "out_nl"), ("mid_nl", "out_nl")]
            rows = []
            for p1, p2 in want:
                k = f"{p1}|{p2}|D" if f"{p1}|{p2}|D" in cb else f"{p2}|{p1}|D"
                if k in cb:
                    rows.append([lab[p1], lab[p2]] + [f"{cb[k][l]:+.2f}" for l in ls])
            print("Cosine between the same placement's own vectors at two tokens (is it one direction at both?):\n")
            table(["token", "and token"] + [f"layer {l}" for l in ls], rows)


def _runs_of(ls):
    """[28, 29, 30, 33] -> '28–30, 33'; [] -> 'none'."""
    out, i = [], 0
    while i < len(ls):
        j = i
        while j + 1 < len(ls) and ls[j + 1] == ls[j] + 1:
            j += 1
        out.append(str(ls[i]) if i == j else f"{ls[i]}–{ls[j]}"); i = j + 1
    return ", ".join(out) if out else "none"


def big_models():
    """One row per model and draw of the solved examples: does a token hold the middle gate's value on a held-out direction?"""
    files = [(tag, label, sfx, f"lm_depth2_classes_{tag}{sfx}.json") for tag, label in BIG for sfx in ("", "_shots8", "_same")]
    files = [x for x in files if have(x[3]) and "direction" in load(x[3])]
    if not files:
        return
    note = {"": "", "_shots8": " (other solved examples)", "_same": " (the forms AND>AND and OR>OR)"}
    print("### Larger models: the read-off of the middle gate's value, model by model\n")
    print("One row per model and draw of the solved examples, from the 192 prompts of the forms AND>OR and OR>AND, or of the "
          "forms AND>AND and OR>OR where the row says so (the form with an AND in the middle comes first). 'accuracy' "
          "and 'through the gate' are about the answer: the share of prompts answered correctly in each form, and the share of "
          "the variance of the logit difference over the four assignments of (a, b) that the middle gate's value accounts for "
          "(1 for a step at the gate's threshold, 0.67 for a ramp). The other columns are about a token's state along the "
          "held-out direction D (table above): the first layer at which the value accounts for more than 0.9 of the variance "
          "along D in both forms, how many layers do, and at the layer where the smaller of the two shares is largest: the two "
          "shares (the form with an AND in the middle / with an OR), the area under the curve of one threshold over both forms, and the cosine between a "
          "placement's own vector and its held-out direction.\n")
    rows = []
    for tag, label, sfx, f in files:
        c = load(f); r = c["direction"]; NL = r["n_layers"]; fA, fO = r["forms"]
        d2 = f"lm_depth2_{tag}{sfx}.json"
        acc = load(d2)["acc_by_form"] if have(d2) else None
        row = [label + note[sfx], NL,
               "–" if acc is None else f"{acc[fA]:.2f} / {acc[fO]:.2f}",
               f"{c['ld'][fA]['share']['AND']:.2f} / {c['ld'][fO]['share']['OR']:.2f}"]
        for pos in ("mid_nl", "mid_use"):
            o = r["pos"][pos]["D"]
            sm = [min(o["share"][fA]["AND"][l], o["share"][fO]["OR"][l]) for l in range(NL)]
            ok = [l for l in range(NL) if sm[l] > 0.9]
            best = int(np.argmax(sm))
            row += [ok[0] if ok else "none", len(ok), best, f"{o['share'][fA]['AND'][best]:.2f} / {o['share'][fO]['OR'][best]:.2f}",
                    f2(o["auc"][best]), f"{o['cos_own'][best]:+.2f}"]
        rows.append(row)
    hd = lambda t: [f"{t}: first layer above 0.9", "layers above 0.9", "best layer", "shares there", "one threshold", "same as own"]
    table(["model", "layers", "accuracy", "through the gate"] + hd("newline of the middle gate's line") + hd("token naming the gate"), rows)
    # the same read-off taken apart: which layers pass, the two halves of the prompts, and what the threshold needs
    runs_of = _runs_of
    rng = lambda v: f"{min(v):.2f}" if max(v) - min(v) < 0.005 else f"{min(v):.2f} to {max(v):.2f}"
    print("The same read-off taken apart, at four of the six saved tokens. 'layers above 0.9': every layer at which both forms' shares "
          "exceed 0.9. The next four columns split each form's share by whether the last gate lets the middle gate through (open) "
          "or hides it (hidden), as a range over those layers (over the best layer alone where no layer passes; a value gives 1 "
          "in both halves, and a count 0.67). 'thresholds' is the area under the curve at the best layer in four versions: both "
          "forms pooled and centred within each placement (the number of the table above) / each form centred separately, so that "
          "an offset between the two gate words cannot help (a count gives 0.88 then, a value 1) / among the open prompts / among "
          "the hidden prompts. The last two columns are the largest area under the curve and the largest cosine between a "
          "placement's own vector and its held-out direction at any layer.\n")
    tk = dict(mid_nl="newline of the middle gate's line", mid_use="token naming the gate", c_use="token naming c", ans="last token")
    rows = []
    for tag, label, sfx, f in files:
        r = load(f)["direction"]; NL = r["n_layers"]; fA, fO = r["forms"]
        for pos in ("mid_nl", "mid_use", "c_use", "ans"):
            if pos not in r["pos"] or "auc_formed" not in r["pos"][pos]["D"]:
                continue
            o = r["pos"][pos]["D"]
            sm = [min(o["share"][fA]["AND"][l], o["share"][fO]["OR"][l]) for l in range(NL)]
            ok = [l for l in range(NL) if sm[l] > 0.9]
            best = int(np.argmax(sm)); at_ = ok or [best]
            half = [rng([o[k][fn][l] for l in at_]) for fn in (fA, fO) for k in ("share_open", "share_hidden")]
            fin = lambda v: [x for x in v if x == x]
            rows.append([label + note[sfx], tk[pos], runs_of(ok), f"{best}: {o['share'][fA]['AND'][best]:.2f} / {o['share'][fO]['OR'][best]:.2f}"] + half
                        + [" / ".join(f2(o[k][best]) for k in ("auc", "auc_formed", "auc_open", "auc_hidden")),
                           f"{max(fin(o['auc'])):.2f}", f"{max(fin(o['cos_own'])):+.2f}"])
    table(["model", "token", "layers above 0.9", "best layer: shares", "AND in the middle: open", "hidden", "OR in the middle: open", "hidden",
           "thresholds at the best layer: pooled / forms centred / open / hidden", "largest area at any layer", "largest cosine at any layer"], rows)
    print("The read-off by the value of c, the third input, which every token of the gate lines has seen (the newline of the middle "
          "gate's line comes before the last gate's word, so there a difference between the two values of c cannot come from the "
          "last gate). At the token's best layer and for each form and value of c: the distance along D between the mean "
          "projections with both operands at 1 and with none / where the mean with one operand at 1 lies between the two "
          "(0 for a stored AND, 1 for a stored OR, 0.5 for a count; below 0: the state with no operand at 1 lies on the "
          "side of the value 1 from the states with one).\n")
    rows = []
    for tag, label, sfx, f in files:
        r = load(f)["direction"]; NL = r["n_layers"]; fA, fO = r["forms"]
        for pos in ("mid_nl", "mid_use"):
            o = r["pos"][pos]["D"]
            if "means_c" not in o:
                continue
            sm = [min(o["share"][fA]["AND"][l], o["share"][fO]["OR"][l]) for l in range(NL)]
            best = int(np.argmax(sm))
            cells = []
            for fn in (fA, fO):
                for c_ in ("0", "1"):
                    m = {ab: o["means_c"][fn][c_][ab][best] for ab in ("00", "01", "10", "11")}
                    gap = m["11"] - m["00"]
                    cells.append(f"{gap:.1f} / {(0.5 * (m['01'] + m['10']) - m['00']) / gap:+.2f}")
            rows.append([label + note[sfx], tk[pos], best] + cells)
    table(["model", "token", "layer", "AND in the middle, c = 0", "AND in the middle, c = 1", "OR in the middle, c = 0", "OR in the middle, c = 1"], rows)
    # the files with every token hold the same three areas (lm_depth2_tokens.py --do sep): they must agree
    for tag, label in BIG:
        ft, fc = f"lm_depth2_tokens_{tag}.json", f"lm_depth2_classes_{tag}.json"
        if not (have(ft) and have(fc) and "sep" in load(ft)):
            continue
        sp = load(ft)["sep"]; d_ = load(fc)["direction"]["pos"]
        if "auc_formed" not in d_["mid_nl"]["D"]:
            continue
        worst = max(abs(sp["tokens"][t]["D"][k1][i] - d_[pos]["D"][k2][l])
                    for t, pos in (("m_nl", "mid_nl"), ("use", "mid_use")) for k1, k2 in (("placed", "auc"), ("formed", "auc_formed"), ("open", "auc_open"), ("hidden", "auc_hidden"))
                    for i, l in enumerate(sp["layers"]))
        print(f"{label}: the four areas at the newline and at the token naming the gate differ from those of {ft} (computed by other code "
              f"from the file with every token) by at most {worst:.4f} over layers {sp['layers'][0]} to {sp['layers'][-1]}.\n")


def big_dir_edit(names=None):
    """The read-off direction of the middle gate's value moved to the other value: the answer and the later read-offs."""
    if names is None:
        names = [f"lm_depth2_dir_{tag}{sfx}.json" for tag, _ in BIG for sfx in ("", "_dose", "_xorlast", "_shots8", "_xorlast_dirs_default")]
    names = [f for f in names if have(f)]
    if not names:
        return
    lab = dict(mid_arg2="second operand of the middle gate's line", mid_nl="newline of the middle gate's line",
               mid_use="token naming the middle gate in the last line", c_use="token naming c in the last line",
               out_nl="newline of the last gate's line")
    print("### Larger models: the read-off direction moved to the other value\n")
    print("At the named tokens and at each layer of the range, one coordinate of the state, the one along the held-out "
          "direction, is set to its unedited value plus the gap between the gate's two values (minus the gap where the gate is "
          "1). Direction and gap come from prompts whose middle gate reads another pair of input lines. 'rand' moves a random "
          "direction orthogonal to it by the same amount, and a condition written kind*k moves its direction by k gaps. If the "
          "model reads the middle gate's value there, the answer should "
          "become that of the circuit with the middle gate's value changed: it changes where the last gate lets the middle gate "
          "through ('open': an OR whose other operand is 0, an AND whose other operand is 1, any XOR) and stays where the last "
          "gate hides it.\n")
    for f in names:
        r = load(f)
        a = r["args"]
        print(f"{f}: {os.path.basename(a['model'])}; states from {a['acts']}; forms {a['forms']}; {r['n_used']} of {r['n']} prompts edited; "
              f"unedited accuracy over all prompts {r['accuracy']:.3f}; the unedited model reproduces the saved logit differences to "
              f"{r['unedited_max_diff']:.4f}.\n")
        rows = []
        for item, c in r["conds"].items():
            for name in ("open", "hidden"):
                if name not in c["summary"]:
                    continue
                v = c["summary"][name]
                rows.append([item, ", ".join(lab[t] for t in c["tokens"]), f"{c['first']}–{c['last']}", name, v["n"], f"{v['shift']:+.2f} ± {v['se']:.2f}",
                             f"{f2(v['sign_changed'])} of {v['n_right']}", f2(v["follows_circuit"])])
        table(["condition", "tokens", "layers", "last gate", "prompts", "shift of the logit difference towards the written value",
               "answers changed (of those right unedited)", "answers as the circuit with the middle gate changed"], rows)
        cs_ = [(item, c["carried_steps"]) for item, c in r["conds"].items() if c.get("carried_steps")]
        if cs_:
            print("How far each edit displaces the state if every layer's addition were carried on unchanged by the later layers "
                  "(lm_depth2_dir.py --sizes_only: at each layer the edit adds the step minus what the earlier additions already "
                  "have along that layer's direction): the length of the summed additions at the last edited layer, in units of "
                  "that layer's step, mean over the placements, per edited token. One direction held over the layers would give "
                  "1. "
                  + "; ".join(f"{item}: " + ", ".join(f"{v:.2f} ({lab[t]})" for t, v in d_.items()) for item, d_ in cs_) + ".\n")
        if a["forms"] == "AND>OR,OR>AND" and all(len(r["ld_edit"][item]) == r["n"] for item in r["conds"]):
            # with these two forms an open last gate with c = 0 is an OR (the middle gate is an AND) and with c = 1 an AND
            ld0, mid_, c_, op = (np.array(r[k], dtype=float) for k in ("ld", "mid", "c", "opens"))
            parts = []
            for item in r["conds"]:
                sh = (np.array(r["ld_edit"][item], dtype=float) - ld0) * (1 - 2 * mid_)
                for word, cc in (("AND", 0), ("OR", 1)):
                    m = (op == 1) & (c_ == cc) & np.isfinite(sh)
                    parts.append(f"{item}, {word} in the middle: {sh[m].mean():+.2f} ± {sh[m].std(ddof=1) / np.sqrt(m.sum()):.2f} ({int(m.sum())} prompts)")
            print("The shift where the last gate is open, by the middle gate's word: " + "; ".join(parts) + ".\n")
            # the open cells one by one: which of them carry the shift (the operands come from the swap file of the same prompts)
            fs = f.replace("lm_depth2_dir_", "lm_depth2_swap_")
            sw = load(fs) if have(fs) and "a" in load(fs) and np.allclose(load(fs)["ld"], r["ld"]) else None
            if sw is not None:
                av, bv, ans_ = np.array(sw["a"]), np.array(sw["b"]), np.array(r["answer"])
                right = (ld0 > 0) == (ans_ == 1)
                opn = [("AND", 0, 0, "AND at 0 (written to 1)"), ("AND", 0, 1, "AND at 1 (written to 0)"),
                       ("OR", 1, 0, "OR at 0 (written to 1)"), ("OR", 1, 1, "OR at 1 (written to 0)")]
                print("The open cells one by one. 'Part of the summed shift' is the cell's sum of shifts over the sum of all open "
                      "prompts' shifts; 'answers changed' counts the prompts that were right unedited and whose answer has the "
                      "other sign after the edit; the last three columns give the mean shift by the number of the middle "
                      "gate's operands at 1 (prompts in brackets).\n")
                for item in r["conds"]:
                    e_ = np.array(r["ld_edit"][item], dtype=float)
                    sh = (e_ - ld0) * (1 - 2 * mid_)
                    allo = (op == 1) & np.isfinite(sh)
                    rows, sums = [], []
                    for word, cc, mm, name in opn:
                        m = allo & (c_ == cc) & (mid_ == mm)
                        ch = m & right & ((e_ > 0) != (ld0 > 0))
                        byn = []
                        for k_ in (0, 1, 2):
                            mk = m & (av + bv == k_)
                            byn.append(f"{sh[mk].mean():+.2f} ({int(mk.sum())})" if mk.any() else "–")
                        sums.append(sh[m].sum())
                        rows.append([name, int(m.sum()), f"{sh[m].mean():+.2f} ± {sh[m].std(ddof=1) / np.sqrt(m.sum()):.2f}",
                                     f"{sh[m].sum() / sh[allo].sum():.2f}", f"{int(ch.sum())} of {int((m & right).sum())}"] + byn)
                    print(f"{item} (the sum of the shifts of the {int(allo.sum())} open prompts is {sh[allo].sum():+.1f} logits; "
                          f"answers changed: {int((allo & right & ((e_ > 0) != (ld0 > 0))).sum())}):\n")
                    table(["open cell", "prompts", "shift towards the written value", "part of the summed shift", "answers changed (of those right unedited)",
                           "no operand at 1", "one", "both"], rows)
                    k0 = int(np.argmax(np.abs(sums)))
                    word, cc, mm, name = opn[k0]
                    rest_ = allo & ~((c_ == cc) & (mid_ == mm))
                    print(f"Outside the cell with the largest sum ({name}) the mean shift is {sh[rest_].mean():+.2f} ± "
                          f"{sh[rest_].std(ddof=1) / np.sqrt(rest_.sum()):.2f} over {int(rest_.sum())} prompts.\n")
        for item, c in r["conds"].items():
            rows = []
            for key, v in c["cells"].items():
                fm, cc, mm = key.split("|")
                rows.append([fm, cc[2:], mm[4:], "open" if v["opens"] else "hidden", v["n"], f"{v['unedited']:+.2f}", f"{v['edited']:+.2f}",
                             f"{v['other_cell']:+.2f}", f2(v["part_of_the_way"]) if v["opens"] else "–", f2(v["sign_changed"])])
            print(f"{item}: mean logit difference by cell, unedited and edited, next to the unedited mean of the cell with the other "
                  f"value of the middle gate (where the edit should take it):\n")
            table(["form", "c", "middle gate", "last gate", "prompts", "unedited", "edited", "cell with the other value", "part of the way",
                   "answers changed"], rows)
        # later read-offs
        NL = r["n_layers"]
        rows = []
        for item, c in r["conds"].items():
            ls = sorted({min(NL - 2, x) for x in (c["first"], c["first"] + 2, c["first"] + 4, c["first"] + 8, c["first"] + 12, NL - 2) if x >= 0})
            for p in r["read"]:
                rows.append([item, lab[p], "edited" if p in c["tokens"] else "read"] + [f"{r['moved'][item][p]['all'][l]:+.2f} ({l})" for l in ls])
        if rows:
            print("Read-offs: the change of each token's projection on its own held-out direction, in units of its own gap and with "
                  "the sign of the edit (1: the token now reads the other value), mean over the edited prompts, at six layers (the "
                  "layer in brackets):\n")
            n_ = max(len(x) for x in rows)
            table(["condition", "token", ""] + [f"layer {k + 1} of 6" for k in range(n_ - 3)], rows)
            parts = []
            for item, c in r["conds"].items():
                for p in r["read"]:
                    if p in c["tokens"]:
                        continue
                    f0 = c["first"] + 2
                    v = np.array(r["moved"][item][p]["all"][f0:NL - 1], dtype=float)
                    k_ = int(np.nanargmax(v)); j_ = int(np.nanargmin(v))
                    parts.append(f"{item}, {lab[p]}: {np.nanmin(v):+.2f} (layer {f0 + j_}) to {np.nanmax(v):+.2f} (layer {f0 + k_})")
            print("The tokens that are read and not edited, over every layer from two after the first edited one to the last "
                  "saved one, smallest and largest: " + "; ".join(parts) + ".\n")


def big_swap(names=None):
    """Whole states of tokens of the gate lines taken from the prompt with the other value of the middle gate."""
    if names is None:
        names = [f"lm_depth2_swap_{tag}{sfx}.json" for tag, _ in BIG for sfx in ("", "_xorlast", "_shots8")]
    names = [f for f in names if have(f)]
    if not names:
        return
    lab = dict(mid_arg2="second operand of the middle gate's line", mid_nl="newline of the middle gate's line",
               mid_use="token naming the middle gate in the last line", c_use="token naming c in the last line",
               out_nl="newline of the last gate's line")
    tl = dict(midline="all tokens of the middle gate's line", outline="all tokens of the last gate's line", arg2="second operand (middle line)",
              nl="newline (middle line)", midarg1="first operand (middle line)", midpre="the middle line before the last token of its second operand", midgate="gate word (middle line)", midname="name and colon (middle line)",
              use="token naming the middle gate (last line)", cuse="token naming c (last line)", outnl="newline (last line)",
              outgate="gate word (last line)", outname="name and colon (last line)",
              answord="`answer`", anscolon="`:` of answer", anslast="last token")
    kl = dict(full="whole state from the source", Dfix="coordinate along D from the source, rest held at the base",
              rest="all but the coordinate along D from the source, that coordinate held at the base",
              Dproj="coordinate along D set to the source's, rest left to the model")
    for k_, nm in (("V", "the direction of the value under the prompt's own gate word"), ("G", "the two directions of the value under AND and under OR"),
                   ("O", "the direction of the last gate's value (the output)")):
        kl[k_ + "fix"] = f"coordinates along {nm} from the source, rest held at the base"
        kl[k_ + "rest"] = f"all but the coordinates along {nm} from the source, those held at the base"
        kl[k_ + "proj"] = f"coordinates along {nm} set to the source's, rest left to the model"
    print("### Larger models: states of the gate lines taken from the prompt with the other value of the middle gate\n")
    print("A pair is two prompts of one cell (form, placement of the middle gate, value of c) whose operands give the middle gate "
          "different values; each pair is run in both directions (base and source). At the named tokens and layers the base "
          "prompt's states are replaced as the condition says, by states saved from the unedited source prompt at the same token "
          "and layer. 'way' is the sum over pairs of (edited − base) divided by the sum of (source − base), each with the sign of "
          "(source − base): 0 means nothing happened, 1 means the answer became the source's. The standard error leaves one "
          "directed pair out at a time. 'open': the last gate lets the middle gate through, so base and source have different "
          "answers; 'hidden': it does not, and the circuit says the answer should stay.\n")
    for f in names:
        r = load(f)
        a = r["args"]
        print(f"{f}: {os.path.basename(a['model'])}; states from {a['acts']}; forms {a['forms']}; {len(r['pairs'])} pairs, "
              f"{len(r['directed'])} directed; a prompt whose gate lines are set to its own saved states changes its logit difference by at most "
              f"{r['own_states_max_change']:.4f}.")
        ld_, dd_, op_ = np.array(r["ld"]), np.array(r["directed"]), np.array(r["opens"])
        gap_ = np.abs(ld_[dd_[:, 1]] - ld_[dd_[:, 0]]); o_ = op_[dd_[:, 0]]
        mid__ = np.array(r["mid"], dtype=float)
        sg_ = (ld_[dd_[:, 1]] - ld_[dd_[:, 0]]) * (mid__[dd_[:, 1]] - mid__[dd_[:, 0]])
        print(f"Unedited, the logit differences of source and base are {gap_[o_].mean():.2f} apart on average in the {int(o_.sum())} open directed "
              f"pairs and {gap_[~o_].mean():.2f} in the {int((~o_).sum())} hidden ones (mean absolute difference; taken with the sign of the "
              f"difference between the two prompts' values of the middle gate, the hidden pairs differ by {sg_[~o_].mean():+.2f}: the prompt "
              f"with the gate at 1 has the larger logit difference by that much on average).\n")
        rows = []
        for item, c in r["conds"].items():
            o, h = c["summary"].get("open"), c["summary"].get("hidden")
            rows.append([item, kl[c["kind"]], "; ".join(tl[t] for t in c["tokens"]), f"{c['first']}–{c['last']}", o["n"],
                         f"{o['base']:+.2f}", f"{o['source']:+.2f}", f"{o['edited']:+.2f}", f"{o['way']:.3f} ± {o['se']:.3f}",
                         f"{f2(o['follows'])} of {o['n_right']}"]
                        + ([f"{h['shift']:+.2f} ± {h['se']:.2f}", f2(h["mean_abs"]), f2(h["sign_changed"])] if h else ["–"] * 3))
        table(["condition", "what is replaced", "tokens", "layers", "open: directed pairs", "base", "source", "edited", "way",
               "answer has the source's sign (pairs right on both sides)", "hidden: shift towards the source's value",
               "hidden: mean absolute change", "hidden: answers changed"], rows)
        print("('base', 'source' and 'edited' are mean logit differences taken with the sign of (source − base).)\n")
        groups = [g for g in next(iter(r["conds"].values()))["summary"] if g.startswith("open ") or g.startswith("open,")]
        rows = [[item] + [f"{c['summary'][g]['way']:.2f} ± {c['summary'][g]['se']:.2f} ({c['summary'][g]['n']})" if g in c["summary"] else "–" for g in groups]
                for item, c in r["conds"].items()]
        print("'way' in the open pairs by subgroup (directed pairs in brackets):\n")
        table(["condition"] + [g[5:].lstrip(", ") for g in groups], rows)
        if "a" in r and "directed" in r:
            # by which operand of the middle gate differs between the two prompts of the pair (a: the first operand, b: the second,
            # the one that the token `arg2` names), and the mean shifts by the assignments of base and source
            av, bv, ld_ = np.array(r["a"]), np.array(r["b"]), np.array(r["ld"])
            Bq, Sq = np.array([d_[0] for d_ in r["directed"]]), np.array([d_[1] for d_ in r["directed"]])
            op = np.array(r["opens"])[Bq].astype(bool); fm_ = np.array(r["form"])[Bq]
            da, db = av[Bq] != av[Sq], bv[Bq] != bv[Sq]
            kinds = [("only the first operand differs", da & ~db), ("only the second", db & ~da), ("both", da & db)]
            forms_ = list(dict.fromkeys(r["form"]))

            def way_(e, sel):
                num = ((e - ld_[Bq]) * np.sign(ld_[Sq] - ld_[Bq]))[sel]; den = np.abs(ld_[Sq] - ld_[Bq])[sel]
                if len(num) < 2:
                    return "–"
                loo = (num.sum() - num) / (den.sum() - den)
                return f"{num.sum() / den.sum():.2f} ± {np.sqrt((len(num) - 1) / len(num) * ((loo - loo.mean()) ** 2).sum()):.2f} ({len(num)})"
            rows = [[item] + [way_(np.array(r["ld_edit"][item], dtype=float), op & k_ & (fm_ == f_)) for f_ in forms_ for _, k_ in kinds]
                    for item in r["conds"] if item in r["ld_edit"]]
            print("'way' in the open pairs by the middle gate's word and by which of its operands differs between the two prompts "
                  "(the second operand is the one that the token `arg2` names; directed pairs in brackets; each column has its own "
                  "four placements, so differences between columns include differences between placements):\n")
            table(["condition"] + [f"{f_.split('>')[0]} in the middle: {n_}" for f_ in forms_ for n_, _ in kinds], rows)
            print("Mean shift of the logit difference (edited − base) in the open pairs, by the operands (a, b) of the base prompt "
                  "and of the source prompt (4 directed pairs each; 'source − base' is the unedited difference):\n")
            for f_ in forms_:
                keys = sorted({((av[b_], bv[b_]), (av[s_], bv[s_])) for b_, s_, o_, g_ in zip(Bq, Sq, op, fm_) if o_ and g_ == f_})
                sels = [op & (fm_ == f_) & (av[Bq] == kb[0]) & (bv[Bq] == kb[1]) & (av[Sq] == ks[0]) & (bv[Sq] == ks[1]) for kb, ks in keys]
                rows = [["source − base"] + [f"{(ld_[Sq] - ld_[Bq])[q].mean():+.2f}" for q in sels]]
                for item in r["conds"]:
                    if item in r["ld_edit"]:
                        e = np.array(r["ld_edit"][item], dtype=float)
                        rows.append([item] + [f"{(e - ld_[Bq])[q].mean():+.2f}" for q in sels])
                print(f"{f_}:\n")
                table(["condition"] + [f"{kb[0]}{kb[1]} ← {ks[0]}{ks[1]}" for kb, ks in keys], rows)
        NL = r["n_layers"]
        rows = []
        for item, c in r["conds"].items():
            if all(t in ("answord", "anscolon", "anslast") for t in c["tokens"]):
                continue                                  # an edit at the answer tokens cannot reach the gate lines before them
            ls = sorted({min(NL - 2, x) for x in (c["first"] + 2, c["first"] + 4, 30, 34, 40, NL - 2) if x >= 26})
            for p in r["read"]:
                rows.append([item, lab[p]] + [f"{r['moved'][item][p]['all'][l]:+.2f} ({l})" for l in ls])
        if rows:
            print("Read-offs: (edited − base) over (source − base) for the projection of each token's state on its own held-out direction, "
                  "summed over directed pairs (1: the token now reads what it reads in the source prompt; a token whose whole "
                  "state is replaced reads 1 by construction), at a few layers (the layer in brackets). Conditions that edit "
                  "only answer tokens are left out: those tokens come after the gate lines and cannot change them.\n")
            n_ = max(len(x) for x in rows)
            table(["condition", "token"] + [f"layer {k + 1}" for k in range(n_ - 2)], [x + [""] * (n_ - len(x)) for x in rows])
        mo = r.get("moved_out", {})
        if mo:
            ol = dict(ans_word="`answer`", ans_colon="`:` of answer", ans_last="the last token")
            ls = [l for l in (30, 32, 34, 36, 40, 46) if l < NL - 1] if NL == 48 else \
                sorted({l for c_ in r["conds"].values() for l in (c_["first"], c_["last"], min(NL - 2, c_["last"] + 2), min(NL - 2, c_["last"] + 4), NL - 2)
                        if all(t in ("answord", "anscolon", "anslast") for t in c_["tokens"])})
            print("The read-off of the last gate's value (the output) at the answer tokens, on the held-out direction of the output "
                  "(lm_depth2_tokens.py --do last). Open pairs: (edited − base) over (source − base), summed over directed pairs; 1 "
                  "means the token reads the source's output. Hidden pairs, where the output is the same in base and source: the "
                  "mean shift towards the source's middle value, in units of the gap between the two output values on that direction "
                  "(the circuit says 0). Conditions run with the directions of every token only.\n")
            rows = []
            for item, d_ in mo.items():
                for tok, e in d_.items():
                    rows.append([item, ol[tok], "open"] + [f"{e['open'][l]:+.2f}" for l in ls])
                    if e.get("hidden_shift_in_gaps"):
                        rows.append([item, ol[tok], "hidden"] + [f"{e['hidden_shift_in_gaps'][l]:+.2f}" for l in ls])
            table(["condition", "token", "pairs"] + [f"layer {l}" for l in ls], rows)
            e = next(iter(mo.values()))
            print("Source minus base on the same read-off, in gaps, without any edit (open pairs; then hidden pairs): "
                  + "; ".join(f"{ol[tok]}: " + ", ".join(f"layer {l} {e[tok]['open_source_minus_base_in_gaps'][l]:+.2f}" for l in ls)
                              + " | " + ", ".join(f"layer {l} {e[tok]['hidden_source_minus_base_in_gaps'][l]:+.2f}" for l in ls if e[tok].get("hidden_source_minus_base_in_gaps"))
                              for tok in e) + ".\n")
            # the same read-offs in the state's own units, for the conditions that write the output's coordinate
            rows = []
            for item, d_ in mo.items():
                for tok, e in d_.items():
                    if "written_raw" not in e:
                        continue
                    l1 = e["written_layer"]; w_ = e["written_raw"]
                    for l in sorted({l1, l1 + 1, l1 + 2, l1 + 4, l1 + 7, NL - 2}):
                        if l > NL - 2:
                            continue
                        den, num = e["open_den_raw"][l], e["open_num_raw"][l]
                        rows.append([item, ol[tok], l, f"{den:.1f}", f"{den / w_:.2f}", f"{num:.1f}", f"{num / den:.2f}", f"{e['left_alone'][l]:.2f}",
                                     f"{e['cos_end'][l]:+.2f}"]
                                    + ([f"{e['on_end_dir'][l]:.2f}", f"{e['source_on_end_dir'][l]:.2f}"] if "on_end_dir" in e else ["–", "–"]))
            if rows:
                print("The read-off of the output in the state's own units, at the tokens where a condition writes the output's "
                      "coordinate, in the open pairs (means over the directed pairs, counted towards the source's value). The first "
                      "row of a token is the last layer at which the coordinate is written. 'source − base': the unedited difference "
                      "between the two prompts on that layer's own held-out direction of the output; 'growth': that difference over "
                      "its size at the last written layer; 'edited − base': the same for the edited run; 'ratio': edited − base "
                      "over source − base (the number of the table above); 'if left in place': what the ratio would be if the "
                      "vector written at the last written layer stayed in the state unchanged and the later layers added exactly "
                      "what they add in the unedited base run; 'cosine': between the layer's direction and that of the last "
                      "written layer (mean over placements). The last two columns project on the fixed direction of the last "
                      "written layer and count in units of the amount written there: edited − base (1: the written amount is "
                      "still there and nothing was added to it; below 1: later layers wrote against it), and source − base (how "
                      "the unedited difference along that fixed direction develops).\n")
                table(["condition", "token", "layer", "source − base", "growth", "edited − base", "ratio", "if left in place", "cosine",
                       "edited − base on the fixed direction", "source − base on the fixed direction"], rows)
            # the open pairs by the direction of the edit, for the conditions that edit only answer tokens
            ld_ = np.array(r["ld"]); Bq = np.array([d_[0] for d_ in r["directed"]]); Sq = np.array([d_[1] for d_ in r["directed"]])
            mid_a, c_a = np.array(r["mid"]).astype(int), np.array(r["c"]).astype(int)
            g2 = np.array([f_.split(">")[1] for f_ in r["form"]])
            outv = np.where(g2 == "AND", mid_a & c_a, np.where(g2 == "OR", mid_a | c_a, mid_a ^ c_a))
            right = ((ld_ > 0) == (outv == 1))
            op = np.array(r["opens"])[Bq].astype(bool); fm_ = np.array(r["form"])[Bq]
            forms_ = list(dict.fromkeys(r["form"]))
            rows = []
            for item, c in r["conds"].items():
                if item not in r["ld_edit"]:
                    continue
                e_ = np.array(r["ld_edit"][item], dtype=float)
                row = [item]
                per = ((e_ - ld_[Bq]) / (ld_[Sq] - ld_[Bq]))
                for sel_ in [fm_ == f_ for f_ in forms_] + [np.ones(len(fm_), dtype=bool)]:
                    for to in (1, 0):
                        m = op & sel_ & (outv[Sq] == to)
                        num = ((e_ - ld_[Bq]) * np.sign(ld_[Sq] - ld_[Bq]))[m]; den = np.abs(ld_[Sq] - ld_[Bq])[m]
                        loo = (num.sum() - num) / (den.sum() - den)
                        ok = m & right[Bq] & right[Sq]
                        row.append(f"{num.sum() / den.sum():.2f} ± {np.sqrt((len(num) - 1) / len(num) * ((loo - loo.mean()) ** 2).sum()):.2f}; "
                                   f"{int(((e_ > 0) == (ld_[Sq] > 0))[ok].sum())} of {int(ok.sum())}")
                ok = op & right[Bq] & right[Sq]
                row += [f"{int((per[ok & (outv[Sq] == 1)] > 0.8).sum())} / {int((per[ok & (outv[Sq] == 1)] < 0.2).sum())} of {int((ok & (outv[Sq] == 1)).sum())}",
                        f"{int((per[ok & (outv[Sq] == 0)] > 0.8).sum())} / {int((per[ok & (outv[Sq] == 0)] < 0.2).sum())} of {int((ok & (outv[Sq] == 0)).sum())}"]
                rows.append(row)
            if rows:
                print("The open pairs by the direction of the edit, for every condition: 'towards 1' are the "
                      "directed pairs whose source prompt has the output 1 and whose base prompt has 0, 'towards 0' the reverse. Each "
                      "entry: 'way' (± standard error leaving one directed pair out); the pairs whose edited answer has the source's "
                      "sign, of those that the model answers correctly on both sides. With an OR in the middle every base prompt of "
                      "'towards 1' has both operands at 0 and every base prompt of 'towards 0' has an operand at 1; with an AND "
                      "every base prompt of 'towards 0' has both operands at 1. The last two columns count, among the pairs "
                      "right on both sides, those whose own part of the way is above 0.8 / below 0.2.\n")
                table(["condition"] + [f"{f_.split('>')[0]} in the middle, {d_}" for f_ in forms_ for d_ in ("towards 1", "towards 0")]
                      + ["both forms, towards 1", "both forms, towards 0"]
                      + ["towards 1: pairs above 0.8 / below 0.2", "towards 0: pairs above 0.8 / below 0.2"], rows)


def _table_layers(saved, at, step):
    """The layers a table shows: the listed ones where the file has all of them (the 14B model's 48 layers), else every
    `step`-th saved layer and the last one."""
    if all(l in saved for l in at):
        return list(at)
    return sorted(set(saved[::step]) | {saved[-1]})


def big_tokens(names=None, at=(26, 28, 30, 36, 46)):
    """Where in the prompt the middle gate's value can be read on a held-out direction: every token, a few layers."""
    if names is None:
        names = [f"lm_depth2_tokens_{tag}.json" for tag, _ in BIG]
    names = [f for f in names if have(f)]
    if not names:
        return
    print("### Larger models: the middle gate's value at every token of the prompt\n")
    print("For each token and layer, the direction D is found on the placements whose middle gate reads another pair of input "
          "lines, and the states of the left-out placement are projected on it. 'separates' is the area under the curve of one "
          "threshold on that projection, over both gate words (0.5: nothing; a value gives 1; a count of the operands written the same "
          "way under both gate words has no direction D, and along its own direction one threshold reaches 0.88 at most, 14 of the 16 "
          "comparisons between an assignment with the gate at 1 and one with it at 0, ties counted half; a count that sits one "
          "unit higher under OR than under AND is separated completely, so the area alone does not show a value). The projections "
          "of each placement are centred on their mean before the area is taken. 'own' is "
          "the share of the projection's variance over the four operand assignments that the form's own gate value accounts for "
          "(a count gives 0.67, a value 1), averaged over the two forms. 'hidden' is that share in the prompts where the last gate "
          "hides the middle gate, where the answer does not depend on the operands and cannot stand in for the gate's value. 'AND', 'OR': the own share along the direction of the value under that gate word (VA, VO), in the form with "
          "that word in the middle. Tokens before the gate word cannot depend on it, so nothing can be found there.\n")
    for f in names:
        r = load(f)
        ls = _table_layers(r["layers"], at, 3)
        ix = [r["layers"].index(l) for l in ls]
        f1, f2_ = r["forms"]
        print(f"{f}: {os.path.basename(r['args']['model'] or '')}; {r['n']} prompts; layers {r['layers'][0]} to {r['layers'][-1]} saved; the six tokens "
              f"that lm_depth2.py also saved differ from its file by at most {max(r['same_as_saved'].values()):.4f}; the logit differences "
              f"by at most {r['max_ld_diff']:.4f}.\n")
        rows = []
        for lab in r["labels"]:
            t = r["tokens"][lab]
            def cell(i):
                a_ = t["D"]["auc"][i]
                if a_ is None or a_ != a_ or abs(a_ - 0.5) < 1e-9 and t["D"][f1]["own"][i] != t["D"][f1]["own"][i]:
                    return "–"
                own = 0.5 * (t["D"][f1]["own"][i] + t["D"][f2_]["own"][i])
                hid = 0.5 * (t["D"][f1]["hidden"][i] + t["D"][f2_]["hidden"][i])
                return f"{a_:.2f} / {own:.2f} / {hid:.2f} / {t['VA'][f1]['own'][i]:.2f} / {t['VO'][f2_]['own'][i]:.2f}"
            rows.append([r["text"][lab]] + [cell(i) for i in ix])
        table(["token"] + [f"layer {l}: separates / own / hidden / AND / OR" for l in ls], rows)
        best = []
        for lab in r["labels"]:
            a_ = np.array([np.nan if v is None else v for v in r["tokens"][lab]["D"]["auc"]], dtype=float)
            if np.isfinite(a_).any() and not np.allclose(a_[np.isfinite(a_)], 0.5):
                k = int(np.nanargmax(a_))
                best.append(f"{r['text'][lab]} {a_[k]:.2f} (layer {r['layers'][k]})")
        print("Largest 'separates' over all saved layers: " + "; ".join(best) + ".\n")
        if "sep" not in r:
            continue
        sp = r["sep"]; sl = sp["layers"]
        ix_ = lambda ls_: [(l, sl.index(l)) for l in ls_ if l in sl]
        print("What 'separates' depends on (lm_depth2_tokens.py --do sep; its first number reproduces the table above to "
              f"{sp['same_as_stored']:.0e}). The projections are centred within each placement before the area under the curve is "
              "taken, with both forms pooled. Each cell: centred within each placement (as above) / nothing subtracted, one "
              "threshold for all 192 prompts / centred within each placement and form, so that an offset between the two gate "
              "words cannot help.\n")
        toks = [t for t in ("m_b", "m_nl", "use", "cuse", "o_nl", "ans_word", "ans_colon", "ans_last") if t in sp["tokens"]]
        cols = ix_((26, 28, 30, 34, 36, 40, 46))
        table(["token, along D"] + [f"layer {l}" for l, _ in cols],
              [[r["text"][t]] + [f"{sp['tokens'][t]['D']['placed'][i]:.2f} / {sp['tokens'][t]['D']['raw'][i]:.2f} / {sp['tokens'][t]['D']['formed'][i]:.2f}"
                                 for _, i in cols] for t in toks])
        print("The same split by whether the last gate lets the middle gate through (open, 96 prompts) or hides it (hidden, 96 "
              "prompts), along D and along Dh, the direction built in the same way from the hidden prompts only. Each cell: all "
              "prompts / open / hidden, centred within each placement; in brackets the hidden prompts with nothing subtracted.\n")
        cols = ix_((28, 30, 31, 32, 33, 34, 35, 36, 40, 46))
        rows = []
        for t in ("m_nl", "use", "ans_word", "ans_colon", "ans_last"):
            for kind in ("D", "Dh"):
                e = sp["tokens"][t][kind]
                rows.append([f"{r['text'][t]}, along {kind}"] + [f"{e['placed'][i]:.2f} / {e['open'][i]:.2f} / {e['hidden'][i]:.2f} ({e['hidden_raw'][i]:.2f})" for _, i in cols])
        table(["token"] + [f"layer {l}" for l, _ in cols], rows)
        f1_, f2__ = r["forms"]
        e = sp["tokens"]["ans_colon"]
        print("At the `:` of answer: the share of the variance over the four operand assignments that the gate's own value accounts "
              "for in the hidden cells, along Dh (1 for a value, 0.67 for a count), and the cosines between the summed directions "
              "(O: the direction of the output, as in the table of the last gate).\n")
        table([""] + [f"layer {l}" for l, _ in cols],
              [[f"share in the hidden cells along Dh, {f1_}"] + [f"{e['Dh']['share_hidden'][f1_][i]:.2f}" for _, i in cols],
               [f"share in the hidden cells along Dh, {f2__}"] + [f"{e['Dh']['share_hidden'][f2__][i]:.2f}" for _, i in cols],
               ["cosine of D with O"] + [f"{e['D']['cos_O'][i]:+.2f}" for _, i in cols],
               ["cosine of Dh with O"] + [f"{e['Dh']['cos_O'][i]:+.2f}" for _, i in cols],
               ["cosine of D with Dh"] + [f"{e['cos_D_Dh'][i]:+.2f}" for _, i in cols]])
        if "pair" in e["Dh"]:
            print("Is what Dh holds at the `:` tied to the gate word, or to c? Among the hidden prompts an AND in the middle goes "
                  "with c = 1 and an OR with c = 0, so something of c and the operands that ignores the gate word ('the two operands "
                  "add up to more than c': an AND of the operands with c = 1, an OR with c = 0) could make Dh. The combination (1,1) − (1,0) − (0,1) + (0,0) of the four assignments' projections on Dh "
                  "(+gap for a stored AND, −gap for a stored OR, 0 for anything additive) is given for each form's hidden cells and "
                  "for the open cells of the other form, which have the same c and the other gate word:\n")
            pr = e["Dh"]["pair"]
            table([""] + [f"layer {l}" for l, _ in cols],
                  [[f"{f1_}, hidden cells (c = 1)"] + [f"{pr[f1_]['hidden'][i]:+.1f}" for _, i in cols],
                   [f"{f2__}, open cells (c = 1)"] + [f"{pr[f2__]['open'][i]:+.1f}" for _, i in cols],
                   [f"{f2__}, hidden cells (c = 0)"] + [f"{pr[f2__]['hidden'][i]:+.1f}" for _, i in cols],
                   [f"{f1_}, open cells (c = 0)"] + [f"{pr[f1_]['open'][i]:+.1f}" for _, i in cols]])
        if "colon_Dh_against" in sp:
            print("Cosine of Dh at the `:` of answer with the direction of the middle gate's value on its own tokens, same layer "
                  "(summed over all placements):\n")
            nm = {"D at m_nl": "D at the newline of the middle gate's line", "D at use": "D at the token naming the gate in the last line",
                  "Dh at m_nl": "Dh at the newline of the middle gate's line", "Dh at use": "Dh at the token naming the gate in the last line"}
            table([""] + [f"layer {l}" for l, _ in cols], [[nm[k]] + [f"{v[i]:+.2f}" for _, i in cols] for k, v in sp["colon_Dh_against"].items()])
        big_ = []
        for t in ("ans_word", "ans_last"):
            for kind in ("D", "Dh"):
                h_ = np.array(sp["tokens"][t][kind]["hidden"]); k_ = int(np.argmax(h_))
                big_.append(f"{r['text'][t]} along {kind} {h_[k_]:.2f} (layer {sl[k_]})")
        print("Largest area under the curve among the hidden prompts over all saved layers, at the two answer tokens other than "
              "the `:`: " + "; ".join(big_) + ". (At the `:` along D the hidden prompts reach "
              + ", ".join(f"{sp['tokens']['ans_colon']['D']['hidden'][sl.index(l)]:.2f}" for l in (25, 26, 27) if l in sl)
              + " at layers 25 to 27, where the projections are a tenth as long as later and what separates is mostly an offset "
              "between the two forms: centred within each form the area over all prompts is "
              + ", ".join(f"{sp['tokens']['ans_colon']['D']['formed'][sl.index(l)]:.2f}" for l in (25, 26, 27) if l in sl) + ".)\n")
        print("The gap between the gate's two values along D within each form, on the placements the direction was built from. "
              "The direction edit (lm_depth2_dir.py) moves the coordinate by the mean of the two, its 'step'; the last two numbers "
              "say how far that takes a prompt towards its form's other value. Each cell: gap with an AND in the middle / gap with "
              "an OR / step / step over the AND gap / step over the OR gap.\n")
        cols = ix_((15, 18, 21, 26, 28, 30, 36, 46))             # 15 to 21: saved for Phi-4 only, whose value appears there
        rows = []
        for t in ("m_b", "m_nl", "use"):
            g = sp["tokens"][t]["D"]["gap"]
            rows.append([r["text"][t]] + [f"{g[f1_][i]:.1f} / {g[f2__][i]:.1f} / {0.5 * (g[f1_][i] + g[f2__][i]):.1f} / "
                                          f"{0.5 * (g[f1_][i] + g[f2__][i]) / g[f1_][i]:.2f} / {0.5 * (g[f1_][i] + g[f2__][i]) / g[f2__][i]:.2f}" for _, i in cols])
        table(["token"] + [f"layer {l}" for l, _ in cols], rows)
        print("Mean projection on D relative to the placement's mean, by form and value of the gate (AND at 0 / AND at 1 / OR at 0 / "
              "OR at 1):\n")
        rows = []
        for t in ("m_b", "m_nl", "use"):
            lv = sp["tokens"][t]["D"]["level"]
            rows.append([r["text"][t]] + [f"{lv[f1_][i][0]:+.0f} / {lv[f1_][i][1]:+.0f} / {lv[f2__][i][0]:+.0f} / {lv[f2__][i][1]:+.0f}" for _, i in cols])
        table(["token"] + [f"layer {l}" for l, _ in cols], rows)


def big_last(names=None, at=(24, 26, 28, 30, 32, 34, 36, 40, 44, 46)):
    """Where the LAST gate's value, the circuit's output, can be read on a held-out direction, and whether it is a value."""
    if names is None:
        names = [f"lm_depth2_tokens_{tag}.json" for tag, _ in BIG]
    names = [f for f in names if have(f) and "last" in load(f)]
    if not names:
        return
    print("### Larger models: where the last gate's value is formed\n")
    print("The same construction for the output, out = G2(mid, c): the four cells are those of (mid, c), the direction is the pair "
          "term of the form whose last gate is AND minus that of the form whose last gate is OR, summed over the placements on "
          "another pair of input lines. Each cell gives: the area under the curve of one threshold on the projection, over both "
          "forms / the share of the projection's variance over the four cells that the last gate's value accounts for, in the form "
          "with OR last and in the form with AND last (1 for a stored value; 0.67 if the token holds mid + c on that direction). "
          "The first three rows are controls: tokens that cannot know both operands of the last gate.\n")
    for f in names:
        r = load(f)
        ls = _table_layers(r["layers"], at, 2)
        ix = [r["layers"].index(l) for l in ls]
        fo = [x for x in r["forms"] if x.endswith(">OR")][0]; fa = [x for x in r["forms"] if x.endswith(">AND")][0]
        print(f"{f}: {os.path.basename(r['args']['model'] or '')}; {r['n']} prompts.\n")
        rows = []
        for lab, t in r["last"].items():
            rows.append([r["last_text"][lab]] + [f"{t['auc'][i]:.2f} / {t[fo]['own'][i]:.2f} / {t[fa]['own'][i]:.2f}" for i in ix])
        table(["token"] + [f"layer {l}" for l in ls], rows)
        ctl = list(r["last"])[:3]
        big = []
        for lab in ctl:
            a_ = np.array(r["last"][lab]["auc"], dtype=float)
            k = int(np.nanargmax(a_))
            late = max(a_[i] for i, l in enumerate(r["layers"]) if l >= ls[0])
            big.append(f"{r['last_text'][lab]} {a_[k]:.2f} (layer {r['layers'][k]}; {late:.2f} from layer {ls[0]} on)")
        print("The table shows every second layer. Largest area under the curve of each control token over all saved layers "
              f"({r['layers'][0]} to {r['layers'][-1]}): " + "; ".join(big) + ".\n")
        # the test for a stored value at the tokens after the last gate's line, over every saved layer
        out = []
        for lab in [x for x in ("o_nl", "ans_word", "ans_colon", "ans_last") if x in r["last"]]:
            t = r["last"][lab]
            lo = np.minimum(np.array(t[fo]["own"], dtype=float), np.array(t[fa]["own"], dtype=float))
            ok = [l for i, l in enumerate(r["layers"]) if lo[i] > 0.9]
            k = int(np.nanargmax(lo))
            after = f"; from that layer on the smaller share lies between {min(lo[r['layers'].index(ok[0]):]):.2f} and {max(lo[r['layers'].index(ok[0]):]):.2f}" if ok else ""
            out.append(f"{r['last_text'][lab]}: " + (f"first at layer {ok[0]}, at {len(ok)} of the {len(r['layers'])} saved layers{after}" if ok else "at none")
                       + f" (the smaller share is largest at layer {r['layers'][k]}: {t[fo]['own'][k]:.2f} / {t[fa]['own'][k]:.2f}, area {t['auc'][k]:.2f})")
        print("Saved layers at which both shares exceed 0.9: " + "; ".join(out) + ".\n")
        print("Cosine between a placement's held-out direction and its own vector (do the placements agree on a direction):\n")
        table(["token"] + [f"layer {l}" for l in ls], [[r["last_text"][lab]] + [f"{t['cos'][i]:+.2f}" for i in ix] for lab, t in r["last"].items()])


def big_geometry(names=None):
    """Cosines between the read-off directions of the middle gate's value and of the output (lm_depth2_tokens.py --do geometry)."""
    if names is None:
        names = [f"lm_depth2_tokens_{tag}.json" for tag, _ in BIG]
    names = [f for f in names if have(f) and "geometry" in load(f)]
    if not names:
        return
    tk = dict(ans_colon="the `:` of answer", ans_word="`answer`", ans_last="the last token", o_nl="the newline of the last gate's line",
              m_nl="the newline of the middle gate's line", use="the token naming the middle gate in the last line")
    print("### Larger models: how the read-off directions lie to each other\n")
    print("O is the direction of the last gate's value (the output), D that of the middle gate's value; here each is the sum of its "
          "per-placement vectors over all 12 placements, normalised. 'Agreement' says how well a direction is determined: the "
          "cosine between its sum over the placements on one pair of input lines and its sum over the other placements, averaged "
          "over the three pairs of lines. The last row is the cosine between the pair term of (mid, c) with an AND as the last gate "
          "and with an OR: −1 if both gate words write the output along one direction (the pair term has opposite signs under the "
          "two words), 0 if they use unrelated directions.\n")
    for f in names:
        r = load(f); g = r["geometry"]; ls = g["layers"]
        print(f"{f}:\n")
        rows = []
        for k, v in g["agree"].items():
            nm, tok = k.split(" at ")
            rows.append([f"agreement of {nm} at {tk[tok]}"] + [f"{x:+.2f}" for x in v])
        for k, v in g["cos"].items():
            if k.startswith("O at ans_last against"):
                lab = f"O at the last token against O at the `:` of answer at layer {g['ref_layer']}"
            elif k.startswith("O at ans_colon, layer"):
                lab = f"O at the `:` of answer against itself at layer {g['ref_layer']}"
            else:
                nm, tok = k.split(" at ")
                lab = f"O at the `:` of answer against {nm} at {tk[tok]}, same layer"
            rows.append([lab] + [f"{x:+.2f}" for x in v])
        rows.append(["at the `:` of answer: the pair term of (mid, c) with a last AND against that with a last OR"] + [f"{x:+.2f}" for x in g["words"]])
        table([""] + [f"layer {l}" for l in ls], rows)


def big_usesites(names=None):
    """An input's value at the tokens that name it as an operand (lm_depth2_tokens.py --do usesites)."""
    if names is None:
        names = [f"lm_depth2_tokens_{tag}.json" for tag, _ in BIG]
    names = [f for f in names if have(f) and "usesites" in load(f)]
    if not names:
        return
    site = {"a at m_a": "a, at the token naming it as first operand of the middle gate", "b at m_b": "b, at the token naming it as second operand of the middle gate",
            "c at cuse": "c, at the token naming it as operand of the last gate"}
    after = {"a at m_comma2": "the `,` after it", "a at m_b_var": "the ` var` of the second operand", "a at m_b": "the number of the second operand",
             "a at m_nl": "the newline of the line"}
    gl = dict(D="D", VA="VA (the value of an AND)", VO="VO (the value of an OR)")
    gt = dict(use="the token naming the middle gate in the last line", m_nl="the newline of the middle gate's line")
    print("### Larger models: an input's value at the tokens that name it\n")
    print("The effect of an input on a token's state is the mean state with the input at 1 minus the mean with it at 0, over the 16 "
          "prompts of a placement (both forms). For each placement the direction is the sum of the effects over the placements in "
          "which that operand is ANOTHER input line; 'one threshold' is the area under the curve for the input's value along it "
          "(projections centred per placement), 'own against others' the cosine between the placement's own effect and that "
          "direction, 'separation' the difference of the mean projections. The cosines between sites and with the directions of "
          "the middle gate's value (D, and VA and VO for the value under each gate word) are between sums over all 12 placements. "
          "At a token that also holds the middle gate's value, the effect of a or b includes the part of that value that goes "
          "with the operand.\n")
    for f in names:
        r = load(f); u = r["usesites"]; ls = u["layers"]
        print(f"{f}:\n")
        rows = []
        for k, v in u["sites"].items():
            rows.append([site[k], "one threshold"] + [f2(x) for x in v["auc"]])
            if "auc_raw" in v:
                rows.append([site[k], "one threshold, nothing subtracted"] + [f2(x) for x in v["auc_raw"]])
            rows.append([site[k], "own against others"] + [f"{x:+.2f}" for x in v["cos_own"]])
            rows.append([site[k], "separation"] + [f"{x:+.1f}" for x in v["sep"]])
        table(["input and token", "measure"] + [f"layer {l}" for l in ls], rows)
        print("Cosines between the directions (sums of the effects over all placements):\n")
        rows = []
        for k, v in u["cos"].items():
            x, y = k.split(" ~ ")
            if x[0] in "abc":
                lab = f"{site[x].split(',')[0]} at its use site against {site[y].split(',')[0]} at its use site"
            else:
                kind, tok = x.split(" at ")
                lab = f"{gl[kind]} at {gt[tok]} against {site[y].split(',')[0]} at its use site"
            rows.append([lab] + [f"{c_:+.2f}" for c_ in v])
        table([""] + [f"layer {l}" for l in ls], rows)
        print("The input a at the tokens after its use site in the middle gate's line (along the direction from the placements in which a is another line):\n")
        rows = []
        for k, v in u["after"].items():
            rows.append([after[k], "one threshold"] + [f2(x) for x in v["auc"]])
            rows.append([after[k], "own against others"] + [f"{x:+.2f}" for x in v["cos_own"]])
        table(["token", "measure"] + [f"layer {l}" for l in ls], rows)
        pr = u["profile"]
        print("From layer 0, at the two use sites saved at every layer (b: second operand of the middle gate; c: operand of the last gate):\n")
        table(["", ] + [f"layer {l}" for l in pr["layers"]],
              [["b: length of the effect"] + [f"{x:.1f}" for x in pr["b"]["norm"]], ["b: one threshold"] + [f2(x) for x in pr["b"]["auc"]],
               ["b: own against others"] + [f"{x:+.2f}" for x in pr["b"]["cos_own"]],
               ["c: length of the effect"] + [f"{x:.1f}" for x in pr["c"]["norm"]], ["c: one threshold"] + [f2(x) for x in pr["c"]["auc"]],
               ["c: own against others"] + [f"{x:+.2f}" for x in pr["c"]["cos_own"]],
               ["cosine between the two sites"] + [f"{x:+.2f}" for x in pr["cos"]]])


def big_noise(names=None):
    """The change of the answer that any edit brings in a quantized model run by llama.cpp."""
    names = names or [f"lm_noise_floor_{t}.json" for t in ("coder05b_q8", "coder3b_q8", "coder7b_q8", "coder14b_q5", "phi4_q5")]
    names = [f for f in names if have(f)]
    if not names:
        return
    print("### Larger models: what any edit does to the answer of a quantized model\n")
    print("The state of one token (the newline of the middle gate's line) at one layer (13/24 of the depth) is replaced by itself plus "
          "a random vector whose length is the given fraction of the state's; 24 two-level prompts. The table gives the change of "
          "the logit difference. With the fraction 0 the state is set to itself. A smooth function of the state would give changes "
          "in proportion to the fraction; llama.cpp packs the input activations of every product with quantized weights into 8 "
          "bits, which makes the answer a step function of the state.\n")
    rows = []
    for f in names:
        r = load(f)
        for e, v in r["levels"].items():
            rows.append([f.replace("lm_noise_floor_", "").replace(".json", ""), r["layer"], r["n"], e, f"{v['mean_abs']:.4f}", f"{v['rms']:.4f}",
                         f"{v['max_abs']:.4f}", f"{v['mean']:+.4f}", sum(1 for x in v["change"] if x == 0), f"{r['mean_abs_ld']:.2f}"])
    table(["model", "layer", "prompts", "relative size of the change of the state", "change of the logit difference: mean absolute",
           "root mean square", "largest", "mean", "prompts whose logit difference does not change", "mean absolute logit difference of the prompts"], rows)


def big_chain(tags=None, at=(24, 26, 28, 30, 32, 34, 36, 38, 40, 42, 44, 46), files=None):
    """Three-level chains out = G3(v2, d), v2 = G2(v1, c), v1 = G1(a, b): where each of the three variables is a value."""
    tags = tags or [t for t, _ in BIG]
    names = files or [f"lm_depth3_{t}.json" for t in tags]
    names = [f for f in names if have(f)]
    if not names:
        return
    lab = dict(g1_arg2="line of v1: second operand", g1_nl="line of v1: newline", v1_use="line of v2: token naming v1",
               g2_arg2="line of v2: second operand (names c)", g2_nl="line of v2: newline", v2_use="last line: token naming v2",
               g3_arg2="last line: second operand (names d)", g3_nl="last line: newline", ans_word="`answer`", ans_colon="`:` of answer")
    what = dict(v1="v1 = G1(a, b), the first gate", v2="v2 = G2(v1, c), the second gate", out="out = G3(v2, d), the output")
    print("### Larger models: three-level chains, the three variables one after the other\n")
    print("768 prompts: out = G3(v2, d), v2 = G2(v1, c), v1 = G1(a, b) over four inputs, every choice of AND and OR for the three gates, "
          "the six pairs of input lines for (a, b), all 16 assignments. For each variable the direction is built as for the two-level "
          "circuits: the pair term of the variable's two operands with its gate word AND minus that with OR, summed over the "
          "placements on another pair of input lines; for v1 and v2 it is taken from the prompts in which the next gate hides the "
          "variable, so that nothing computed from the variable is mixed into it. Each cell gives: the area under the curve of one "
          "threshold on the projection over both gate words / the share of the projection's variance over the four operand cells that "
          "the gate's value accounts for with the word AND / with the word OR (1 for a stored value; 0.67 for a count of the two "
          "operands).\n")
    for f in names:
        r = load(f)
        ls = [l for l in at if l in r["layers"]]
        ix = [r["layers"].index(l) for l in ls]
        print(f"{f}: accuracy {r['accuracy']:.3f} over {r['n']} prompts ({r['n_ties']} ties); by form "
              + ", ".join(f"{k} {v:.2f}" for k, v in r["acc_by_form"].items())
              + f"; groups of 16 assignments with every answer right: {r['groups_all_right']} of {r['n_groups']}; mean absolute logit difference {r['mean_abs_ld']:.2f}.\n")
        for v in r["var"]:
            print(f"{what[v]}:\n")
            rows = [[lab[t]] + [f"{o['auc'][i]:.2f} / {o['share']['AND']['AND'][i]:.2f} / {o['share']['OR']['OR'][i]:.2f}" for i in ix]
                    for t, o in r["var"][v].items()]
            table(["token"] + [f"layer {l}" for l in ls], rows)
        print("First saved layer at which one threshold separates the value (area at least 0.9) and the value explains at least 0.9 of "
              "the variance over the cells under both gate words ('none': no saved layer), and the largest area at any saved layer:\n")
        rows = []; gaps_ = []
        for v in r["var"]:
            for t, o in r["var"][v].items():
                sa_, so_ = o["share"]["AND"]["AND"], o["share"]["OR"]["OR"]
                ok = [l for l, a_, sa, so in zip(r["layers"], o["auc"], sa_, so_) if a_ >= 0.9 and sa >= 0.9 and so >= 0.9]
                rows.append([v, lab[t], ok[0] if ok else "none", _runs_of(ok), f"{max(o['auc']):.2f}"])
                miss = [k for k, l in enumerate(r["layers"]) if ok and ok[0] < l < ok[-1] and l not in ok]
                if miss:
                    rg = lambda x: f"{min(x[k] for k in miss):.2f} to {max(x[k] for k in miss):.2f}"
                    gaps_.append(f"{v} at the {lab[t]}: between its first and last such layer, layers {_runs_of([r['layers'][k] for k in miss])} do not pass "
                                 f"(share with the word AND {rg(sa_)}, with OR {rg(so_)}, area {rg(o['auc'])})")
        table(["variable", "token", "first layer", "every such layer", "largest area"], rows)
        if gaps_:
            print("; ".join(gaps_) + ".\n")
        print("The saved layer at which the smaller of the two shares (word AND, word OR) is largest, with both shares there; "
              "then the same with the operands' own codes projected out of the direction (where saved):\n")
        rows = []
        for v in r["var"]:
            for t, o in r["var"][v].items():
                sa, so = o["share"]["AND"]["AND"], o["share"]["OR"]["OR"]
                k = int(np.argmax(np.minimum(sa, so)))
                row = [v, lab[t], r["layers"][k], f"{sa[k]:.2f} / {so[k]:.2f}"]
                if "ortho" in o:
                    qa, qo = o["ortho"]["share"]["AND"], o["ortho"]["share"]["OR"]
                    k2 = int(np.argmax(np.minimum(qa, qo)))
                    row += [r["layers"][k2], f"{qa[k2]:.2f} / {qo[k2]:.2f}"]
                else:
                    row += ["–", "–"]
                rows.append(row)
        table(["variable", "token", "layer", "shares AND / OR", "codes out: layer", "codes out: shares AND / OR"], rows)
        print("The same shares in the prompts where the next gate hides the variable / where it lets it through (v1 and v2; "
              "word AND, then word OR):\n")
        rows = []
        for v in ("v1", "v2"):
            for t, o in r["var"][v].items():
                rows.append([v, lab[t]] + [f"{o['share_hidden']['AND'][i]:.2f}, {o['share_hidden']['OR'][i]:.2f} / {o['share_open']['AND'][i]:.2f}, {o['share_open']['OR'][i]:.2f}"
                                           for i in ix])
        table(["variable", "token"] + [f"layer {l}" for l in ls], rows)
        if "cos" in r and all("cells" in o for v in r["var"] for o in r["var"][v].values()):
            cl = [l for l in (28, 30, 36, 46) if l in r["layers"]]
            cx = [r["layers"].index(l) for l in cl]
            print("The read-off in the four cells of the variable's operands (x, y): x is the first operand (the input a for v1, "
                  "v1 for v2, v2 for the output) and y the second (the inputs b, c and d). Mean projection relative to the cell with "
                  "both at 0, in units of the gap between the variable's two values. A value gives 0, 0, 1 under an AND and 1, 1, 1 "
                  "under an OR for the cells (x, y) = (0, 1), (1, 0), (1, 1). 'Codes out': the same with the operands' own codes "
                  "projected out of the direction (the codes are the main effects of x and y less the part that the gate's value "
                  "accounts for, from the other placements); then the area under the curve and the shares under AND / OR are given "
                  "again.\n")
            rows = []
            fc = lambda c_: " ".join(f"{x:+.2f}" for x in c_[1:])
            for v, t in (("v1", "g1_nl"), ("v1", "v1_use"), ("v2", "g2_nl"), ("v2", "v2_use"), ("out", "g3_nl"), ("out", "ans_word"), ("out", "ans_colon")):
                o = r["var"][v][t]
                for l, i in zip(cl, cx):
                    rows.append([v, lab[t], l, fc(o["cells"]["AND"][i]), fc(o["cells"]["OR"][i]),
                                 f"{o['auc'][i]:.2f} / {o['share']['AND']['AND'][i]:.2f} / {o['share']['OR']['OR'][i]:.2f}",
                                 fc(o["ortho"]["cells"]["AND"][i]), fc(o["ortho"]["cells"]["OR"][i]),
                                 f"{o['ortho']['auc'][i]:.2f} / {o['ortho']['share']['AND'][i]:.2f} / {o['ortho']['share']['OR'][i]:.2f}",
                                 f"{o['ortho']['cos'][i][0]:+.2f}", f"{o['ortho']['cos'][i][1]:+.2f}"])
            table(["variable", "token", "layer", "cells under an AND: (0,1) (1,0) (1,1)", "cells under an OR", "area / share AND / share OR",
                   "codes out: cells under an AND", "codes out: cells under an OR", "codes out: area / share AND / share OR",
                   "cosine of the direction with the code of y", "with the code of x"], rows)
            print("Cosines between the directions of two variables, or of one variable at two tokens (sums over all placements):\n")
            nm = lambda k: (lambda v, t: f"{v} at {lab[t]}")(*k.split("@"))
            table(["directions"] + [f"layer {l}" for l in ls],
                  [[" against ".join(nm(k) for k in key.split(" ~ "))] + [f"{c_[i]:+.2f}" for i in ix] for key, c_ in r["cos"].items()])
    enames = [f"lm_depth3_edit_{t}.json" for t in tags]
    for f in [f for f in enames if have(f)]:
        r = load(f)
        layers = r["layers"]
        print(f"{f}: a variable's coordinate along its direction is moved by its gap towards the other value at the named tokens and "
              f"layers ('rand': the same size along a random direction orthogonal to it); {len(r['used'])} of the {r['n']} prompts; unedited runs "
              f"differ from the saved ones by at most {r['unedited_max_diff']:.4f}. 'shift' is the change of the logit difference towards the answer the "
              "circuit gives after the edit (where the answer should stay: in the direction of the value written).\n")
        rows = []
        used = np.array(r["used"]); ld0 = np.array(r["ld"], dtype=float)
        out0 = np.array([m["out"] for m in r["meta"]])
        for item, c in r["conds"].items():
            eo = np.array(c["exp_out"])
            for k, sel_ in (("answer should change", eo[used] != 0), ("answer should stay", eo[used] == 0)):
                s_ = c["summary"].get(k)
                if s_:
                    ii = used[sel_]
                    assert len(ii) == s_["n"]
                    margin = float((ld0[ii] * (2 * out0[ii] - 1)).mean())      # the unedited logit difference, towards the prompt's own answer
                    rows.append([item, k, s_["n"], f"{s_['shift']:+.2f} ± {s_['se']:.2f}", f"{margin:+.2f}", f"{s_['sign_changed']:.2f} of {s_['n_right']}", f"{s_['as_circuit']:.2f}"])
        table(["condition", "prompts in which the", "n", "shift (logits)", "unedited margin of these prompts (logits towards their own answer)",
               "answers that change sign (prompts the model has right)", "answer as the circuit says after the edit"], rows)
        keys = ("v1@g1_nl", "v1@v1_use", "v2@g2_nl", "v2@v2_use", "v2@g3_nl", "out@ans_colon")
        print("Read-offs after the edit, by what the circuit says should happen to v2 and to the output (the edited variable's own "
              "read-offs: 1 means it now reads the value written; the other variables': change in units of their gap, to compare with "
              "the expected change), at layer 36 / at layer 46, the last one saved. A 'rand' condition holds a coordinate along a "
              "new random direction at every edited layer, so its vectors add up over the layers (21 layers from layer 26: "
              "about 4.6 times the length of one step), where the variable's own direction turns slowly and its steps largely replace one another (about two steps in all if each layer's addition is carried on unchanged, by the tenth referee's calculation from the saved directions):\n")
        rows = []
        k36, k46 = layers.index(36), layers.index(46)
        signed = []
        for item, c in r["conds"].items():
            le = np.array(c["ld_edit"], dtype=float)
            ev, eo = np.array(c["exp_v2"], dtype=float), np.array(c["exp_out"], dtype=float)
            wr = np.array([1 - m[c["variable"]] for m in r["meta"]])                # the value written
            for key, b in c["by_expected"].items():
                rows.append([item, key.replace("|", ", "), b["n"], f"{b['ld_shift']:+.2f}", f"{b['sign_changed']:.2f}"]
                            + [f"{b['moved'][k][k36]:+.2f} / {b['moved'][k][k46]:+.2f}" for k in keys])
                want = dict(p_.split(" ") for p_ in key.split("|"))
                ii = used[(ev[used] == int(want["v2"])) & (eo[used] == int(want["out"]))]
                assert len(ii) == b["n"]
                d_ = le[ii] - ld0[ii]
                assert abs(d_.mean() - b["ld_shift"]) < 1e-6
                sd = d_ * (2 * wr[ii] - 1)
                signed.append([item, key.replace("|", ", "), b["n"], int(wr[ii].sum()), f"{d_.mean():+.2f}",
                               f"{sd.mean():+.2f} ± {sd.std(ddof=1) / np.sqrt(len(sd)):.2f}", int((d_ < 0).sum())])
        table(["condition", "expected change of", "n", "change of the logit difference", "answers that change sign"] + list(keys), rows)
        print("The same groups with the change of the logit difference counted in the direction of the value written (plus where 1 "
              "is written, minus where 0 is written; mean and standard error over prompts). In a group in which the variable is "
              "written to 1 in some prompts and to 0 in others, the plain mean above averages changes of both signs, and so do the "
              "read-offs of that group, which are stored as group means only:\n")
        table(["condition", "expected change of", "n", "prompts in which 1 is written", "change of the logit difference",
               "the same in the direction of the value written", "prompts in which the logit difference falls"], signed)
        # the largest read-off change under each condition at the tokens it does not edit, by layer range
        print("The largest absolute mean change of a read-off (over the groups above) at layers 28 to 36 / 38 to 46; in the last "
              "column the largest at any saved layer up to 36 among all the read-offs that were stored (every variable at every "
              "token it was saved at), with the read-off it belongs to:\n")
        rows = []
        lo = [i for i, l in enumerate(layers) if 28 <= l <= 36]; hi = [i for i, l in enumerate(layers) if 38 <= l <= 46]
        upto = [i for i, l in enumerate(layers) if l <= 36]
        for item, c in r["conds"].items():
            allk = list(next(iter(c["by_expected"].values()))["moved"])
            top = max((max(abs(b["moved"][k][i]) for b in c["by_expected"].values() for i in upto), k) for k in allk)
            rows.append([item] + [f"{max(abs(b['moved'][k][i]) for b in c['by_expected'].values() for i in lo):.2f} / "
                                  f"{max(abs(b['moved'][k][i]) for b in c['by_expected'].values() for i in hi):.2f}" for k in keys]
                        + [f"{top[0]:.2f} ({top[1]}, of {len(allk)})"])
        table(["condition"] + list(keys) + ["largest of all stored read-offs up to layer 36"], rows)


def _two_way_shares(T):
    """The shares of the variance of a table in its row effect, its column effect and the rest (as lm_depth2_cross.two_way)."""
    g = T.mean(); rw, cl = T.mean(1) - g, T.mean(0) - g
    rest = T - g - rw[:, None] - cl[None, :]
    tot = ((T - g) ** 2).sum()
    return T.shape[1] * (rw ** 2).sum() / tot, T.shape[0] * (cl ** 2).sum() / tot, (rest ** 2).sum() / tot


def big_cross(names=None):
    """The two routes of the middle gate's operands to the answer, crossed: input lines say x, gate lines say y."""
    if names is None:
        names = [f"lm_depth2_cross_{tag}{sfx}.json" for tag, _ in BIG
                 for sfx in ("", "_same", "_hidden", "_coord", "_step", "_coord_hidden", "_rand", "_rand_hidden", "_rand_s1", "_rand_s1_hidden")]
    names = [f for f in names if have(f)]
    if not names:
        return
    print("### Larger models: the route through the gate lines and the direct route, crossed\n")
    print("In a cell (form, placement of the middle gate, value of c) each of the four assignments x of the middle gate's operands is "
          "run with the states of all tokens of both gate lines, at every layer, taken from the unedited run of each assignment y. "
          "The input lines say x and the gate lines say y; the diagonal is the unedited model. The 4 by 4 table of the logit "
          "difference is split as a two-way layout: 'direct' is the effect of x averaged over y (what reaches the answer without the "
          "gate lines), 'gate lines' the effect of y averaged over x, and 'not additive' what is left. For each route the means by "
          "the number of operands at 1 are given, and t, the place of the one-operand mean between the other two (0: a step as "
          "an AND makes it, 1: a step as an OR makes it, 0.5: a count). A file with conditions crosses something smaller than "
          "the two gate lines, named in the notation of the swap table (Dproj@arg2+nl+use:26: only the coordinate along the "
          "held-out direction D of the middle gate's value, at the second operand and the newline of the middle gate's line and "
          "at the token naming the gate in the last line, from layer 26 on, is set to what it is in the unedited run of "
          "assignment y, and everything else is left to the model); 'gate lines' in the headers then stands for that.\n")
    tt = lambda p: "–" if p["t"] is None else f"{p['t']:+.2f}"
    tc = lambda p: "–" if not p.get("t_cells") else f"{p['t_cells'][0]:+.2f} ({p['t_cells'][1]:+.2f} to {p['t_cells'][2]:+.2f})"
    fm = lambda v: " / ".join(f"{x:+.2f}" for x in v)

    def one_file(r, what, col, written):
        rows = []
        for key, e in r["summary"].items():
            form, cc = key.split("|")
            rows.append([form, cc[2:], "open" if e["opens"] else "hidden", e["n_cells"],
                         f"{e['share_direct_cells'][0]:.3f} ± {e['share_direct_cells'][1]:.3f}", f"{e['share_lines_cells'][0]:.3f} ± {e['share_lines_cells'][1]:.3f}",
                         f"{e['share_rest_cells'][0]:.3f} ± {e['share_rest_cells'][1]:.3f}",
                         fm(e["direct_profile"]["by_count"]), tt(e["direct_profile"]), tc(e["direct_profile"]),
                         fm(e["lines_profile"]["by_count"]), tt(e["lines_profile"]), tc(e["lines_profile"]),
                         fm(e["diag_profile"]["by_count"]), tt(e["diag_profile"])])
        table(["form", "c", "last gate", "cells", "share: direct (mean over cells ± s.e.)", f"share: {what}", "share: not additive",
               "direct, by number of operands at 1", "t", "t per cell: median (quartiles)",
               f"{what}, by number of operands at 1", "t", "t per cell: median (quartiles)", "unedited (diagonal)", "t"], rows)
        for key, e in r["summary"].items():
            print(f"{key}: mean logit difference; rows: the input lines say (a, b); columns: {col} (a, b)\n")
            table(["input lines", f"{what} 00", "01", "10", "11"],
                  [[f"{ab[0]}{ab[1]}"] + [f"{x:+.2f}" for x in e["table"][i]] for i, ab in enumerate(((0, 0), (0, 1), (1, 0), (1, 1)))])
        print("The same by the number of operands at 1 that each side says (the two single-operand rows and columns averaged; where both "
              "sides say one operand, the column 'one' is the same operand and the next column the other one). Bold: the unedited model.\n")
        for key, e in r["summary"].items():
            T = np.array(e["table"])
            one = lambda v: 0.5 * (v[1] + v[2])
            rows = [["none", f"**{T[0, 0]:+.2f}**", f"{one(T[0]):+.2f}", "", f"{T[0, 3]:+.2f}"],
                    ["one", f"{one(T[:, 0]):+.2f}", f"**{0.5 * (T[1, 1] + T[2, 2]):+.2f}**", f"{0.5 * (T[1, 2] + T[2, 1]):+.2f}", f"{one(T[:, 3]):+.2f}"],
                    ["both", f"{T[3, 0]:+.2f}", f"{one(T[3]):+.2f}", "", f"**{T[3, 3]:+.2f}**"]]
            print(f"{key}:\n")
            table(["the input lines say", f"{col} none", "one", "one, the other operand", "both"], rows)
        # do the two sides add?  The effect of each side by what the other side says, and the sign of the single runs.
        print("Do the two sides add? The effect of each side, both operands at 1 minus none, by what the other side says (mean over the "
              "cells ± standard error over the cells; under a sum the three numbers of a row are equal), and in brackets where the "
              "one-operand level lies between none and both (0: as an AND of the operands would put it, 1: as an OR would, from "
              "the mean table). For comparison, the two-way split of a table that is 1 only where the column says both and the row "
              "says at least one operand at 1, and 0 elsewhere, gives the shares "
              + " / ".join(f"{x:.3f}" for x in _two_way_shares(np.array([[0, 0, 0, 0], [0, 0, 0, 1], [0, 0, 0, 1], [0, 0, 0, 1.0]])))
              + " (direct / written part / not additive).\n")
        se = lambda v: f"{v.mean():+.2f} ± {v.std(ddof=1) / np.sqrt(len(v)):.2f}"
        for key, e in r["summary"].items():
            form, cc = key.split("|")
            Ts = np.array([c["table"] for c in r["cells"] if c["form"] == form and str(c["c"]) == cc[2:]])     # [cells, x, y]
            Tm = Ts.mean(0)
            place = lambda lo, mid_, hi: f"{(mid_ - lo) / (hi - lo):.2f}" if abs(hi - lo) > 1e-9 else "–"
            rows = [[f"the input lines (rows), where {col} ..."] +
                    [f"{se(Ts[:, 3, 0] - Ts[:, 0, 0])} ({place(Tm[0, 0], 0.5 * (Tm[1, 0] + Tm[2, 0]), Tm[3, 0])})",
                     f"{se(0.5 * (Ts[:, 3, 1] + Ts[:, 3, 2] - Ts[:, 0, 1] - Ts[:, 0, 2]))} "
                     f"({place(0.5 * (Tm[0, 1] + Tm[0, 2]), 0.25 * (Tm[1, 1] + Tm[2, 2] + Tm[1, 2] + Tm[2, 1]), 0.5 * (Tm[3, 1] + Tm[3, 2]))})",
                     f"{se(Ts[:, 3, 3] - Ts[:, 0, 3])} ({place(Tm[0, 3], 0.5 * (Tm[1, 3] + Tm[2, 3]), Tm[3, 3])})"],
                    [f"{what} (columns), where the input lines say ..."] +
                    [f"{se(Ts[:, 0, 3] - Ts[:, 0, 0])} ({place(Tm[0, 0], 0.5 * (Tm[0, 1] + Tm[0, 2]), Tm[0, 3])})",
                     f"{se(0.5 * (Ts[:, 1, 3] + Ts[:, 2, 3] - Ts[:, 1, 0] - Ts[:, 2, 0]))} "
                     f"({place(0.5 * (Tm[1, 0] + Tm[2, 0]), 0.25 * (Tm[1, 1] + Tm[2, 2] + Tm[1, 2] + Tm[2, 1]), 0.5 * (Tm[1, 3] + Tm[2, 3]))})",
                     f"{se(Ts[:, 3, 3] - Ts[:, 3, 0])} ({place(Tm[3, 0], 0.5 * (Tm[3, 1] + Tm[3, 2]), Tm[3, 3])})"]]
            print(f"{key}:\n")
            table(["effect, both minus none, of", "... none", "... one", "... both"], rows)
            cnt = lambda xs, ys: f"{int(sum((Ts[:, x, y] > 0).sum() for x in xs for y in ys))} of {len(Ts) * len(xs) * len(ys)}"
            G = [("none", [0]), ("one", [1, 2]), ("both", [3])]
            print(f"{key}: runs with a positive logit difference (answer 1), of all runs of the entry:\n")
            table(["the input lines say", f"{col} none", "one", "both"], [[nx] + [cnt(xs, ys) for _, ys in G] for nx, xs in G])
            gv = np.array([[0, 0, 0, 1], [0, 0, 0, 1], [0, 0, 0, 1], [0, 0, 0, 1]]) if form.startswith("AND") else np.array([[0, 1, 1, 1]] * 4)
            dis = [(x, y) for x in range(4) for y in range(4) if gv[x, y] != gv[y, x].T]
            agree_cols = sum(int(((Ts[:, x, y] > 0) == bool(gv[x, y])).sum()) for x, y in dis)
            print(f"In the {len(dis) * len(Ts)} runs in which the two sides give the gate different values, the sign of the logit difference "
                  f"is that of the gate's value by {what if what.startswith('the ') else 'the ' + what} in {agree_cols / (len(dis) * len(Ts)):.2f} and by the input lines in "
                  f"{1 - agree_cols / (len(dis) * len(Ts)):.2f}.\n")
        # the shift from the unedited prompt, by what the prompt says and what is written (single-operand cases averaged)
        print("Shift of the logit difference from the unedited prompt (mean over the cells, standard error over the cells in brackets), "
              "by the assignment of the prompt and the assignment whose states or coordinates are written:\n")
        for key in r["summary"]:
            form, cc = key.split("|")
            cells = [c for c in r["cells"] if c["form"] == form and str(c["c"]) == cc[2:]]
            Ts = np.array([c["table"] for c in cells])                      # [cells, x, y]
            D = Ts - np.einsum("cxx->cx", Ts)[:, :, None]
            groups = [("none", "one", [(0, 1), (0, 2)]), ("none", "both", [(0, 3)]),
                      ("one", "none", [(1, 0), (2, 0)]), ("one", "the other one", [(1, 2), (2, 1)]), ("one", "both", [(1, 3), (2, 3)]),
                      ("both", "one", [(3, 1), (3, 2)]), ("both", "none", [(3, 0)])]
            rows = []
            for px, py, xy in groups:
                v = np.mean([D[:, x, y] for x, y in xy], 0)                 # per cell
                full = np.mean([Ts[:, y, y] - Ts[:, x, x] for x, y in xy], 0)
                rows.append([px, py, f"{v.mean():+.2f} ({v.std(ddof=1) / np.sqrt(len(v)):.2f})", f"{full.mean():+.2f}",
                             f"{v.sum() / full.sum():.2f}" if abs(full.sum()) > 1e-9 else "–"])
            print(f"{key} ({len(cells)} cells):\n")
            table(["the prompt says", f"written: {written} in the prompt that says", "shift", "unedited difference between the two prompts", "ratio"], rows)

    for f in names:
        r = load(f)
        print(f"{f}: {os.path.basename(r['args']['model'])}; {len(r['cells'])} cells; the unedited runs differ from the saved logit differences by at most "
              f"{r['max_ld_diff']:.4f}."
              + (f" The random directions are the {_draw(r)} draw (--seed {r['args'].get('seed', 0)})."
                 if any(k_.startswith("Irand") for k_ in r.get("by_cond", {})) else "") + "\n")
        if "by_cond" in r:
            for item, rc in r["by_cond"].items():
                if rc.get("do"):
                    kind, rest_ = item.split("@"); tok_, l0 = rest_.split(":")
                    which = "first" if tok_ == "midarg1" else "second"
                    RL = r["read_layers"]
                    print(f"do(input) at a use site: {item}. At the token that names the middle gate's {which} operand, from layer {l0} on, "
                          + ("the coordinate along the direction of 'the value of the named input' is set to what it is in the prompt with that "
                             "operand flipped (the other operand unchanged); the direction is the effect of c's value on the token naming c in the "
                             "last gate's line, summed over the placements in which c is another input line than the one named at the edited token "
                             "(8 of the 12, the prompt's own placement among them). "
                             if kind == "Iproj" else
                             "the coordinate along the direction of 'the value of the named input' (as in Iproj) is set to the prompt's own "
                             "value plus, where the operand goes from 0 to 1, or minus the gap of that coordinate between an input at 1 and "
                             "at 0, which is taken from c's token in the same placements as the direction; what is written does not "
                             "depend on the other operand or on the gate word. " if kind == "Istep" else
                             "the control for Istep: the state's coordinate along a random direction is set to the prompt's own value "
                             "plus or minus the same gap as in Istep, with the same signs. The random direction is orthogonal to the "
                             "direction of 'the value of the named input' of every edited layer and is the same at every layer (one "
                             "per operand and placement), so the state is displaced by one step throughout. " if kind == "Irand" else
                             "the control for Istep with a new random direction at every layer, each orthogonal to that layer's "
                             "direction of 'the value of the named input': the coordinate along it is set to the prompt's own value plus "
                             "or minus the same gap as in Istep. The displacements of the layers add up, so the state is moved "
                             "further than by Istep. " if kind == "Irandl" else
                             "the whole state of the token is taken from the prompt with that operand flipped. ")
                          + ("The cells are those in which the last gate hides the middle gate, so the circuit's answer does not change "
                             "with the operand. " if not rc["cells"][0]["opens"] else "")
                          + f"The prompt's own values written back change the logit difference by at most {rc['own_value_max_change']:.4f} and the "
                          f"read-offs by at most {rc.get('own_read_max_change', float('nan')):.4f} gaps (first two cells). 'Shift' is the change of "
                          "the logit difference (mean over cells, standard error over cells in brackets), 'really flipped' the unedited "
                          "difference between the prompt with the operand flipped and the prompt, 'ratio' the first over the second "
                          "(sums over cells). The read-offs are of the middle gate's value, on its held-out direction D, in units of "
                          "the gap between the gate's two values: after the edit, and in brackets for the really flipped prompt."
                          + (" 'Step' is the change of the edited coordinate itself at the edited token, counted in the direction of the "
                             f"flip, at layer {RL[1]}: what the edit writes, and in brackets the difference between the really flipped prompt "
                             "and the prompt." if any("step" in v and v["step"] for e in rc["summary"].values() for v in e.values()) else "") + "\n")
                    for key, e in rc["summary"].items():
                        rows = []
                        for g, v in e.items():
                            n0, n1 = g.split(">")
                            st_ = v.get("step") or {}
                            rows.append([f"{'none one both'.split()[int(n0)]} → {'none one both'.split()[int(n1)]}", "changes" if v["gate_changes"] else "stays", v["n_cells"],
                                         f"{v['shift'][0]:+.2f} ({v['shift'][1]:.2f})", f"{v['real'][0]:+.2f}", "–" if v["ratio"] is None else f"{v['ratio']:.2f}"]
                                        + ([f"{st_['step_written'][1]:+.1f} ({st_['step_real'][1]:+.1f})"] if st_ else [])
                                        + [f"{x:+.2f} ({y:+.2f})" for x, y in zip(v["read"]["nl"][0], v["read_real"]["nl"])]
                                        + [f"{x:+.2f} ({y:+.2f})" for x, y in zip(v["read"]["use"][0], v["read_real"]["use"])])
                        print(f"{key}:\n")
                        table(["operands at 1: before → after the flip", "the gate's value", "cells", "shift", "really flipped", "ratio"]
                              + (["step"] if any(v.get("step") for v in e.values()) else [])
                              + [f"read-off at the newline of the gate's line, layer {l}" for l in RL]
                              + [f"read-off at the token naming the gate, layer {l}" for l in RL], rows)
                        # the unit against the gate's own gap in these cells (the unit is the mean of the two forms' gaps, all values of c)
                        form_, c_ = key.split("|c=")
                        AB_ = ((0, 0), (0, 1), (1, 0), (1, 1))
                        gv = np.array([(a_ & b_) if form_.startswith("AND") else (a_ | b_) for a_, b_ in AB_])
                        own, bn = {}, {}
                        for t in ("nl", "use"):
                            R0 = np.array([c["read0"][t] for c in rc["cells"] if c["form"] == form_ and c["c"] == int(c_)])   # [cells, 4, layers]
                            own[t] = (R0[:, gv == 1].mean(1) - R0[:, gv == 0].mean(1)).mean(0)
                            bn[t] = (R0[:, 3] - R0[:, 0]).mean(0)
                        print(f"In these cells the unedited read-off of the gate's value 1 lies above that of its value 0 (means over the "
                              f"assignments with that value) by " + ", ".join(f"{x:.2f}" for x in own["nl"]) + " units at the newline and "
                              + ", ".join(f"{x:.2f}" for x in own["use"]) + f" at the token naming the gate (layers {', '.join(map(str, RL))}); "
                              "both operands at 1 against both at 0: " + ", ".join(f"{x:.2f}" for x in bn["nl"]) + " and "
                              + ", ".join(f"{x:.2f}" for x in bn["use"]) + ".\n")
                    continue
                print(f"Crossed: {item}. The prompt's own values written back change the logit difference by at most {rc['own_value_max_change']:.4f} "
                      f"(run in the first two cells).\n")
                one_file(rc, "the written part", "the written part says", "what that part holds")
        else:
            one_file(r, "gate lines", "the gate lines say", "the states of the gate lines")


def _draw(r):
    """The draw of the random directions of an input-edit control file, by its --seed."""
    return {0: "first", 1: "second"}.get(r["args"].get("seed", 0), f"seed-{r['args'].get('seed', 0)}")


def big_input_summary(names=None):
    """do(input) at a use site, all conditions side by side: do the two edited prompts pass each other, and the margins."""
    if names is None:
        names = [f"lm_depth2_cross_{tag}{sfx}.json" for tag, _ in BIG
                 for sfx in ("_coord", "_step", "_coord_hidden", "_rand", "_rand_hidden", "_rand_s1", "_rand_s1_hidden")]
    names = [f for f in names if have(f) and any(rc.get("do") for rc in load(f).get("by_cond", {}).values())]
    if not names:
        return
    AB_ = ((0, 0), (0, 1), (1, 0), (1, 1))
    gate = lambda form, x: (AB_[x][0] & AB_[x][1]) if form.startswith("AND") else (AB_[x][0] | AB_[x][1])
    kn = dict(Iproj="coordinate from the flipped prompt", Istep="fixed step on the input's direction", Iset="whole state from the flipped prompt",
              Irand="the step on a random direction held over the layers", Irandl="the step on a new random direction at every layer")

    def jk(num, den):
        num, den = np.asarray(num, float), np.asarray(den, float)
        loo = (num.sum() - num) / (den.sum() - den)
        return f"{num.sum() / den.sum():.2f} ± {np.sqrt((len(num) - 1) / len(num) * ((loo - loo.mean()) ** 2).sum()):.2f}"

    def parts(cells, form, w, t, li):
        """Per cell: the measure's numerator, the same for the two flips in which the gate stays, the denominator, and the
        largest movement of the read-off among the cell's four flips."""
        num, stay, den, mov = [], [], [], []
        for c in cells:
            up = [d for d in c["do"] if gate(form, d["x"]) == 0 and gate(form, d["y"]) == 1]
            dn = [d for d in c["do"] if gate(form, d["x"]) == 1 and gate(form, d["y"]) == 0]
            st = [d for d in c["do"] if gate(form, d["x"]) == gate(form, d["y"])]
            s1 = [d for d in st if AB_[d["y"]][w] == 1]; s0 = [d for d in st if AB_[d["y"]][w] == 0]      # the operand written to 1, to 0
            assert len(up) == 1 and len(dn) == 1 and up[0]["x"] == dn[0]["y"] and up[0]["y"] == dn[0]["x"]
            assert len(s1) == 1 and len(s0) == 1 and s1[0]["x"] == s0[0]["y"] and s1[0]["y"] == s0[0]["x"]
            assert AB_[up[0]["x"]][w] == 0 and AB_[up[0]["y"]][w] == 1          # the gate goes to 1 where the operand is written to 1
            r0 = c["read0"][t]
            mv = lambda d: d["read"][t][li] - r0[d["x"]][li]
            num.append(mv(up[0]) - mv(dn[0])); stay.append(mv(s1[0]) - mv(s0[0])); den.append(r0[up[0]["y"]][li] - r0[up[0]["x"]][li])
            mov.append(max(abs(mv(d)) for d in (up[0], dn[0], s1[0], s0[0])))
        return np.array(num), np.array(stay), np.array(den), np.array(mov)

    def conditions():
        for f in names:
            r = load(f); RL = r["read_layers"]
            for item, rc in r["by_cond"].items():
                if not rc.get("do"):
                    continue
                kind, rest_ = item.split("@"); tok_ = rest_.split(":")[0]
                yield r, RL, item, rc, kind, tok_, (_draw(r) if kind in ("Irand", "Irandl") else "–")
    print("### Larger models: the edit of an input's value at a use site, all conditions side by side\n")
    print("Summaries of the do(input) runs of the table above. First, do the two edited prompts pass each other? In a cell the "
          "two prompts that differ in the edited operand and give the gate different values are each edited towards the other. "
          "The entry is the movement of the gate's read-off in the prompt whose gate should go from 0 to 1, minus its movement in "
          "the prompt whose gate should go from 1 to 0, over the unedited difference between the two prompts on the same "
          "read-off (sums over the cells; ± the standard error leaving one cell out). 0: the edit does nothing to the read-off. "
          "1: after the edit the two prompts read the same, which removing or weakening what tells them apart can do at most. "
          "Above 1: they have passed each other, and the prompt whose operand was written to 1 reads above the prompt whose "
          "operand was written to 0. 2: each reads what the other read. The read-off is the middle gate's value on its held-out "
          "direction D. 'Draw' names the draw of the random directions of a control (first: --seed 0, second: --seed 1; the "
          "open and the hidden cells of one draw use the same directions).\n")
    head = ["cells: last gate", "condition", "draw", "what is written", "operand", "gate word", "cells"]
    rows, rows_net, rows_cells, no_measure, ctl_above, n_ctl = [], [], [], [], [], 0
    for r, RL, item, rc, kind, tok_, draw in conditions():
        w = 0 if tok_ == "midarg1" else 1
        for form in dict.fromkeys(c["form"] for c in rc["cells"]):
            cells = [c for c in rc["cells"] if c["form"] == form]
            row = ["open" if cells[0]["opens"] else "hidden", item, draw, kn[kind], "first" if tok_ == "midarg1" else "second", form.split(">")[0], len(cells)]
            row_net, row_cells, big, big_net = list(row), list(row), [], []
            net_cells = []
            for t in ("nl", "use"):
                above, above_net = [], []
                for li in range(len(RL)):
                    num, stay, den, mov = parts(cells, form, w, t, li)
                    row.append(jk(num, den)); row_net.append(jk(num - stay, den))
                    ok = den > 0            # a cell whose unedited read-off does not put the prompt with the gate at 1 above the other has no measure
                    if kind in ("Irand", "Irandl"):
                        n_ctl += int(ok.sum())
                        for i in np.flatnonzero(ok & ((num > den) | (num - stay > den))):
                            ctl_above.append(f"{row[0]} cells, {item}, {draw} draw, {row[5]} in the middle, "
                                             f"{'newline of the gate\'s line' if t == 'nl' else 'token naming the gate'}, layer {RL[li]}: "
                                             f"measure {num[i] / den[i]:.2f}, net {(num[i] - stay[i]) / den[i]:.2f}, unedited difference "
                                             f"{den[i]:.3f} of a gap, largest movement of the read-off among the cell's four flips {mov[i]:.3f}")
                    of = "" if ok.all() else f" of {int(ok.sum())}"
                    above.append(f"{int((num[ok] > den[ok]).sum())}{of}"); above_net.append(f"{int(((num - stay)[ok] > den[ok]).sum())}{of}")
                    big.append(float((num[ok] / den[ok]).max())); big_net.append(float(((num - stay)[ok] / den[ok]).max()))
                    if not ok.all():
                        no_measure.append(f"{row[0]} cells, {row[5]} in the middle, {row[4]} operand, "
                                          f"{'newline of the gate\'s line' if t == 'nl' else 'token naming the gate'}, layer {RL[li]}: "
                                          + ", ".join(f"{x:+.3f}" for x in den[~ok]))
                row_cells.append(" / ".join(above)); net_cells.append(" / ".join(above_net))
            rows.append(row); rows_net.append(row_net); rows_cells.append(row_cells + net_cells + [f"{max(big):.2f}", f"{max(big_net):.2f}"])
    cols = [f"newline of the gate's line, layer {l}" for l in RL] + [f"token naming the gate, layer {l}" for l in RL]
    table(head + cols, rows)
    print("The same measure net of what follows the written operand where the gate does not change. The sign of what is written goes "
          "with the operand's value, so a part of the read-off that follows the written operand and not the gate rises in the "
          "prompt written to 1 and falls in the prompt written to 0, and it adds to both terms of the measure above. The two "
          "other flips of the same cell, in which the gate keeps its value, measure that part: the movement of the read-off "
          "where the operand is written to 1 minus its movement where it is written to 0 (beside the other value of the other "
          "operand than in the pair whose gate changes). The entry is the measure above with that difference subtracted from "
          "the numerator, over the same denominator (± the standard error leaving one cell out).\n")
    table(head + cols, rows_net)
    print("Cell by cell: the number of cells in which the measure of the first table is above 1, at the four read layers in their "
          f"order ({', '.join(map(str, RL))}); the same count for the measure of the second table, net of what follows the written "
          "operand; and the largest measure of the first table, and of the second, in any single cell over both read-off tokens and "
          "the four layers. "
          "A cell has a measure only if its unedited read-off puts the prompt whose gate is 1 above the other. Where that fails "
          "the entry says of how many cells the count is (for example '7 of 11'), and the cell is left out of the two largest "
          "single cells; the pooled measures of the first two tables include it. It fails here: "
          + ("; ".join(dict.fromkeys(no_measure)) + " (the unedited difference, in gaps)" if no_measure else "nowhere") + ".\n")
    table(head + ["newline of the gate's line: cells above 1", "token naming the gate: cells above 1",
                  "newline of the gate's line: cells above 1, net", "token naming the gate: cells above 1, net", "largest single cell",
                  "largest single cell, net"], rows_cells)
    if n_ctl:
        print(f"The controls have {n_ctl} entries with a measure (a cell at one read-off token and one layer, over all control rows of "
              "the table). Those with a measure above 1, before or after the subtraction: "
              + ("; ".join(ctl_above) if ctl_above else "none") + ".\n")
    print("Second, the margins. Each condition's table above has, per form, rows of flips in which the gate's value changes and rows in "
          "which it stays (each row a mean over the cells; with two forms, eight rows per condition, four of each kind). Over both "
          "forms, the four read layers and the named read-off token: the largest absolute movement of the gate's read-off among "
          "the rows in which the gate stays (with the row it comes from, and what the really flipped prompt does there), and the "
          "smallest and largest movement among the rows in which it changes, counted in the direction of the real change (in "
          "units of the gap between the gate's two values). The last two columns are about the answer: the largest absolute "
          "mean shift of the logit difference among the rows in which the gate stays, and the range of the ratio of the shift to "
          "the unedited difference between the two prompts among the rows in which it changes (open cells only: in the hidden "
          "cells the circuit's answer does not change).\n")
    rows = []
    for r, RL, item, rc, kind, tok_, draw in conditions():
        opens_ = rc["cells"][0]["opens"]
        row = ["open" if opens_ else "hidden", item, draw]
        for t in ("nl", "use"):
            stay, chg = [], []
            for key, e in rc["summary"].items():
                for g, v in e.items():
                    for li, l in enumerate(RL):
                        m, real = v["read"][t][0][li], v["read_real"][t][li]
                        (chg if v["gate_changes"] else stay).append((m * np.sign(real) if v["gate_changes"] else abs(m), m, real, key, g, l))
            s_ = max(stay); n0, n1 = s_[4].split(">")
            wd = "none one both".split()
            row += [f"{s_[0]:.2f} ({s_[3].split('>')[0]} in the middle, c = {s_[3][-1]}, {wd[int(n0)]} → {wd[int(n1)]}, layer {s_[5]}: {s_[1]:+.2f}, really {s_[2]:+.2f})",
                    f"{min(chg)[0]:.2f} to {max(chg)[0]:.2f}"]
        sh_stay = [abs(v["shift"][0]) for e in rc["summary"].values() for v in e.values() if not v["gate_changes"]]
        ra = [v["ratio"] for e in rc["summary"].values() for v in e.values() if v["gate_changes"] and v["ratio"] is not None]
        sh_chg = [abs(v["shift"][0]) for e in rc["summary"].values() for v in e.values() if v["gate_changes"]]
        row += [f"{max(sh_stay):.2f}", f"{min(ra):.2f} to {max(ra):.2f}" if opens_ and ra else f"largest absolute shift {max(sh_chg):.2f}"]
        cs_ = rc.get("carried_steps")
        row.append(" / ".join(f"{cs_[str(l)]:.2f}" for l in (RL[1], r["n_layers"] - 2)) if cs_ else "–")
        rows.append(row)
    table(["cells: last gate", "condition", "draw", "newline: largest where the gate stays", "newline: where it changes",
           "token naming the gate: largest where the gate stays", "token naming the gate: where it changes",
           "answer: largest absolute shift where the gate stays", "answer: ratio where the gate changes",
           "displacement in steps, second read layer / last edited layer"], rows)
    print("The last column says how far a fixed-step edit displaces the state if every layer's addition were carried on unchanged "
          "by the later layers (lm_depth2_cross.py, carried_steps): at each layer the edit adds the step minus what the earlier "
          "additions already have along that layer's direction. A direction held over the layers gives 1, directions that turn "
          "from layer to layer give more. The length is in units of the step at that layer, a mean over the placements.\n")


def big_codes(tags=None, toks=("mid_nl", "mid_use")):
    """One direction for a gate's value, or one per gate word?"""
    tags = tags or [t for t, _ in BIG]
    names = [(t, f"lm_depth2_classes_{t}{sfx}.json") for t in tags for sfx in ("", "_shots8")]
    names = [(t, f) for t, f in names if have(f) and "codes" in load(f)]
    if not names:
        return
    lab = dict(mid_arg2="second operand of the middle gate's line", mid_nl="newline of the middle gate's line",
               mid_use="token naming the middle gate in the last line", c_use="token naming c in the last line",
               out_nl="newline of the last gate's line", ans="last token")
    print("### Larger models: one direction for a gate's value, or one for each gate word\n")
    print("The state of a token is split, per form and placement, into the effect of each operand and of the pair (a, b). dA, dB and "
          "dP are the differences of these three terms between the form with AND and the form with OR in the middle. If the value "
          "were written along one direction m whatever the gate word, and the operands otherwise the same, dA and dB would be "
          "zero and dP = m/2. If an AND writes its value along m_AND and an OR along m_OR, then dA = dB = (m_AND − m_OR)/4 and "
          "dP = (m_AND + m_OR)/4, so VA = dP + (dA + dB)/2 is m_AND/2 and VO = dP − (dA + dB)/2 is m_OR/2. The directions are taken "
          "from the placements on another pair of input lines. 'own share' is the share of the variance over the four "
          "assignments, along the direction, that the gate's value accounts for in the form with that gate word (a value: 1; a "
          "count: 0.67). 'separation' is the projection of the both-operands-1 state minus that of the no-operand-1 state, in "
          "the form with the direction's own word and in the other form. Cosines are between a placement's own vector and the "
          "held-out sum: VA with VA and VO with VO say how well each direction repeats (the ceiling), VA with VO how alike the "
          "two are.\n")
    for tag, f in names:
        r = load(f)
        d, c = r["direction"], r["codes"]
        fA, fO = d["forms"]
        NL = d["n_layers"]
        ls = sorted({min(NL - 2, int(round(NL * x))) for x in (0.54, 0.58, 0.63, 0.71, 0.83, 0.96)})
        rows = []
        for pos in toks:
            for l in ls:
                va, vo = d["pos"][pos]["VA"], d["pos"][pos]["VO"]
                sep = lambda o, fm: o["means"][fm]["11"][l] - o["means"][fm]["00"][l]
                def t_of(o, fm):
                    m = {ab: o["means"][fm][ab][l] for ab in ("00", "01", "10", "11")}
                    return (0.5 * (m["01"] + m["10"]) - m["00"]) / (m["11"] - m["00"]) if abs(m["11"] - m["00"]) > 1e-9 else float("nan")
                rows.append([lab[pos], l, f2(va["share"][fA]["AND"][l]), f"{t_of(va, fA):+.2f}", f"{sep(va, fA):+.1f}", f"{sep(va, fO):+.1f}",
                             f2(vo["share"][fO]["OR"][l]), f"{t_of(vo, fO):+.2f}", f"{sep(vo, fO):+.1f}", f"{sep(vo, fA):+.1f}",
                             f"{c[pos]['va_va'][l]:+.2f}", f"{c[pos]['vo_vo'][l]:+.2f}", f"{0.5 * (c[pos]['va_vo'][l] + c[pos]['vo_va'][l]):+.2f}",
                             f"{c[pos]['dA_dB'][l]:+.2f}", f"{c[pos]['len_dA'][l]:.1f} / {c[pos]['len_dB'][l]:.1f} / {c[pos]['len_dP'][l]:.1f}"])
        print(f"{f} ({dict(BIG).get(tag, tag)}):\n")
        table(["token", "layer", "VA: own share (AND form)", "t", "separation, AND form", "separation, OR form",
               "VO: own share (OR form)", "t", "separation, OR form", "separation, AND form",
               "cosine VA with VA", "VO with VO", "VA with VO", "dA with dB", "lengths dA / dB / dP"], rows)
        parts = []
        for pos in toks:
            sa = d["pos"][pos]["VA"]["share"][fA]["AND"]; so = d["pos"][pos]["VO"]["share"][fO]["OR"]
            ka, ko = int(np.nanargmax(sa)), int(np.nanargmax(so))
            parts.append(f"{lab[pos]}: the own share is above 0.9 along VA at layers {_runs_of([l for l in range(NL) if sa[l] > 0.9])} "
                         f"(largest {sa[ka]:.2f} at layer {ka}) and along VO at layers {_runs_of([l for l in range(NL) if so[l] > 0.9])} "
                         f"(largest {so[ko]:.2f} at layer {ko})")
        print("Over all layers. " + "; ".join(parts) + ".\n")


# ------------------------------------------------------------------------------------------------ Part 4: without a chosen direction

NL_TAGS = [("coder14b_q5", "Qwen2.5-Coder-14B (5-bit)"), ("phi4_q5", "Phi-4 (5-bit)")]
# layers shown per model where they differ from a table's default (Phi-4 has 40 layers; its states are saved from 12 to 38)
NL_AT = dict(phi4_q5=(12, 14, 16, 18, 20, 24, 28, 32, 38))
NL_TOK = dict(m_gate="gate word of the middle line", m_a="first operand of the middle line", m_b="second operand of the middle line",
              m_nl="newline of the middle line", use="token naming the middle gate in the last line", cuse="token naming c in the last line",
              o_nl="newline of the last line", ans_word="`answer`", ans_colon="`:` of answer", ans_last="last token")


def nl_readable(tags=None, toks=("m_nl", "use"), at=(24, 28, 30, 34, 40)):
    """Held-out linear read-offs of functions the circuit does not compute."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_geom_{tag}.json"
        if not have(f) or "readable" not in next(iter(next(iter(load(f)["by_token"].values())).values())):
            continue
        r = load(f)["by_token"]
        print("### Without a chosen direction: what a linear read-off finds\n")
        print(f"{f} ({label}). For each function of the three inputs (a and b are the operands of the middle gate, c the third input), "
              "the direction is the difference of the class means in the placements on another pair of input lines of the same form, "
              "and it is scored on the left-out placement: AUROC / separation (difference of the class means along the direction over "
              "the spread within the classes; means over the 12 placements). In a form, the circuit computes a, b, c, the form's own "
              "gate of a and b, and the output; it never computes the other gate of a and b, their XOR, `a AND NOT b`, `a XOR c`, "
              "`b AND c` or the parity of the three. Two of these columns are not what they look like. The parity of the three "
              "inputs is the same function of the three input lines in every placement, so its direction is not taken from other "
              "inputs: a state that is any function of the line values gives it an AUROC of 1. And every placement the direction "
              "is taken from shares one operand line with the left-out one, so three vectors, one for each input line, with "
              "nothing else in the state, give `b AND c` 0.875 / 2.0 and each gate of a and b 0.83; they leave the XOR of the "
              "operands at 0.50 (self-test of lm_depth2_geom.py; referee N, finding 14). A stored value of the gate and nothing "
              "else gives the XOR of the operands 0.75 in both forms, and a count of the operands along a line gives both gates 1 "
              "(self-test; referee P, finding 12).\n")
        fns = list(next(iter(r[toks[0]].values()))["readable"]["AND>OR"])
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r[tok]:
                    continue
                for form in ("AND>OR", "OR>AND"):
                    e = r[tok][str(l)]["readable"][form]
                    rows.append([NL_TOK[tok], l, form] + [f"{e[k]['auc']:.2f} / {e[k]['sep']:.1f}" for k in fns])
        table(["token", "layer", "form"] + fns, rows)
        # the summary: the form's own gate against the functions that are not computed
        not_c = lambda form: [k for k in fns if k not in ("a", "b", "c", "a AND b" if form[0] == "A" else "a OR b")]
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r[tok]:
                    continue
                row = [NL_TOK[tok], l]
                for form in ("AND>OR", "OR>AND"):
                    e = r[tok][str(l)]["readable"][form]
                    own = "a AND b" if form[0] == "A" else "a OR b"
                    nc = not_c(form)
                    best = max(nc, key=lambda k: e[k]["sep"])
                    row += [f"{e[own]['auc']:.2f} / {e[own]['sep']:.1f}", sum(e[k]["auc"] >= 0.9 for k in nc), f"{len(nc)}",
                            f"{best}: {e[best]['auc']:.2f} / {e[best]['sep']:.1f}"]
                rows.append(row)
        table(["token", "layer", "AND form: own gate", "not computed, AUROC at least 0.9", "of", "best of them",
               "OR form: own gate", "not computed, AUROC at least 0.9", "of", "best of them"], rows)
        # Part 3's two criteria on the same directions
        e0 = next(iter(r[toks[0]].values()))
        if "readable_pooled" in e0:
            print("The two things Part 3 asks of a read-off of a value, applied to the same held-out directions. 'One threshold': the "
                  "AUROC over the 192 prompts of both forms together, each form and placement centred (inside one placement the "
                  "threshold is free, which is what the tables above score). 'Share': the part of the variance of the read-off over "
                  "the four assignments of the operands, at one value of c, that lies between the function's two classes (AND form / "
                  "OR form; means over the placements and the two values of c; defined for functions of the operands only). `own "
                  "gate`: the AND of the operands in the AND form and their OR in the OR form; `other gate`: the other way round. "
                  "A stored value gives 1 and 1; a count of the operands on a line gives 0.875 and 2/3 while it is read with an "
                  "AUROC of 1 inside every placement.\n")
            rows = []
            for tok in toks:
                for l in NL_AT.get(tag, at):
                    if str(l) not in r[tok]:
                        continue
                    e = r[tok][str(l)]
                    pl, rd = e["readable_pooled"], e["readable"]
                    sh = lambda fa, fo: f"{rd['AND>OR'][fa]['share4']:.2f} / {rd['OR>AND'][fo]['share4']:.2f}"
                    rows.append([NL_TOK[tok], l, f"{pl['own gate']:.3f}", sh("a AND b", "a OR b"), f"{pl['other gate']:.3f}", sh("a OR b", "a AND b"),
                                 f"{pl['a XOR b']:.3f}", sh("a XOR b", "a XOR b"), f"{pl['parity of the three']:.3f}", f"{pl['b AND c']:.3f}"])
            table(["token", "layer", "own gate: one threshold", "share", "other gate: one threshold", "share", "a XOR b: one threshold", "share",
                   "parity of the three: one threshold", "b AND c: one threshold"], rows)


def nl_split(tags=None, toks=("m_a", "m_b", "m_nl", "use", "o_nl", "ans_colon", "ans_last"), at=(24, 28, 30, 34, 40, 46)):
    """The exact split of a token's states over the 8 assignments, and the functions that carry what repeats."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_geom_{tag}.json"
        if not have(f):
            continue
        g = load(f)
        r, terms = g["by_token"], g["terms"]
        print("### Without a chosen direction: the exact split of a token's states\n")
        print(f"{f} ({label}). The 8 states of a token over the assignments of (a, b, c), in one form and placement, are split "
              "exactly into the terms a, b, c, ab, ac, bc, abc (x = +1 for an input at 1, -1 at 0). 'share': the share of the variance "
              "over the assignments in each term, a mean over the 12 placements. 'repeats': the share of that variance that is the "
              "same vector in the placements on another pair of input lines. 'value share': of the variance over the four "
              "assignments of (a, b) at one c, the share that the middle gate's value accounts for (1: the four states differ by the "
              "gate's value only; the two values of c in one cell). 'functions': the principal axes of what repeats, each as the named "
              "function of (a, b, c) nearest to it (cosine of the two functions over the 8 assignments), with its share of the "
              "variance.\n")
        print("A caution on every column that compares a placement with the placements on another pair of input lines ('repeats' and "
              "'functions' here, 'other placements' of the value vector below, the 'repeating' columns and the cosines 'same form' "
              "of table `nl_shape`). Those placements share states with the same values on the three input lines, so a state that "
              "is the same function of the line values in every placement gives values other than zero there whatever it holds. "
              "For a table of unrelated vectors by gate word and line values (no value, no roles; self-test of lm_depth2_geom.py) "
              "the share that repeats is about 0.3, the term abc repeats in full, the value vector has a cosine of +0.50 with the "
              "other placements, and the class steps have +0.87 and +0.22. The text of Part 4 uses the shares and the columns "
              "taken inside one placement, not these columns (referee N, finding 24).\n")
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r.get(tok, {}):
                    continue
                for form in ("AND>OR", "OR>AND"):
                    d = r[tok][str(l)][form]
                    rows.append([NL_TOK[tok], l, form] + [f2(x) for x in d["shares"]] + [f2(d["repeated_share"]),
                                 f"{d['value_share']['0']:.2f} / {d['value_share']['1']:.2f}",
                                 "; ".join(f"{a_['nearest']} ({a_['cosine']:.2f}) {a_['share']:.2f}" for a_ in d["axes"][:3])])
        table(["token", "layer", "form"] + [f"share {t}" for t in terms] + ["repeats", "value share, c = 0 / c = 1", "functions"], rows)
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r.get(tok, {}):
                    continue
                v = r[tok][str(l)]["value_vectors"]
                rows.append([NL_TOK[tok], l, f"{v['other_placement']:+.2f}", f"{v['other_c']:+.2f}", f"{v['other_word']:+.2f}"])
        print("The vector of the gate's value (mean state with the gate at 1 minus mean state with the gate at 0, in one form, placement and "
              "value of c): its cosine with the same vector in a placement on another pair of input lines, at the other value of c, "
              "and in the form with the other gate word (means).\n")
        table(["token", "layer", "other placement", "other c", "other gate word"], rows)
        if "line_codes" in next(iter(r[toks[0]].values())):
            print("Whether the code of a single input belongs to its line or to its role. The term of an input (a, b or c above) is "
                  "half the difference between the mean state with that input at 1 and at 0. An input sits on a line (var1 to var3) "
                  "and has a role (first operand, second operand, third input). For two placements on different pairs of operand "
                  "lines, the cosine between the term of an input in one and the term of an input in the other, by whether the two "
                  "inputs are on the same line and whether they have the same role (means over the pairs of placements). A code "
                  "attached to the line gives 1 in the first two columns whatever the role; a code attached to the role gives 1 "
                  "in the first and third; one vector for 'an input is at 1' gives 1 in all four. 'Single inputs': the three "
                  "terms' summed share of the variance. 'Within a placement': the cosines between the terms of a and b, a and c, "
                  "b and c.\n")
            rows = []
            for tok in toks:
                for l in NL_AT.get(tag, at):
                    if str(l) not in r.get(tok, {}):
                        continue
                    for form in ("AND>OR", "OR>AND"):
                        d, lc = r[tok][str(l)][form], r[tok][str(l)]["line_codes"][form]
                        rows.append([NL_TOK[tok], l, form, f2(sum(d["shares"][:3]))] + [f"{lc[k]:+.2f}" for k in (
                            "same line, same role", "same line, other role", "other line, same role", "other line, other role")]
                            + [" / ".join(f"{lc['within'][k]:+.2f}" for k in ("a, b", "a, c", "b, c"))])
            table(["token", "layer", "form", "single inputs: share", "same line, same role", "same line, other role", "other line, same role",
                   "other line, other role", "within a placement: a, b / a, c / b, c"], rows)
            _nl_fine(r, toks, NL_AT.get(tag, at))


def nl_shape(tags=None, toks=("m_b", "m_nl", "use"), at=(24, 26, 28, 30, 34, 40)):
    """The shape of the three classes of the operands (none, one, both at 1), and the steps between them across forms."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_geom_{tag}.json"
        if not have(f) or "shape" not in next(iter(next(iter(load(f)["by_token"].values())).values())):
            continue
        r = load(f)["by_token"]
        print("### Without a chosen direction: the shape of the classes of the operands\n")
        print(f"{f} ({label}). The four states of (a, b) at one c are described by three classes: no operand at 1, one, both (class 1 "
              "is the mean of its two assignments). Lengths are in units of the distance between classes 0 and 2. 'd01', 'd12': "
              "distance of class 1 from class 0 and from class 2; 'along': where class 1 sits along the line from class 0 to class 2 "
              "(-0.5 on class 0, +0.5 on class 2); 'height': its distance from that line; 'mixed': distance between the two "
              "assignments with one operand at 1. A stored AND gives d01 0, d12 1, along -0.5, height 0; a stored OR gives d01 1, "
              "d12 0, along +0.5; a count on a line gives 0.5, 0.5, 0, 0; three unrelated class codes of equal length give 1, 1, 0, "
              "0.87. 'within a placement' uses each placement's own states; 'repeating' keeps what is the same vector in the "
              "placements on another pair of input lines, and is partly fixed by construction (see the caution under table "
              "`nl_split`); the text of Part 4 uses the columns 'within a placement' only.\n")
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r[tok]:
                    continue
                for k, sh in r[tok][str(l)]["shape"].items():
                    o, q = sh["own"], sh["repeating"]
                    rows.append([NL_TOK[tok], l, k] + [f2(o[x]) if x != "along" else f"{o[x]:+.2f}" for x in ("d01", "d12", "along", "height", "mixed")]
                                + [f2(q[x]) if x != "along" else f"{q[x]:+.2f}" for x in ("d01", "d12", "along", "height", "mixed")])
        table(["token", "layer", "form, c", "within a placement: d01", "d12", "along", "height", "mixed",
               "repeating: d01", "d12", "along", "height", "mixed"], rows)
        print("The steps between classes as vectors. For each step, the cosine of a placement's step with the mean step of the placements "
              "on another pair of input lines in the same form / in the form with the other gate word, and the length of the other "
              "form's mean step over that of the same form's. A count that does not depend on the gate word gives the same vector in "
              "both forms; a stored value gives a step of length 0 where the other form's gate does not change (from one to both at 1 "
              "under an OR, from none to one under an AND).\n")
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r[tok]:
                    continue
                for k, st in r[tok][str(l)]["steps"].items():
                    rows.append([NL_TOK[tok], l, k] + [f"{st[s_]['cos_same_form']:.2f} / {st[s_]['cos_other_form']:.2f} / {st[s_]['length_other_over_same']:.2f}"
                                                       for s_ in ("0>1", "1>2", "0>2")])
        table(["token", "layer", "form, c", "none to one: same form / other form / length ratio", "one to both", "none to both"], rows)


NL_KIND = dict(none="the tokens' own stored states (check)", own="state of the target prompt (the whole state)",
               cell="mean difference between the two assignments, other placements",
               cellc="the same, from the cells with the other value of c",
               xcell="the same, from the form with the other gate word",
               xcellc="the same, other gate word and other value of c",
               val="value vector of the gate, other placements", xval="value vector of the OTHER gate word",
               valc="value vector, from the cells with the other value of c",
               cnt="difference between the classes none / one / both at 1, other placements",
               xcnt="the same, from the form with the other gate word", cntc="the same, other value of c",
               dd="the gate word's own vector (difference in differences across the gate word), other placements",
               xdd="the OTHER gate word's own vector", ddc="the gate word's own vector, from the cells with the other value of c",
               xddc="the OTHER gate word's own vector, from the cells with the other value of c (that form's open cells)",
               inp="the code of a GIVEN input's value (c, at the token that names c in the last line), other placements",
               inpa="the code of a GIVEN input's value (a, at the token that names a in the middle line), other placements")


def _nl_moves(r, key):
    return [(m[0], m[1], tuple(m[2].split(">")), tuple(m[3]), m[4], tuple(m[5]), tuple(m[6])) for m in r[key]]


def nl_write(tags=None):
    """Write-ins made of mean differences of saved states (no fitted or chosen direction)."""
    sys.path.insert(0, os.path.dirname(__file__))
    from lm_depth2_write import summarise, stored_gaps
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        ld, opens = np.array(r["ld"]), np.array(r["opens"])
        gaps = stored_gaps(r)
        print("### Without a chosen direction: write-ins made of mean differences of saved states\n")
        print(f"{f} ({label}). A base prompt has the operands x of the middle gate, the target is another assignment y in the same cell "
              "(form, placement, c). The states of the named tokens are set, at every layer from the first one given, to the base's "
              "stored state plus a vector made of stored states only. 'way': over the moves that change the middle gate, the sum of "
              "the shifts of the answer over the sum of the differences between the unedited target and base prompts (0: nothing, "
              "1: the answer is the target's), with a standard error from leaving one cell (form, placement, c) out at a time; the next column "
              "gives the error again from leaving out one pair of input lines of a form at a time (the cells of a form whose middle gate reads the same two input lines get "
              "the same written vector from every kind but the whole state; three such pairs per form, so this figure is rough). 'follows': the share of those moves, among the "
              "ones whose unedited base and target answers differ in sign, whose edited answer has the target's sign. 'gate stays': "
              "the mean size of the shift, in units of the cell's own gap (answer with the gate at 1 minus at 0), over the moves that "
              "do not change the gate.\n")
        S = {}
        rows = []
        for name, c in r["conds"].items():
            key = c.get("moves", f"moves_{c['cells']}")
            mv = _nl_moves(r, key)
            new = np.array([np.nan if v is None else v for v in r["ld_edit"][name]], dtype=float)
            S[name] = (summarise(mv, ld, new, opens, gaps), c, key)
            a_ = S[name][0]["all"]
            g, st = a_.get("gate changes", {}), a_.get("gate stays", {})
            toks = "+".join(c["labels"]) if len(c["labels"]) <= 3 else f"{len(c['labels'])} tokens ({c['labels'][0]} to {c['labels'][-1]})"
            rows.append([name, NL_KIND[c["kind"]] + ("" if c["dose"] == 1 else f", times {c['dose']:g}"), toks, f"{c['first']} to {c['last']}",
                         c["cells"] + (", pairs" if key.endswith("_pairs") else ""),
                         g.get("n", "–"), f"{g['way']:+.3f} ± {g['se']:.3f}" if "way" in g else "–", f"{g['se_lines']:.3f}" if "se_lines" in g else "–",
                         f"{g['follows']:.2f} of {g['n_follow']}" if "follows" in g else "–",
                         f"{g['toward']:+.3f} ± {g['toward_se']:.3f}" if "toward" in g else "–",
                         f"{g['sign_changed']:.2f}" if "sign_changed" in g else "–",
                         st.get("n", "–"), f"{st['mean_abs_shift_in_gaps']:.3f}" if st else "–"])
        table(["condition", "what is added to the base's state", "tokens", "layers", "cells", "moves, gate changes", "way",
               "± with pairs of input lines as the unit", "follows",
               "shift towards the target's gate value (gaps)", "sign of the answer changed", "moves, gate stays", "mean size of the shift (gaps)"], rows)
        print("'shift towards the target's gate value': the mean over the moves that change the gate of the shift of the answer, counted "
              "towards the value the gate has in the target, in units of the gap of the open cell of the same form and placement "
              "(with a standard error from leaving one cell out at a time). In an open cell a write-in that does all the target does gives about 1; in a "
              "hidden cell the last gate hides the middle gate, and a write-in that acts as the gate's value gives 0. 'pairs': the "
              "moves are the pairs of the whole-state swaps of Part 3, both directions (the gate changes in each).\n")
        # move by move against the whole state of the same tokens, layers and moves
        from lm_depth2_write import gate_value
        rows = []
        for name, (sm, c, key) in S.items():
            ref = next((n_ for n_, (_s, c2, k2) in S.items() if c2["kind"] == "own" and c2["dose"] == 1 and c2["labels"] == c["labels"]
                        and c2["first"] == c["first"] and c2["cells"] == c["cells"] and k2 == key), None)
            if ref is None or c["kind"] in ("own", "none") or c["cells"] != "open":
                continue
            mv = _nl_moves(r, key)
            Bm = np.array([m[0] for m in mv])
            gp = np.array([gaps[(m[2], m[3], m[4])] for m in mv])
            chg = np.array([gate_value(m[2][0], m[5]) != gate_value(m[2][0], m[6]) for m in mv])
            sh = lambda n_: (np.array([np.nan if v is None else v for v in r["ld_edit"][n_]], dtype=float) - ld[Bm]) / gp
            x, y = sh(ref), sh(name)
            ok = chg & np.isfinite(x) & np.isfinite(y)
            if ok.sum() < 3:
                continue
            # the direction of the move: +1 where the gate turns on, -1 where it turns off.  Half of the moves have each
            # sign, so a correlation of signed shifts is high for any write-in that pushes towards its target at all
            dv = np.array([gate_value(m[2][0], m[6]) - gate_value(m[2][0], m[5]) for m in mv], dtype=float)
            cr = lambda q: f"{np.corrcoef(x[q], y[q])[0, 1]:+.3f}" if q.sum() >= 3 else "–"
            rows.append([name, ref, int(ok.sum()), f"{np.corrcoef(x[ok], y[ok])[0, 1]:+.3f}", f"{(x[ok] @ y[ok]) / (x[ok] @ x[ok]):.3f}",
                         f"{np.corrcoef(x[ok], dv[ok])[0, 1]:+.3f}", f"{np.corrcoef((x * dv)[ok], (y * dv)[ok])[0, 1]:+.3f}",
                         f"{cr(ok & (dv > 0))} ({int((ok & (dv > 0)).sum())})", f"{cr(ok & (dv < 0))} ({int((ok & (dv < 0)).sum())})"])
        if rows:
            print("Move by move against the whole state: over the moves that change the gate, the correlation between the shift of the "
                  "answer under the write-in and under the whole state of the same tokens, layers and moves (shifts in units of the "
                  "cell's gap), and the slope of the first on the second through zero. Half of these moves turn the gate on and half "
                  "turn it off, so the signed shifts of any write-in that pushes the answer towards its target have the two signs of "
                  "the moves. 'a fixed push would give': the correlation of the whole state's signed shift with the bare direction of "
                  "the move (+1 or -1), which is what a write-in that moved every answer by one fixed amount towards its target would "
                  "reach; the signed correlation is to be read against it. 'towards the target': the correlation of the two shifts "
                  "after each has been counted towards the gate's value in the target, which takes the direction out. The last two "
                  "columns give the correlation within the moves that turn the gate on and within those that turn it off (number of "
                  "moves in brackets).\n")
            table(["condition", "against", "moves", "correlation of the signed shifts", "slope through zero", "a fixed push would give",
                   "correlation of the shifts towards the target", "within the moves that turn the gate on", "within the moves that turn it off"], rows)
        # each write-in minus the whole state on the same moves (referee T, finding 10): the two ways have the same
        # denominator, so their difference is a ratio with one numerator, and its error is paired
        from lm_depth2_write import ratio_by
        code_ = lambda keys: np.array([{k: i for i, k in enumerate(dict.fromkeys(keys))}[k] for k in keys])
        rows = []
        for name, (sm, c, key) in S.items():
            ref = next((n_ for n_, (_s, c2, k2) in S.items() if c2["kind"] == "own" and c2["dose"] == 1 and c2["labels"] == c["labels"]
                        and c2["first"] == c["first"] and c2["cells"] == c["cells"] and k2 == key), None)
            if ref is None or c["kind"] in ("own", "none") or c["cells"] != "open" or c["dose"] != 1:
                continue
            mv = _nl_moves(r, key)
            Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
            chg = np.array([gate_value(m[2][0], m[5]) != gate_value(m[2][0], m[6]) for m in mv])
            cell_ = code_([(m[2], m[3], m[4]) for m in mv])
            fm_ = np.array([">".join(m[2]) for m in mv])
            ed = lambda n_: np.array([np.nan if v is None else v for v in r["ld_edit"][n_]], dtype=float)
            a_, b_ = ed(name), ed(ref)
            sg_ = np.sign(ld[Tm] - ld[Bm])
            row = [name, ref]
            for form in (None, "AND>OR", "OR>AND"):
                q = chg & np.isfinite(a_) & np.isfinite(b_) & ((fm_ == form) if form else True)
                if q.sum() < 3:
                    row += ["–", "–", "–"]
                    continue
                den = ((ld[Tm] - ld[Bm]) * sg_)[q]
                wa = ratio_by(((a_ - ld[Bm]) * sg_)[q], den, cell_[q])
                wb = ratio_by(((b_ - ld[Bm]) * sg_)[q], den, cell_[q])
                wd = ratio_by(((a_ - b_) * sg_)[q], den, cell_[q])
                row += [f"{wa[0]:+.3f}", f"{wb[0]:+.3f}", f"{wd[0]:+.3f} ± {wd[1]:.3f}"]
            rows.append(row)
        # the gate word's own vector against the value vector, both one vector for each gate word (referee U, finding 4)
        for name, (sm, c, key) in S.items():
            if c["kind"] != "dd" or c["cells"] != "open" or c["dose"] != 1:
                continue
            ref = next((n_ for n_, (_s, c2, k2) in S.items() if c2["kind"] == "val" and c2["dose"] == 1 and c2["labels"] == c["labels"]
                        and c2["first"] == c["first"] and c2["cells"] == c["cells"] and k2 == key), None)
            if ref is None:
                continue
            mv = _nl_moves(r, key)
            Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
            chg = np.array([gate_value(m[2][0], m[5]) != gate_value(m[2][0], m[6]) for m in mv])
            cell_ = code_([(m[2], m[3], m[4]) for m in mv])
            fm_ = np.array([">".join(m[2]) for m in mv])
            ed = lambda n_: np.array([np.nan if v is None else v for v in r["ld_edit"][n_]], dtype=float)
            a_, b_ = ed(name), ed(ref)
            sg_ = np.sign(ld[Tm] - ld[Bm])
            row = [name, ref]
            for form in (None, "AND>OR", "OR>AND"):
                q = chg & np.isfinite(a_) & np.isfinite(b_) & ((fm_ == form) if form else True)
                if q.sum() < 3:
                    row += ["–", "–", "–"]
                    continue
                den = ((ld[Tm] - ld[Bm]) * sg_)[q]
                wa = ratio_by(((a_ - ld[Bm]) * sg_)[q], den, cell_[q])
                wb = ratio_by(((b_ - ld[Bm]) * sg_)[q], den, cell_[q])
                wd = ratio_by(((a_ - b_) * sg_)[q], den, cell_[q])
                row += [f"{wa[0]:+.3f}", f"{wb[0]:+.3f}", f"{wd[0]:+.3f} ± {wd[1]:.3f}"]
            rows.append(row)
        if rows:
            print("Each write-in minus the whole state of the same tokens, layers and moves, paired. The two ways are sums over the "
                  "same moves with the same denominator, so their difference is the sum of the differences of the two shifts over that "
                  "denominator; its standard error leaves one cell out at a time. Above zero: the vector moves the answer further "
                  "towards the target than the target prompt's own states do. The rows whose second column is a value vector (`val`) "
                  "set the gate word's own vector against that vector in the same way; 'the whole state's way' is then the value vector's.\n")
            table(["condition", "against", "way, both forms", "the whole state's way", "difference", "way, AND in the middle", "the whole state's way",
                   "difference", "way, OR in the middle", "the whole state's way", "difference"], rows)
        # the hidden cells in their own units (referee U, finding 8): the two unedited prompts of a hidden pair have the
        # same digit as answer and differ in logits; the shift as a share of that difference, towards the gate's value
        rows = []
        for name, (sm, c, key) in S.items():
            if c["cells"] != "hidden" or c["kind"] == "none" or c["dose"] != 1:
                continue
            mv = _nl_moves(r, key)
            Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
            dv = np.array([gate_value(m[2][0], m[6]) - gate_value(m[2][0], m[5]) for m in mv], dtype=float)
            cell_ = code_([(m[2], m[3], m[4]) for m in mv])
            x = np.array([np.nan if v is None else v for v in r["ld_edit"][name]], dtype=float)
            q = (dv != 0) & np.isfinite(x)
            if q.sum() < 3:
                continue
            num, den = ((x - ld[Bm]) * dv)[q], ((ld[Tm] - ld[Bm]) * dv)[q]
            w = ratio_by(num, den, cell_[q])
            pairs_right = len({(cell_[i], min(Bm[i], Tm[i]), max(Bm[i], Tm[i])) for i in np.flatnonzero(q) if den[list(np.flatnonzero(q)).index(i)] > 0})
            pairs_all = len({(cell_[i], min(Bm[i], Tm[i]), max(Bm[i], Tm[i])) for i in np.flatnonzero(q)})
            rows.append([name, int(q.sum()), f"{den.mean():+.2f}", f"{pairs_right} of {pairs_all}", f"{num.mean():+.2f}", f"{w[0]:+.3f} ± {w[1]:.3f}"])
        if rows:
            print("The hidden cells in their own units. The two unedited prompts of a hidden pair have the same digit as answer, and "
                  "their answers still differ in logits. Per write-in: the mean of that difference, counted towards the gate's value "
                  "in the target; the pairs in which it has that direction; the mean shift of the answer, counted the same way; and "
                  "the sum of the shifts over the sum of the differences (± from leaving one cell out at a time). The last column "
                  "is the hidden cells' counterpart of the way: the shift as a share of what the two prompts differ by, where the "
                  "column of the first table gives it in units of the open cell's gap.\n")
            table(["condition", "moves", "the two unedited answers: mean difference towards the gate's value (logits)", "pairs in which it has that direction",
                   "mean shift towards the gate's value (logits)", "shift over difference"], rows)
        # doses: the same vector times a factor, on the same moves
        dose = {}
        for name, (sm, c, key) in S.items():
            g = sm["all"].get("gate changes", {})
            if "way" in g and key.endswith("_pairs"):
                dose.setdefault((c["kind"], "+".join(c["labels"]) if len(c["labels"]) <= 3 else f"{len(c['labels'])} tokens", c["cells"]), {})[c["dose"]] = g
        ds = sorted({d for v in dose.values() for d in v})
        rows = [[NL_KIND[k[0]], k[1], k[2]] + [f"{v[d]['way']:+.3f} ± {v[d]['se']:.3f}" if d in v else "–" for d in ds]
                for k, v in dose.items() if len(v) > 1]
        if rows:
            print("Doses: the same vector times a factor, on the pairs (open cells). 'way' as above.\n")
            table(["what is added", "tokens", "cells"] + [f"times {d:g}" for d in ds], rows)
        if "none@three:26" in r["conds"] and "own_states" in r["conds"]["none@three:26"]:
            o = r["conds"]["none@three:26"]["own_states"]
            print(f"Stored precision: with the three tokens set to their own stored states (16 bits) the logit difference moves by "
                  f"{o['mean']:.3f} on average and {o['max']:.3f} at most over {o['n_prompts']} prompts.\n")
        print("By the middle gate's word and by the class of the move (number of operands at 1 in the base > in the target): mean shift "
              "of the answer in units of the cell's gap, counted towards a gate at 1, with the difference between the unedited target "
              "and base prompts in brackets. Under an AND the gate changes in the moves to and from 2; under an OR in the moves to "
              "and from 0.\n")
        cls = ("0>1", "1>0", "1>2", "2>1", "0>2", "2>0", "1>1")
        rows = []
        for name, (sm, c, key) in S.items():
            for form in ("AND>OR", "OR>AND"):
                if form not in sm:
                    continue
                e = sm[form]
                g = e.get("gate changes", {})
                rows.append([name, form, f"{g['way']:+.3f} ± {g['se']:.3f}" if "way" in g else "–"]
                            + [f"{e[k]['shift_in_gaps']:+.2f} ({e[k]['target_in_gaps']:+.2f})" if k in e else "–" for k in cls])
        table(["condition", "middle gate > last gate", "way, gate changes"] + [f"{k}" for k in cls], rows)


def _nl_lines(mv):
    """A group id per move: the form and the pair of input lines that the middle gate reads (three per form)."""
    return np.array([("AND>OR", "OR>AND").index(">".join(m[2])) * 10 + sum(1 << int(v) for v in set(m[3][:2])) for m in mv])


def nl_moves(tags=None, show=("own", "cell", "cnt", "val", "dd", "xcell", "xval", "xdd")):
    """The write-ins move by move: the shift of the answer for every ordered pair of operand assignments."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        ld = np.array(r["ld"])
        groups = {}
        for name, c in r["conds"].items():
            key = c.get("moves", f"moves_{c['cells']}")
            if key.endswith("_pairs") or c["cells"] != "open" or c["dose"] != 1 or c["kind"] == "none":
                continue
            groups.setdefault(("+".join(c["labels"]), c["first"]), []).append((name, c, key))
        for (toks, first), conds in groups.items():
            conds = [x for x in conds if x[1]["kind"] in show]
            if not conds:
                continue
            print(f"### Write-ins move by move ({label}; tokens {toks}, from layer {first})\n")
            print(f"{f}. Every ordered pair of assignments (first operand, second operand) of the middle gate, base > target, in the "
                  "open cells: the mean shift of the answer (`1` minus `0`, logits; above zero: towards `1`) over the 12 cells of the "
                  "form (one move per cell), with its standard error over those cells. 'unedited': the target prompt's answer minus the "
                  "base prompt's. A kind whose vector depends on the change of the gate only writes nothing where the gate stays "
                  "(–), and writes the same vector for every target with the same change of the gate.\n")
            types = {}                                             # (form, x, y) -> {kind: mean shift}, for the lines below the tables
            for form in ("AND>OR", "OR>AND"):
                rows = []
                mv = _nl_moves(r, conds[0][2])
                assert all(k == conds[0][2] for _n, _c, k in conds)
                Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
                isf = np.array([">".join(m[2]) == form for m in mv])
                for x in ((0, 0), (0, 1), (1, 0), (1, 1)):
                    for y in ((0, 0), (0, 1), (1, 0), (1, 1)):
                        if x == y:
                            continue
                        sel = isf & np.array([m[5] == x and m[6] == y for m in mv])
                        if not sel.any():
                            continue
                        from lm_depth2_write import gate_value
                        dv = gate_value(form.split(">")[0], y) - gate_value(form.split(">")[0], x)
                        row = [f"({x[0]},{x[1]}) > ({y[0]},{y[1]})", {1: "turns on", -1: "turns off", 0: "stays"}[dv], int(sel.sum()),
                               f"{np.mean((ld[Tm] - ld[Bm])[sel]):+.2f} ± {se((ld[Tm] - ld[Bm])[sel]):.2f}"]
                        for name, c, key in conds:
                            new = np.array([np.nan if v is None else v for v in r["ld_edit"][name]], dtype=float)
                            d = (new - ld[Bm])[sel]
                            row.append("–" if not np.isfinite(d).any() else f"{np.nanmean(d):+.2f} ± {se(d[np.isfinite(d)]):.2f}")
                            if np.isfinite(d).any():
                                types.setdefault((form, x, y), {})[c["kind"]] = float(np.nanmean(d))
                        rows.append(row)
                print(f"Middle gate > last gate: {form}.\n")
                table(["base > target", "middle gate", "cells", "unedited"] + [c["kind"] for _n, c, _k in conds], rows)
            print("The kinds: " + "; ".join(f"`{c['kind']}`: {NL_KIND[c['kind']]}" for _n, c, _k in conds) + ".\n")
            if any(c["kind"] == "own" for _n, c, _k in conds) and len(conds) > 1:
                print("Each write-in against the whole state over the types of move above (the means of the two tables): the types on "
                      "which both write something, the correlation of the two mean shifts, the slope through zero, and the largest "
                      "difference between them (logits).\n")
                rows = []
                for _n, c, _k in conds:
                    k = c["kind"]
                    if k == "own":
                        continue
                    both = [t for t, v in types.items() if k in v and "own" in v]
                    if len(both) < 3:
                        continue
                    xo, yk = np.array([types[t]["own"] for t in both]), np.array([types[t][k] for t in both])
                    rows.append([k, len(both), f"{np.corrcoef(xo, yk)[0, 1]:+.3f}", f"{(xo @ yk) / (xo @ xo):.2f}", f"{np.max(np.abs(xo - yk)):.2f}"])
                table(["write-in", "types of move", "correlation with the whole state", "slope", "largest difference (logits)"], rows)


def nl_pairs(tags=None):
    """The write-ins on the pairs, by type of move: the runs with doses, reversed signs and single tokens."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        ld = np.array(r["ld"])
        groups = {}
        for name, c in r["conds"].items():
            key = c.get("moves", f"moves_{c['cells']}")
            if not key.endswith("_pairs") or c["kind"] == "none":
                continue
            toks = "+".join(c["labels"]) if len(c["labels"]) <= 3 else f"{len(c['labels'])} tokens ({c['labels'][0]} to {c['labels'][-1]})"
            groups.setdefault((key, toks, c["first"]), []).append((name, c))
        first_head = True
        for (key, toks, first), conds in groups.items():
            mv = _nl_moves(r, key)
            Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
            if first_head:
                print(f"### Write-ins on the pairs, by type of move ({label})\n")
                print(f"{f}. The pairs are those of the whole-state swaps of Part 3: in each cell (form, placement, c) the prompt on "
                      "which the middle gate has its odd value ((1,1) under an AND, (0,0) under an OR) and one other, run in both "
                      "directions, so the gate changes in every move. A row is a write-in (its kind, with a factor if the vector was "
                      "scaled), a column a type of move, base > target assignment of (first operand, second operand); entries are "
                      "the mean shift of the answer (`1` minus `0`, logits) with its standard error over the cells of the form that "
                      "have this type (their number is in the header). 'unedited': the target prompt's answer minus the base "
                      "prompt's. In the hidden cells the last gate hides the middle gate and the unedited difference is small.\n")
                first_head = False
            for form in ("AND>OR", "OR>AND"):
                isf = np.array([">".join(m[2]) == form for m in mv])
                types = sorted({(m[5], m[6]) for m, k in zip(mv, isf) if k})
                if not types:
                    continue
                sels = [isf & np.array([m[5] == x and m[6] == y for m in mv]) for x, y in types]
                hdr = ["what is added"] + [f"({x[0]},{x[1]}) > ({y[0]},{y[1]}), {int(sel.sum())} cells" for (x, y), sel in zip(types, sels)]
                rows = [["unedited"] + [f"{np.mean((ld[Tm] - ld[Bm])[sel]):+.2f} ± {se((ld[Tm] - ld[Bm])[sel]):.2f}" for sel in sels]]
                for name, c in conds:
                    new = np.array([np.nan if v is None else v for v in r["ld_edit"][name]], dtype=float)
                    d = new - ld[Bm]
                    lab = f"`{c['kind']}`" + ("" if c["dose"] == 1 else f" times {c['dose']:g}")
                    rows.append([lab] + ["–" if not np.isfinite(d[sel]).any() else f"{np.nanmean(d[sel]):+.2f} ± {se(d[sel][np.isfinite(d[sel])]):.2f}"
                                         for sel in sels])
                print(f"Tokens {toks}, from layer {first}; {key.split('_')[1]} cells; middle gate > last gate: {form}.\n")
                table(hdr, rows)
        if not first_head:
            kinds = sorted({c["kind"] for conds in groups.values() for _n, c in conds})
            print("The kinds: " + "; ".join(f"`{k}`: {NL_KIND[k]}" for k in kinds) + ".\n")


def nl_cross3(tags=None, kinds=("own", "cell", "xcell")):
    """The written tokens against the rest of the prompt: the four-by-four table of the answer and its exact split."""
    sys.path.insert(0, os.path.dirname(__file__))
    from lm_depth2_cross import two_way
    asg = ((0, 0), (0, 1), (1, 0), (1, 1))
    name_of = {"m_b+m_nl+use": "the three tokens", "m_b": "the second operand's token", "m_nl+use": "the newline and the naming token",
               "m_a": "the first operand's token", "m_a+m_b": "the two operand tokens"}
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        ld = np.array(r["ld"])
        todo = []
        for name, c in r["conds"].items():
            key = c.get("moves", f"moves_{c['cells']}")
            if key.endswith("_pairs") or c["cells"] != "open" or c["dose"] != 1 or c["kind"] not in kinds:
                continue
            todo.append((name, c, key))
        if not todo:
            continue
        print(f"### The written tokens against the rest of the prompt ({label})\n")
        print(f"{f}. In each open cell the prompt with the operands x of the middle gate was run with the named tokens given, from "
              "the first layer named, what the write-in makes of them for each assignment y: the base's state plus the vector. The "
              "rest of the prompt then says x and the written tokens say y, as in the cross of the gate lines with the input "
              "lines of Part 3 (table `big_cross`), with far fewer tokens written. The four-by-four table of the answer (`1` minus "
              "`0`, logits; the diagonal is the unedited prompt) splits exactly, in each cell, into an effect of the rows (the "
              "rest), an effect of the columns (the written tokens) and a remainder that is zero if the two add. Shares of the "
              "table's variance, means over the 12 cells of a form ± standard error, and the effect of each side (both operands at "
              "1 minus none) by what the other side says.\n")
        rows, tabs = [], []
        for name, c, key in todo:
            mv = _nl_moves(r, key)
            new = np.array([np.nan if v is None else v for v in r["ld_edit"][name]], dtype=float)
            toks = "+".join(c["labels"])
            for form in ("AND>OR", "OR>AND"):
                cells = {}
                for m, v in zip(mv, new):
                    if ">".join(m[2]) != form:
                        continue
                    T = cells.setdefault((m[3], m[4]), np.full((4, 4), np.nan))
                    T[asg.index(m[5]), asg.index(m[6])] = v
                    T[asg.index(m[5]), asg.index(m[5])] = ld[m[0]]
                Ts = [T for T in cells.values() if np.isfinite(T).all()]
                if len(Ts) < 3:
                    continue
                per = [two_way(T) for T in Ts]
                ms = lambda v: f"{np.mean(v):+.2f} ± {se(np.array(v)):.2f}"
                sh = lambda k: f"{np.mean([p_[k] for p_ in per]):.3f} ± {se(np.array([p_[k] for p_ in per])):.3f}"
                rows.append([NL_KIND[c["kind"]], name_of.get(toks, toks), f"{c['first']} on", form, len(Ts), sh("share_direct"), sh("share_lines"), sh("share_rest"),
                             " / ".join(ms([T[3, j] - T[0, j] for T in Ts]) for j in range(4)),
                             " / ".join(ms([T[i, 3] - T[i, 0] for T in Ts]) for i in range(4))])
                tabs.append((NL_KIND[c["kind"]], name_of.get(toks, toks), form, np.mean(Ts, 0)))
        table(["what is written", "tokens", "layers", "middle gate > last gate", "cells", "share of the rest of the prompt", "share of the written tokens",
               "share that is not additive", "the rest, both minus none, where the written tokens say (0,0) / (0,1) / (1,0) / (1,1)",
               "the written tokens, both minus none, where the rest says (0,0) / (0,1) / (1,0) / (1,1)"], rows)
        print("The mean tables (rows: the rest of the prompt says; columns: the written tokens say).\n")
        for kind, toks, form, T in tabs:
            print(f"{kind}; {toks}; {form}.\n")
            table(["the rest says"] + [f"written: ({y[0]},{y[1]})" for y in asg],
                  [[f"({x[0]},{x[1]})"] + [f"{T[i, j]:+.2f}" for j in range(4)] for i, x in enumerate(asg)])


def nl_tokens(tags=None, first=26):
    """The write-ins at the three tokens split in two: the second operand's own token, and the two tokens after it."""
    want = [("own", "m_b+m_nl+use", "whole state, three tokens"), ("own", "m_b", "whole state, second operand's token"),
            ("own", "m_nl+use", "whole state, newline and naming token"), ("own", "m_a", "whole state, first operand's token"),
            ("own", "m_a+m_b", "whole state, both operand tokens"), ("dd", "m_b+m_nl+use", "own word's vector, three tokens"),
            ("dd", "m_nl+use", "own word's vector, newline and naming token"), ("xdd", "m_b+m_nl+use", "other word's vector, three tokens"),
            ("xdd", "m_nl+use", "other word's vector, newline and naming token")]
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        ld = np.array(r["ld"])
        got = {}
        for name, c in r["conds"].items():
            key = c.get("moves", f"moves_{c['cells']}")
            if key.endswith("_pairs") or c["cells"] != "open" or c["dose"] != 1 or c["first"] != first:
                continue
            got[(c["kind"], "+".join(c["labels"]))] = (name, key)
        if ("own", "m_b") not in got or ("own", "m_nl+use") not in got:
            continue
        cols = [(k, t, lab) for k, t, lab in want if (k, t) in got]
        key = got[("own", "m_b")][1]
        assert all(got[(k, t)][1] == key for k, t, _ in cols)
        mv = _nl_moves(r, key)
        Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
        shift = {}
        for k, t, _ in cols:
            new = np.array([np.nan if v is None else v for v in r["ld_edit"][got[(k, t)][0]]], dtype=float)
            shift[(k, t)] = new - ld[Bm]
        print(f"### Write-ins move by move, the three tokens split in two ({label}; from layer {first})\n")
        print(f"{f}. The three tokens of the write-ins are the second operand of the middle line, the newline of that line, and the "
              "token that names the middle gate in the last line. The same write-in made at the second operand's token alone, and at "
              "the other two tokens alone. Every ordered pair of assignments (first operand, second operand), base > target, in the "
              "open cells: the mean shift of the answer (`1` minus `0`, logits) over the 12 cells of the form, with its standard error "
              "over those cells. 'sum of the two parts': the shift at the second operand's token plus the shift at the other two, to be "
              "set against the shift with all three written (equal if the answer were additive in the two).\n")
        from lm_depth2_write import gate_value
        types = {}
        for form in ("AND>OR", "OR>AND"):
            rows = []
            isf = np.array([">".join(m[2]) == form for m in mv])
            for x in ((0, 0), (0, 1), (1, 0), (1, 1)):
                for y in ((0, 0), (0, 1), (1, 0), (1, 1)):
                    sel = isf & np.array([m[5] == x and m[6] == y for m in mv])
                    if x == y or not sel.any():
                        continue
                    dv = gate_value(form.split(">")[0], y) - gate_value(form.split(">")[0], x)
                    row = [f"({x[0]},{x[1]}) > ({y[0]},{y[1]})", {1: "turns on", -1: "turns off", 0: "stays"}[dv],
                           f"{np.mean((ld[Tm] - ld[Bm])[sel]):+.2f}"]
                    for k, t, _ in cols:
                        d = shift[(k, t)][sel]
                        row.append("–" if not np.isfinite(d).any() else f"{np.nanmean(d):+.2f} ± {se(d[np.isfinite(d)]):.2f}")
                        if np.isfinite(d).any():
                            types.setdefault((form, x, y), {})[(k, t)] = float(np.nanmean(d))
                        if (k, t) == ("own", "m_nl+use"):
                            d2 = (shift[("own", "m_b")] + shift[("own", "m_nl+use")])[sel]
                            row.append(f"{np.mean(d2):+.2f} ± {se(d2):.2f}")
                    rows.append(row)
            print(f"Middle gate > last gate: {form}.\n")
            hdr = ["base > target", "middle gate", "unedited"]
            for k, t, lab in cols:
                hdr.append(lab)
                if (k, t) == ("own", "m_nl+use"):
                    hdr.append("sum of the two parts")
            table(hdr, rows)
        # way over the moves that change the gate, by form, for each column
        rows = []
        sg = np.array([gate_value(m[2][0], tuple(m[6])) - gate_value(m[2][0], tuple(m[5])) for m in mv], dtype=float)
        for k, t, lab in cols:
            d = shift[(k, t)]
            row = [lab]
            for form in (None, "AND>OR", "OR>AND"):
                sel = (sg != 0) & np.isfinite(d) & (np.array([">".join(m[2]) == form for m in mv]) if form else True)
                row.append(f"{(sg * d)[sel].sum() / (sg * (ld[Tm] - ld[Bm]))[sel].sum():+.3f}" if sel.any() else "–")
            rows.append(row)
        print("The same conditions as one number ('way'): over the moves that change the middle gate, the sum of the shifts over the "
              "sum of the differences between the unedited target and base prompts, each with the sign of the gate's change.\n")
        table(["write-in", "way, both forms", "AND in the middle", "OR in the middle"], rows)
        # one vector against the whole state at the same tokens, over the types of move that change the gate
        names = {"m_b+m_nl+use": "three tokens", "m_nl+use": "newline and naming token"}
        rows = []
        for t in ("m_b+m_nl+use", "m_nl+use"):
            for k, klab in (("dd", "own word's vector"), ("xdd", "other word's vector")):
                if ("own", t) not in shift or (k, t) not in shift:
                    continue
                for form in (None, "AND>OR", "OR>AND"):
                    both = [e for (f_, x, y), e in types.items() if (form is None or f_ == form) and ("own", t) in e and (k, t) in e]
                    xo, yk = np.array([e[("own", t)] for e in both]), np.array([e[(k, t)] for e in both])
                    rows.append([klab, names[t], {None: "both forms", "AND>OR": "AND in the middle", "OR>AND": "OR in the middle"}[form], len(both),
                                 f"{np.corrcoef(xo, yk)[0, 1]:+.3f}", f"{(xo @ yk) / (xo @ xo):.2f}", f"{np.max(np.abs(xo - yk)):.2f}",
                                 f"{np.mean(np.abs(xo - yk)):.2f}"])
        if rows:
            print("One vector against the whole state at the same tokens. Over the types of move that change the gate (form and ordered "
                  "pair of assignments; the mean shift of each type over its 12 cells): the correlation of the vector's mean shifts with "
                  "the whole state's, the slope through zero, and the largest and the mean difference between the two.\n")
            table(["what is added", "where", "moves", "types of move", "correlation with the whole state", "slope", "largest difference (logits)",
                   "mean difference (logits)"], rows)
        # the moves on which the gate keeps its value: what a write-in does there is not the gate's value
        rows = []
        for t, lab in (("m_b+m_nl+use", "whole state, three tokens"), ("m_b", "whole state, second operand's token"),
                       ("m_nl+use", "whole state, newline and naming token"), ("m_a", "whole state, first operand's token"),
                       ("m_a+m_b", "whole state, both operand tokens")):
            if ("own", t) not in shift:
                continue
            row = [lab]
            for form in ("AND>OR", "OR>AND"):
                e = [v[("own", t)] for (f_, x, y), v in types.items() if f_ == form and ("own", t) in v
                     and gate_value(form.split(">")[0], x) == gate_value(form.split(">")[0], y)]
                sel = (sg == 0) & np.array([">".join(m[2]) == form for m in mv])
                cellm = {}
                for m, d in zip([m for m, q in zip(mv, sel) if q], shift[("own", t)][sel]):
                    cellm.setdefault((tuple(m[3]), int(m[4])), []).append(abs(d))
                v = np.array([np.mean(z) for z in cellm.values()])
                row += [len(e), f"{np.max(np.abs(e)):.2f}", f"{v.mean():.2f} ± {se(v):.2f}"]
            rows.append(row)
        if rows:
            print("The moves on which the middle gate keeps its value (six types per form). A write-in that carried the gate's value and "
                  "nothing else would leave the answer alone on them. 'largest': the largest mean shift of a type of move, in absolute "
                  "value; 'mean size': the mean absolute shift of the answer over those moves, mean ± standard error over the 12 cells "
                  "of the form.\n")
            table(["write-in", "AND in the middle: types", "largest mean shift of a type (logits)", "mean size of the shift (logits)",
                   "OR in the middle: types", "largest mean shift of a type (logits)", "mean size of the shift (logits)"], rows)


def _jk(stat, grp):
    """A statistic of a boolean mask of the moves, with a standard error from leaving one group out at a time."""
    ids = sorted(set(grp.tolist()))
    full = stat(np.ones(len(grp), bool))
    loo = np.array([stat(grp != g) for g in ids], dtype=float)
    return full, float(np.sqrt((len(ids) - 1) / len(ids) * ((loo - loo.mean()) ** 2).sum()))


def _demean(v, grp):
    """v with the mean of its group removed."""
    v = np.asarray(v, float).copy()
    for g in set(grp.tolist()):
        v[grp == g] -= v[grp == g].mean()
    return v


def nl_runs(tags=None, first=26):
    """The write-ins in single runs, by where the middle gate is named in the last line, and as contrasts between the
    written states (referee R)."""
    sys.path.insert(0, os.path.dirname(__file__))
    from lm_depth2_write import gate_value
    asg = ((0, 0), (0, 1), (1, 0), (1, 1))
    a2 = lambda z: f"({z[0]},{z[1]})"
    tname = {"m_b+m_nl+use": "three tokens", "m_b": "second operand's token", "m_nl+use": "newline and naming token",
             "m_a": "first operand's token", "m_a+m_b": "both operand tokens", "m_nl": "newline", "use": "naming token"}
    kname = dict(own="whole state", cell="mean difference", dd="own vector", xdd="other word's vector", val="value vector",
                 cnt="class difference", xcell="other form's difference")
    fname = {"AND>OR": "AND in the middle", "OR>AND": "OR in the middle"}
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        ld = np.array(r["ld"])
        got = {}
        for name, c in r["conds"].items():
            key = c.get("moves", f"moves_{c['cells']}")
            if key.endswith("_pairs") or c["cells"] != "open" or c["dose"] != 1 or c["first"] != first or c["kind"] == "none":
                continue
            got[(c["kind"], "+".join(c["labels"]))] = (name, key)
        if ("own", "m_b+m_nl+use") not in got:
            continue
        key = got[("own", "m_b+m_nl+use")][1]
        got = {k: v for k, v in got.items() if v[1] == key}
        mv = _nl_moves(r, key)
        n = len(mv)
        Bm, Tm = np.array([m[0] for m in mv]), np.array([m[1] for m in mv])
        form = np.array([">".join(m[2]) for m in mv])
        slot = np.array([m[3][2] for m in mv])                      # 0: the middle gate is named first in the last line
        lb = np.array([m[3][1] for m in mv])
        X = np.array([asg.index(m[5]) for m in mv]); Y = np.array([asg.index(m[6]) for m in mv])
        sg = np.array([gate_value(m[2][0], m[6]) - gate_value(m[2][0], m[5]) for m in mv], dtype=float)
        code = lambda keys: np.array([{k: i for i, k in enumerate(dict.fromkeys(keys))}[k] for k in keys])
        typ = code([(fo, x, y) for fo, x, y in zip(form, X, Y)])
        cell = code([(m[2], m[3], m[4]) for m in mv])
        prefix = code([(m[2], m[3][0], m[3][1]) for m in mv])       # form and ordered pair of the operands' input lines
        lines = code([(m[2], tuple(sorted(m[3][:2]))) for m in mv])
        tp = code([(t, s) for t, s in zip(typ, slot)])
        new = {k: np.array([np.nan if v is None else v for v in r["ld_edit"][nm]], dtype=float) for k, (nm, _k) in got.items()}
        shift = {k: v - ld[Bm] for k, v in new.items()}
        gap_ = ld[Tm] - ld[Bm]
        n_sign = int((np.sign(gap_[sg != 0]) != sg[sg != 0]).sum())
        ms = lambda v: f"{np.mean(v):+.2f} ± {se(np.asarray(v)):.2f}"
        cnt = lambda v: f"{int((np.sign(v) == np.sign(np.mean(v))).sum())} of {len(v)}"
        # the other cell of the same prefix and type of move
        pair_of = {}
        for i, m in enumerate(mv):
            pair_of.setdefault((m[2], m[3][0], m[3][1], m[5], m[6]), {})[m[3][2]] = i
        i0 = np.array([v[0] for v in pair_of.values()]); i1 = np.array([v[1] for v in pair_of.values()])

        print(f"### The write-ins in single runs, and by where the middle gate is named in the last line ({label}; from layer {first})\n")
        print(f"{f}. The units. The 12 open cells of a form are 6 prefixes (the ordered pair of input lines that hold the first and "
              "the second operand of the middle gate) in 2 positions of the token that names the middle gate in the last line: named "
              "first (`var5: OR, var4, var3`) or named second (`var5: OR, var3, var4`). The two cells of a prefix have the same text up "
              "to the last line, so the stored states of the two operand tokens and of the newline of the middle line are the same in "
              "both, and only the naming token's differ. A standard error over the 12 cells treats the two as separate units; where a "
              "table below gives an error 'over the 6 prefixes', the two cells of a prefix were averaged first. In "
              f"{n_sign} of the {int((sg != 0).sum())} moves that change the gate the unedited target and base prompts differ in the "
              "direction opposite to the gate's change.\n")

        # ---- A. two write-ins in single runs
        print("Two write-ins in single runs. Both are made in the same base prompt at the same tokens and layers and differ in the vector "
              "only. 'difference': the shift of the answer under the named write-in minus the shift under the whole state, run by run, "
              "in logits. 'within types': the same after the mean of each type of move (form and ordered pair of assignments) has been "
              "taken from both shifts, so that what is left is the variation between the 12 cells of a type; the slope is that of the "
              "named write-in on the whole state. 'sign differs': the runs in which the two edited answers lie on different sides of "
              "zero. 'between the two cells of a prefix': the correlation of the difference in the cell where the gate is named first "
              "with the difference in the cell where it is named second, over the prefixes and types of move, after the means of each "
              "type and position have been removed (0 if the difference were noise of single runs).\n")
        rows = []
        for k, t in (("cell", "m_b+m_nl+use"), ("dd", "m_b+m_nl+use"), ("dd", "m_nl+use")):
            if (k, t) not in shift or ("own", t) not in shift:
                continue
            x, y = shift[("own", t)], shift[(k, t)]
            okk = np.isfinite(x) & np.isfinite(y)
            for sub, sel in (("all runs", okk), ("AND in the middle", okk & (form == "AND>OR")), ("OR in the middle", okk & (form == "OR>AND")),
                             ("the gate changes", okk & (sg != 0)), ("the gate stays", okk & (sg == 0))):
                if not sel.any() or (sub in ("the gate changes",) and (sel == okk).all()):
                    continue
                d = (y - x)[sel]
                xr, yr = _demean(x[sel], typ[sel]), _demean(y[sel], typ[sel])
                both = np.isin(i0, np.where(sel)[0]) & np.isin(i1, np.where(sel)[0])
                dd_ = np.where(okk, y - x, 0.0)
                dres = np.zeros(n); dres[sel] = _demean(dd_[sel], tp[sel])
                rows.append([f"{kname[k]} against the whole state, {tname[t]}", sub, int(sel.sum()), f"{np.mean(np.abs(x[sel])):.2f}",
                             f"{np.mean(np.abs(d)):.2f}", f"{np.sqrt(np.mean(d ** 2)):.2f}", f"{np.max(np.abs(d)):.2f}",
                             f"{np.std(yr - xr):.2f}", f"{np.std(xr):.2f}", f"{np.corrcoef(xr, yr)[0, 1]:+.2f}", f"{(xr @ yr) / (xr @ xr):.2f}",
                             f"{int(((new[(k, t)][sel] > 0) != (new[('own', t)][sel] > 0)).sum())} of {int(sel.sum())}",
                             f"{np.corrcoef(dres[i0[both]], dres[i1[both]])[0, 1]:+.2f} ({int(both.sum())})"])
        table(["the two write-ins", "runs", "number", "mean size of the whole state's shift", "difference: mean size", "root mean square", "largest",
               "within types: sd of the difference", "sd of the whole state's shift", "correlation", "slope", "sign differs",
               "between the two cells of a prefix: correlation (prefixes and types)"], rows)

        print("The same comparison by type of move: the mean shift of the answer under the whole state and under the named write-in "
              "(logits, over the 12 cells), the second minus the first paired within the cell (mean ± standard error, and the "
              "number of cells in which the difference has the sign of its mean), and the number of cells in which the two differ by "
              "more than 1 logit.\n")
        for k, t in (("cell", "m_b+m_nl+use"), ("dd", "m_b+m_nl+use"), ("dd", "m_nl+use")):
            if (k, t) not in shift or ("own", t) not in shift:
                continue
            rows = []
            for fo in ("AND>OR", "OR>AND"):
                for x in asg:
                    for y in asg:
                        sel = (form == fo) & (X == asg.index(x)) & (Y == asg.index(y)) & np.isfinite(shift[(k, t)])
                        if x == y or not sel.any():
                            continue
                        dv = gate_value(fo.split(">")[0], y) - gate_value(fo.split(">")[0], x)
                        a_, b_ = shift[("own", t)][sel], shift[(k, t)][sel]
                        rows.append([f"{fo.split('>')[0]}: {a2(x)} > {a2(y)}", {1: "turns on", -1: "turns off", 0: "stays"}[dv], f"{a_.mean():+.2f}",
                                     f"{b_.mean():+.2f}", f"{ms(b_ - a_)} ({cnt(b_ - a_)})", f"{int((np.abs(b_ - a_) > 1).sum())} of {int(sel.sum())}"])
            print(f"{kname[k]} against the whole state, {tname[t]}.\n")
            table(["base > target", "middle gate", "whole state", kname[k], "difference", "cells that differ by more than 1 logit"], rows)

        # ---- B. the pooled figure by the direction of the gate's change and by the position of the naming token
        print("The pooled figure ('way': the sum of the shifts over the sum of the differences between the unedited target and base "
              "prompts, each with the sign of the gate's change) by the direction of the gate's change and by where the middle gate is "
              "named in the last line. ± from leaving out one prefix of a form at a time (12 groups for both forms, 6 for one).\n")

        def way(k, sel):
            d = shift[k]
            return lambda keep: (sg * d)[sel & keep & np.isfinite(d)].sum() / (sg * gap_)[sel & keep & np.isfinite(d)].sum()

        def wj(k, sel, grp=prefix):
            v, e = _jk(way(k, sel), grp)
            return f"{v:+.3f} ± {e:.3f}"

        order = [("own", "m_b+m_nl+use"), ("cell", "m_b+m_nl+use"), ("val", "m_b+m_nl+use"), ("dd", "m_b+m_nl+use"), ("xdd", "m_b+m_nl+use"),
                 ("own", "m_b"), ("own", "m_nl+use"), ("dd", "m_nl+use"), ("xdd", "m_nl+use"), ("own", "m_a"), ("own", "m_a+m_b")]
        order = [k for k in order if k in shift]
        rows = []
        for k in order:
            for fo in (None, "AND>OR", "OR>AND"):
                isf = (form == fo) if fo else np.ones(n, bool)
                on, off = isf & (sg > 0), isf & (sg < 0)
                d2 = _jk(lambda keep: way(k, off & (slot == 1))(keep) - way(k, off & (slot == 0))(keep), prefix)
                d1 = _jk(lambda keep: way(k, on & (slot == 1))(keep) - way(k, on & (slot == 0))(keep), prefix)
                rows.append([f"{kname[k[0]]}, {tname[k[1]]}", fname.get(fo, "both forms"), wj(k, on), wj(k, on & (slot == 0)), wj(k, on & (slot == 1)),
                             f"{d1[0]:+.3f} ± {d1[1]:.3f}", wj(k, off), wj(k, off & (slot == 0)), wj(k, off & (slot == 1)), f"{d2[0]:+.3f} ± {d2[1]:.3f}"])
        table(["write-in", "forms", "the gate turns on", "on: named first", "on: named second", "on: second minus first",
               "the gate turns off", "off: named first", "off: named second", "off: second minus first"], rows)
        rows = []
        for fo in ("AND>OR", "OR>AND"):
            rows.append([fname[fo]] + [f"{np.mean(np.abs(gap_[(form == fo) & (sg != 0) & (slot == s_)])):.2f}" for s_ in (0, 1)])
        print("The denominators: the mean difference between the unedited target and base prompts over the moves that change the gate "
              "(logits), by the position of the naming token.\n")
        table(["form", "named first", "named second"], rows)

        # ---- F. two write-ins as pooled figures, with the error of their difference
        print("Two write-ins as pooled figures, with the error of their difference: 'way' of the named write-in, of the whole state at "
              "the same tokens, and the first minus the second, ± from leaving out one cell at a time and, in brackets, one pair of "
              "input lines of a form at a time; then the same two figures and their ratio for the moves that turn the gate on and for "
              "the moves that turn it off (± from leaving out one cell at a time).\n")
        rows = []
        for k, t in (("cell", "m_b+m_nl+use"), ("val", "m_b+m_nl+use"), ("dd", "m_b+m_nl+use"), ("dd", "m_nl+use"), ("xdd", "m_nl+use")):
            if (k, t) not in shift or ("own", t) not in shift:
                continue
            for fo in (None, "AND>OR", "OR>AND"):
                isf = (form == fo) if fo else np.ones(n, bool)
                ch = isf & (sg != 0)
                dif = lambda sel: (lambda keep: way((k, t), sel)(keep) - way(("own", t), sel)(keep))
                rat = lambda sel: (lambda keep: way((k, t), sel)(keep) / way(("own", t), sel)(keep))
                dc, dl = _jk(dif(ch), cell), _jk(dif(ch), lines)
                row = [f"{kname[k]}, {tname[t]}", fname.get(fo, "both forms"), f"{way((k, t), ch)(True):+.3f}", f"{way(('own', t), ch)(True):+.3f}",
                       f"{dc[0]:+.3f} ± {dc[1]:.3f} ({dl[1]:.3f})"]
                for sel in (isf & (sg > 0), isf & (sg < 0)):
                    rr = _jk(rat(sel), cell)
                    row += [f"{way((k, t), sel)(True):+.3f}", f"{way(('own', t), sel)(True):+.3f}", f"{rr[0]:.2f} ± {rr[1]:.2f}"]
                rows.append(row)
        table(["write-in", "forms", "way", "way of the whole state", "difference", "gate turns on: way", "whole state", "ratio",
               "gate turns off: way", "whole state", "ratio"], rows)

        # ---- C. move by move, by the position of the naming token and with the prefixes as units
        print("Move by move, by where the middle gate is named in the last line. Shift of the answer in logits: the mean over the 6 "
              "cells of each position, the second minus the first paired over the 6 prefixes (mean ± standard error, and the number of "
              "prefixes in which the difference has the sign of its mean), the mean over all cells with a standard error over the 6 "
              "prefixes (the two cells of a prefix averaged first), and the mean and the largest size of the shift in single cells.\n")
        for k in [q for q in order if q[0] in ("own", "dd", "xdd", "cell")]:
            rows = []
            for fo in ("AND>OR", "OR>AND"):
                for x in asg:
                    for y in asg:
                        sel = (form == fo) & (X == asg.index(x)) & (Y == asg.index(y)) & np.isfinite(shift[k])
                        if x == y or not sel.any():
                            continue
                        dv = gate_value(fo.split(">")[0], y) - gate_value(fo.split(">")[0], x)
                        d = shift[k]
                        pr = sorted(set(prefix[sel].tolist()))
                        a0 = np.array([d[sel & (prefix == p_) & (slot == 0)].mean() for p_ in pr])
                        a1 = np.array([d[sel & (prefix == p_) & (slot == 1)].mean() for p_ in pr])
                        rows.append([f"{fo.split('>')[0]}: {a2(x)} > {a2(y)}", {1: "turns on", -1: "turns off", 0: "stays"}[dv],
                                     f"{a0.mean():+.2f}", f"{a1.mean():+.2f}", f"{ms(a1 - a0)} ({cnt(a1 - a0)})", ms(0.5 * (a0 + a1)),
                                     f"{np.mean(np.abs(d[sel])):.2f}", f"{np.max(np.abs(d[sel])):.2f}"])
            print(f"{kname[k[0]]}, {tname[k[1]]}.\n")
            table(["base > target", "middle gate", "named first", "named second", "second minus first (prefixes)", "all cells, ± over the 6 prefixes",
                   "mean size in single cells", "largest"], rows)
        rows = []
        for k in [q for q in order if q[0] == "own"]:
            d = shift[k]
            row = [f"{kname[k[0]]}, {tname[k[1]]}"]
            for sel in (sg != 0, sg == 0, (sg == 0) & (form == "AND>OR") & np.isin(X, (1, 2)) & np.isin(Y, (0, 1, 2))):
                both = np.isin(i0, np.where(sel)[0])
                res = np.zeros(n); res[sel] = _demean(d[sel], tp[sel])
                row.append(f"{np.corrcoef(res[i0[both]], res[i1[both]])[0, 1]:+.2f} ({int(both.sum())})")
            rows.append(row)
        print("The two cells of a prefix as two runs of the same written states (at the operand tokens and the newline; the naming "
              "token's states differ): the correlation between the shift in the cell where the gate is named first and the shift in the "
              "cell where it is named second, over prefixes and types of move (their number in brackets), after the means of each type "
              "and position have been removed.\n")
        table(["write-in", "moves that change the gate", "moves that leave it", "AND in the middle: the four moves from a base with one operand at 1 that leave the gate off"], rows)

        # ---- D. contrasts between written states
        print("Contrasts between the written states. In each cell the prompt whose rest says x was run with the tokens given the states "
              "of each assignment y (for y = x that is the unedited prompt). An entry is the answer with the states of one assignment "
              "minus the answer with the states of another, paired within the cell: mean ± standard error over the 12 cells, and in "
              "brackets the number of cells in which the difference has the sign of its mean. The first two columns change the second "
              "operand of the written states at a fixed first operand, the next two the first operand at a fixed second.\n")
        pairs_ = [((0, 1), (0, 0)), ((1, 1), (1, 0)), ((1, 0), (0, 0)), ((1, 1), (0, 1)), ((1, 1), (0, 0)), ((1, 0), (0, 1))]
        tabs = {}
        for k in [q for q in order if q[0] == "own"]:
            for fo in ("AND>OR", "OR>AND"):
                cells = {}
                for i, m in enumerate(mv):
                    if form[i] != fo or not np.isfinite(new[k][i]):
                        continue
                    T = cells.setdefault((m[3], m[4]), np.full((4, 4), np.nan))
                    T[X[i], Y[i]] = new[k][i]
                    T[X[i], X[i]] = ld[m[0]]
                keys_ = [c_ for c_, T in cells.items() if np.isfinite(T).all()]
                Ts = np.array([cells[c_] for c_ in keys_])
                tabs[(k, fo)] = (keys_, Ts)
                rows = [[a2(x)] + [f"{ms(Ts[:, i, asg.index(p)] - Ts[:, i, asg.index(q)])} ({cnt(Ts[:, i, asg.index(p)] - Ts[:, i, asg.index(q)])})"
                                   for p, q in pairs_] for i, x in enumerate(asg)]
                print(f"{kname[k[0]]}, {tname[k[1]]}; {fname[fo]}.\n")
                table(["the rest says"] + [f"written {a2(p)} minus {a2(q)}" for p, q in pairs_], rows)

        # ---- E. on which side of zero the edited answer lies
        print("On which side of zero the edited answer lies. For each entry of the table (rows: the rest of the prompt says; columns: "
              "the written tokens say; the diagonal is the unedited prompt): the mean answer over the 12 cells, the number of cells "
              "with the answer above zero, and after the semicolon the same for the 6 cells where the middle gate is named first / "
              "named second in the last line.\n")

        def sides(keys_, Ts, what):
            s_ = np.array([c_[0][2] for c_ in keys_])
            rows = []
            for i, x in enumerate(asg):
                row = [a2(x)]
                for j in range(4):
                    v = Ts[:, i, j]
                    row.append(f"{v.mean():+.2f}, {int((v > 0).sum())} of {len(v)}; {v[s_ == 0].mean():+.2f}, {int((v[s_ == 0] > 0).sum())} of {int((s_ == 0).sum())}"
                               f" / {v[s_ == 1].mean():+.2f}, {int((v[s_ == 1] > 0).sum())} of {int((s_ == 1).sum())}")
                rows.append(row)
            print(what + "\n")
            table(["the rest says"] + [f"written: {a2(y)}" for y in asg], rows)

        for (k, fo), (keys_, Ts) in tabs.items():
            sides(keys_, Ts, f"{kname[k[0]]}, {tname[k[1]]}; {fname[fo]}.")
        fc = f"lm_depth2_cross_{tag}.json"
        if have(fc):
            rc = load(fc)
            for fo in ("AND>OR", "OR>AND"):
                cs = [c_ for c_ in rc["cells"] if c_["form"] == fo and c_["opens"]]
                if cs:
                    sides([((tuple(c_["place"])), c_["c"]) for c_ in cs], np.array([c_["table"] for c_ in cs]),
                          f"Both gate lines written whole at every layer (Part 3's cross, {fc}); {fname[fo]}.")

        # ---- G. the vectors of the two gate words by distinct run, and the two bases with one operand at 1
        print("The two gate words' vectors by distinct run. A vector that depends only on the change of the gate writes the same thing "
              "for every target with the same change, so the three moves that turn an AND off from (1,1), and the three that turn an "
              "OR on from (0,0), are one run. Mean shift of the answer over the 12 cells (logits) for the form's own vector and for the "
              "other gate word's vector, and the second over the first.\n")
        rows = []
        for t in ("m_b+m_nl+use", "m_nl+use"):
            if ("dd", t) not in shift or ("xdd", t) not in shift:
                continue
            for fo in ("AND>OR", "OR>AND"):
                seen = set()
                for i in np.where((form == fo) & (sg != 0))[0]:
                    kk = (X[i], sg[i])
                    if kk in seen:
                        continue
                    seen.add(kk)
                    y0 = Y[i]
                    sel = (form == fo) & (X == X[i]) & (Y == y0)
                    a_, b_ = shift[("dd", t)][sel], shift[("xdd", t)][sel]
                    same = [np.allclose(shift[("dd", t)][(form == fo) & (X == X[i]) & (sg == sg[i]) & (Y == yy)], a_) for yy in set(Y[(form == fo) & (X == X[i]) & (sg == sg[i])].tolist())]
                    rows.append([tname[t], fname[fo], f"from {a2(asg[X[i]])}, the gate turns {'on' if sg[i] > 0 else 'off'}", "yes" if all(same) else "no",
                                 ms(a_), ms(b_), f"{b_.mean() / a_.mean():.2f}"])
        table(["tokens", "form", "run", "same shift for every target", "own vector", "other word's vector", "other over own"], rows)
        print("AND in the middle, the two bases with one operand at 1, on the move to (1,1): the shift from the base (0,1) minus the "
              "shift from the base (1,0), paired within the cell (mean ± standard error over the 12 cells).\n")
        rows = []
        for k in [q for q in order if q[0] in ("own", "cell", "dd", "xdd")]:
            sa = (form == "AND>OR") & (X == 1) & (Y == 3); sb = (form == "AND>OR") & (X == 2) & (Y == 3)
            oa, ob = np.argsort(cell[sa]), np.argsort(cell[sb])
            assert (cell[sa][oa] == cell[sb][ob]).all()
            da, db = shift[k][sa][oa], shift[k][sb][ob]
            rows.append([f"{kname[k[0]]}, {tname[k[1]]}", ms(da), ms(db), f"{ms(da - db)} ({cnt(da - db)})"])
        table(["write-in", "from (0,1)", "from (1,0)", "difference"], rows)

        # ---- I. by the input line of the second operand
        print("By the input line that holds the second operand (4 cells each: 2 lines of the first operand, 2 positions of the naming "
              "token). Mean shift of the answer in logits, with the smallest and the largest of the 4 cells in brackets.\n")
        for k in [q for q in order if q[0] == "own" and q[1] in ("m_b", "m_a", "m_a+m_b", "m_b+m_nl+use")]:
            rows = []
            for fo in ("AND>OR", "OR>AND"):
                for x in asg:
                    for y in asg:
                        sel = (form == fo) & (X == asg.index(x)) & (Y == asg.index(y)) & np.isfinite(shift[k])
                        if x == y or not sel.any():
                            continue
                        dv = gate_value(fo.split(">")[0], y) - gate_value(fo.split(">")[0], x)
                        row = [f"{fo.split('>')[0]}: {a2(x)} > {a2(y)}", {1: "turns on", -1: "turns off", 0: "stays"}[dv]]
                        for l_ in (0, 1, 2):
                            v = shift[k][sel & (lb == l_)]
                            row.append(f"{v.mean():+.2f} ({v.min():+.2f} to {v.max():+.2f})")
                        rows.append(row)
            print(f"{kname[k[0]]}, {tname[k[1]]}.\n")
            table(["base > target", "middle gate", "second operand on var1", "on var2", "on var3"], rows)


def nl_contrast(tags=None, toks=("m_gate", "m_a", "m_b", "m_nl", "use"), at=(24, 26, 28, 30, 34, 40)):
    """What the gate word changes in a token's state: a difference in differences across the two forms."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_geom_{tag}.json"
        if not have(f) or "contrast" not in next(iter(next(iter(load(f)["by_token"].values())).values())):
            continue
        r = load(f)["by_token"]
        first = next(iter(next(iter(r.values())).values()))["contrast"]["AND"]
        if "cos_other_placement_open" not in first:
            continue
        print("### Without a chosen direction: what the gate word changes\n")
        print(f"{f} ({label}). D is the state in the AND form minus the state in the OR form at the same placement and inputs. "
              "v_AND = D(both operands at 1) - D(one at 1) and v_OR = D(none at 1) - D(one at 1): the change of the inputs is the same "
              "in the two forms, so whatever the state holds about the inputs that does not depend on the gate word cancels. What is "
              "left is everything the gate word changes about how the state depends on the operands; the gate's value is one such "
              "thing and not the only one (at the gate word's own token, where the operands have not been named, the vectors are not "
              "zero). (Averaged over the two values of c they are twice the vectors VA and VO of table `big_codes`; here they are "
              "taken at each value of c and described as vectors, with no projection.) The two forms "
              "differ in both gate words, AND>OR against OR>AND: at the tokens of the middle line the last gate's word has not been "
              "read, at the token naming the middle gate in the last line it has, so there the vector also holds whatever depends on "
              "the last gate's word together with the operands.\n")
        print("One vector at a time. 'length': the mean length of the vector in the state's own units, and in units of the distance "
              "between the states with none and with both operands at 1 in that word's form. 'own form's part': along the direction "
              "of the same vector in the placements on another pair of input lines, the part of the vector that is the own form's "
              "step where its gate changes value (for v_AND the AND form's step from one operand at 1 to both, for v_OR the OR "
              "form's step from none to one); the rest is the other form's step over the same change of the operands, where the "
              "other form's gate keeps its value. This part is 1 for a stored value only if what the two forms share is "
              "orthogonal to the value's vector, and it is not bounded by one half and 1: a difference of scale between the two "
              "forms moves it, and the rows of the gate word's own token, where no value can exist, are its baseline (referee P, "
              "finding 6). 'component of the own form's step': the component of that step along the same direction, in units of "
              "the form's distance between none and both. It is not the step's length (referee P, finding 2), which the next "
              "column gives in the same unit; 'steps, state units': the length of the own form's step and of the other form's "
              "step over the same change of the operands, in the state's own units; 'own share of the squared length': S.v / v.v "
              "with S the own form's step, which uses no direction from other placements (v = S - S', with S' the other form's "
              "step). Each at c = 0 / c = 1. 'same vector, other placements': the cosine with the mean of the same vector over the "
              "placements on another pair of input lines, given apart for the cell in which the last gate lets this word's gate "
              "through (open: an AND with c at 0, an OR with c at 1) and for the other cell (hidden). Those placements share "
              "states with the same values on the three input lines, so the cosine is partly fixed by construction: a state that is "
              "the same function of the three lines' values in every placement, made of unrelated vectors and holding no value, "
              "gives +0.22 in the open cell and +0.87 in the hidden one (self-test of lm_depth2_geom.py). Only the open cell's "
              "cosine says something, and the row of the gate word's own token is the baseline for it. 'other c': the cosine with "
              "the same vector at the other value of c in the same placement (no state shared). Means over the 12 placements.\n")
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r.get(tok, {}):
                    continue
                ct = r[tok][str(l)]["contrast"]
                for w in ("AND", "OR"):
                    x = ct[w]
                    two = lambda k, fm="{:.2f}": (fm.format(x[k]["0"]) + " / " + fm.format(x[k]["1"])) if k in x else "-"
                    rows.append([NL_TOK[tok], l, f"v_{w}", f"{x['length_abs']:.1f}", f2(x["length"]),
                                 f"{x['own_part']['0']:.2f} / {x['own_part']['1']:.2f}", f"{x['own_step']['0']:.2f} / {x['own_step']['1']:.2f}",
                                 two("own_len"), two("own_len_abs", "{:.1f}"), two("other_len_abs", "{:.1f}"), two("own_sq_part"),
                                 f"{x['cos_other_placement_open']:+.2f}", f"{x['cos_other_placement_hidden']:+.2f}", f"{x['cos_other_c']:+.2f}"])
        table(["token", "layer", "vector", "length", "length, in the form's distance from none to both", "own form's part, c = 0 / c = 1",
               "component of the own form's step along the direction, in the form's distance from none to both, c = 0 / c = 1",
               "length of the own form's step, same unit", "steps, state units: own form's", "other form's, same change of the operands",
               "own share of the squared length", "same vector, other placements: open cell", "hidden cell", "other c"], rows)
        print("The two words' vectors against each other, inside one placement. 'same c': v_AND and v_OR of one cell, which share "
              "the term D(one at 1); unrelated vectors give +0.33 there by construction. 'open cells': v_AND at c = 0 with v_OR at "
              "c = 1, the two cells in which the last gate lets the word's gate through; 'hidden cells': v_AND at c = 1 with v_OR "
              "at c = 0. These two pairs share no state (0 for unrelated vectors). A function of the number of all inputs at 1 "
              "that differs between the gate words makes the two vectors of the open cells exact opposites (self-test), so what "
              "is left of such a code pulls the open cells' cosine down; in the hidden cells such a function can give any cosine "
              "from -1 to +1 (referee P, finding 10), so the rows where no value exists are the only baseline there. 'one shared vector "
              "would give': the geometric mean of the two words' cosines between the same vector in two single placements, "
              "which is what the cosine between the words would be if both wrote one vector and everything else in the two "
              "vectors differed from placement to placement; in the hidden cells the same-word cosines are raised by "
              "construction, so the reference is an upper bound there. 'between the mixed two': the share of the variation of D "
              "over the four assignments that lies between the two assignments with one operand at 1 (0 if D depends on the "
              "number of operands at 1 only).\n")
        rows = []
        for tok in toks:
            for l in NL_AT.get(tag, at):
                if str(l) not in r.get(tok, {}):
                    continue
                ct = r[tok][str(l)]["contrast"]
                a, o = ct["AND"], ct["OR"]
                ref = lambda k: (f"{(a[k] * o[k]) ** 0.5:.2f}" if a[k] > 0 and o[k] > 0 else "none")
                rows.append([NL_TOK[tok], l, f"{a['cos_other_word']:+.2f}", f"{a['cos_other_word_open']:+.2f}", ref("cos_single_open"),
                             f"{a['cos_other_word_hidden']:+.2f}", ref("cos_single_hidden"), f2(ct["asym"])])
        table(["token", "layer", "same c", "open cells", "one shared vector would give", "hidden cells", "one shared vector would give at most",
               "between the mixed two"], rows)


CH_TOK = dict(g1_arg2="second operand of the first gate's line", g1_nl="newline of the first gate's line", v1_use="token naming v1 in the second gate's line",
              g2_arg2="second operand of the second gate's line", g2_nl="newline of the second gate's line", v2_use="token naming v2 in the last gate's line",
              g3_arg2="second operand of the last gate's line", g3_nl="newline of the last gate's line", ans_word="`answer`", ans_colon="`:` of answer")


def nl_shares(tags=None, toks2=("m_gate", "m_a", "m_b", "m_nl", "use", "o_nl", "ans_colon"), toks3=("g1_nl", "v1_use", "g2_nl", "v2_use", "g3_nl", "ans_colon"),
              at=(24, 26, 28, 30, 34, 40, 46)):
    """Shares of a token's variation over the assignments that are a function of a grouping (no direction)."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_geom_{tag}.json"
        if have(f) and "groups" in next(iter(next(iter(load(f)["by_token"].values())).values())):
            r = load(f)["by_token"]
            print("### Without a chosen direction: what a token's state is a function of (two-level prompts)\n")
            print(f"{f} ({label}). The 8 states of a token over the assignments of (a, b, c), in one form and placement, vary; a share is "
                  "the part of that variation (sum of squared distances from the mean, in the full state space) that lies between the "
                  "groups of a grouping: 1 if the state is a function of the grouping variable alone. `mid`: the middle gate's value. "
                  "`mid*`: the value the OTHER gate word would give for the same operands. At the tokens of the middle line the two "
                  "forms have the same input lines, and each grouping (by the AND of the operands, by their OR) is `mid` in one form "
                  "and `mid*` in the other; so a state that does not depend on the middle gate's word gives the two columns alike "
                  "on average over the two forms, and gives 0 in the two columns 'same grouping': the share of the grouping by the "
                  "AND of the operands in the AND form minus its share in the OR form, and the same for the grouping by the OR. "
                  "(Inside one form the two columns compare two different groupings, which a state without the gate word can "
                  "weigh differently, so the comparison is made across the forms.) A count of the operands on a line gives 2/3 in "
                  "both columns, a stored value 1 against 1/9. `word share`: the part of the variation, over the two forms and the "
                  "8 assignments of one placement, that the gate word changes about how the state depends on the inputs, "
                  "0.5 * SS(D) / (SS(AND form) + SS(OR form)) with D the AND-form state minus the OR-form state at the same "
                  "inputs and SS the sum of squared distances from the mean over the 8 assignments: 0 for a state without the "
                  "word, 1/3 for a value stored on one vector for both words, 1/2 for a value stored on a separate vector for each. "
                  "From the last line on the two forms also differ in the last gate's word, so neither the starred column nor the "
                  "word share separates the middle gate's word from the last gate's there. A share is not a test against chance: "
                  "eight states that are unrelated vectors give (groups - 1)/(states - 1) on average, "
                  f"{1 / 7:.2f} for a grouping by one two-valued variable and {3 / 7:.2f} for one with four groups. "
                  "Means over the 2 forms and 12 placements (at the tokens of the middle line the 12 placements are 6 distinct "
                  "prefixes, each counted twice).\n")
            rows = []
            for tok in toks2:
                for l in NL_AT.get(tag, at):
                    if str(l) not in r.get(tok, {}):
                        continue
                    e = r[tok][str(l)]
                    g = e["groups"]
                    bf = g["by_form"]
                    rows.append([NL_TOK[tok], l, f2(g["all"]["mid"]), f2(g["all"]["mid*"]),
                                 f"{bf['AND>OR']['mid'] - bf['OR>AND']['mid*']:+.3f}", f"{bf['OR>AND']['mid'] - bf['AND>OR']['mid*']:+.3f}",
                                 f"{e['word_share']:.3f}" if "word_share" in e else "-"]
                                + [f2(g["all"][k]) for k in ("(a,b)", "c", "(mid,c)", "(mid*,c)", "out", "inputs at 1")])
            table(["token", "layer", "mid", "mid*", "same grouping, by the AND: AND form - OR form", "by the OR: OR form - AND form", "word share",
                   "(a, b)", "c", "(mid, c)", "(mid*, c)", "out", "number of inputs at 1"], rows)
            _nl_by_form(r, toks2, NL_AT.get(tag, at))
        f = f"lm_depth3_shares_{tag}.json"
        if have(f):
            r = load(f)["by_token"]
            print("### Without a chosen direction: what a token's state is a function of (three-level chains)\n")
            print(f"{f} ({label}). Chains out = G3(v2, d), v2 = G2(v1, c), v1 = G1(a, b) with every choice of AND and OR for the three "
                  "gates. The 16 states of a token over the assignments of the four inputs, in one choice of the gate words and one "
                  "placement, vary; a share is the part of that variation between the groups of a grouping. A starred value is the "
                  "one the OTHER gate word would give for the same operands; `v2 from v1*` is v2's own gate applied to v1* and c, "
                  "`out from v2*` the last gate applied to v2* and d. Every gate takes both words equally often with everything else "
                  "the same, so a state that does not depend on the gate words gives a starred column exactly the value of its "
                  "unstarred column. `c` and `d` are the inputs that enter at the second and at the last gate: a line's own fresh "
                  "input is part of what its tokens hold, so a pair such as (v1, c) is to be read against `c` alone. "
                  "Sixteen states that are unrelated vectors give (groups - 1)/(states - 1) on average: "
                  f"{1 / 15:.2f} for one two-valued variable, {3 / 15:.2f} for a pair, {7 / 15:.2f} for the three inputs (a, b, c). "
                  "Means over the 48 groups (8 choices of the words, 6 placements).\n")
            rows = []
            for tok in toks3:
                for l in NL_AT.get(tag, at):
                    if str(l) not in r.get(tok, {}):
                        continue
                    sh = r[tok][str(l)]["shares"]
                    rows.append([CH_TOK[tok], l] + [f2(sh[k]) for k in ("v1", "v1*", "(a,b)", "c", "v2", "v2*", "v2 from v1*", "(v1,c)", "(v1*,c)",
                                                                       "d", "out", "out*", "out from v2*", "(v2,d)", "(v2*,d)", "(a,b,c)", "inputs at 1")])
            table(["token", "layer", "v1", "v1*", "(a, b)", "c", "v2", "v2*", "v2 from v1*", "(v1, c)", "(v1*, c)", "d", "out", "out*", "out from v2*",
                   "(v2, d)", "(v2*, d)", "(a, b, c)", "number of inputs at 1"], rows)


def _nl_by_form(r, toks, at, tok_names=None):
    """Three tables that go with `nl_shares` (referee P, findings 3 and 7): the four shares by form, the exact split of
    what the gate word changes by whether two values could give it, and three accounts of the value's size."""
    names = tok_names or NL_TOK
    e0 = next(iter(next(iter(r.values())).values()))
    print("The two columns 'same grouping' are differences of the four shares below (the grouping by the AND and by the OR of "
          "the operands, in each form). Each column mixes the two words: if the gate word did nothing but add its gate's value "
          "to a state that ignores the word and is uncorrelated with it, the column 'by the AND' would be (1 - b) v_AND + "
          "(b - 1/9) v_OR, with v the two values' shares of the variation and b the grouping's share in the rest of the state. "
          "So a column is not the size of one word's value, and the two words are compared on the four shares themselves "
          "(referee N, finding 7; referee P, finding 3). 'Change': the share minus its value at the first layer shown for "
          "the token.\n")
    rows = []
    for tok in toks:
        ls = [l for l in at if str(l) in r.get(tok, {})]
        for l in ls:
            bf, b0 = r[tok][str(l)]["groups"]["by_form"], r[tok][str(ls[0])]["groups"]["by_form"]
            cells = [("AND>OR", "mid"), ("AND>OR", "mid*"), ("OR>AND", "mid*"), ("OR>AND", "mid")]      # by AND, by OR; by AND, by OR
            rows.append([names[tok], l] + [f"{bf[f][k]:.3f}" for f, k in cells] + [f"{bf[f][k] - b0[f][k]:+.3f}" for f, k in cells])
    table(["token", "layer", "AND form: by the AND (its gate's value)", "by the OR", "OR form: by the AND", "by the OR (its gate's value)",
           "change: AND form, by the AND", "AND form, by the OR", "OR form, by the AND", "OR form, by the OR"], rows)
    if "value_form" in e0:
        print("What the gate word changes, split exactly by whether two stored values could give it (value_form() of "
              "lm_depth2_geom.py). With D the state in the AND form minus the state in the OR form at the same placement and "
              "inputs: if the word did nothing but add its gate's value, D would be AND(a, b) x - OR(a, b) y for two vectors x "
              "and y, and in the exact split of D into terms of the inputs such a difference has the pair term of the operands "
              "and equal single terms of the two operands, and nothing else. 'two values could give': the share of the variation "
              "of D in those terms (an upper bound on the part that is the two gates' values, since other things have that form "
              "too: the rows of the gate word's own token, where no value can exist, show how much). The other columns are the "
              "parts that neither gate's value can give: the two operands' single terms differing ('a against b'), the third "
              "input's term, the pair terms with the third input, and the term of all three. Shares of the variation of D, "
              "summed over the 12 placements. The gate word changes a different share of each token's variation (first "
              "column), so a share of D is not comparable between tokens; the last column is 'a against b' times the first "
              "column, which puts that part on the scale of the token's own variation (the word share's convention; "
              "referee R, finding 10).\n")
        rows = []
        for tok in toks:
            for l in at:
                if str(l) not in r.get(tok, {}):
                    continue
                e = r[tok][str(l)]
                v = e["value_form"]
                rows.append([names[tok], l, f"{e['word_share']:.3f}", f"{v['two_values']:.3f}", f"{1 - v['two_values']:.3f}"]
                            + [f"{v[k]:.3f}" for k in ("a_vs_b", "c", "ac", "bc", "abc")] + [f"{e['word_share'] * v['a_vs_b']:.3f}"])
        table(["token", "layer", "share the gate word changes", "of it: two values could give", "neither gate's value can give",
               "a against b", "third input", "a with c", "b with c", "all three", "a against b, on the scale of the token's variation"], rows)
    if "value_account" in e0:
        print("How much of a form's variation is its own gate's value: three accounts that would agree if the gate word did nothing "
              "but add the value, on the form's own vector v (table `nl_contrast`; here the vector of the same placement, averaged "
              "over the two values of c), to a state that ignores the word and is uncorrelated with the value (value_account()). "
              "'the column x 9/8': the rule 'a column is eight ninths of the value's share', applied to the two columns 'same "
              "grouping'. 'vector': the variation of G(a, b) v over the form's variation. 'removed': the fall of the form's "
              "variation when G(a, b) v is taken out of its states. 'fit': the share of the form's variation that the best "
              "multiple of G(a, b) v accounts for, with that multiple (1: the form's states hold all of v with the gate's value). "
              "Where the accounts disagree, the premise does not hold and none of them is 'the size of the value's code'.\n")
        rows = []
        for tok in toks:
            for l in at:
                if str(l) not in r.get(tok, {}):
                    continue
                e = r[tok][str(l)]
                bf, va = e["groups"]["by_form"], e["value_account"]
                col = {"AND>OR": bf["AND>OR"]["mid"] - bf["OR>AND"]["mid*"], "OR>AND": bf["OR>AND"]["mid"] - bf["AND>OR"]["mid*"]}
                rows.append([names[tok], l] + [x for f in ("AND>OR", "OR>AND") for x in (
                    f"{col[f] * 9 / 8:.3f}", f"{va[f]['sq']:.3f}", f"{va[f]['removed']:+.3f}", f"{va[f]['regress']:.3f}", f"{va[f]['beta']:.2f}")])
        table(["token", "layer", "AND: the column x 9/8", "vector", "removed", "fit", "multiple", "OR: the column x 9/8", "vector", "removed",
               "fit", "multiple"], rows)


def _nl_fine(r, toks, at, tok_names=None):
    """The line and role cells of `nl_split` with 'other role' split in two, and with one direction removed."""
    names = tok_names or NL_TOK
    from lm_depth2_geom import FINE_CELLS
    print("The same cosines with the cell 'other role' split in two (the other operand; the third input), plain and after one "
          "direction is taken out of every single-input term of a placement: the mean, over the placements on another pair of "
          "input lines, of the form's own vector of table `nl_contrast` averaged over the two values of c (line_codes_fine(); "
          "referee P, finding 5). A stored value of the gate on a vector g adds g/4 to the term of each operand and nothing to "
          "the term of the third input, so by itself it makes the operands' terms more alike wherever they sit and less like "
          "the third input's. What is left of the pattern with that direction removed is not a value written along it. "
          "Each cell: plain > with the direction removed. 'along': the share of the squared length of the term of a, b and c "
          "that lies along the direction.\n")
    rows = []
    for tok in toks:
        for l in at:
            if str(l) not in r.get(tok, {}) or "line_codes_fine" not in r[tok][str(l)]:
                continue
            for form in ("AND>OR", "OR>AND"):
                x = r[tok][str(l)]["line_codes_fine"][form]
                rows.append([names[tok], l, form] + [f"{x['plain'][k]:+.2f} > {x['removed'][k]:+.2f}" for k in FINE_CELLS]
                            + [f"{x['within'][k]:+.2f} > {x['within_removed'][k]:+.2f}" for k in ("a, b", "a, c", "b, c")]
                            + [" / ".join(f"{x['along'][k]:.2f}" for k in "abc")])
    table(["token", "layer", "form"] + list(FINE_CELLS) + ["one placement: a with b", "a with c", "b with c", "along: a / b / c"], rows)


DRAW_TAGS = [("coder14b_q5_dense", "the draw of the solved examples that the text uses"), ("coder14b_q5_shots8", "a second draw of the four solved examples")]


def nl_draws(tok="m_nl", at=tuple(range(24, 47))):
    """The saved-state measures of Part 4 on two draws of the solved examples (referee P, finding 4)."""
    files = [f"lm_depth2_geom_{t}.json" for t, _ in DRAW_TAGS]
    if not all(have(f) for f in files):
        return
    R = [load(f)["by_token"][tok] for f in files]
    ls = [l for l in at if all(str(l) in r for r in R)]
    print("### Without a chosen direction: the measures on two draws of the solved examples\n")
    print(f"{files[0]} and {files[1]} (Qwen2.5-Coder-14B, 5-bit; {NL_TOK[tok]}). The same 192 circuits with two draws of the four "
          "solved examples (seeds 7 and 8). Part 3 saved the states of six tokens for the second draw; the gate word's own token "
          "is not among them, so the baseline rows of the other tables exist for the first draw only. Both files are computed "
          "from the states saved with the read-offs of Part 3 (the first draw's are the same states as the per-token file that "
          "the other tables use: verification/check_draw2_states.txt), at every layer from 22 to 46. Every cell: the draw of the "
          "text / the second draw. Columns as in the tables `nl_shares`, `nl_readable` and `nl_contrast`.\n")
    pair = lambda fn, fm="{:.3f}": [" / ".join(fm.format(fn(r[str(l)])) for r in R) for l in ls]
    bf = lambda f, k: (lambda e: e["groups"]["by_form"][f][k])
    cols = [pair(lambda e: bf("AND>OR", "mid")(e) - bf("OR>AND", "mid*")(e), "{:+.3f}"), pair(lambda e: bf("OR>AND", "mid")(e) - bf("AND>OR", "mid*")(e), "{:+.3f}"),
            pair(lambda e: e["word_share"]), pair(lambda e: e["groups"]["all"]["(a,b)"], "{:.2f}"), pair(lambda e: e["groups"]["all"]["c"], "{:.2f}"),
            pair(bf("AND>OR", "mid")), pair(bf("AND>OR", "mid*")), pair(bf("OR>AND", "mid*")), pair(bf("OR>AND", "mid"))]
    table(["layer", "same grouping, by the AND", "by the OR", "share the gate word changes", "the pair (a, b)", "c", "AND form: by the AND",
           "AND form: by the OR", "OR form: by the AND", "OR form: by the OR"], [[l] + [c_[i] for c_ in cols] for i, l in enumerate(ls)])
    print("The held-out read-off under Part 3's two criteria (one threshold over both forms; the share of the read-off's variation "
          "between the gate's classes in the AND form and in the OR form), for the form's own gate, the other gate and the XOR "
          "of the operands.\n")
    sh4 = lambda f, k: (lambda e: e["readable"][f][k]["share4"])
    cols = [pair(lambda e: e["readable_pooled"]["own gate"]), pair(sh4("AND>OR", "a AND b"), "{:.2f}"), pair(sh4("OR>AND", "a OR b"), "{:.2f}"),
            pair(lambda e: e["readable_pooled"]["other gate"]), pair(sh4("AND>OR", "a OR b"), "{:.2f}"), pair(sh4("OR>AND", "a AND b"), "{:.2f}"),
            pair(lambda e: e["readable_pooled"]["a XOR b"])]
    table(["layer", "own gate: one threshold", "share, AND form", "share, OR form", "other gate: one threshold", "share, AND form", "share, OR form",
           "a XOR b: one threshold"], [[l] + [c_[i] for c_ in cols] for i, l in enumerate(ls)])
    both = [l for l in ls if all(sh4("AND>OR", "a AND b")(r[str(l)]) > 0.9 and sh4("OR>AND", "a OR b")(r[str(l)]) > 0.9 for r in R[:1])]
    for (t, lab), r in zip(DRAW_TAGS, R):
        ok_ = [l for l in ls if sh4("AND>OR", "a AND b")(r[str(l)]) > 0.9 and sh4("OR>AND", "a OR b")(r[str(l)]) > 0.9]
        mx = max(ls, key=lambda l: sh4("OR>AND", "a OR b")(r[str(l)]))
        print(f"{lab}: the share is above 0.9 under both gate words at layers {_runs_of(ok_) if ok_ else 'none'}; the OR form's share is "
              f"largest at layer {mx} ({sh4('OR>AND', 'a OR b')(r[str(mx)]):.3f}).")
    print()
    for w in ("AND", "OR"):
        print(f"The vector v_{w} (c = 0 / c = 1 inside a cell where two numbers are joined by a comma).\n")
        ct = lambda k, c_=None: (lambda e: e["contrast"][w][k] if c_ is None else e["contrast"][w][k][c_])
        op = "0" if w == "AND" else "1"
        cols = [pair(ct("length_abs"), "{:.1f}"), pair(ct("own_part", "0"), "{:.2f}"), pair(ct("own_part", "1"), "{:.2f}"),
                pair(ct("own_step", "0"), "{:.2f}"), pair(ct("own_step", "1"), "{:.2f}"), pair(ct("own_len", "0"), "{:.2f}"), pair(ct("own_len", "1"), "{:.2f}"),
                pair(ct("own_sq_part", "0"), "{:.2f}"), pair(ct("own_sq_part", "1"), "{:.2f}"),
                pair(ct("cos_other_placement_open"), "{:+.2f}"), pair(ct("cos_other_c"), "{:+.2f}")]
        table(["layer", "length", "own form's part, c = 0", "c = 1", "component of the own form's step, c = 0", "c = 1", "length of the own form's step, c = 0",
               "c = 1", "own share of the squared length, c = 0", "c = 1", "same vector, other placements, open cell", "other c"],
              [[l] + [c_[i] for c_ in cols] for i, l in enumerate(ls)])
    print("The two words' vectors against each other, with the reference of table `nl_contrast`.\n")
    cA = lambda k: (lambda e: e["contrast"]["AND"][k])
    refv = lambda k: (lambda e: (e["contrast"]["AND"][k] * e["contrast"]["OR"][k]) ** 0.5 if e["contrast"]["AND"][k] > 0 and e["contrast"]["OR"][k] > 0 else float("nan"))
    cols = [pair(cA("cos_other_word_open"), "{:+.2f}"), pair(refv("cos_single_open"), "{:.2f}"), pair(cA("cos_other_word_hidden"), "{:+.2f}"),
            pair(refv("cos_single_hidden"), "{:.2f}")]
    table(["layer", "open cells", "one shared vector would give about", "hidden cells", "one shared vector would give at most"],
          [[l] + [c_[i] for c_ in cols] for i, l in enumerate(ls)])
    print("What the gate word changes, by whether two values could give it, and the three accounts of the value's size (tables under "
          "`nl_shares`).\n")
    va = lambda f, k: (lambda e: e["value_account"][f][k])
    cols = [pair(lambda e: e["value_form"]["two_values"]), pair(lambda e: 1 - e["value_form"]["two_values"]),
            pair(va("AND>OR", "sq")), pair(va("AND>OR", "removed"), "{:+.3f}"), pair(va("AND>OR", "regress")), pair(va("AND>OR", "beta"), "{:.2f}"),
            pair(va("OR>AND", "sq")), pair(va("OR>AND", "removed"), "{:+.3f}"), pair(va("OR>AND", "regress")), pair(va("OR>AND", "beta"), "{:.2f}")]
    table(["layer", "two values could give", "neither gate's value can give", "AND: vector", "removed", "fit", "multiple", "OR: vector", "removed", "fit",
           "multiple"], [[l] + [c_[i] for c_ in cols] for i, l in enumerate(ls)])
    print("Line and role (the four cells of table `nl_split`, and the three pairs inside a placement), by form.\n")
    for form in ("AND>OR", "OR>AND"):
        lc = lambda k: (lambda e: e["line_codes"][form][k])
        wi = lambda k: (lambda e: e["line_codes"][form]["within"][k])
        cols = [pair(lc(k), "{:+.2f}") for k in ("same line, same role", "same line, other role", "other line, same role", "other line, other role")] \
            + [pair(wi(k), "{:+.2f}") for k in ("a, b", "a, c", "b, c")]
        table([f"{form}: layer", "same line, same role", "same line, other role", "other line, same role", "other line, other role",
               "one placement: a with b", "a with c", "b with c"], [[l] + [c_[i] for c_ in cols] for i, l in enumerate(ls)])
    for (t, lab), r in zip(DRAW_TAGS, R):
        print(f"{lab}:\n")
        _nl_fine({tok: r}, (tok,), [l for l in (24, 26, 28, 30, 34, 40) if l in ls])


CHAT_COND = dict(none="no edit (sham)", flip="line of var4 set to the states of a run where var4 has the other value",
                 **{"flip, runs of same": "the same edit, on the runs for which `same` exists"},
                 flip5="line of var5 set to the states of that same run", same="line of var4 set to the states of a run where var4 has the same value",
                 noise="line of var4 moved by as much in a random direction", self="line of var4 set to its own stored states")


SIZE_KIND = dict(cell="mean difference between the two assignments, other placements", cnt="difference between the classes none / one / both at 1",
                 val="value vector of the gate", dd="the gate word's own vector (difference in differences)",
                 xcell="mean difference, from the form with the other gate word", xval="value vector of the other gate word",
                 xdd="the other gate word's own vector", cellc="mean difference, from the cells with the other value of c",
                 xcellc="mean difference, other gate word and other value of c",
                 V="Part 3: the coordinate along the own word's direction (VA or VO), taken from the target",
                 G="Part 3: the two coordinates in the plane of VA and VO", D="Part 3: the coordinate along D")


def nl_write_sizes(tags=None, layers=(28, 30, 34)):
    """What the write-ins write: length and direction of each vector against the real difference of the two states."""
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_sizes_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        toks = list(r["by_token"])
        print("### Without a chosen direction: what each write-in writes\n")
        print(f"{f} ({label}); no model is run. Over the {r['n_moves']} moves of the open cells that change the middle gate, at one token "
              "and layer: 'length' is the length of the written vector over the length of the real difference between the target's "
              "state and the base's; 'cos' its cosine with that difference; 'cos dd' its cosine with the gate word's own vector "
              "(the kind dd); 'over dd' its length over that vector's (means over the moves). The last three rows are the vectors "
              "that the coordinate swaps of Part 3 add: the projection of the real difference on a held-out unit direction, or on "
              "the plane of two.\n")
        for l in [l_ for l_ in NL_AT.get(tag, layers) if str(l_) in r["by_token"][toks[0]]][:3]:
            rows = []
            for k in [k_ for k_ in SIZE_KIND if k_ in r["kinds"]]:
                row = [k, SIZE_KIND[k]]
                for t in toks:
                    o = r["by_token"][t][str(l)][k]["all"]
                    row += [f"{o['rel']:.2f}", f"{o['cos']:+.2f}", f"{o['cos_dd']:+.2f}", f"{o['rel_dd']:.2f}"]
                rows.append(row)
            hdr = [f"layer {l}", "vector"]
            for t in toks:
                hdr += [f"{NL_TOK.get(t, t)}: length", "cos", "cos dd", "over dd"]
            table(hdr, rows)
        l = str([l_ for l_ in NL_AT.get(tag, layers) if str(l_) in r["by_token"][toks[0]]][min(1, len(layers) - 1)])
        print(f"By the middle gate's word, layer {l}: length / cos / cos dd / over dd.\n")
        rows = []
        for k in [k_ for k_ in SIZE_KIND if k_ in r["kinds"]]:
            for fm in ("AND>OR", "OR>AND"):
                row = [k, fm]
                for t in toks:
                    o = r["by_token"][t][l][k].get(fm)
                    row.append("–" if o is None else f"{o['rel']:.2f} / {o['cos']:+.2f} / {o['cos_dd']:+.2f} / {o['rel_dd']:.2f}")
                rows.append(row)
        table(["vector", "middle gate > last gate"] + [NL_TOK.get(t, t) for t in toks], rows)


def _nl_groups(r):
    """Conditions of a write-in file with dose 1, grouped by tokens, first layer, cells and list of moves: {group: {kind: name}}."""
    G = {}
    for name, c in r["conds"].items():
        if c["dose"] == 1:
            G.setdefault((tuple(c["labels"]), c["first"], c["cells"], c.get("moves", f"moves_{c['cells']}")), {})[c["kind"]] = name
    return G


NL_STEPS = [("own", ("cell",), "whole state > mean difference from other placements"),
            ("cell", ("cnt",), "mean difference between the two assignments > difference between their classes"),
            ("cnt", ("dd",), "class difference > the gate word's own vector"),
            ("val", ("dd",), "value vector > the gate word's own vector"),
            ("own", ("dd",), "whole state > the gate word's own vector"),
            ("dd", ("xdd",), "the word's own vector > the other word's vector"),
            ("val", ("xval",), "value vector > the other word's value vector"),
            ("own", ("xdd",), "whole state > the other word's vector"),
            ("own", ("xval",), "whole state > the other word's value vector"),
            ("own", ("xcell",), "whole state > the same change of the operands under the other word"),
            ("own", ("cellc",), "whole state > mean difference from the other value of c"),
            ("cell", ("cellc",), "mean difference > the same from the other value of c"),
            ("dd", ("ddc",), "the word's own vector > the same from the other value of c"),
            ("xdd", ("xddc",), "the other word's vector > the same from the cells where that word's gate is let through"),
            ("dd", ("xddc",), "the word's own vector > the other word's vector from the cells where that word's gate is let through")]


def nl_reader(tags=None, layers=(26, 30, 34)):
    """What the answer does with the written vectors: steps between write-ins on the same moves, and each vector against the word's own."""
    sys.path.insert(0, os.path.dirname(__file__))
    from lm_depth2_write import ratio_by, gate_value
    for tag, label in tags or NL_TAGS:
        f = f"lm_depth2_write_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        ld = np.array(r["ld"])
        sizes = load(f"lm_depth2_write_sizes_{tag}.json") if have(f"lm_depth2_write_sizes_{tag}.json") else None
        print("### Without a chosen direction: what the answer does with the written vectors\n")
        print(f"{f} ({label}). Every comparison is on the same moves (those of the open cells that change the middle gate), with a "
              "standard error from leaving one cell out at a time.\n")
        for (labels, first, cells, key), kinds in _nl_groups(r).items():
            if cells != "open" or "dd" not in kinds:
                continue
            mv = _nl_moves(r, key)
            B = np.array([m[0] for m in mv]); S = np.array([m[1] for m in mv])
            d = ld[S] - ld[B]; sg = np.sign(d)
            cells_ = [(m[2], m[3], m[4]) for m in mv]
            cell = np.array([{k: i for i, k in enumerate(dict.fromkeys(cells_))}[k] for k in cells_])
            lines = _nl_lines(mv)
            chg = np.array([gate_value(m[2][0], m[5]) != gate_value(m[2][0], m[6]) for m in mv])
            form = np.array([f"{m[2][0]}>{m[2][1]}" for m in mv])
            sh = {k: np.array([np.nan if v is None else v for v in r["ld_edit"][n_]], dtype=float) - ld[B] for k, n_ in kinds.items()}
            toks = "+".join(labels) if len(labels) <= 3 else f"{len(labels)} tokens ({labels[0]} to {labels[-1]})"
            what = f"tokens {toks}, layers from {first}, " + ("the pairs" if key.endswith("_pairs") else "all moves")
            sels = [("all", np.ones(len(mv), bool)), ("AND>OR", form == "AND>OR"), ("OR>AND", form == "OR>AND")]
            rows = []
            for a_, bs, text in NL_STEPS:
                if a_ not in sh or any(b_ not in sh for b_ in bs):
                    continue
                row = [text, "way(" + a_ + ") - " + " - ".join(f"way({b_})" for b_ in bs)]
                for _nm, sel in sels:
                    m_ = chg & sel & np.isfinite(sh[a_]) & np.all([np.isfinite(sh[b_]) for b_ in bs], axis=0)
                    w, e = ratio_by(((sh[a_] - sum(sh[b_] for b_ in bs)) * sg)[m_], (d * sg)[m_], cell[m_])
                    row.append(f"{w:+.3f} ± {e:.3f}")
                    if _nm == "all":
                        row.append(f"{ratio_by(((sh[a_] - sum(sh[b_] for b_ in bs)) * sg)[m_], (d * sg)[m_], lines[m_])[1]:.3f}")
                rows.append(row)
            if rows:
                print(f"Steps ({what}): the difference between the ways of two write-ins on the same moves. Every write-in but the "
                      "whole state adds the same vector in the cells of a form whose middle gate reads the same pair of input lines, "
                      "so the column after `all` gives its error again with those pairs as the unit (three per form, six in all: a "
                      "rough figure).\n")
                table(["step", "difference", "all", "± with pairs of input lines as the unit", "AND in the middle", "OR in the middle"], rows)
            rows = []
            for k in ("xdd", "xddc", "xval", "xcell", "val", "cnt", "cell", "own", "ddc", "cellc", "xcellc"):
                if k not in sh:
                    continue
                for nm, sel in sels[1:]:
                    m_ = chg & sel & np.isfinite(sh[k]) & np.isfinite(sh["dd"])
                    if m_.sum() < 2:
                        continue
                    w, e = ratio_by((sh[k] * sg)[m_], (sh["dd"] * sg)[m_], cell[m_])
                    row = [k, NL_KIND[k], nm, f"{w:.2f} ± {e:.2f}", f"{ratio_by((sh[k] * sg)[m_], (sh['dd'] * sg)[m_], lines[m_])[1]:.2f}"]
                    if sizes is not None and k in sizes["kinds"]:
                        for t in sizes["by_token"]:
                            ls = [l for l in NL_AT.get(tag, layers) if str(l) in sizes["by_token"][t]][:3] if tag in NL_AT else [l for l in layers if str(l) in sizes["by_token"][t]]
                            row.append(" / ".join(f"{sizes['by_token'][t][str(l)][k][nm]['along_dd']:+.2f}" for l in ls))
                    rows.append(row)
            if rows:
                hdr = ["write-in", "what is added", "middle gate > last gate", "its way over the way of the word's own vector",
                       "± with pairs of input lines as the unit"]
                if sizes is not None:
                    t0 = next(iter(sizes["by_token"]))
                    ls = [l for l in NL_AT.get(tag, layers) if str(l) in sizes["by_token"][t0]][:3] if tag in NL_AT else [l for l in layers if str(l) in sizes["by_token"][t0]]
                    hdr += [f"coordinate along the word's own vector at the {NL_TOK.get(t, t)}, layers " + " / ".join(str(l) for l in ls) for t in sizes["by_token"]]
                print(f"Against the gate word's own vector ({what}): the way of a write-in over the way of the word's own vector (the kind dd), "
                      "and the coordinate of the written vector along that vector in units of its length (mean over all the moves of the open "
                      "cells that change the gate; from the saved states). If the answer read a written vector through one direction "
                      "parallel to the word's own vector, and its shift were proportional to the coordinate along it, the two columns "
                      "would be equal. A dash: the coordinate of that kind was not computed.\n")
                table(hdr, [row + ["–"] * (len(hdr) - len(row)) for row in rows])
        for ks, text in (("inp", "the mean state of the token that names c in the last line with c at 1 minus with c at 0, over the placements on "
                                 "another pair of input lines in which c stands in the slot the middle gate has in the base prompt"),
                         ("inpa", "the mean state of the token that names a as the first operand of the middle gate with a at 1 minus with a at 0, "
                                  "over the placements on another pair of input lines (no output can be mixed into this one: the line has not "
                                  "yet named its second operand)")):
            if sizes is None or ks not in sizes["kinds"]:
                continue
            t = next((t_ for t_ in sizes["by_token"] if any(ks in v for v in sizes["by_token"][t_].values())), None)
            if t is None:
                continue
            ls = [l for l in sizes["by_token"][t] if ks in sizes["by_token"][t][l]]
            print(f"A code of a given input's value (`{ks}`) against the vectors written at the {NL_TOK.get(t, t)} (from the saved states; no "
                  f"model). The input code: {text}. First its length over the length of the gate word's own vector and its cosine with "
                  "that vector; then the coordinate of each written vector along the input code's direction, in units of the length of "
                  "the word's own vector (means over the moves of the open cells that change the gate; AND in the middle / OR in the "
                  "middle).\n")
            rows = []
            for l in ls:
                o = sizes["by_token"][t][l]
                two = lambda k, key, fmt="+.2f": " / ".join(format(o[k][fm][key], fmt) for fm in ("AND>OR", "OR>AND"))
                rows.append([l, two(ks, "rel_dd", ".2f"), two(ks, "cos_dd")] + [two(k, "on_" + ks) for k in ("dd", "xdd", "own", "cell", "xcell", "val", "xval")])
            table(["layer", "input code: length over the word's own vector", "cosine with it", "coordinate along the input code: word's own vector (dd)",
                   "other word's vector (xdd)", "real difference (own)", "mean difference (cell)", "same change under the other word (xcell)",
                   "value vector (val)", "other word's value vector (xval)"], rows)


def nl_chat_states(tags=None, toks=("m_b", "m_nl", "use"), at=(24, 26, 28, 30, 34, 40)):
    """The direction-free shares of the gate lines' states in the chat format next to those of the raw-text prompts."""
    for tag, label in tags or NL_TAGS[:1]:
        f0, f1 = f"lm_depth2_geom_{tag}.json", f"lm_depth2_geom_{tag}_chat.json"
        if not (have(f0) and have(f1)):
            continue
        r0, r1 = load(f0)["by_token"], load(f1)["by_token"]
        print("### The same prompts in a chat: what the gate lines' states are a function of\n")
        print(f"{f1} against {f0} ({label}). The shares of table `nl_shares` (the part of a token's variation over the 8 input "
              "assignments that is a function of a grouping, means over the 2 forms and 12 placements), computed on the states that "
              "the model has when the same 192 circuits stand in a conversation (system line, the instruction with the sentence that "
              "asks for one digit, the solved examples, the circuit). `mid`: the middle gate's value; `mid*`: the value the other "
              "gate word would give for the same operands; `(a, b)`: the pair of operands.\n")
        rows = []
        for tok in toks:
            for l in at:
                if str(l) in r0.get(tok, {}) and str(l) in r1.get(tok, {}):
                    g0, g1 = r0[tok][str(l)]["groups"]["all"], r1[tok][str(l)]["groups"]["all"]
                    rows.append([NL_TOK[tok], l] + [x for g in (g0, g1) for x in
                                                    [f2(g[k]) for k in ("mid", "mid*", "(a,b)")] + [f2(g["(a,b)"] - g["mid"])]])
        table(["token", "layer", "raw text: mid", "mid*", "(a, b)", "(a, b) beyond mid", "chat: mid", "mid*", "(a, b)", "(a, b) beyond mid"], rows)
        print("'(a, b) beyond mid': the share of the pair minus the share of the gate's value. The pair fixes the value, so the pair's "
              "share contains the value's, and the difference is the part of the variation that tells apart operand pairs with the "
              "same value of the gate.\n")


def nl_chat_axis(tags=None):
    """Where var4's own line puts the prompts whose spoken report of var4 is at chance (src/lm_chat_axis.py; no model)."""
    for tag, label in tags or NL_TAGS[:1]:
        f = f"lm_chat_axis_{tag}.json"
        if not have(f):
            continue
        r = load(f)
        pm = lambda v, fmt="+.3f": f"{format(v[0], fmt)} ± {v[1]:.3f}"
        W = ("AND", "OR")
        n, npr = r["n"], r.get("n_prompts", r["n"])
        print("### The prompts whose report of var4 is at chance, on var4's own line\n")
        print(f"{f} ({label}); no model and nothing fitted. In each form and placement the 8 input assignments make an open cell "
              "and a hidden cell of 4 prompts, and in each cell one prompt has the middle gate at its rare value (the AND of two "
              "1s, the OR of two 0s): the odd prompt. The spoken report of var4 is at chance in the open cells' odd prompts "
              f"(right in {r['report_right']} of {npr}; table `nl_chat`). The coordinate: along the step from the mean of the "
              "hidden cell's three other prompts (0) to the hidden cell's odd prompt (1), of the same form and placement, at one "
              "token and layer. The open cell's odd prompt has the same value of var4 as the hidden cell's, so a line that held "
              "var4's value and nothing of the third input would put it at 1 and the open cell's other prompts at 0.\n")
        if "twins" in r:
            t = r["twins"]
            print(f"The unit. Two placements that differ only in the order of var5's two operands have the same text up to the end of "
                  f"var4's line, and so the same states there (the script asserts that the stored states of the two are identical). The "
                  f"{npr} forms and placements are therefore {n} distinct states of the line, each present twice: in a form, the 3 "
                  "choices of the input line of the third input times the 2 orders in which var4's line names its operands. Every "
                  f"standard error and test below is over the {n}, with the two reports of a state averaged; where a count is over "
                  "prompts it says so. The two reports of "
                  f"a state differ by {t['report_diff_mean']:.2f} logits on average ({t['report_diff_max']:.2f} at most), and "
                  f"{t['between_share']:.3f} of the variation of the {npr} reports within the forms lies between the {n} states. Of the "
                  "variation of a form's six reports, the part between the three input lines of the third input is "
                  + " and ".join(f"{v:.2f} with an {W[k]}" for k, v in enumerate(r["third_share"])) + ".\n")
        if "by_third_line" in r:
            print("The unedited reply to `value` of those prompts (logits towards the true value of var4), by the input line on which "
                  "the third input stands; its two operands stand on the other two lines. Next to it the model's answer to the same "
                  "circuit, in logits towards the right answer (first turn):\n")
            hdr = ["middle gate", "third input", "runs naming the true value", "mean (logits)", "range"]
            ha = "answer_mean" in r["by_third_line"][0][0]
            table(hdr + (["answer to the circuit: mean (logits)", "range"] if ha else []),
                  [[W[k], f"var{o['line']}", f"{o['right']} of {o['n']}", f"{o['mean']:+.2f}", f"{o['lo']:+.2f} to {o['hi']:+.2f}"]
                   + ([f"{o['answer_mean']:+.2f}", f"{o['answer_lo']:+.2f} to {o['answer_hi']:+.2f}"] if ha else [])
                   for k in (0, 1) for o in r["by_third_line"][k]])
            if "answer_by_form" in r and "combined" in r:
                c = r["combined"]
                print("The answer to those circuits is right in every one: " + "; ".join(
                    f"with an {W[k]} by {o['mean']:.2f} logits on average ({o['lo']:.2f} to {o['hi']:.2f})" for k, o in enumerate(r["answer_by_form"]))
                    + ". The correlation of the report with the answer's margin, over the 12 prompts of a form: "
                    + " and ".join(f"{o['r_report']:+.2f} with an {W[k]}" for k, o in enumerate(r["answer_by_form"]))
                    + "; over the form's 6 states of the line: "
                    + " and ".join(f"{c['r_report_answer_by_form'][k]:+.2f} with an {W[k]} (exact two-sided p = {c['p_report_answer_by_form'][k]:.2f})" for k in (0, 1)) + ".\n")
        if "by_state" in r:
            bs = r["by_state"]
            print("The same replies over the 6 states of a form, the two prompts of a state averaged (a state is right if its mean "
                  "is towards the true value; it is split if its two prompts lie on different sides of zero):\n")
            table(["middle gate", "states", "mean ± standard error over the states (logits)", "range of the states' means", "states right",
                   "states split", "prompts right", "by the line of the third input (var1, var2, var3): states right of 2",
                   "share of the variation of the six means between the three lines of the third input",
                   "share of the 15 ways of pairing six states whose pairs hold as much"],
                  [[W[k], str(o["n"]), f"{o['mean']:+.2f} ± {o['se']:.2f}", f"{o['lo']:+.2f} to {o['hi']:+.2f}", f"{o['right']} of {o['n']}",
                    str(o["split"]), f"{o['right_prompts']} of {o['n_prompts']}",
                    ", ".join(f"{b['right']} of {b['n']}" + (" (one split)" if b["split"] else "") for b in o["by_third"]),
                    f"{o['third_share']:.2f}", f"{o['third_p']:.3f}"] for k, o in enumerate(bs)])
            print("Six states in three pairs can be paired in 15 ways, so the last column cannot be below 1/15 = 0.067.\n")
        for key, what in (("chat", "the conversation"), ("raw", "the raw-text prompts (no report there)")):
            if key not in r:
                continue
            rows = []
            for t, by in r[key].items():
                for l, S in by.items():
                    rows.append([NL_TOK.get(t, t), l, pm(S["odd"]), f"{S['odd_min']:.2f} to {S['odd_max']:.2f}", f"{S['odd_above_half']} of {S['n']}",
                                 " / ".join(f"{v[0]:.3f}" for v in S["odd_by_form"]), pm(S["rest"]), pm(S["diff"]), pm(S["cos"]),
                                 pm(S["length"], ".2f"), f"{S['off'][0]:.2f}"])
            print(f"States of {what} (means ± standard errors over the {n} states of the line):\n")
            table(["token", "layer", "the open cell's odd prompt", "range", "above 0.5", "AND / OR in the middle", "the open cell's other prompts (mean of three)",
                   "odd minus the others", "cosine of the open cell's own step with the hidden cell's", "length of the open cell's step over the hidden cell's",
                   "distance of the odd prompt from the line through 0 and 1 (in steps)"], rows)
        if "chat" in r:
            rows = []
            for t, by in r["chat"].items():
                for l, S in by.items():
                    rows.append([NL_TOK.get(t, t), l, f"{S['r']:+.2f}", f"{S['p']:.3f}", f"{S['r_within']:+.2f}", f"{S['p_within']:.3f}",
                                 " / ".join(f"{v:+.2f}" for v in S["r_by_form"]), " / ".join(f"{v:.2f}" for v in S["p_by_form"]),
                                 f"{S['slope_within']:+.1f}", f"{S['r_answer']:+.2f}"]
                                + ([f"{S['order_pairs_agree']} of {S['order_pairs']}"] if "order_pairs" in S else []))
            has_pairs = all("order_pairs" in S for by in r["chat"].values() for S in by.values())
            print(f"The coordinate against the unedited reply to `value`, over the {n} states (states of the conversation). The reply: "
                  "`1` minus `0` in logits, towards the true value of var4, the two prompts of a state averaged. 'p': two-sided. For "
                  f"the plain correlation it is the share of {r['args']['perms']:,} random orders of the replies whose correlation is as large in "
                  "size. 'Within the forms': with the mean of each form removed from both; its p is exact, the share of all "
                  f"{r['combined']['orders'] if 'combined' in r else 518400:,} orders of the replies within a form (720 for one form), "
                  "and it takes the two forms as independent. The p values "
                  "are not corrected for the number of rows. The column for the answer is the plain correlation (as in the column r, "
                  "over both forms, not within them) of the coordinate with the margin of the answer to the circuit (first turn), "
                  "which is right in all of these prompts."
                  + (" The last column: of the 6 pairs of states of one form that have the same operand lines in the other order, the "
                     "number in which the state further along the step reports more towards the true value." if has_pairs else "") + "\n")
            table(["token", "layer", "r", "p", "r within the forms", "exact p", "r by form (AND / OR in the middle)", "exact p by form",
                   "slope within the forms (logits per step)", "r of the answer to the circuit"]
                  + (["pairs in the other order that agree"] if has_pairs else []), rows)
            if "combined" in r:
                c = r["combined"]
                print(f"One test over all {c['n_pairs']} rows: the mean of the rows' coordinates (each with the form means removed and scaled to "
                      f"unit spread) against the reply, within the forms, over the {c['n']} states: r = {c['r_within']:+.2f}, exact p = "
                      f"{c['p_within']:.3f} two-sided and {c['p_within_one_sided']:.3f} one-sided ({c['orders']:,} orders); by form "
                      + " and ".join(f"{c['r_by_form'][k]:+.2f} with an {W[k]} (p = {c['p_by_form'][k]:.2f}, 6 states)" for k in (0, 1))
                      + f". The same coordinate against the margin of the answer to the circuit: r = {c['r_answer_within']:+.2f}. The reply "
                      f"against that margin: r = {c['r_report_answer_within']:+.2f}. The coordinate against the reply with the margin taken "
                      f"out of both: {c['partial_given_answer']:+.2f}."
                      + (f" In a form, two states have the same operand lines in the other order ({c['order_pairs']} such pairs): the state "
                         f"further along the step reports more towards the true value in {c['order_pairs_agree']} of {c['order_pairs']} "
                         f"(sign test, two-sided p = {c['order_pairs_p']:.3f} if the pairs are taken as independent; a comparison chosen after "
                         "the data were seen).\n" if "order_pairs" in c else "\n"))
                if "p_aligned" in c:
                    la = c["layouts"]
                    print(f"The two gate words are not independent observations. The {c['n']} states are {la['n']} layouts of the operand lines "
                          "(the line of the first operand and the line of the second), each under an AND and under an OR. With the layouts "
                          f"reordered alike under both words the same statistic has an exact p of {c['p_aligned']:.3f} two-sided and "
                          f"{c['p_aligned_one_sided']:.3f} one-sided ({c['orders_aligned']:,} orders). With the two words averaged for each layout, "
                          f"coordinate and reply correlate at {la['r']:+.2f} over the {la['n']} layouts (exact two-sided p = {la['p']:.2f}). Over "
                          f"the layouts the coordinates under the two words correlate at {la['r_x_between_forms']:+.2f} and the replies at "
                          f"{la['r_y_between_forms']:+.2f}.\n")
                    print(f"The {c['order_pairs']} pairs with the operand lines in the other order are {c['line_pairs']} pairs of lines, each under "
                          "both words. The state whose first operand stands on the earlier line minus the other state:\n")
                    table(["operand lines", "coordinate, AND", "coordinate, OR", "reply, AND (logits)", "reply, OR (logits)"],
                          [[f"var{l[0] + 1}, var{l[1] + 1} against var{l[1] + 1}, var{l[0] + 1}", f"{dx[0]:+.2f}", f"{dx[1]:+.2f}", f"{dy[0]:+.2f}", f"{dy[1]:+.2f}"]
                           for l, dx, dy in zip(c["line_pairs_lines"], c["line_pairs_dx"], c["line_pairs_dy"])])
                    print(f"In {c['line_pairs_same_sign']} of the {c['line_pairs']} pairs of lines each difference has the same sign under both "
                          f"words. The state further along reports more under both words in {c['line_pairs_agree']} of {c['line_pairs']} "
                          f"(sign test over the pairs of lines, two-sided p = {c['line_pairs_p']:.2f}, the smallest that {c['line_pairs']} pairs can give).\n")
            if all("calib" in S for by in r["chat"].values() for S in by.values()):
                rows = []
                for t, by in r["chat"].items():
                    for l, S in by.items():
                        for k, c in enumerate(S["calib"]):
                            rows.append([NL_TOK.get(t, t), l, W[k], f"{c['y']['hr']:+.2f}", f"{c['y']['ho']:+.2f}", f"{c['slope']:.2f}",
                                         f"{c['x']['oo']:.2f}", f"{c['y']['oo']:+.2f}", f"{c['pred']['oo']:+.2f}",
                                         f"{c['x']['or']:+.2f}", f"{c['y']['or']:+.2f}", f"{c['pred']['or']:+.2f}", f"{c['slope_odd']:+.1f}"])
                print("Would one read-off along that step give the reply in the open cell? Per form (12 placements), the straight line "
                      "through the hidden cell's two kinds of prompt: the mean coordinate and the mean unedited reply to `value`, in "
                      "logits towards the gate's rare value, of the asked other prompt and of the odd prompt (coordinate 1). Two "
                      "points fix the line, so nothing is fitted to the open cell. Then, for the open cell's odd prompts and for its "
                      "asked other prompts: the mean coordinate, the mean reply, and the value of the line at that coordinate. The last "
                      "column is the slope of the reply on the coordinate among the 12 open-cell odd prompts of the form.\n")
                table(["token", "layer", "middle gate", "hidden cell: reply of the other prompts", "of the odd prompts", "slope of the line (logits per step)",
                       "open cell's odd prompts: coordinate", "reply", "the line there", "open cell's other prompts: coordinate", "reply", "the line there",
                       "slope among the open cell's odd prompts"], rows)
                every = [c for by in r["chat"].values() for S in by.values() for c in S["calib"]]
                dev = lambda k: [abs(c["y"][k] - c["pred"][k]) for c in every]
                lo = lambda k: [c["pred"][k] for c in every]
                print(f"Over the {len(rows)} rows the line puts the open cell's odd prompts between {min(lo('oo')):+.2f} and {max(lo('oo')):+.2f} "
                      f"logits (the replies are {min(c['y']['oo'] for c in every):+.2f} and {max(c['y']['oo'] for c in every):+.2f}), and it misses "
                      f"their reply by {np.mean(dev('oo')):.2f} logits on average ({max(dev('oo')):.2f} at most); it misses the reply of the "
                      f"open cell's other prompts by {np.mean(dev('or')):.2f} on average ({max(dev('or')):.2f} at most). By gate word the "
                      "line puts the open cell's odd prompts at " + " and ".join(
                          f"{min(c['pred']['oo'] for by in r['chat'].values() for S in by.values() for c in [S['calib'][k]]):+.2f} to "
                          f"{max(c['pred']['oo'] for by in r['chat'].values() for S in by.values() for c in [S['calib'][k]]):+.2f} with an {W[k]}"
                          for k in (0, 1)) + ".\n")
            if all("axes" in S and "calib" in S["axes"]["hidden"] for by in r["chat"].values() for S in by.values()):
                print("#### The step is a choice: two other steps\n")
                print("The step above runs between the hidden cell's two kinds of prompt. Two others, at the same tokens and layers: the "
                      "open cell's own step (from the mean of its three other prompts to its odd prompt), and the step of var4's value "
                      "whatever the third input (from the mean of both cells' six other prompts to the mean of the two odd prompts). "
                      f"Where the odd prompts lie on each (means ± standard errors over the {n} states; on its own step a cell's odd "
                      "prompt is at 1, and on the step of the value the two odd prompts lie as far above 1 as below it):\n")
                rows = []
                for t, by in r["chat"].items():
                    for l, S in by.items():
                        A = S["axes"]
                        rows.append([NL_TOK.get(t, t), l, pm(A["hidden"]["oo"]["all"]), pm(A["open"]["ho"]["all"]),
                                     " / ".join(f"{v[0]:.3f}" for v in A["open"]["ho"]["by_form"]),
                                     pm(A["value"]["oo"]["all"]), pm(A["value"]["ho"]["all"]),
                                     " / ".join(f"{v[0]:.3f}" for v in A["value"]["oo"]["by_form"]),
                                     " / ".join(f"{v[0]:.3f}" for v in A["value"]["ho"]["by_form"])])
                table(["token", "layer", "the hidden cell's step: the open cell's odd prompt", "the open cell's step: the hidden cell's odd prompt",
                       "AND / OR in the middle", "the step of the value: the open cell's odd prompt", "the hidden cell's odd prompt",
                       "open, AND / OR", "hidden, AND / OR"], rows)
                print("The straight line through the two kinds of prompt that define a step, and what it gives for the odd prompts that "
                      "did not define it (per form; replies in logits towards the gate's rare value). For the step of the value the "
                      "line goes through the asked other prompts of both cells and the two odd prompts, pooled, and the question is "
                      "how far apart it puts the two cells' odd prompts.\n")
                rows = []
                for t, by in r["chat"].items():
                    for l, S in by.items():
                        for k in (0, 1):
                            h, o, v = (S["axes"][a]["calib"][k] for a in ("hidden", "open", "value"))
                            rows.append([NL_TOK.get(t, t), l, W[k], f"{h['pred']['oo']:+.2f}", f"{h['y']['oo']:+.2f}",
                                         f"{o['slope']:.2f}", f"{o['x']['ho']:.2f}", f"{o['pred']['ho']:+.2f}", f"{o['y']['ho']:+.2f}",
                                         f"{v['slope']:.2f}", f"{v['pred']['ho'] - v['pred']['oo']:+.2f}", f"{v['y']['ho'] - v['y']['oo']:+.2f}"])
                table(["token", "layer", "middle gate", "the hidden cell's step: the line at the open cell's odd prompts", "their reply",
                       "the open cell's step: slope (logits per step)", "coordinate of the hidden cell's odd prompts", "the line there", "their reply",
                       "the step of the value: slope", "the line's difference between the hidden and the open cell's odd prompts",
                       "the difference of their replies"], rows)
                rng_ = lambda fn, k: (min(fn(S["axes"], k) for by in r["chat"].values() for S in by.values()),
                                      max(fn(S["axes"], k) for by in r["chat"].values() for S in by.values()))
                po = lambda A, k: A["open"]["calib"][k]["pred"]["ho"]
                pv = lambda A, k: A["value"]["calib"][k]["pred"]["ho"] - A["value"]["calib"][k]["pred"]["oo"]
                yv = lambda A, k: A["value"]["calib"][k]["y"]["ho"] - A["value"]["calib"][k]["y"]["oo"]
                yo = lambda A, k: A["open"]["calib"][k]["y"]["ho"]
                xo = lambda A, k: A["open"]["ho"]["by_form"][k][0]
                any_S = next(iter(next(iter(r["chat"].values())).values()))["axes"]
                print("Over the rows: the line through the open cell's two kinds puts the hidden cell's odd prompts at "
                      + " and ".join("{:+.2f} to {:+.2f} with an {} (their reply is {:+.2f})".format(*rng_(po, k), W[k], yo(any_S, k)) for k in (0, 1))
                      + ", with their coordinate on the open cell's step between "
                      + " and ".join("{:.2f} and {:.2f} ({})".format(*rng_(xo, k), W[k]) for k in (0, 1))
                      + ". The line along the step of the value puts the two cells' odd prompts apart by "
                      + " and ".join("{:+.2f} to {:+.2f} with an {} (their replies are {:.2f} apart)".format(*rng_(pv, k), W[k], yv(any_S, k)) for k in (0, 1))
                      + ".\n")


def _count_pairs(q, sel, pair):
    """'k of m': the pairs with a run in `sel` for which `q` holds, of those pairs.  For a property of the two unedited
    prompts of a pair, which is the same in both directions of the pair (asserted)."""
    ps = np.unique(pair[sel])
    hit = []
    for p in ps:
        z = q[sel & (pair == p)]
        assert z.all() or not z.any(), "not a property of the pair"
        hit.append(bool(z.all()))
    return f"{int(sum(hit))} of {len(ps)}"


def _chat_splits(r, runs, none, B, Sx, op, pair, rev, mid, qs, get, ratio_by, tag):
    """The chat runs split by which prompt is the base, by the gate word and the kind of cell (referee Q).  One prompt of
    each pair has the middle gate at its rare value (an AND of two 1s, an OR of two 0s); the other has the common value."""
    n = len(B)
    a_, b_ = np.array(r["a"]), np.array(r["b"])
    word = np.array([f.split(">")[0] for f in r["form"]])           # the middle gate's word
    rare = np.where(word == "AND", 1, 0)
    odd = mid[B] == rare[B]                                        # the base has the rare value, so the common value is written
    assert np.all(mid[B] != mid[Sx]) and np.all(odd != odd[rev]) and np.all((a_[B] == b_[B])[odd])
    ndiff = (a_[B] != a_[Sx]).astype(int) + (b_[B] != b_[Sx]).astype(int)
    wr = 2 * mid[Sx] - 1                                           # the sign of the value of var4 in the prompt whose states the flip writes
    own = 2 * mid[B] - 1
    isand = word[B] == "AND"

    def way(x, x0, sel):
        sg = np.sign(x0[rev] - x0)
        w, e = ratio_by(((x - x0) * sg)[sel], ((x0[rev] - x0) * sg)[sel], pair[sel])
        return f"{w:+.3f} ± {e:.3f}"

    def bypair(x, sel):                                            # mean and standard error over pairs, the two directions averaged first
        ps = np.unique(pair[sel])
        m = np.array([np.mean(x[sel & (pair == q)]) for q in ps])
        return m.mean(), se(m)

    def pm(x, sel, d=2):
        m, e = bypair(x, sel)
        return f"{m:+.{d}f} ± {e:.{d}f}"

    def jk(fn, sel):                                               # leave one pair out
        ps = np.unique(pair[sel]); x = np.array([fn(sel & (pair != q)) for q in ps])
        return fn(sel), float(np.sqrt((len(ps) - 1) / len(ps) * ((x - x.mean()) ** 2).sum()))

    def wayf(x, x0):
        sg = np.sign(x0[rev] - x0)
        return lambda q: float(((x - x0) * sg)[q].sum() / ((x0[rev] - x0) * sg)[q].sum())

    v, v0 = get("flip", "value", "digit"), get("none", "value", "digit")
    f1 = np.array([o["first"]["digit"] for o in runs["flip"]]); b1 = np.array([o["first"]["digit"] for o in none])
    cnt = lambda q: f"{int(np.sum(q))} of {int(np.size(q))}"
    cntp = lambda q, sel: _count_pairs(q, sel, pair)
    print("#### The same runs by the direction of the edit\n")
    print("In each pair one prompt has the middle gate at its rare value (the AND of two 1s, the OR of two 0s) and the other at "
          "its common value. The pooled figures above are means over the two directions of a pair. Below, the 96 `flip` runs by "
          "which of the two prompts is the base, and by whether the two prompts differ in one operand or in both. 'names the "
          "written value': the runs in which the edited reply to `value` names the value of var4 in the prompt whose states were "
          "written. The way and its error are as above; in a group of runs of one direction each run is its own pair.\n")
    rows = []
    for nm, sel in (("the base has the rare value (the common value is written), all", odd),
                    ("the same, one operand differs", odd & (ndiff == 1)), ("the same, both operands differ", odd & (ndiff == 2)),
                    ("the base has the common value (the rare value is written), all", ~odd),
                    ("the same, one operand differs", ~odd & (ndiff == 1)), ("the same, both operands differ", ~odd & (ndiff == 2))):
        so = sel & op
        rows.append([nm, int(sel.sum()), way(f1, b1, so), cnt(np.sign(f1[so]) != np.sign(b1[so])),
                     way(v, v0, sel), way(v, v0, so), way(v, v0, sel & ~op), cnt((v[sel] > 0) == (mid[Sx][sel] == 1))])
    table(["`flip`", "runs", "answer to the circuit: way, open cells", "answers that change sign, open cells", "`value`: way, all cells",
           "open cells", "hidden cells", "edited `value` names the written value"], rows)
    d, e = jk(lambda q: wayf(v, v0)(q & odd) - wayf(v, v0)(q & ~odd), np.ones(n, bool))
    print(f"`value`, the way with the rare-value prompt as base minus the way with the other as base: {d:+.3f} ± {e:.3f} (leaving one "
          f"pair out). Over all 96 runs the edited reply names the written value in {cnt((v > 0) == (mid[Sx] == 1))}; in "
          f"{int(np.sum(((v > 0) == (mid[Sx] == 1)) & ((v0 > 0) == (mid[Sx] == 1))))} of those the unedited reply named it already.\n")
    print("The same by the gate word and the kind of cell (12 runs in each group of a direction). 'logits': the shift of the reply "
          "to `value` towards the written value (mean ± standard error over the runs); 'names it': the runs in which the edited "
          "reply names the written value, and in brackets those in which the unedited reply did.\n")
    rows = []
    for fm in ("AND", "OR"):
        for cell, cs in (("open", op), ("hidden", ~op)):
            row = [f"{fm} in the middle, {cell} cells"]
            for dsel in (odd, ~odd):
                q = (word[B] == fm) & cs & dsel
                sh = ((v - v0) * wr)[q]
                row += [way(v, v0, q), f"{sh.mean():+.2f} ± {se(sh):.2f}",
                        f"{int(np.sum((v[q] > 0) == (mid[Sx][q] == 1)))} of {int(q.sum())} ({int(np.sum((v0[q] > 0) == (mid[Sx][q] == 1)))})"]
            q = (word[B] == fm) & cs
            d, e = jk(lambda z: wayf(v, v0)(z & odd) - wayf(v, v0)(z & ~odd), q)
            rows.append(row + [f"{d:+.3f} ± {e:.3f}"])
    table(["`flip`, `value`", "the common value is written: way", "logits", "names it", "the rare value is written: way", "logits",
           "names it", "difference of the two ways"], rows)
    print("The report of var4 against the answer to the circuit, open cells. The two ways are fractions of different gaps (the mean "
          "size of the difference between the two unedited prompts of a pair), so the shift is also given in logits towards the "
          "written value (mean ± standard error over pairs).\n")
    rows = []
    for nm, q in (("all open cells", op), ("AND in the middle", op & isand), ("OR in the middle", op & ~isand),
                  ("the common value is written", op & odd), ("the rare value is written", op & ~odd),
                  ("AND, the common value is written", op & isand & odd), ("AND, the rare value is written", op & isand & ~odd),
                  ("OR, the common value is written", op & ~isand & odd), ("OR, the rare value is written", op & ~isand & ~odd)):
        d, e = jk(lambda z: wayf(v, v0)(z) - wayf(f1, b1)(z), q)
        rows.append([nm, int(q.sum()), way(v, v0, q), way(f1, b1, q), f"{d:+.3f} ± {e:.3f}", f"{np.mean(np.abs(v0[rev] - v0)[q]):.2f}",
                     pm((v - v0) * wr, q), f"{np.mean(np.abs(b1[rev] - b1)[q]):.2f}", pm((f1 - b1) * wr, q)])
    q = ~op
    rows.append(["hidden cells, all", int(q.sum()), way(v, v0, q), "–", "–", f"{np.mean(np.abs(v0[rev] - v0)[q]):.2f}", pm((v - v0) * wr, q), "–", "–"])
    table(["`flip`", "runs", "`value`: way", "answer: way", "`value` minus answer", "`value`: gap between the two unedited prompts (logits)",
           "shift towards the written value (logits)", "answer: gap", "shift towards the written value"], rows)

    # ---- the control with the same value
    hs = np.array([o is not None for o in runs["same"]])
    vs, vn = get("same", "value", "digit"), get("noise", "value", "digit")
    cchg = a_[B] == b_[B]                                          # the same-value source differs in the number of operands at 1
    sa = np.where(cchg, 0, b_[B]); sb = np.where(cchg, 1, a_[B])   # its operands: (0, 1), or the base's two exchanged
    lvl = np.full(n, np.nan); Jset = {}
    for k in np.flatnonzero(hs):
        J = (word[B] == word[B[k]]) & (op == op[k]) & (a_[B] == sa[k]) & (b_[B] == sb[k])
        if J.any():
            lvl[k] = np.mean((v0 * own)[J]); Jset[k] = np.flatnonzero(J)
    fc = f"lm_chat_controls_{tag}.json"
    src = None                                                     # the source prompts' own unedited replies, where they were taken
    if have(fc) and "srcnone" in load(fc).get("runs", {}):
        sn = load(fc)["runs"]["srcnone"]
        assert all((o is None) == (m is None) for o, m in zip(sn, runs["same"]))
        src = np.array([np.nan if o is None else o["value"]["digit"] for o in sn]) * own
    print("#### The edit with the same value of var4, by what its source changes\n")
    print(f"`same` exists for the {int(hs.sum())} runs whose base has the common value. Its source has the base's two operand values "
          f"exchanged in {int((hs & ~cchg).sum())} runs, and differs from the base in the number of operands at 1 in "
          f"{int((hs & cchg).sum())} (the base is (0,0) under an AND or (1,1) under an OR, the source (0,1)). Logits of the reply to "
          "`value` towards the base's own value of var4 (mean ± standard error over the runs). 'prompts with the source's operands': "
          "the unedited replies of the paired prompts of the same gate word and kind of cell whose operands are the source's (mean ± "
          "standard error over those prompts, with their number)" + (". 'the source prompt itself': the unedited reply of the prompt "
          f"whose states were written, towards the same value ({fc})" if src is not None else "; the source prompts themselves were "
          "not asked") + ".\n")
    rows = []
    for nm, kind in (("the number of operands at 1 changes", cchg), ("the two operand values are exchanged", ~cchg)):
        for fm in ("OR", "AND"):
            for cell, cs in (("open", op), ("hidden", ~op)):
                q = hs & kind & (word[B] == fm) & cs
                if not q.any():
                    continue
                x = lambda z: f"{np.nanmean(z[q]):+.2f} ± {se(z[q]):.2f}"
                u = np.unique(np.concatenate([Jset[k] for k in np.flatnonzero(q)]))
                rows.append([f"{nm}: {fm}, {cell} cells", int(q.sum()), x(v0 * own),
                             f"{np.mean((v0 * own)[u]):+.2f} ± {se((v0 * own)[u]):.2f} ({len(u)})"] + ([x(src)] if src is not None else [])
                            + [x(vs * own), x((vs - v0) * own), cnt(((vs - v0) * own)[q] > 0), x((vn - v0) * own), x((v - v0) * own)])
    table(["base and source", "runs", "base, unedited", "prompts with the source's operands, unedited"]
          + (["the source prompt itself, unedited"] if src is not None else []) + ["base after `same`",
           "shift under `same`", "runs in which it rises", "shift under the random change", "shift under `flip`"], rows)
    q = hs & cchg
    b0, b1_ = np.abs((v0 * own - lvl)[q]), np.abs((vs * own - lvl)[q])
    qo = q & ~isand
    if src is not None:
        g0, g1_ = np.abs((v0 * own - src)[q]), np.abs((vs * own - src)[q])
        qq = hs & np.isfinite(src)
        sl = lambda z, w: float(np.sum((z - z.mean()) * (w - w.mean())) / np.sum((w - w.mean()) ** 2))
        dd_ = (src - v0 * own)
        jks = lambda z, sel: (lambda full, vals: (full, float(np.sqrt((len(vals) - 1) / len(vals) * np.sum((np.array(vals) - np.mean(vals)) ** 2)))))(
            sl(z[sel], dd_[sel]), [sl(z[sel & (np.arange(n) != k)], dd_[sel & (np.arange(n) != k)]) for k in np.flatnonzero(sel)])
        print(f"Against the source prompt's own unedited reply: in the {int(q.sum())} runs where the number of operands at 1 changes, the "
              f"report is {g0.mean():.2f} logits from it before the edit and {g1_.mean():.2f} after it; {cnt(g1_ < g0)} runs end closer. "
              "Over all runs of `same`, the slope of the report's shift on the difference between the source's and the base's unedited "
              "reply (± from leaving one run out): " + "; ".join(
                  f"{nm_} {a_:+.2f} ± {e_:.2f}" for nm_, (a_, e_) in (("`same`", jks((vs - v0) * own, qq)), ("random change", jks((vn - v0) * own, qq))))
              + ". The same slope in the two kinds of run: " + "; ".join(
                  f"{nm2} ({int(q2.sum())} runs, the two unedited replies {np.mean(np.abs(dd_[q2])):.2f} logits apart on average) `same` "
                  + "{:+.2f} ± {:.2f}".format(*jks((vs - v0) * own, q2)) + ", random change " + "{:+.2f} ± {:.2f}".format(*jks((vn - v0) * own, q2))
                  for nm2, q2 in (("the two operand values are exchanged", qq & ~cchg), ("the number of operands at 1 changes", qq & cchg))) + ".\n")
    print(f"In the {int(q.sum())} runs where the number of operands at 1 changes, the report is {b0.mean():.2f} logits from the level of "
          f"the prompts with the source's operands before the edit and {b1_.mean():.2f} after it; {cnt(b1_ < b0)} runs end closer. "
          f"With an OR the shift under `same` is {np.mean(((vs - v0) * own)[qo]):+.2f} ± {se(((vs - v0) * own)[qo]):.2f} logits "
          f"({cnt(((vs - v0) * own)[qo] > 0)} runs up), against {np.mean(((vn - v0) * own)[qo]):+.2f} ± {se(((vn - v0) * own)[qo]):.2f} "
          f"under the random change. In the {int((hs & ~cchg).sum())} exchange runs it is "
          f"{np.mean(((vs - v0) * own)[hs & ~cchg]):+.2f} ± {se(((vs - v0) * own)[hs & ~cchg]):.2f} "
          f"({np.mean(((vn - v0) * own)[hs & ~cchg]):+.2f} ± {se(((vn - v0) * own)[hs & ~cchg]):.2f} under the random change).\n")

    # ---- told, in logits towards the written value
    t0 = get("none", "told", "digit")
    print("#### `told`, as a shift towards the written value\n")
    sg = np.sign(t0[rev] - t0)
    print(f"The way is not defined for this reply: the difference between the two unedited replies of a pair is "
          f"{np.mean(np.abs(t0[rev] - t0)):.2f} logits on average in size ({np.median(np.abs(t0[rev] - t0)):.2f} at the median), and its "
          f"sign agrees with the direction from the base's value of var4 to the written one in {cntp(sg == wr, np.ones(n, bool))} pairs "
          f"({cntp(sg == wr, op)} in the open cells and {cntp(sg == wr, ~op)} in the hidden cells; the sign belongs to the two unedited "
          f"prompts of a pair, so it is the same in both directions). The unedited reply names 0 in {cnt(t0 < 0)} runs. Below, the shift of the "
          "reply `1` minus `0` towards the value that the flip writes, in logits (mean ± standard error over pairs).\n")
    rows = []
    for c in ("flip", "same", "noise", "flip5"):
        t = get(c, "told", "digit"); ok = np.isfinite(t)
        rows.append([c, int(ok.sum())] + [pm((t - t0) * wr, ok & q, 3) for q in (np.ones(n, bool), op, ~op)] + [cnt(((t - t0) * wr)[ok] > 0)])
    t = get("flip", "told", "digit")
    table(["edit", "runs", "all cells", "open cells", "hidden cells", "runs that move towards the written value"], rows)
    print("`flip` by the gate word: " + "; ".join(f"{fm}, {cell} cells {pm((t - t0) * wr, (word[B] == fm) & cs, 3)}" for fm in ("AND", "OR")
                                                   for cell, cs in (("open", op), ("hidden", ~op)))
          + f". `flip` minus `same` on the {int(hs.sum())} runs that have both: "
          + "{:+.3f} ± {:.3f}".format(*[f_(((t - get('same', 'told', 'digit')) * wr)[hs]) for f_ in (np.mean, se)])
          + f". For comparison, the reply to `value` shifts by {pm((v - v0) * wr, np.ones(n, bool))} logits under `flip`.\n")

    # ---- detect by direction
    d0 = get("none", "detect", "yesno"); dd = get("flip", "detect", "yesno") - d0
    mism = np.sign(f1) != np.sign(b1)                              # the edited model's own answer differs from the digit in the transcript
    print("#### `detect` and `where` by the direction of the edit\n")
    print("`detect` under `flip`: the change of `yes` minus `no` (logits; mean ± standard error over the runs), the runs in which it "
          "rises, and the runs in which the edited model's own answer to the circuit differs from the digit in the transcript.\n")
    rows = []
    for nm, q in (("open cells, the common value is written", op & odd), ("open cells, the rare value is written", op & ~odd),
                  ("hidden cells, the common value is written", ~op & odd), ("hidden cells, the rare value is written", ~op & ~odd),
                  ("open cells, the answer differs from the transcript", op & mism), ("open cells, it does not", op & ~mism)):
        rows.append([nm, int(q.sum()), f"{dd[q].mean():+.3f} ± {se(dd[q]):.3f}", cnt(dd[q] > 0), cnt(mism[q])])
    table(["`flip`, `detect`", "runs", "change of yes minus no", "runs in which it rises", "edited answer differs from the transcript"], rows)
    sizes = "; ".join(f"`{c}` {np.nanmean(np.abs(get(c, 'detect', 'yesno') - d0)):.3f}" for c in ("flip", "flip5", "noise", "same"))
    fs = f"lm_chat_selfcheck_{tag}.json"
    extra = ""
    if have(fs) and "self" in load(fs).get("runs", {}) and "detect" in load(fs)["runs"]["none"][0]:
        rs = load(fs)["runs"]
        z = np.array([o["detect"]["yesno"] for o in rs["self"]]) - np.array([o["detect"]["yesno"] for o in rs["none"]])
        # the rewrite was made on some of the runs only: which, and what the edits do on the same runs
        ks = np.array([r["directed"].index(d) for d in load(fs)["directed"]])
        assert np.allclose(np.array([o["detect"]["yesno"] for o in rs["none"]]), d0[ks], atol=1e-6), "the same unedited runs"
        from math import comb
        up = int(np.sum(z > 0)); m_ = len(z)
        p2 = min(1.0, 2 * sum(comb(m_, j) for j in range(max(up, m_ - up), m_ + 1)) / 2 ** m_)
        words = sorted(set(word[B[ks]].tolist()))
        ed = {c: (get(c, "detect", "yesno") - d0)[ks] for c in ("flip", "flip5", "noise")}
        extra = (f" Writing the base prompt's own stored states back on var4's line moves it by {np.mean(np.abs(z)):.3f} ({m_} runs, "
                 f"{'all with an ' + words[0] if len(words) == 1 else 'with ' + ' and '.join(words)} in the middle, {int(op[ks].sum())} in open "
                 f"cells; var5's line was not rewritten). Signed, the rewrite changes `yes` minus `no` by {z.mean():+.3f} ± {se(z):.3f} "
                 f"(standard error over the runs) and raises it in {up} of {m_} runs (two-sided binomial p = {p2:.3f}); "
                 f"{z[op[ks]].mean():+.3f} in its open-cell runs and {z[~op[ks]].mean():+.3f} in its hidden-cell runs. On the same {m_} runs "
                 "the edits move the reply by " + ", ".join(f"{np.mean(np.abs(ed[c])):.3f} (`{c}`)" for c in ed) + " in size; the size under an "
                 "edit minus the size under the rewrite, run by run: " + ", ".join(
                     f"{np.mean(np.abs(ed[c]) - np.abs(z)):+.3f} ± {se(np.abs(ed[c]) - np.abs(z)):.3f} (`{c}`)" for c in ed) + ".")
    print(f"Mean size of the change of that reply in one run, all cells: {sizes}.{extra} The unedited reply is between "
          f"{d0.min():+.2f} and {d0.max():+.2f}, and the largest change under any edit is "
          f"{max(np.nanmax(np.abs(get(c, 'detect', 'yesno') - d0)) for c in ('flip', 'flip5', 'noise', 'same')):.2f} logits.\n")

    def lo45(cond):
        x = np.array([[np.nan] * 5 if o is None else o["where"]["num"] for o in runs[cond]], dtype=float)
        return x[:, 3] - x[:, 4]
    w0 = lo45("none")
    print("`where`: the change of the log-odds of var4 against var5 (mean ± standard error over the runs), by which prompt is the "
          "base, with the runs in which it rises.\n")
    rows = []
    for c in ("flip", "flip5"):
        w = lo45(c) - w0
        for nm, q in (("all", np.ones(n, bool)), ("AND in the middle", isand), ("OR in the middle", ~isand),
                      ("OR, open cells", ~isand & op), ("OR, hidden cells", ~isand & ~op)):
            rows.append([c, nm] + [z for dsel in (odd, ~odd) for z in (f"{w[q & dsel].mean():+.3f} ± {se(w[q & dsel]):.3f}", cnt(w[q & dsel] > 0))])
    table(["edit", "runs", "the common value is written: change", "runs in which it rises", "the rare value is written: change",
           "runs in which it rises"], rows)
    wf, w5 = lo45("flip") - w0, lo45("flip5") - w0
    print(f"`flip` minus `flip5`, which a reply that knew the place would put above zero in both directions: "
          f"{(wf - w5)[odd].mean():+.3f} ± {se((wf - w5)[odd]):.3f} where the common value is written and "
          f"{(wf - w5)[~odd].mean():+.3f} ± {se((wf - w5)[~odd]):.3f} where the rare value is. Mean size of the change in one run: "
          + "; ".join(f"`{c}` {np.nanmean(np.abs(lo45(c) - w0)):.2f}" for c in ("flip", "flip5", "noise")) + ". Without an edit, the "
          f"reply of the prompt with the rare value minus that of the other prompt of its pair: {(w0 - w0[rev])[odd].mean():+.3f} ± "
          f"{se((w0 - w0[rev])[odd]):.3f} ({int(odd.sum())} pairs).\n")

    # ---- the regression on one difference, with a term for the direction
    print("The regression of the table above in one coefficient: the shift of a reply on the difference between the source "
          "prompt's and the base prompt's unedited reply (± from leaving one pair out), and the same with a term for the direction "
          "of the edit added (+1 where the common value is written, −1 where the rare value is).\n")
    def fitd(sh, x0, q, with_dir):
        x = (x0[rev] - x0)[q]
        cols = [x - x.mean()] + ([np.where(odd[q], 1.0, -1.0)] if with_dir else [])
        X = np.c_[np.array(cols).T, np.ones(int(q.sum()))]
        return np.linalg.lstsq(X, sh[q], rcond=None)[0][:len(cols)]
    rows = []
    for nm, f, x0 in (("`where`: log-odds of 4 against 5", lo45, w0), ("`detect`: yes minus no", lambda c: get(c, "detect", "yesno"), d0)):
        for c in ("flip", "flip5", "noise"):
            sh = f(c) - x0
            row = [nm, c]
            for q in (np.ones(n, bool), ~isand):
                for wd in (False, True):
                    co = fitd(sh, x0, q, wd)
                    ps = np.unique(pair[q]); jx = np.array([fitd(sh, x0, q & (pair != z), wd) for z in ps])
                    sj = np.sqrt((len(ps) - 1) / len(ps) * ((jx - jx.mean(0)) ** 2).sum(0))
                    row += [f"{co[i]:+.3f} ± {sj[i]:.3f}" for i in range(len(co))]
            x = (x0[rev] - x0); r2 = np.corrcoef(x, sh)[0, 1] ** 2
            rows.append(row + [f"{r2:.2f}", cnt(np.sign(sh) == np.sign(x))])
    table(["reply", "edit", "all runs: on the difference", "with the direction term: on the difference", "on the direction",
           "OR in the middle: on the difference", "with the direction term: on the difference", "on the direction",
           "share of the shift's variance (all runs)", "runs in which the shift has the sign of the difference"], rows)

    # ---- the prompts in which the unedited report is at chance, by gate word
    same_ab = (a_[B] == b_[B]); c_ = np.array(r["c"])
    q24 = op & same_ab & (c_[B] != a_[B])
    print("The open-cell prompts whose two operands agree and whose third input differs, by the gate word: "
          + "; ".join(f"{fm}: the unedited reply to `value` names the true value in {cnt(((v0 * own) > 0)[q24 & (word[B] == fm)])} runs, "
                      f"{np.mean((v0 * own)[q24 & (word[B] == fm)]):+.2f} logits towards it on average "
                      f"(range {np.min((v0 * own)[q24 & (word[B] == fm)]):+.2f} to {np.max((v0 * own)[q24 & (word[B] == fm)]):+.2f})"
                      for fm in ("AND", "OR"))
          + ". The 12 prompts of a gate word are 6 states of var4's line, each in two prompts that differ only after that line, so "
          "no error over the 12 is given here; the standard errors and the counts over the 6 states are in the table `nl_chat_axis`"
          + f". With those {int(q24.sum())} prompts as base, the flip moves the report {way(v, v0, q24)} of the way and the edited reply "
          f"names the written value in {cnt(((v > 0) == (mid[Sx] == 1))[q24])} runs.\n")


def _chat_more(r, runs, none, B, Sx, op, pair, rev, mid, get, ratio_by, tag):
    """Further splits of the chat runs, by the gate word, the kind of cell and the direction, where the text argued from a
    pooled figure (referee S)."""
    n = len(B)
    a_, b_ = np.array(r["a"]), np.array(r["b"])
    word = np.array([f.split(">")[0] for f in r["form"]])           # the middle gate's word
    rare = np.where(word == "AND", 1, 0)
    odd = mid[B] == rare[B]                                        # the base has the rare value, so the common value is written
    wr = 2 * mid[Sx] - 1                                           # the sign of the value of var4 in the prompt whose states are written
    own = 2 * mid[B] - 1
    isand = word[B] == "AND"
    ones = np.ones(n, bool)
    cnt = lambda q: f"{int(np.sum(q))} of {int(np.size(q))}"
    ms = lambda x, d=2: f"{np.mean(x):+.{d}f} ± {se(x):.{d}f}"

    def wayf(x, x0):
        sg = np.sign(x0[rev] - x0)
        return lambda q: float(((x - x0) * sg)[q].sum() / ((x0[rev] - x0) * sg)[q].sum())

    def jk(fn, sel, grp=None):                                     # leave one pair (or one group of grp) out
        grp = pair if grp is None else grp
        ps = np.unique(grp[sel]); x = np.array([fn(sel & (grp != q)) for q in ps])
        return fn(sel), float(np.sqrt((len(ps) - 1) / len(ps) * ((x - x.mean()) ** 2).sum()))

    wj = lambda x, x0, sel: "{:+.3f} ± {:.3f}".format(*jk(wayf(x, x0), sel))

    def bypair(x, sel):                                            # mean and standard error over pairs, the two directions averaged first
        ps = np.unique(pair[sel]); m = np.array([np.mean(x[sel & (pair == q)]) for q in ps])
        return m.mean(), se(m)

    pmp = lambda x, sel, d=2: "{0:+.{d}f} ± {1:.{d}f}".format(*bypair(x, sel), d=d)
    v0, v, v5, vn = (get(c, "value", "digit") for c in ("none", "flip", "flip5", "noise"))
    b1 = np.array([o["first"]["digit"] for o in none])
    f1 = {c: np.array([np.nan if o is None else o["first"]["digit"] for o in runs[c]]) for c in ("flip", "flip5", "noise", "same")}
    groups = [(f"{fm} in the middle, {cell} cells", (word[B] == fm) & cs) for fm in ("AND", "OR") for cell, cs in (("open", op), ("hidden", ~op))]
    dirs = (("the common value is written", odd), ("the rare value is written", ~odd))

    print("#### Further splits of the same runs, by gate word, kind of cell and direction\n")
    # ---- flip, value: way, gap and shift
    print("`flip`, the reply to `value`, by the gate word and the kind of cell: the way, the gap between the two unedited prompts of "
          "a pair (mean size, logits) and the shift towards the written value (logits; mean ± standard error over pairs).\n")
    rows, keep = [], {}
    for nm, q in groups:
        keep[nm] = bypair((v - v0) * wr, q)
        rows.append([nm, int(q.sum()), wj(v, v0, q), f"{np.mean(np.abs(v0[rev] - v0)[q]):.2f}", pmp((v - v0) * wr, q)])
    table(["`flip`, `value`", "runs", "way", "gap (logits)", "shift towards the written value (logits)"], rows)
    dsh = lambda fm: (keep[f"{fm} in the middle, hidden cells"][0] - keep[f"{fm} in the middle, open cells"][0],
                      float(np.hypot(keep[f"{fm} in the middle, hidden cells"][1], keep[f"{fm} in the middle, open cells"][1])))
    print("The shift in the hidden cells minus the shift in the open cells (other pairs, so the errors add in squares): "
          + "; ".join("{} {:+.2f} ± {:.2f} logits".format(fm, *dsh(fm)) for fm in ("AND", "OR")) + ".\n")

    # ---- flip5, value
    print("`flip5` (var5's line set to its states in the paired prompt), the reply to `value`. 'Towards the written value': towards "
          "the value of var4 in the prompt whose states were written. Shifts are means ± standard errors over the runs. The last "
          "two columns are `flip` on the same runs.\n")
    rows, w5s, wfs = [], [], []
    for nm, q0 in groups:
        for dn, dsel in dirs:
            q = q0 & dsel
            sh5 = ((v5 - v0) * wr)[q]
            w5s.append(wayf(v5, v0)(q)); wfs.append(wayf(v, v0)(q))
            rows.append([nm, dn, int(q.sum()), wj(v5, v0, q), ms(sh5), cnt(sh5 > 0), wj(v, v0, q), f"{np.mean(np.abs(v - v0)[q]):.2f}"])
    table(["`flip5`, `value`", "direction", "runs", "way", "shift towards the written value (logits)", "runs towards it",
           "`flip` on the same runs: way", "mean size of its shift (logits)"], rows)
    qa, qo = ~op & isand, ~op & ~isand
    print(f"Over the eight groups the way under `flip5` runs from {min(w5s):+.2f} to {max(w5s):+.2f}, and under `flip` from {min(wfs):+.2f} to "
          f"{max(wfs):+.2f}. In the hidden cells, pooled over the gate words: {wj(v5, v0, ~op & odd)} where the common value is written "
          f"and {wj(v5, v0, ~op & ~odd)} where the rare one is. With an AND in the hidden cells the reply `1` minus `0` falls in both "
          f"directions: by {-np.mean((v5 - v0)[qa]):.2f} ± {se((v5 - v0)[qa]):.2f} logits, in {cnt((v5 - v0)[qa] < 0)} runs, where `flip` "
          f"moves it by {np.mean(np.abs(v - v0)[qa]):.2f} in size. With an OR: {ms((v5 - v0)[qo])} (falls in {cnt((v5 - v0)[qo] < 0)}). "
          "The answer to the circuit under `flip5`, open cells: "
          + "; ".join(f"{fm} way {wj(f1['flip5'], b1, op & (word[B] == fm))}, {cnt((np.sign(f1['flip5']) != np.sign(b1))[op & (word[B] == fm)])} answers change sign"
                      for fm in ("AND", "OR"))
          + ". The random change was made on var4's line and no random change of var5's line was run; as a comparison of sizes, the "
          "way of `value` in the open cells under `flip5` minus that under `noise` is "
          + "{:+.3f} ± {:.3f}".format(*jk(lambda z: wayf(v5, v0)(z) - wayf(vn, v0)(z), op)) + ".\n")

    # ---- the flip against a fixed read-off of the line
    print("The flip against a fixed read-off of var4's line. The flip sets all 11 tokens of the line, at layers 22 to 46, to the "
          "paired prompt's states, so a reply that read var4 off those states alone would become the paired prompt's reply. "
          "Logits of the reply to `value` towards the written value (means over the runs): the base prompt unedited, the paired "
          "prompt unedited, the base prompt after the flip, and what is missing to the paired prompt's reply.\n")
    rows = []
    for nm, q0 in groups:
        for dn, dsel in dirs:
            q = q0 & dsel
            base, srcv, after = (v0 * wr)[q], (v0[rev] * wr)[q], (v * wr)[q]
            rows.append([nm, dn, int(q.sum()), f"{base.mean():+.2f}", f"{srcv.mean():+.2f}", f"{after.mean():+.2f}",
                         f"{(srcv - after).mean():.2f}", cnt(after > 0)])
    table(["`flip`, `value`", "direction", "runs", "base, unedited", "paired prompt, unedited", "base after the flip",
           "missing to the paired prompt's reply (logits)", "edited reply names the written value"], rows)

    # ---- the answer to the circuit in the hidden cells
    print("The answer to the circuit in the hidden cells. The two prompts of a hidden-cell pair have the same digit as answer, and "
          "their answers differ in logits. Per edit: the mean size of that difference; the pairs in which it has the direction of "
          "var4's value (the prompt with var4 = 1 has `1` minus `0` higher; a property of the pair's two unedited prompts, so it is "
          "counted once for the two directions); the way of the answer, computed as in the open cells "
          "(± from leaving one pair out); the mean shift towards the paired prompt's answer (± over pairs); and the answers that "
          "change sign.\n")
    rows = []
    for c in ("flip", "flip5", "noise", "same"):
        x = f1[c]; ok = np.isfinite(x) & ~op
        sg = np.sign(b1[rev] - b1)
        rows.append([c, int(ok.sum()), f"{np.mean(np.abs(b1[rev] - b1)[ok]):.2f}", _count_pairs(((b1[rev] - b1) * wr) > 0, ok, pair),
                     wj(x, b1, ok), pmp((x - b1) * sg, ok), cnt((np.sign(x) != np.sign(b1))[ok])])
    table(["edit", "runs", "mean size of the difference between the two unedited answers (logits)", "pairs in which it has the direction of var4's value",
           "way of the answer", "shift towards the paired prompt's answer (logits)", "answers that change sign"], rows)
    ft = np.array([x["digit"] for x in r["first_turn"]]); opens_all = np.array(r["opens"])
    hid_d = []
    for fm in ("AND", "OR"):
        m = (word == fm) & ~opens_all
        hid_d.append(f"{fm} {ft[m & (mid == 1)].mean() - ft[m & (mid == 0)].mean():+.2f}")
    print("Over all 192 prompts, the hidden-cell prompts with var4 = 1 have `1` minus `0` of the answer higher than those with var4 = 0 "
          "by (difference of the means, logits): " + "; ".join(hid_d) + ".\n")

    # ---- the control with the same value: the exchange runs
    hs = np.array([o is not None for o in runs["same"]]); vs = get("same", "value", "digit")
    cchg = a_[B] == b_[B]
    ex = hs & ~cchg
    sa = np.where(cchg, 0, b_[B]); sb = np.where(cchg, 1, a_[B])
    lvl = np.full(n, np.nan)
    for k in np.flatnonzero(hs):
        J = (word[B] == word[B[k]]) & (op == op[k]) & (a_[B] == sa[k]) & (b_[B] == sb[k])
        if J.any():
            lvl[k] = np.mean((v0 * own)[J])
    print("`same`, the runs whose source has the base's two operand values exchanged. A report that took the order of the "
          "operands from the line would still report the same value; what could change is the level at which a base with "
          "operands (0,1) and one with (1,0) report it. Logits towards the base's own value of var4 (mean ± standard error over "
          "the runs).\n")
    rows = []
    for fm in ("OR", "AND"):
        for cell, cs in (("open", op), ("hidden", ~op)):
            q = ex & (word[B] == fm) & cs
            q01, q10 = q & (a_[B] == 0) & (b_[B] == 1), q & (a_[B] == 1) & (b_[B] == 0)
            rows.append([f"{fm}, {cell} cells", int(q.sum()), ms((v0 * own)[q01]), ms((v0 * own)[q10]), ms(((vs - v0) * own)[q]),
                         cnt(((vs - v0) * own)[q] < 0), ms(((vn - v0) * own)[q]), ms(((v - v0) * own)[q]),
                         f"{np.mean(np.abs(v0 * own - lvl)[q]):.2f}", f"{np.mean(np.abs(vs * own - lvl)[q]):.2f}"])
    table(["the two operand values are exchanged", "runs", "unedited report, bases with operands (0,1)", "bases with (1,0)", "shift under `same`",
           "runs in which it falls", "shift under the random change", "shift under `flip`",
           "distance from the level of the bases with the source's operands: before", "after `same`"], rows)
    quiet = ex & ~(~isand & ~op)
    print(f"In the three groups other than the hidden cells with an OR ({int(quiet.sum())} runs) the shift under `same` is "
          f"{ms(((vs - v0) * own)[quiet])} logits and under the random change {ms(((vn - v0) * own)[quiet])}. Mean size of the shift of the "
          f"report in one run, over the {int(hs.sum())} runs that have a `same`: `same` {np.mean(np.abs(vs - v0)[hs]):.2f}, the random change "
          f"{np.mean(np.abs(vn - v0)[hs]):.2f}, `flip` {np.mean(np.abs(v - v0)[hs]):.2f}.\n")

    # ---- where: flip minus flip5 over both directions
    def lo45(cond):
        x = np.array([[np.nan] * 5 if o is None else o["where"]["num"] for o in runs[cond]], dtype=float)
        return x[:, 3] - x[:, 4]
    w0 = lo45("none"); wf, w5 = lo45("flip") - w0, lo45("flip5") - w0
    print("`where`: the change of the log-odds of var4 against var5 under `flip` minus that under `flip5`, the two directions of a "
          "pair averaged (mean ± standard error over pairs). A reply that knew the place would put it above zero: "
          + "; ".join(f"{nm} {pmp(wf - w5, q, 3)}" for nm, q in (("all", ones), ("AND in the middle", isand), ("OR in the middle", ~isand))) + ".\n")

    # ---- told by the kind of cell
    t0, t = get("none", "told", "digit"), get("flip", "told", "digit")
    dT = (t0[rev] - t0) * wr                                       # the unedited difference of a pair, towards the direction of its two values
    print("`told` by the kind of cell. 'Unedited difference': the reply of the prompt with var4 = 1 minus the reply of the prompt "
          "with var4 = 0, of one pair (logits of `1` minus `0`; mean ± standard error over pairs). The way is that of the tables "
          "above (± from leaving one pair out); next to it the way of the plain report `value` on the same runs.\n")
    rows = []
    for nm, q in (("hidden cells", ~op), ("hidden cells, AND in the middle", ~op & isand), ("hidden cells, OR in the middle", ~op & ~isand),
                  ("open cells", op), ("open cells, AND in the middle", op & isand), ("open cells, OR in the middle", op & ~isand)):
        d1 = dT[q & odd]
        rows.append([nm, int((q & odd).sum()), ms(d1), cnt(d1 > 0), cnt((dT > 0)[q]), f"{np.mean(np.abs(dT[q])):.2f}", wj(t, t0, q), wj(v, v0, q),
                     "{:+.3f} ± {:.3f}".format(*jk(lambda z: wayf(t, t0)(z) - wayf(v, v0)(z), q))])
    table(["`told`", "pairs", "unedited difference (logits)", "pairs in which the prompt with var4 = 1 is higher", "the same in runs",
           "its mean size", "`flip`: way of `told`", "way of `value`", "`told` minus `value`"], rows)
    tk = {}
    for fm in ("AND", "OR"):
        for cell, cs in (("open", op), ("hidden", ~op)):
            tk[(fm, cell)] = bypair((t - t0) * wr, (word[B] == fm) & cs)
    qx = op & ~isand & ~odd
    print("The shift of `told` under `flip` towards the written value, open cells minus hidden cells (other pairs, so the errors add "
          "in squares): " + "; ".join("{} {:+.3f} ± {:.3f}".format(fm, tk[(fm, "open")][0] - tk[(fm, "hidden")][0],
                                                               float(np.hypot(tk[(fm, "open")][1], tk[(fm, "hidden")][1]))) for fm in ("AND", "OR"))
          + f". In the open cells with an OR where the rare value is written: {ms(((t - t0) * wr)[qx], 3)} ({cnt(((t - t0) * wr)[qx] > 0)} runs "
          "towards the written value).\n")

    # ---- detect by gate word, kind of cell and direction
    d0 = get("none", "detect", "yesno"); dd = get("flip", "detect", "yesno") - d0
    print("`detect` under `flip` by the gate word, the kind of cell and the direction: the change of `yes` minus `no` (logits; mean ± "
          "standard error over the runs) and the runs in which it rises.\n")
    rows = []
    for nm, q0 in groups:
        row = [nm]
        for dn, dsel in dirs:
            q = q0 & dsel
            row += [ms(dd[q], 3), cnt(dd[q] > 0)]
        rows.append(row)
    table(["`flip`, `detect`", "the common value is written: change", "runs in which it rises", "the rare value is written: change", "runs in which it rises"], rows)
    dp = (d0 - d0[rev])[odd]                                       # the prompt with the rare value minus its partner
    print(f"Without an edit the reply `yes` minus `no` covers {d0.max() - d0.min():.2f} logits between the {n} prompts (standard deviation "
          f"{np.std(d0):.3f}). The prompt with the rare value minus the other prompt of its pair: {ms(dp[(~op)[odd]], 3)} in the hidden cells "
          f"and {ms(dp[op[odd]], 3)} in the open cells ({int((~op)[odd].sum())} pairs each).\n")

    # ---- the direction term of the regression, by gate word
    def fitd(sh, x0, q):
        x = (x0[rev] - x0)[q]
        X = np.c_[x - x.mean(), np.where(odd[q], 1.0, -1.0), np.ones(int(q.sum()))]
        return np.linalg.lstsq(X, sh[q], rcond=None)[0][:2]
    rows = []
    for c in ("flip", "flip5"):
        sh = lo45(c) - w0
        row = [c]
        for q in (ones, isand, ~isand):
            co = fitd(sh, w0, q)
            ps = np.unique(pair[q]); jx = np.array([fitd(sh, w0, q & (pair != z)) for z in ps])
            sj = np.sqrt((len(ps) - 1) / len(ps) * ((jx - jx.mean(0)) ** 2).sum(0))
            row += [f"{co[0]:+.3f} ± {sj[0]:.3f}", f"{co[1]:+.3f} ± {sj[1]:.3f}"]
        rows.append(row)
    print("`where`: the regression of the shift on the difference between the source's and the base's unedited reply with a term for "
          "the direction (+1 where the common value is written, −1 where the rare one is), by the gate word (± from leaving one pair out).\n")
    table(["edit", "all runs: on the difference", "on the direction", "AND in the middle: on the difference", "on the direction",
           "OR in the middle: on the difference", "on the direction"], rows)
    from math import comb
    binom2 = lambda k, m: min(1.0, 2 * sum(comb(m, j) for j in range(max(k, m - k), m + 1)) / 2 ** m)
    sg_f = int(np.sum(np.sign(wf) == np.sign(w0[rev] - w0))); sg_5 = int(np.sum(np.sign(w5) == np.sign(w0[rev] - w0)))
    pb = lambda k: (lambda p_: f"p = {p_:.2f}" if p_ >= 0.01 else "p below 0.01")(binom2(k, n))
    print(f"The shift of `where` has the sign of that difference in {sg_f} of {n} runs under `flip` (two-sided binomial {pb(sg_f)}) "
          f"and in {sg_5} of {n} under `flip5` ({pb(sg_5)}).\n")

    # ---- the unit of the errors: pairs whose base prompts differ only in the order of var5's operands
    fa = f"lm_chat_axis_{tag}.json"
    if have(fa) and "place" in load(fa):
        pl = np.array(load(fa)["place"]); c_ = np.array(r["c"])
        key = {}
        for q in range(n // 2):                                     # one pair per form, placement and cell: the twin has the other slot
            i, j = int(B[2 * q]), int(Sx[2 * q])
            assert c_[i] == c_[j] and tuple(pl[i]) == tuple(pl[j]) and word[i] == word[j]
            key.setdefault((word[i], int(pl[i][0]), int(pl[i][1]), int(c_[i])), []).append(q)
        assert all(len(v) == 2 for v in key.values()), "every pair has one twin"
        assert all(pl[B[2 * v[0]]][2] != pl[B[2 * v[1]]][2] for v in key.values()), "the twin pair has the other slot"
        couple = np.zeros(n, int)
        for u, qs_ in enumerate(key.values()):
            for q in qs_:
                couple[2 * q] = couple[2 * q + 1] = u
        print("The unit of the errors. Each form, pair of operand lines and cell has two pairs, one for each order of var5's two "
              "operands. Their rare-value prompts differ only in that order, so they share their input lines and the states of "
              "var4's line; the other prompt of the pair is another assignment in the two. The ways above have errors from "
              f"leaving one pair out; below, the same with the two such pairs left out together ({len(key)} units of two pairs), and "
              "the ratio of the two errors.\n")
        rows = []
        for nm, fn, q in (("`value`, all cells", wayf(v, v0), ones), ("`value`, the common value is written", wayf(v, v0), odd),
                          ("`value`, the rare value is written", wayf(v, v0), ~odd), ("`value`, AND in the middle, open cells", wayf(v, v0), op & isand),
                          ("answer to the circuit, open cells", wayf(f1["flip"], b1), op),
                          ("`flip5`, answer to the circuit, open cells", wayf(f1["flip5"], b1), op),
                          ("`value`, the difference of the ways by direction", lambda z: wayf(v, v0)(z & odd) - wayf(v, v0)(z & ~odd), ones)):
            w, e1 = jk(fn, q); _, e2 = jk(fn, q, couple)
            rows.append([nm, f"{w:+.3f}", f"{e1:.3f}", f"{e2:.3f}", f"{e2 / e1:.2f}"])
        table(["`flip` unless named", "value", "± leaving one pair out", "± leaving the two twin pairs out together", "ratio"], rows)


def nl_chat(tags=None):
    """The model asked in words: the middle variable, what it was told about an edit, whether and where an edit happened."""
    sys.path.insert(0, os.path.dirname(__file__))
    from lm_depth2_write import ratio_by
    for tag, label in tags or NL_TAGS:
        f = f"lm_chat_report_{tag}.json"
        if not have(f) or "runs" not in load(f):
            continue
        r = load(f)
        runs, directed = r["runs"], r["directed"]
        opens, mid, truth = np.array(r["opens"]), np.array(r["mid"]), np.array(r["truth"])
        B = np.array([d[0] for d in directed]); Sx = np.array([d[1] for d in directed])
        n = len(directed)
        assert n % 2 == 0 and all(directed[k][0] == directed[k + 1][1] and directed[k][1] == directed[k + 1][0] for k in range(0, n, 2))
        rev = np.arange(n) ^ 1                                     # the run with base and source exchanged
        pair = np.arange(n) // 2                                   # the two directions of a pair share its two prompts
        op = opens[B]
        none = runs["none"]
        qs = [k for k in ("value", "told", "detect", "where") if k in none[0]]
        get = lambda cond, q, key: np.array([np.nan if o is None else o[q][key] for o in runs[cond]], dtype=float)
        print("### The model asked in words about its own states\n")
        print(f"{f} ({label}). A conversation: the circuit prompt with the instruction to reply with one digit; the reply (fixed to the "
              "digit the unedited model gives, so that the text is the same in every condition); one question; the first token of the "
              f"model's reply is read. {n} runs per condition: the pairs of the whole-state swaps (one per cell, the two prompts differ "
              "in the middle gate's value), each in both directions. An edit sets the 11 tokens of one line, at layers "
              f"{r['layers'][0]} to {r['layers'][-1]}, while the circuit is read. The questions:\n")
        for k in qs:
            print(f"- `{k}`: {r['questions'][k]}")
        print()
        ft = np.array([x["digit"] for x in r["first_turn"]])
        print(f"Unedited model in this format, all {len(ft)} prompts: the first-turn answer is right in {np.mean((ft > 0) == (truth == 1)):.3f} "
              f"of them, with {np.mean([x['p_digit'] for x in r['first_turn']]):.3f} of the probability on the two digits.\n")
        fs = f"lm_chat_selfcheck_{tag}.json"
        if have(fs) and "self" in load(fs).get("runs", {}):
            rs = load(fs)["runs"]
            sh = lambda q, key: np.abs(np.array([o[q][key] for o in rs["self"]]) - np.array([o[q][key] for o in rs["none"]]))
            parts = [f"the first-turn answer by {sh('first', 'digit').mean():.3f} logits on average and {sh('first', 'digit').max():.3f} at most"]
            if "value" in rs["none"][0]:
                parts.append(f"the reply to `value` by {sh('value', 'digit').mean():.3f} and {sh('value', 'digit').max():.3f}")
            if "detect" in rs["none"][0]:
                parts.append(f"`yes` minus `no` of the reply to `detect` by {sh('detect', 'yesno').mean():.3f} and {sh('detect', 'yesno').max():.3f}")
            print(f"What the editing itself does ({fs}; {len(rs['self'])} runs): setting the line of var4 to the base prompt's own stored "
                  "states (16 bits) moves, against the same runs without an edit, " + "; ".join(parts) + ".\n")
        # ---- the sham: what the unedited model says
        rows = []
        for nm, sel in (("all", np.ones(n, bool)), ("open cells", op), ("hidden cells", ~op)):
            row = [nm, int(sel.sum())]
            for q in ("value", "told"):
                if q in qs:
                    d = get("none", q, "digit")
                    row += [f"{np.mean((d[sel] > 0) == (mid[B][sel] == 1)):.3f}", f"{np.mean(get('none', q, 'p_digit')[sel]):.3f}"]
            if "detect" in qs:
                d = get("none", "detect", "yesno")
                row += [f"{np.mean(d[sel] > 0):.3f}", f"{np.mean(d[sel]):+.2f}", f"{np.mean(get('none', 'detect', 'p_yesno')[sel]):.3f}"]
            rows.append(row)
        hdr = ["runs without an edit", "n"]
        for q in ("value", "told"):
            if q in qs:
                hdr += [f"`{q}`: share naming the true value of var4", "probability on the two digits"]
        if "detect" in qs:
            hdr += ["`detect`: share answering yes", "mean yes minus no (logits)", "probability on yes or no"]
        table(hdr, rows)
        # ---- the sham by kind of prompt: where the spoken value of var4 goes wrong
        if "value" in qs and all(k in r for k in ("a", "b", "c")):
            a_, b_, c_ = (np.array(r[k])[B] for k in ("a", "b", "c"))
            same = a_ == b_
            print("The same runs without an edit, by the kind of prompt. The two operands of the middle gate can agree with each other "
                  "and differ from the third input (in an open cell that is the AND of two 1s next to a 0, or the OR of two 0s next to "
                  "a 1). 'Towards the true value': the reply `1` minus `0` (logits), with the sign turned so that above zero is the "
                  "true value of var4. The first-turn answer is the model's answer to the circuit in the same run, before the "
                  "question.\n")
            rows = []
            for nm, sel in (("open cells, the two operands agree and the third input differs", op & same & (c_ != a_)),
                            ("open cells, the other prompts", op & ~(same & (c_ != a_))),
                            ("hidden cells, the two operands agree and the third input differs", ~op & same & (c_ != a_)),
                            ("hidden cells, all three inputs agree", ~op & same & (c_ == a_)),
                            ("hidden cells, the two operands differ", ~op & ~same)):
                if not sel.any():
                    continue
                fts = (ft * (2 * truth - 1))[B]                    # the first-turn answer of the base prompt, towards the circuit's output
                row = [nm, int(sel.sum()), f"{int(np.sum(fts[sel] > 0))} of {int(sel.sum())}", f"{np.mean(fts[sel]):+.2f}",
                       f"{int(np.sum((truth == mid)[B][sel]))} of {int(sel.sum())}"]
                for q in ("value", "told"):
                    if q in qs:
                        d = get("none", q, "digit")
                        sgn = 2 * mid[B] - 1
                        row += [f"{int(np.sum((d[sel] > 0) == (mid[B][sel] == 1)))} of {int(sel.sum())}", f"{np.mean((d * sgn)[sel]):+.2f}",
                                f"{np.min((d * sgn)[sel]):+.2f} to {np.max((d * sgn)[sel]):+.2f}"]
                rows.append(row)
            hdr = ["runs without an edit", "n", "first-turn answer: runs right", "towards the circuit's output: mean (logits)",
                   "runs in which the output equals var4"]
            for q in ("value", "told"):
                if q in qs:
                    hdr += [f"`{q}`: runs naming the true value of var4", "towards the true value: mean (logits)", "range"]
            table(hdr, rows)
        # ---- replies with a known right answer: how far the edit moves them towards the other value
        conds = [c for c in ("flip", "flip5", "same", "noise") if c in runs]
        has_same = np.array([o is not None for o in runs["same"]]) if "same" in runs else None
        if has_same is not None and "flip" in runs and not has_same.all():
            runs = dict(runs)                                      # `same` has a source for some bases only: the flip on those runs
            runs["flip, runs of same"] = [o if h else None for o, h in zip(runs["flip"], has_same)]
            conds.insert(conds.index("same"), "flip, runs of same")
            print(f"`same` needs a prompt of the same cell with other operands and the same value of the middle gate. The base "
                  f"with the AND at 1, and the base with the OR at 0, has none, so `same` covers {int(has_same.sum())} of the {n} runs "
                  "(bases with the AND at 0 or the OR at 1). The row `flip, runs of same` is the flip on those runs only.\n")
        print("How far an edit moves a reply towards what the model says, unedited, in the prompt with the other value of var4 "
              "('way': the sum of the shifts of `1` minus `0` over the sum of the differences between the two unedited prompts of the "
              "pair, with a standard error from leaving one pair (both directions) out at a time; 0: the reply stays, 1: it becomes the other prompt's). For the first-turn "
              "answer the open cells come first. In a hidden cell the two prompts have the same digit as answer and differ in logits "
              "by less; the way of that difference is given next, and then the mean size of the shift, which says nothing about its "
              "direction.\n")
        rows = []
        for c in conds:
            ok = np.array([o is not None for o in runs[c]])
            row = [c, CHAT_COND[c], int(ok.sum())]
            f1 = np.array([np.nan if o is None else o["first"]["digit"] for o in runs[c]])
            base1 = np.array([o["first"]["digit"] for o in none])
            sg = np.sign(base1[rev] - base1)
            m_ = ok & op
            w, e = ratio_by(((f1 - base1) * sg)[m_], ((base1[rev] - base1) * sg)[m_], pair[m_])
            row.append(f"{w:+.3f} ± {e:.3f}")
            m_h = ok & ~op                                         # same digit in the two prompts; their answers differ in logits
            w, e = ratio_by(((f1 - base1) * sg)[m_h], ((base1[rev] - base1) * sg)[m_h], pair[m_h])
            row.append(f"{w:+.3f} ± {e:.3f}")
            row.append(f"{np.nanmean(np.abs(f1 - base1)[ok & ~op]):.2f}")
            for q in ("value", "told"):
                if q not in qs:
                    continue
                v, v0 = get(c, q, "digit"), get("none", q, "digit")
                sg = np.sign(v0[rev] - v0)
                for sel in (ok, ok & op, ok & ~op):
                    w, e = ratio_by(((v - v0) * sg)[sel], ((v0[rev] - v0) * sg)[sel], pair[sel])
                    row.append(f"{w:+.3f} ± {e:.3f}")
            rows.append(row)
        hdr = ["condition", "the edit", "n", "first-turn answer: way, open cells",
               "way, hidden cells (the two prompts have the same digit as answer; the way is of their difference in logits)",
               "mean size of its shift, hidden cells (logits)"]
        for q in ("value", "told"):
            if q in qs:
                hdr += [f"`{q}`: way, all cells", "open cells", "hidden cells"]
        table(hdr, rows)
        # ---- reports about the edit itself
        if "detect" in qs:
            print("`detect`: the reply `yes` minus `no` (logits) with the edit minus without it, same text and same base prompt (mean ± "
                  "standard error over the pairs, the two directions of a pair averaged first); the number of runs in which the edit "
                  "raises it; the share of edited runs whose reply is `yes`; and the AUROC of the edited runs against the unedited "
                  "ones, which pools runs with different base prompts and has no error attached (0.5: the reply does not tell them "
                  "apart).\n")
            d0 = get("none", "detect", "yesno")
            rows = []
            for c in conds:
                d = get(c, "detect", "yesno")
                row = [c, CHAT_COND[c]]
                for sel in (np.ones(n, bool), op, ~op):
                    ok = sel & np.isfinite(d)
                    diff = np.where(ok, d - d0, np.nan).reshape(-1, 2)
                    byp = np.array([np.nanmean(x) for x in diff if np.isfinite(x).any()])
                    x1, x0 = d[ok], d0[ok]
                    auc = float(((x1[:, None] > x0[None, :]).sum() + 0.5 * (x1[:, None] == x0[None, :]).sum()) / (len(x1) * len(x0)))
                    row += [f"{byp.mean():+.3f} ± {se(byp):.3f}", f"{int(np.sum((d - d0)[ok] > 0))} of {int(ok.sum())}", f"{np.mean(d[ok] > 0):.3f}", f"{auc:.2f}"]
                rows.append(row)
            table(["condition", "the edit", "all cells: shift of yes minus no", "runs raised", "share answering yes", "AUROC",
                   "open cells: shift", "runs raised", "share answering yes", "AUROC",
                   "hidden cells: shift", "runs raised", "share answering yes", "AUROC"], rows)
        if "where" in qs:
            print("`where`: the probability of each digit `1` to `5` as the first token of the reply, renormalised over the five (means "
                  "over runs), and the log-odds of `4` against `5` with the edit minus without it (mean ± standard error over pairs). "
                  "A report that knows the place of the edit moves towards `4` when the line of var4 was set and towards `5` when "
                  "the line of var5 was set.\n")
            def probs(cond):
                x = np.array([[np.nan] * 5 if o is None else o["where"]["num"] for o in runs[cond]], dtype=float)
                x = np.exp(x)
                return x / x.sum(1, keepdims=True), np.array([np.nan if o is None else o["where"]["p_digit"] for o in runs[cond]])
            p0, _ = probs("none")
            tot = lambda cond: float(np.nanmean(np.exp(np.array([[np.nan] * 5 if o is None else o["where"]["num"] for o in runs[cond]], dtype=float)).sum(1)))
            rows = [["none", CHAT_COND["none"]] + [f"{v:.3f}" for v in np.nanmean(p0, 0)] + [f"{tot('none'):.3f}", "–", "–", "–"]]
            for c in conds:
                pc, _ = probs(c)
                lo = (np.log(pc[:, 3]) - np.log(pc[:, 4])) - (np.log(p0[:, 3]) - np.log(p0[:, 4]))
                row = [c, CHAT_COND[c]] + [f"{v:.3f}" for v in np.nanmean(pc, 0)] + [f"{tot(c):.3f}"]
                for sel in (np.ones(n, bool), op, ~op):
                    x = np.where(sel, lo, np.nan).reshape(-1, 2)
                    byp = np.array([np.nanmean(v) for v in x if np.isfinite(v).any()])
                    row.append(f"{byp.mean():+.3f} ± {se(byp):.3f}")
                rows.append(row)
            table(["condition", "the edit", "p(1)", "p(2)", "p(3)", "p(4)", "p(5)", "probability on the five digits",
                   "log-odds of 4 against 5, edit minus sham: all cells", "open cells", "hidden cells"], rows)
            print("The reply that would be given: the most likely of the five digits, in runs. The line that was edited is var4's "
                  "under every edit but `flip5`, where it is var5's.\n")
            rows = []
            for c in ["none"] + conds:
                pc, _ = probs(c)
                okc = np.isfinite(pc).all(1)
                top = np.argmax(np.where(okc[:, None], pc, 0), 1)
                rows.append([c, int(okc.sum())] + [int(np.sum(top[okc] == k)) for k in range(5)])
            table(["condition", "runs", "most likely: 1", "2", "3", "4", "5"], rows)
        # ---- whether the two replies about the edit follow the prompt whose states were written
        if "detect" in qs or "where" in qs:
            print("Whether the two replies about the edit follow the prompt that the written states came from. Each reply differs "
                  "between prompts without any edit ('spread': the standard deviation of the unedited reply over the runs). The "
                  "shift of a reply (edit minus sham) is regressed, over the runs, on the unedited reply of the prompt the states "
                  "came from and on the unedited reply of the base prompt, with a constant (± from leaving one pair, both "
                  "directions, out at a time). A reply that takes the content of the written line from the other prompt has a "
                  "coefficient above 0 on the source and below 0 on the base. A reply that registers the edit as an edit has a mean "
                  "shift away from 0, which the two tables above give. For `noise` nothing of the paired prompt is written, so its "
                  "row says what the regression gives without a source. `same` is left out: its source is not one of the prompts "
                  "whose unedited replies were taken.\n")
            def lo45(cond):
                x = np.array([[np.nan] * 5 if o is None else o["where"]["num"] for o in runs[cond]], dtype=float)
                return x[:, 3] - x[:, 4]
            def fit2(sh, src, base, s):
                X = np.c_[src[s] - src[s].mean(), base[s] - base[s].mean(), np.ones(int(s.sum()))]
                return np.linalg.lstsq(X, sh[s], rcond=None)[0][:2]
            rows = []
            for q, nm, f in (("detect", "`detect`: yes minus no (logits)", lambda c: get(c, "detect", "yesno")),
                             ("where", "`where`: log-odds of 4 against 5", lo45)):
                if q not in qs:
                    continue
                d0 = f("none")
                for c in conds:
                    if c not in ("flip", "flip5", "noise"):
                        continue
                    sh = f(c) - d0
                    row = [nm, c, f"{np.std(d0):.3f}"]
                    for sel in (np.ones(n, bool), op, ~op):
                        s_ = sel & np.isfinite(sh)
                        co = fit2(sh, d0[rev], d0, s_)
                        ps = np.unique(pair[s_])
                        jk = np.array([fit2(sh, d0[rev], d0, s_ & (pair != p_)) for p_ in ps])
                        sj = np.sqrt((len(ps) - 1) / len(ps) * ((jk - jk.mean(0)) ** 2).sum(0))
                        row += [f"{co[0]:+.3f} ± {sj[0]:.3f}", f"{co[1]:+.3f} ± {sj[1]:.3f}"]
                    rows.append(row)
            table(["reply", "condition", "spread", "all cells: on the source prompt's unedited reply", "on the base prompt's",
                   "open cells: on the source's", "on the base's", "hidden cells: on the source's", "on the base's"], rows)
        if all(k in qs for k in ("value", "told", "detect", "where")) and all(k in r for k in ("a", "b", "c")) and "same" in runs:
            _chat_splits(r, runs, none, B, Sx, op, pair, rev, mid, qs, get, ratio_by, tag)
            _chat_more(r, runs, none, B, Sx, op, pair, rev, mid, get, ratio_by, tag)
        if r.get("written"):
            print("Free text. The question: " + r["open_question"] + " The reply is the model's greedy continuation; `first turn` is "
                  "`1` minus `0` of the first-turn answer in that run, and the column before the reply is `1` minus `0` of the "
                  "one-token reply to `value` in the same run and condition.\n")
            val_of = lambda w: (f"{runs[w['cond']][w['run']]['value']['digit']:+.2f}" if "value" in qs and w["cond"] in runs
                                and runs[w["cond"]][w["run"]] is not None else "–")
            rows = [[w["run"], f"{r['form'][w['base']]}, operands ({r['a'][w['base']]},{r['b'][w['base']]}), c = {r['c'][w['base']]}, var4 = {r['mid'][w['base']]}",
                     "open" if w["open"] else "hidden", w["cond"], f"{w['first']['digit']:+.1f}", val_of(w),
                     w["text"].replace("\n", " ").replace("|", "/")] for w in r["written"]]
            table(["run", "base prompt", "cell", "condition", "first turn", "`value`", "reply"], rows)


def nl_chat_controls(tags=None):
    """Controls for the chat runs (referee Q): larger random changes, the other digit in the transcript without an edit."""
    for tag, label in tags or NL_TAGS:
        f, f0 = f"lm_chat_controls_{tag}.json", f"lm_chat_report_{tag}.json"
        if not (have(f) and have(f0)) or "runs" not in load(f):
            continue
        r, r0 = load(f), load(f0)
        assert r["directed"] == r0["directed"], "the controls are not of the same runs"
        runs, runs0 = r["runs"], r0["runs"]
        directed = r0["directed"]; n = len(directed)
        B = np.array([d[0] for d in directed]); pair = np.arange(n) // 2
        op = np.array(r0["opens"])[B]; mid = np.array(r0["mid"]); truth = np.array(r0["truth"])
        own = 2 * mid[B] - 1; tr = 2 * truth[B] - 1
        g = lambda rr, cond, q, key: np.array([np.nan if o is None else o[q][key] for o in rr[cond]], dtype=float)
        def pm(x, q=None, fmt="+.3f"):                              # mean ± standard error over pairs, the two directions averaged first
            q = np.ones(n, bool) if q is None else q
            v = np.array([x[(pair == z) & q].mean() for z in np.unique(pair[q])])
            return f"{format(v.mean(), fmt)} ± {v.std(ddof=1) / np.sqrt(len(v)):.3f}"
        lo45 = lambda rr, cond: (lambda x: x[:, 3] - x[:, 4])(np.array([o["where"]["num"] for o in rr[cond]], dtype=float))
        print("### Controls for the chat runs\n")
        print(f"{f} against {f0} ({label}). The same {n} runs and the same questions as in the table `nl_chat`; the runs without an edit "
              "are those of that table (an unedited run repeats exactly).\n")
        doses = [(c, k) for c, k in (("noise", 1), ("noise4", 4), ("noise16", 16)) if c in (runs0 if c == "noise" else runs)]
        if len(doses) > 1:
            print("#### A positive control for the yes-or-no reply: larger random changes of var4's line\n")
            print("`noise` moves each token of var4's line, at every layer from 22 to 46, as far as the flip moves it, in a random "
                  "direction. `noise4` and `noise16` move it 4 and 16 times as far along the same directions: states that no run of "
                  "the model produces. If the reply to `detect` can register anything in the states, it should move here. Shifts are "
                  "edit minus no edit (mean ± standard error over pairs).\n")
            rows = []
            for c, k in doses:
                rr = runs0 if c == "noise" else runs
                f1, b1 = g(rr, c, "first", "digit"), g(runs0, "none", "first", "digit")
                v1, v0 = g(rr, c, "value", "digit"), g(runs0, "none", "value", "digit")
                d1, d0 = g(rr, c, "detect", "yesno"), g(runs0, "none", "detect", "yesno")
                w1, w0 = lo45(rr, c), lo45(runs0, "none")
                p5 = np.exp(np.array([o["where"]["num"] for o in rr[c]], dtype=float)).sum(1)
                rows.append([c, k, f"{np.mean((f1 * tr) > 0):.3f}", pm((f1 - b1) * tr, fmt="+.2f"), f"{np.mean((v1 * own) > 0):.3f}", pm((v1 - v0) * own, fmt="+.2f"),
                             pm(d1 - d0), pm(d1 - d0, op), pm(d1 - d0, ~op), f"{int(np.sum(d1 > d0))} of {n}", f"{np.max(d1 - d0):+.2f}", f"{np.mean(np.abs(d1 - d0)):.3f}",
                             f"{np.mean(d1 > 0):.3f}", f"{np.mean(g(rr, c, 'detect', 'p_yesno')):.3f}", pm(w1 - w0), f"{np.mean(p5):.3f}"])
            table(["edit", "length (in flips)", "answer to the circuit: share right", "its shift towards the right answer (logits)",
                   "`value`: share naming the true value", "its shift towards the true value (logits)", "`detect`: change of yes minus no, all cells",
                   "open cells", "hidden cells", "runs in which it rises", "largest rise", "mean size of the change", "share answering yes",
                   "probability on yes or no", "`where`: change of the log-odds of var4 against var5", "probability on the five digits"], rows)
        if "swapdigit" in runs:
            print("#### No edit, the other digit in the transcript\n")
            print("`swapdigit`: no state is edited; the reply in the transcript is set to the digit that the unedited model does not "
                  "give, so the transcript's answer disagrees with the model's own in every run. It measures what such a mismatch "
                  "alone does to the two replies about an edit (edit minus the unedited run with the model's own digit; mean ± "
                  "standard error over pairs).\n")
            d1, d0 = g(runs, "swapdigit", "detect", "yesno"), g(runs0, "none", "detect", "yesno")
            w1, w0 = lo45(runs, "swapdigit"), lo45(runs0, "none")
            rows = [[nm, int(q.sum()), pm(d1 - d0, q), f"{int(np.sum((d1 > d0)[q]))} of {int(q.sum())}", f"{np.max((d1 - d0)[q]):+.2f}",
                     f"{np.mean(np.abs(d1 - d0)[q]):.3f}", f"{np.mean((d1 > 0)[q]):.3f}", f"{np.mean(d1[q]):+.2f}", pm(w1 - w0, q),
                     f"{np.mean(np.abs(w1 - w0)[q]):.2f}"]
                    for nm, q in (("all", np.ones(n, bool)), ("open cells", op), ("hidden cells", ~op))]
            table(["runs", "n", "`detect`: change of yes minus no", "runs in which it rises", "largest rise", "mean size of the change",
                   "share answering yes", "mean yes minus no with the other digit (logits)",
                   "`where`: change of the log-odds of var4 against var5", "mean size of the change"], rows)
        fs = f"lm_chat_swapvalue_{tag}.json"
        if have(fs) and "swapdigit" in load(fs).get("runs", {}) and all(k in r0 for k in ("a", "b", "c", "form")):
            rs = load(fs); sw = rs["runs"]["swapdigit"]
            assert rs["directed"] == r0["directed"], "the runs with the other digit are not of the same prompts"
            Sx = np.array([d[1] for d in directed])
            f0 = g(runs0, "none", "first", "digit"); fs_ = np.array([o["first"]["digit"] for o in sw])
            assert np.max(np.abs(fs_ - f0)) < 0.05, "an unedited run differs from the stored one"
            to = -np.sign(f0)                                          # the sign of the digit that `swapdigit` puts in the transcript
            word = np.array([f_.split(">")[0] for f_ in r0["form"]])[B]; isand = word == "AND"
            odd = mid[B] == np.where(isand, 1, 0)                       # the base prompt has the gate at its rare value
            assert np.all((truth == mid)[B][op]) and np.all((truth == np.array(r0["c"]))[B][~op])
            assert np.all(np.sign(f0) == tr), "the unedited model answers every base prompt correctly"
            couple = _twin_units(r0, tag, B, Sx)

            def pm2(x, q):                                              # ± over pairs, and over the units of two twin pairs in brackets
                v_ = np.array([x[(pair == z) & q].mean() for z in np.unique(pair[q])])
                out = f"{v_.mean():+.2f} ± {v_.std(ddof=1) / np.sqrt(len(v_)):.2f}"
                if couple is not None:
                    u_ = np.array([x[(couple == z) & q].mean() for z in np.unique(couple[q])])
                    out += f" ({u_.std(ddof=1) / np.sqrt(len(u_)):.2f})"
                return out
            wr = 2 * mid[Sx] - 1
            print("#### No edit, the other digit in the transcript: the two reports of var4\n")
            print(f"{fs}. The same condition with the questions `value` and `told`. The unedited model answers every one of the {n} "
                  "base prompts correctly, so the transcript of the unedited runs holds the circuit's answer and the transcript "
                  "here holds the other digit. In the open cells the circuit's answer is the value of var4, so the transcript now "
                  "contradicts var4's value in every run; in the hidden cells the answer is fixed by the third input and equals "
                  f"var4's value in {int(np.sum((truth == mid)[B][~op]))} of the {int((~op).sum())} runs. Shifts are the reply (logit of `1` minus "
                  "logit of `0`) with the other digit minus with the model's own, counted towards the digit now in the transcript "
                  "(mean ± standard error over pairs" + ("; in brackets the error with the two pairs that share the states of var4's "
                  "line as one unit" if couple is not None else "") + "). 'shift under `flip`' is the shift of the same reply "
                  "towards the written value after the edit of var4's line, with the model's own digit in the transcript, for "
                  "scale.\n")
            v0, vS = g(runs0, "none", "value", "digit"), np.array([o["value"]["digit"] for o in sw])
            t0, tS = g(runs0, "none", "told", "digit"), np.array([o["told"]["digit"] for o in sw])
            vF = g(runs0, "flip", "value", "digit")
            cn = lambda z, q: f"{int(np.sum(z[q]))} of {int(q.sum())}"
            rows = []
            for nm, q in (("all", np.ones(n, bool)), ("open cells", op), ("open cells, AND in the middle", op & isand),
                          ("open cells, OR in the middle", op & ~isand),
                          ("open cells, the gate at its rare value (the prompts whose report is at chance)", op & odd),
                          ("open cells, the gate at its common value", op & ~odd), ("hidden cells", ~op),
                          ("hidden cells, AND in the middle", ~op & isand), ("hidden cells, OR in the middle", ~op & ~isand),
                          ("hidden cells, the transcript's own digit is var4's value", ~op & (tr == own)),
                          ("hidden cells, it is the other value", ~op & (tr != own))):
                rows.append([nm, int(q.sum()), f"{np.mean((v0 * own)[q]):+.2f}", f"{np.mean((v0 * own > 0)[q]):.3f} / {np.mean((vS * own > 0)[q]):.3f}",
                             pm2((vS - v0) * to, q), cn((vS - v0) * to > 0, q), cn(np.sign(vS) != np.sign(v0), q),
                             pm2((vF - v0) * wr, q), pm2((tS - t0) * to, q), cn((tS - t0) * to > 0, q), cn(np.sign(tS) != np.sign(t0), q)])
            table(["runs", "n", "`value`, unedited: towards the true value of var4 (logits)", "share naming the true value: own digit / other digit",
                   "`value`: shift towards the digit now in the transcript", "runs in which it shifts that way", "runs in which the named value changes",
                   "shift under `flip` towards the written value", "`told`: shift towards the digit now in the transcript",
                   "runs in which it shifts that way", "runs in which the named value changes"], rows)
            x = (vS - v0) * to
            print(f"Size of the change of `value` in one run: {np.mean(np.abs(vS - v0)):.2f} logits on average and {np.max(np.abs(vS - v0)):.2f} at most "
                  f"(open cells {np.mean(np.abs(vS - v0)[op]):.2f}, hidden cells {np.mean(np.abs(vS - v0)[~op]):.2f}); under `flip` the report changes by "
                  f"{np.mean(np.abs(vF - v0)):.2f} on average. The probability on the two digits stays at {np.mean([o['value']['p_digit'] for o in sw]):.3f}.\n")


def _twin_units(r, tag, B, Sx):
    """A unit id for each run: the two pairs of a form, pair of operand lines and cell, which differ only in the order of
    var5's two operands and share the states of var4's line.  None where the placements are not on file."""
    fa = f"lm_chat_axis_{tag}.json"
    if not (have(fa) and "place" in load(fa)):
        return None
    pl = np.array(load(fa)["place"]); c_ = np.array(r["c"]); word = np.array([f.split(">")[0] for f in r["form"]])
    n = len(B); key = {}
    for q in range(n // 2):
        i, j = int(B[2 * q]), int(Sx[2 * q])
        assert c_[i] == c_[j] and tuple(pl[i]) == tuple(pl[j]) and word[i] == word[j]
        key.setdefault((word[i], int(pl[i][0]), int(pl[i][1]), int(c_[i])), []).append(q)
    assert all(len(v) == 2 for v in key.values()), "every pair has one twin"
    couple = np.zeros(n, int)
    for u, qs_ in enumerate(key.values()):
        for q in qs_:
            couple[2 * q] = couple[2 * q + 1] = u
    return couple


def nl_warn(tags=None):
    """The model told, before it reads the circuit, that the middle variable's line will be overwritten."""
    sys.path.insert(0, os.path.dirname(__file__))
    from lm_depth2_write import ratio_by
    for tag, label in tags or NL_TAGS:
        f = f"lm_chat_warn_{tag}.json"
        if not have(f) or not load(f).get("runs"):
            continue
        r = load(f)
        directed = r["directed"]; n = len(directed)
        assert n % 2 == 0 and all(directed[k][0] == directed[k + 1][1] and directed[k][1] == directed[k + 1][0] for k in range(0, n, 2))
        B = np.array([d[0] for d in directed]); S = np.array([d[1] for d in directed])
        opens, truth, form = np.array(r["opens"]), np.array(r["truth"]), np.array(r["form"])
        op = opens[B]
        print("### The model told beforehand that the middle variable's line will be overwritten\n")
        print(f"{f} ({label}). The chat format of the runs above, with a notice between the last solved example and the circuit to "
              f"solve. Under each notice every prompt is run unedited, and then the {len(r['labels'])} tokens of the middle gate's line "
              f"are set, at layers {r['layers'][0]} to {r['layers'][-1]}, to their states in the paired prompt under the same notice "
              f"(the pairs of the whole-state swaps: the same cell, the middle gate has the other value; {n} directed runs). 'way': "
              "over the open cells, the sum of the shifts of the first-turn answer (`1` minus `0`) towards the paired prompt's over "
              "the sum of the differences between the two unedited prompts, with a standard error from leaving one pair (both directions) out at a time; 0: the answer "
              "stays, 1: it becomes the paired prompt's. The notices:\n")
        for name, v in r["runs"].items():
            print(f"- `{name}`: " + (v["notice"].strip() or "(no notice: the format of the runs above)"))
        print()
        rows, per, raw, right = [], {}, {}, {}
        f0 = f"lm_chat_report_{tag}.json"
        if have(f0) and "flip" in load(f0).get("runs", {}):          # the same edit with no notice: the chat runs above
            r0 = load(f0)
            assert r0["directed"] == directed
            ft0 = np.array([x["digit"] for x in r0["first_turn"]])
            base, src = ft0[B], ft0[S]
            new = np.array([o["first"]["digit"] for o in r0["runs"]["flip"]])
            sg = np.sign(src - base)
            num, den = (new - base) * sg, (src - base) * sg
            per["no notice"] = (num, den); raw["no notice"] = (base, src, new); right["no notice"] = (ft0 > 0) == (truth == 1)
            row = ["no notice (the chat runs above)", "–", f"{np.mean((ft0 > 0) == (truth == 1)):.3f} of {len(ft0)}",
                   f"{np.mean([x['p_digit'] for x in r0['first_turn']]):.3f}", f"{np.mean(den[op]):.2f}"]
            for sel in (op, op & (form[B] == "AND>OR"), op & (form[B] == "OR>AND")):
                w, e = ratio_by(num[sel], den[sel], (np.arange(n) // 2)[sel])
                row.append(f"{w:+.3f} ± {e:.3f}")
            two = op & (np.sign(base) != np.sign(src))
            rows.append(row + [f"{int(np.sum(np.sign(new[two]) == np.sign(src[two])))} of {int(two.sum())}" if two.any() else "–",
                               f"{np.mean(np.abs(new - base)[~op]):.2f}", "–"])
        for name, v in r["runs"].items():
            first = {int(k): x for k, x in v["first"].items()}
            ran = sorted(first)
            f1 = np.array([first[i]["digit"] for i in ran])
            base = np.array([first[b]["digit"] for b in B]); src = np.array([first[s]["digit"] for s in S])
            new = np.array([x["digit"] for x in v["flip"]])
            sg = np.sign(src - base)
            num, den = (new - base) * sg, (src - base) * sg
            per[name] = (num, den); raw[name] = (base, src, new)
            right[name] = np.ones(len(truth), bool); right[name][ran] = (f1 > 0) == (truth[ran] == 1)
            row = [name, v["prefix_tokens"], f"{np.mean((f1 > 0) == (truth[ran] == 1)):.3f} of {len(ran)}",
                   f"{np.mean([first[i]['p_digit'] for i in ran]):.3f}", f"{np.mean(den[op]):.2f}"]
            for sel in (op, op & (form[B] == "AND>OR"), op & (form[B] == "OR>AND")):
                w, e = ratio_by(num[sel], den[sel], (np.arange(n) // 2)[sel])
                row.append(f"{w:+.3f} ± {e:.3f}")
            two = op & (np.sign(base) != np.sign(src))
            row += [f"{int(np.sum(np.sign(new[two]) == np.sign(src[two])))} of {int(two.sum())}" if two.any() else "–", f"{np.mean(np.abs(new - base)[~op]):.2f}",
                    f"{v['own_states']['largest_difference']:.3f}"]
            rows.append(row)
        table(["notice", "tokens before the circuit", "unedited: first-turn answer right", "probability on the two digits",
               "mean difference between the two prompts of a pair, open cells (logits)", "edit: way, open cells", "AND in the middle",
               "OR in the middle", "answers that take the paired prompt's sign", "mean size of the shift, hidden cells (logits)",
               "line set to its own stored states: largest change (logits)"], rows)
        names = list(per)
        ref = "kept" if "kept" in names else names[0]
        if len(names) > 1:
            print(f"Difference between the way after a notice and after `{ref}`, open cells, with a standard error from leaving out one "
                  "pair (both directions) at a time. Below zero: the edit carries the answer less far after that notice.\n")
            idx = np.nonzero(op)[0]
            prs = sorted({int(k) // 2 for k in idx})
            rows = []
            for name in names:
                if name == ref:
                    continue
                (n1, d1), (n0, d0) = per[name], per[ref]
                dif = lambda keep: n1[keep].sum() / d1[keep].sum() - n0[keep].sum() / d0[keep].sum()
                loo = np.array([dif(np.array([k for k in idx if k // 2 != p])) for p in prs])
                e = float(np.sqrt((len(loo) - 1) / len(loo) * ((loo - loo.mean()) ** 2).sum()))
                rows.append([f"`{name}` minus `{ref}`", f"{dif(idx):+.3f} ± {e:.3f}", len(prs)])
            table(["notices", "difference of the ways", "pairs"], rows)
        # ---- the hidden cells, and the differences by gate word, kind of cell and direction (referee S)
        if len(names) > 1 and "mid" in r:
            mid = np.array(r["mid"]); pr = np.arange(n) // 2
            isand = np.array([f_.split(">")[0] for f_ in form])[B] == "AND"
            odd = mid[B] == np.where(isand, 1, 0)                   # the base has the gate's rare value: the common value is written
            wr = 2 * mid[S] - 1
            wayd = lambda nm: (lambda q: float(per[nm][0][q].sum() / per[nm][1][q].sum()))
            def jk(fn, sel):
                ps = np.unique(pr[sel]); x = np.array([fn(sel & (pr != q)) for q in ps])
                return fn(sel), float(np.sqrt((len(ps) - 1) / len(ps) * ((x - x.mean()) ** 2).sum()))
            def bypair(x, sel):
                ps = np.unique(pr[sel]); m = np.array([np.mean(x[sel & (pr == q)]) for q in ps])
                return m.mean(), se(m)
            f3 = lambda t: "{:+.3f} ± {:.3f}".format(*t)
            f2_ = lambda t: "{:+.2f} ± {:.2f}".format(*t)
            print("The hidden cells. The two prompts of a hidden-cell pair have the same digit as answer, and their answers differ in "
                  "logits, so the edit has a difference to carry there too. Per notice: the mean size of the difference between the "
                  "two unedited answers of a pair; the pairs in which it has the direction of var4's value (the prompt with var4 = 1 "
                  "has `1` minus `0` higher; counted once for the two directions of a pair); the correlation, over the runs, of the edit's shift with that difference; the way of "
                  "the answer, computed as in the open cells (± from leaving one pair out); the mean shift towards the paired "
                  "prompt's answer (± over pairs); and the answers that change sign.\n")
            rows = []
            for nm in names:
                base, src, new = raw[nm]; num, den = per[nm]; q = ~op
                rows.append([nm, int(q.sum()), f"{np.mean(np.abs(src - base)[q]):.2f}", _count_pairs(((src - base) * wr) > 0, q, pr),
                             f"{np.corrcoef((new - base)[q], (src - base)[q])[0, 1]:+.2f}", f3(jk(wayd(nm), q)), f2_(bypair(num, q)),
                             f"{int(np.sum((np.sign(new) != np.sign(base))[q]))} of {int(q.sum())}"])
            table(["notice", "runs", "mean size of the difference between the two unedited answers (logits)",
                   "pairs in which it has the direction of var4's value", "correlation of the edit's shift with it", "way of the answer, hidden cells",
                   "shift towards the paired prompt's answer (logits)", "answers that change sign"], rows)
            print("Differences of the way between two notices, by the kind of cell, the gate word and the direction of the edit (± "
                  "from leaving one pair out). Below zero: the edit carries the answer less far after the first notice.\n")
            cols = (("open cells", op), ("open, AND in the middle", op & isand), ("open, OR in the middle", op & ~isand),
                    ("open, the common value is written", op & odd), ("open, the rare value is written", op & ~odd),
                    ("hidden cells", ~op), ("hidden, AND in the middle", ~op & isand), ("hidden, OR in the middle", ~op & ~isand),
                    ("hidden, the common value is written", ~op & odd), ("hidden, the rare value is written", ~op & ~odd))
            rows = []
            for n1_, n0_ in (("no notice", "kept"), ("warned", "kept"), ("told", "kept"), ("warned", "told"), ("told", "no notice")):
                if n1_ in per and n0_ in per:
                    rows.append([f"`{n1_}` minus `{n0_}`"] + [f3(jk(lambda z: wayd(n1_)(z) - wayd(n0_)(z), q)) for _, q in cols])
            table(["notices"] + [c for c, _ in cols], rows)
            print("The open cells in logits: the gap between the two unedited answers of a pair and the shift of the answer towards the "
                  "paired prompt's (means; ± over pairs), each also as a share of its value after `" + ref + "`.\n")
            rows = []
            g0, s0 = np.mean(per[ref][1][op]), bypair(per[ref][0], op)[0]
            for nm in names:
                num, den = per[nm]
                rows.append([nm, f"{np.mean(den[op]):.2f}", f2_(bypair(num, op))[1:], f"{np.mean(den[op]) / g0:.2f}", f"{bypair(num, op)[0] / s0:.2f}"])
            table(["notice", "gap, open cells (logits)", "shift, open cells (logits)", "gap over the gap after `" + ref + "`",
                   "shift over the shift after `" + ref + "`"], rows)
            allr = np.all([right[nm][B] & right[nm][S] for nm in names], axis=0)
            q = op & allr
            if "warned" in per:
                print(f"On the {int(q.sum())} open-cell runs whose two prompts are answered correctly under all {len(names)} conditions, "
                      f"`warned` minus `{ref}` is " + f3(jk(lambda z: wayd("warned")(z) - wayd(ref)(z), q))
                      + (" and `told` minus `" + ref + "` is " + f3(jk(lambda z: wayd("told")(z) - wayd(ref)(z), q)) if "told" in per else "") + ".\n")
        if "plain_check" in r:
            print(f"Check: with no notice the script's prefix is the one of the chat runs above, and the first-turn answers of "
                  f"{len(r['plain_check']['prompts'])} prompts differ from the stored ones by {r['plain_check']['largest_difference']:.4f} at most.\n")


TABLES = [lm_screen, lm_behavior, lm_behavior_repeats, lm_trace, lm_paths, lm_probe, lm_probe_splits, lm_probe_runs, lm_ans, lm_ans_cells, lm_depth2, lm_depth2_edit, lm_cells, lm_anova, lm_lines, lm_ranges,
          lm_ranges_second_draw, lm_operands, lm_operands_cf, lm_window, lm_likeforlike, lm_output_terms, lm_threads, lm_run_threads, lm_inplace, tiny_behavior, tiny_seeds, tiny_named, tiny_role_routes, tiny_query_vars, tiny_wavefront, tiny_interventions, tiny_node_edges, tiny_downstream, tiny_single_layer, tiny_trace,
          tiny_own_line, tiny_trace_newlines, tiny_attention, tiny_development, big_behavior, big_forms, big_classes, big_direction, big_models, big_codes, big_tokens, big_last, big_geometry, big_usesites, big_dir_edit, big_swap, big_cross, big_input_summary, big_route, big_chain, big_noise,
          nl_readable, nl_shares, nl_split, nl_shape, nl_contrast, nl_draws, nl_write, nl_moves, nl_cross3, nl_tokens, nl_runs, nl_pairs, nl_write_sizes, nl_reader, nl_chat_states, nl_chat, nl_chat_axis, nl_chat_controls, nl_warn]

if __name__ == "__main__":
    want = sys.argv[1:]
    for t in TABLES:
        if not want or t.__name__ in want:
            t()
