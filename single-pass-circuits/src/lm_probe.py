"""Linear readoffs of variable values in a pretrained LM, by layer, token role and gate depth.

Two readoffs per (layer, role):
  meandiff  sign((h - midpoint) . u), u = difference of class means   (the readoff used for interventions)
  logreg    logistic regression on standardised activations
Targets: 'own' = the value of the variable the line defines (at that line's tokens); 'ref' = the value of the
variable an operand token names; 'last' = the value of the last variable, read at the final prompt token;
'mid@ans' = the value of each non-final gate, read at the final prompt token ('mid0@ans', 'mid1@ans': the first and
the second non-final gate separately, so that no activation carries two labels).

Each (role, target) gets one probe fitted to all its rows, whatever the depth and gate type of the variable; "by"
splits that probe's test accuracy by (depth, kind).  "sub" holds a second set of probes, each fitted to and tested on
one (depth, kind) only (neither set bounds the other: for a depth-1 OR the pooled probe reads more at most layers).
Both carry the share of the larger class among the TEST rows, which is what the better constant guess gets there.

The test prompts are new as whole prompts only.  A token's state depends on the text before it, and the text up to a
token of the first gate lines often occurs in a training prompt too, so this split does not test a probe on new
states throughout.  --save_acts stores the gate lines' states with their text prefixes, and lm_probe_splits.py
refits the probes on splits that keep such repeats out of the test.
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
from sklearn.linear_model import LogisticRegression
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix, circuit_block
from lm import LM
from lm_tools import default_shots, run_circuits


def readoffs(Xtr, ytr, Xte, yte):
    """Xtr [n, d] float32.  Returns (meandiff acc, logreg acc, per-sample correctness of meandiff)."""
    m1, m0 = Xtr[ytr == 1].mean(0), Xtr[ytr == 0].mean(0)
    u = (m1 - m0) / (np.linalg.norm(m1 - m0) + 1e-9)
    mid = ((m1 + m0) / 2) @ u
    md = ((Xte @ u) > mid) == (yte == 1)
    mu, sd = Xtr.mean(0), Xtr.std(0) + 1e-6
    clf = LogisticRegression(C=0.1, max_iter=300)
    clf.fit((Xtr - mu) / sd, ytr)
    readoffs.n_iter, readoffs.max_iter = int(clf.n_iter_.max()), clf.max_iter  # for lm_probe_splits.py --iters_only
    lr = clf.predict((Xte - mu) / sd) == yte
    return md, lr


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=400)
    ap.add_argument("--n_in", type=int, default=3); ap.add_argument("--n_gates", type=int, default=2)
    ap.add_argument("--depth", type=int, default=2); ap.add_argument("--naming", default="seq")
    ap.add_argument("--layer_step", type=int, default=2); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--seed", type=int, default=11); ap.add_argument("--out", required=True)
    ap.add_argument("--all_used", type=int, default=1); ap.add_argument("--gates", default="AND,OR,XOR")
    ap.add_argument("--fmt", default="spec"); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--save_acts", default=None,
                    help="npz for the states at the gate word and the two operand tokens of every gate line")
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    lm.set_format(a.fmt)
    lm.set_prefix(make_prefix(default_shots(a.shots, naming=a.naming), fmt=a.fmt))
    rng = random.Random(a.seed)
    layers = list(range(0, lm.n_layers, a.layer_step))
    cs = [sample_circuit(rng, a.n_in, a.n_gates, out_depth=a.depth if a.depth > 0 else None, all_used=bool(a.all_used),
                         naming=a.naming, name_pool=range(1, 10), recency=0.3, gates=tuple(a.gates.split(",")))
          for _ in range(a.n)]
    t0 = time.time()
    out = run_circuits(lm, cs, cache=layers, roles=["name", "val", "gate", "arg1", "arg2", "nl", "ans"])
    ld = np.array(out["ld"]); ans = np.array([c.evaluate()[-1] for c in cs])
    pts = np.where(ld == 0, 0.5, (ld > 0) == (ans == 1))  # a logit difference of exactly 0 counts one half
    print(f"ran {len(cs)} prompts in {time.time() - t0:.0f}s; accuracy {pts.mean():.3f}; ties {int((ld == 0).sum())}", flush=True)
    if a.save_acts:
        X, cis, lines, roles, prefixes = [], [], [], [], []
        for ci, c in enumerate(cs):
            text, spans = circuit_block(c, fmt=lm.fmt)
            for i in range(len(c)):
                if c.kinds[i] == "IN":
                    continue
                for role in ("gate", "arg1", "arg2"):
                    X.append(out["resid"][ci][(i, role)].numpy().astype(np.float32))  # 16-bit model values, exact in float32
                    cis.append(ci); lines.append(i); roles.append(role)
                    prefixes.append(text[:spans[(i, role)][1]])  # the circuit's text up to the end of this token
        meta = dict(args=vars(a), layers=layers, ld=[float(v) for v in ld],
                    circuits=[dict(kinds=list(c.kinds), args=[list(x) if x else None for x in c.args],
                                   names=list(c.names), in_vals=[c.in_vals[i] if c.kinds[i] == "IN" else None
                                                                 for i in range(len(c))]) for c in cs])
        os.makedirs(os.path.dirname(a.save_acts) or ".", exist_ok=True)
        np.savez(a.save_acts, X=np.stack(X), ci=np.array(cis), line=np.array(lines), role=np.array(roles),
                 prefix=np.array(prefixes), meta=json.dumps(meta))
        print(f"saved {len(X)} token states to {a.save_acts}", flush=True)
    # train on the first 60% of the circuits; test on the rest, without prompts that also occur in the training set
    texts = [c.text() for c in cs]
    n_tr = int(0.6 * a.n)
    train_texts = set(texts[:n_tr])
    fresh = [ci >= n_tr and texts[ci] not in train_texts for ci in range(a.n)]
    print(f"{len(set(texts))} distinct prompts; {sum(fresh)} test prompts not in the training set", flush=True)
    rows = {}  # (role, target) -> list of (features [n_layers, d], y, depth, kind, ci)
    for ci, c in enumerate(cs):
        vals, deps = c.evaluate(), c.depths()
        for (i, role), h in out["resid"][ci].items():
            if i == "ans":
                rows.setdefault(("ans", "last"), []).append((h, vals[-1], deps[-1], c.kinds[-1], ci))
                last = len(c) - 1
                gi = 0
                for j in range(last):
                    if c.kinds[j] != "IN":
                        rows.setdefault(("ans", "mid@ans"), []).append((h, vals[j], deps[j], c.kinds[j], ci))
                        rows.setdefault(("ans", f"mid{gi}@ans"), []).append((h, vals[j], deps[j], c.kinds[j], ci))
                        gi += 1
                    else:
                        # inputs, read at the final token: by line index, and by how they reach the last gate
                        rows.setdefault(("ans", f"in{j}@ans"), []).append((h, vals[j], 0, "IN", ci))
                        how = "direct" if j in c.args[last] else ("via_gate" if j in c.ancestors(last) else "unused")
                        rows.setdefault(("ans", f"in_{how}@ans"), []).append((h, vals[j], 0, "IN", ci))
                continue
            rows.setdefault((role, "own"), []).append((h, vals[i], deps[i], c.kinds[i], ci))
            if role in ("arg1", "arg2"):
                j = c.args[i][0 if role == "arg1" else 1]
                rows.setdefault((role, "ref"), []).append((h, vals[j], deps[j], c.kinds[j], ci))
    res = {}
    for (role, target), lst in rows.items():
        X = torch.stack([r[0] for r in lst]).numpy().astype(np.float32)  # [n, layers, d]
        y = np.array([r[1] for r in lst]); dep = np.array([r[2] for r in lst]); kind = np.array([r[3] for r in lst])
        tr = np.array([r[4] < n_tr for r in lst])
        te = np.array([fresh[r[4]] for r in lst])
        if len(set(y[tr])) < 2 or te.sum() < 10:
            continue
        major = lambda v: float(max(v.mean(), 1 - v.mean()))
        subsets = [(d, k) for d in sorted(set(dep[te])) for k in sorted(set(kind[te]))]
        for li, l in enumerate(layers):
            md, lr = readoffs(X[tr, li], y[tr], X[te, li], y[te])
            rec = dict(meandiff=float(md.mean()), logreg=float(lr.mean()), n=int(md.size), majority=major(y[te]), by={}, sub={})
            for d, k in subsets:
                sel = (dep[te] == d) & (kind[te] == k)
                if sel.sum() >= 10:
                    rec["by"][f"{d}|{k}"] = [float(md[sel].mean()), float(lr[sel].mean()), int(sel.sum()), major(y[te][sel])]
                # the same subset with a probe of its own
                s_tr, s_te = tr & (dep == d) & (kind == k), te & (dep == d) & (kind == k)
                if len(subsets) > 1 and s_te.sum() >= 10 and min((y[s_tr] == 1).sum(), (y[s_tr] == 0).sum()) >= 8:
                    md2, lr2 = readoffs(X[s_tr, li], y[s_tr], X[s_te, li], y[s_te])
                    rec["sub"][f"{d}|{k}"] = [float(md2.mean()), float(lr2.mean()), int(s_te.sum()), major(y[s_te]), int(s_tr.sum())]
            res[f"{role}|{target}|{l}"] = rec
        print(role, target, "meandiff:", " ".join(f"{res[f'{role}|{target}|{l}']['meandiff']:.2f}" for l in layers), flush=True)
        print(role, target, "logreg:  ", " ".join(f"{res[f'{role}|{target}|{l}']['logreg']:.2f}" for l in layers), flush=True)
    json.dump(dict(args=vars(a), layers=layers, res=res), open(a.out, "w"))


if __name__ == "__main__":
    main()
