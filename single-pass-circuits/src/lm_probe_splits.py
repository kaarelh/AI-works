"""The gate-line probes of lm_probe.py refitted on splits that keep repeats out of the test.  No model is loaded:
the script reads the states that `lm_probe.py --save_acts` stored.

lm_probe.py tests a probe on prompts that do not occur in its training set.  That does not make the test states
new.  (1) A token's state depends only on the text before it, and the text up to a token of the first gate lines
often occurs in a training prompt too; the probe then meets a state it was fitted on.  (2) All 16 assignments of
the four inputs and all pairs of lines occur in the training set, so a probe with more dimensions than cases can
learn which combinations give 1 without the state holding the gate's value.

Probes (the ones the report quotes), each fitted per layer with lm_probe.readoffs (class-mean direction, and
logistic regression on standardised states with C = 0.1):
  lookup        at the first operand token of a depth-1 gate's line: the value of the input it names
  own_arg2_K    at the last operand token of a depth-1 gate's own line: the gate's value (K = AND, OR, XOR)
  own_gate_K    the same at the gate word, before any operand has been named

Splits:
  A  "prompt"   lm_probe.py's split (first 60% of the circuits against later prompts that are not among them),
                with the test cases divided into those whose text up to the token equals that of a training
                case ("seen") and the others ("new")
  B  "combo"    leave one combination out: a combination is the unordered pair of input lines a gate reads with
                the two values on them (24 of them).  The probe is fitted to the cases of the 23 others and
                tested on the cases of the one left out, whose gate value it has therefore never seen for these
                lines and values.  All test cases of a fold have the same label.
  C  "pair"     leave one unordered pair of input lines out (6 folds)
  D  "named"    for the look-up: leave out the cases whose first operand token names one input line (4 folds)
The splits B, C and D use all circuits of the run.  At an operand token a test case never shares its text prefix
with a training case there, because the prefix contains the operands that the token and its predecessors name
(asserted).  At the gate word no operand has been named, the same prefix occurs with several combinations, and the
probe can only use what the state holds before the operands are read: that row is the control.

For every split the file also stores what the better-informed constant guess would get: the share of test cases
that have the more frequent label of the probe's own training fold ("prior").  In B that share is 0 for XOR by
construction (two of the four pairs of values give 1, so the left-out fold's label is the rarer one among the cases
that remain), and for AND and OR it is the share of the gate's more frequent value among all cases (0.74 and 0.76),
so the level to compare with is not 0.5.
"""
import os
for _v in ("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "MKL_NUM_THREADS"):
    os.environ.setdefault(_v, "1")
import argparse, json, sys
from multiprocessing import Pool
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from circuits import Circuit
from lm_probe import readoffs

G = {}


def _fit(job):
    key, li, tr, te = job
    X, y = G["X"], G["y"][key[1]]
    md, lr = readoffs(X[tr, li].astype(np.float32), y[tr], X[te, li].astype(np.float32), y[te])
    prior = int(y[tr].mean() > 0.5)  # the more frequent label of the training fold (a tie counts as 0)
    return key, li, te, md, lr, (y[te] == prior)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--check", default=None, help="result file of lm_probe.py: split A must reproduce its numbers")
    ap.add_argument("--workers", type=int, default=3)
    ap.add_argument("--counts_only", action="store_true",
                    help="fit nothing: write only the counts of repeated prefixes and repeated combinations under the prompt split")
    ap.add_argument("--iters_only", action="store_true",
                    help="fit the prompt split in this process and write the iteration counts of the logistic regression")
    a = ap.parse_args()
    z = np.load(a.acts)
    meta = json.loads(str(z["meta"]))
    layers = meta["layers"]
    ci = z["ci"]; line = z["line"]; role = z["role"].astype(str); prefix = z["prefix"].astype(str)
    cs = [Circuit(m["names"], m["kinds"], [tuple(x) if x else None for x in m["args"]], m["in_vals"])
          for m in meta["circuits"]]
    n = len(cs)
    vals = [c.evaluate() for c in cs]; deps = [c.depths() for c in cs]
    T = len(ci)
    depth = np.array([deps[ci[t]][line[t]] for t in range(T)])
    kind = np.array([cs[ci[t]].kinds[line[t]] for t in range(T)])
    own = np.array([vals[ci[t]][line[t]] for t in range(T)])
    args_ = [cs[ci[t]].args[line[t]] for t in range(T)]
    d1 = depth == 1
    assert all(cs[ci[t]].kinds[j] == "IN" for t in range(T) if d1[t] for j in args_[t]), "a depth-1 gate reads inputs"
    named = np.array([args_[t][0] for t in range(T)])  # the line the first operand token names
    ref = np.array([vals[ci[t]][args_[t][0]] for t in range(T)])
    pair = [tuple(sorted(args_[t])) for t in range(T)]
    combo = [(pair[t], tuple(vals[ci[t]][j] for j in pair[t])) for t in range(T)]
    pairs = sorted({pair[t] for t in range(T) if d1[t]}); combos = sorted({combo[t] for t in range(T) if d1[t]})
    pair_id = np.array([pairs.index(p) if p in pairs else -1 for p in pair])
    combo_id = np.array([combos.index(c) if c in combos else -1 for c in combo])
    # which gate line of the circuit: 0 for the first, 1 for the second
    first_gate = np.array([min(i for i, k in enumerate(c.kinds) if k != "IN") for c in cs])
    gpos = line - first_gate[ci]

    probes, y = {}, {}
    probes["lookup"] = np.where(d1 & (role == "arg1"))[0]; y["lookup"] = ref
    for K in ("AND", "OR", "XOR"):
        probes[f"own_arg2_{K}"] = np.where(d1 & (role == "arg2") & (kind == K))[0]; y[f"own_arg2_{K}"] = own
        probes[f"own_gate_{K}"] = np.where(d1 & (role == "gate") & (kind == K))[0]; y[f"own_gate_{K}"] = own
    # split A, as in lm_probe.py
    texts = [c.text() for c in cs]
    n_tr = int(0.6 * n); train_texts = set(texts[:n_tr])
    fresh = np.array([i >= n_tr and texts[i] not in train_texts for i in range(n)])
    if a.counts_only:
        # What the prompt split of lm_probe.py lets a probe repeat: a text prefix of the fit, or a combination of the fit.
        counts = {}
        d2 = depth == 2
        sets = dict(probes)
        for K in ("AND", "OR", "XOR"):
            sets[f"named_d1_{K}_at_arg1_of_depth2"] = np.where(d2 & (role == "arg1") & np.array(
                [cs[ci[t]].kinds[args_[t][0]] == K for t in range(T)]))[0]
            sets[f"depth2_own_arg2_{K}"] = np.where(d2 & (role == "arg2") & (kind == K))[0]
        for name, rows in sets.items():
            tr, te = rows[ci[rows] < n_tr], rows[fresh[ci[rows]]]
            trp = set(prefix[tr])
            c = dict(n_train=int(len(tr)), n_test=int(len(te)), test_with_training_prefix=int(sum(prefix[t] in trp for t in te)))
            if name.startswith("own_arg2"):
                full = lambda t: (pair[t], tuple(cs[ci[t]].in_vals))
                trc, trf = {combo[t] for t in tr}, {full(t) for t in tr}
                c.update(combinations_in_training=len(trc), combinations=len(combos),
                         test_with_training_combination=int(sum(combo[t] in trc for t in te)),
                         test_with_training_pair_and_assignment=int(sum(full(t) in trf for t in te)))
            counts[name] = c
            print(name, c, flush=True)
        json.dump(dict(args=vars(a), run_args=meta["args"], n_circuits=n, n_distinct_prompts=len(set(texts)),
                       n_train_prompts=n_tr, n_test_prompts=int(fresh.sum()), counts=counts), open(a.out, "w"))
        return
    X = z["X"]
    if a.iters_only:
        # How the logistic regression of the prompt split ends: its iteration count against the limit, and whether
        # scikit-learn warns that it did not converge (referee G, finding 3).
        import warnings
        from sklearn.exceptions import ConvergenceWarning
        fits = {}
        for name, rows in probes.items():
            tr, te = rows[ci[rows] < n_tr], rows[fresh[ci[rows]]]
            for li in range(len(layers)):
                with warnings.catch_warnings(record=True) as caught:
                    warnings.simplefilter("always")
                    _md, lr = readoffs(X[tr, li].astype(np.float32), y[name][tr], X[te, li].astype(np.float32), y[name][te])
                fits[f"{name}|{layers[li]}"] = dict(
                    n_iter=readoffs.n_iter, right=int(lr.sum()), n=int(len(te)),
                    warned=bool(any(issubclass(c.category, ConvergenceWarning) for c in caught)))
            print(name, max(v["n_iter"] for k, v in fits.items() if k.startswith(name + "|")), flush=True)
        json.dump(dict(args=vars(a), run_args=meta["args"], max_iter=readoffs.max_iter, fits=fits), open(a.out, "w"))
        return
    jobs, folds = [], {}
    for name, rows in probes.items():
        tr, te = rows[ci[rows] < n_tr], rows[fresh[ci[rows]]]
        folds[("prompt", name)] = [(tr, te)]
        group = {"combo": combo_id, "pair": pair_id}
        if name == "lookup":
            group = {"named": named}
        for split, gid in group.items():
            folds[(split, name)] = [(rows[gid[rows] != g], rows[gid[rows] == g]) for g in sorted(set(gid[rows]))]
    for key, fl in folds.items():
        for tr, te in fl:
            assert not set(ci[tr]) & set(ci[te]) or key[0] != "prompt"
            if key[0] != "prompt" and not key[1].startswith("own_gate"):
                # at an operand token the text names the operand, so a left-out fold shares no prefix with its training fold.
                # At the gate word no operand has been named and prefixes do repeat: that is what makes it the control.
                assert not set(prefix[tr]) & set(prefix[te]), key
            for li in range(len(layers)):
                jobs.append((key, li, tr, te))
    print(f"{T} token states, {n} circuits, {len(pairs)} pairs of lines, {len(combos)} combinations, "
          f"{len(jobs)} fits", flush=True)
    G["X"], G["y"] = X, y
    got = {}
    with Pool(a.workers) as pool:
        for k, (key, li, te, md, lr, pr) in enumerate(pool.imap(_fit, jobs, chunksize=8)):
            got.setdefault((key, li), []).append((te, md, lr, pr))
            if k % 500 == 0:
                print(f"  fit {k} of {len(jobs)}", flush=True)

    res = {}
    for (split, name), fl in folds.items():
        out = dict(n_folds=len(fl), n_test=int(sum(len(te) for _tr, te in fl)), layers={})
        rows = probes[name]
        tr0 = fl[0][0]
        seen_prefixes = set(prefix[tr0])
        for li, l in enumerate(layers):
            parts = got[((split, name), li)]
            te = np.concatenate([p[0] for p in parts]); md = np.concatenate([p[1] for p in parts])
            lr = np.concatenate([p[2] for p in parts]); pr = np.concatenate([p[3] for p in parts])
            major = lambda v: float(max(v.mean(), 1 - v.mean())) if len(v) else float("nan")
            rec = dict(meandiff=float(md.mean()), logreg=float(lr.mean()), prior=float(pr.mean()), n=int(len(te)),
                       majority=major(y[name][te]))
            if split == "prompt":
                seen = np.array([p in seen_prefixes for p in prefix[te]])
                for tag, sel in (("seen", seen), ("new", ~seen)):
                    rec[tag] = dict(n=int(sel.sum()), meandiff=float(md[sel].mean()), logreg=float(lr[sel].mean()),
                                    prior=float(pr[sel].mean()), majority=major(y[name][te][sel]),
                                    by_gate_line={str(g): [int((sel & (gpos[te] == g)).sum()),
                                                           float(lr[sel & (gpos[te] == g)].mean())
                                                           if (sel & (gpos[te] == g)).any() else None] for g in (0, 1)})
            else:
                # folds whose cases are mostly right, and the accuracy by the label of the fold's cases
                fold_right = [float(p[2].mean()) for p in parts]
                rec["folds_right"] = int(sum(f > 0.5 for f in fold_right)); rec["fold_acc"] = fold_right
                rec["by_label"] = {str(v): [int((y[name][te] == v).sum()), float(lr[y[name][te] == v].mean()),
                                            float(md[y[name][te] == v].mean())] for v in (0, 1)
                                   if (y[name][te] == v).any()}
                rec["by_gate_line"] = {str(g): [int((gpos[te] == g).sum()), float(lr[gpos[te] == g].mean())]
                                       for g in (0, 1)}
            out["layers"][str(l)] = rec
        if split != "prompt":
            out["fold_names"] = ([f"lines {p[0] + 1},{p[1] + 1} values {v[0]},{v[1]}" for p, v in combos] if split == "combo"
                                 else [f"lines {p[0] + 1},{p[1] + 1}" for p in pairs] if split == "pair"
                                 else [f"line {g + 1}" for g in sorted(set(named[rows]))])
            out["fold_n"] = [int(len(te)) for _tr, te in fl]
        res[f"{split}|{name}"] = out
        print(split, name, "n", out["n_test"], "logreg:",
              " ".join(f"{out['layers'][str(l)]['logreg']:.2f}" for l in layers), flush=True)

    if a.check:
        ref_res = json.load(open(a.check))["res"]
        stored = {"lookup": ("arg1|ref", "0|IN")}
        for K in ("AND", "OR", "XOR"):
            stored[f"own_arg2_{K}"] = ("arg2|own", f"1|{K}"); stored[f"own_gate_{K}"] = ("gate|own", f"1|{K}")
        worst, cnt, differ = 0.0, 0, []
        for name, (rk, sk) in stored.items():
            for l in layers:
                s = ref_res[f"{rk}|{l}"]["sub"].get(sk)
                if s is None:
                    continue
                mine = res[f"prompt|{name}"]["layers"][str(l)]
                assert s[2] == mine["n"], (name, l, s[2], mine["n"])
                assert abs(s[0] - mine["meandiff"]) < 1e-9 and abs(s[3] - mine["majority"]) < 1e-9, (name, l)
                d = abs(s[1] - mine["logreg"])   # the logistic regression is iterative; a case on its boundary can fall either way
                if d > 1e-9:
                    differ.append(dict(probe=name, layer=l, stored=s[1], here=mine["logreg"], cases=round(d * mine["n"])))
                worst = max(worst, d)
                cnt += 1
        print(f"split A against {a.check}: {cnt} (probe, layer) entries compared; class-mean readoff and constant guess equal in "
              f"all; logistic regression differs in {len(differ)}: {differ}", flush=True)
        check = dict(file=os.path.basename(a.check), entries=cnt, largest_difference=worst, differ=differ)
    json.dump(dict(args=vars(a), run_args=meta["args"], layers=layers, n_circuits=n,
                   n_distinct_prompts=len(set(texts)), check=check if a.check else None, res=res), open(a.out, "w"))


if __name__ == "__main__":
    main()
