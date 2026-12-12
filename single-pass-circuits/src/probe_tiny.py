"""Where and when is each variable's value linearly decodable in the trained small model?

For every layer and every token role on a line, fit a logistic-regression probe for a 0/1 target and
report held-out accuracy split by the depth of the variable.  Targets:
    own    the value of the variable the line defines
    ref    at an operand token (arg1/arg2): the value of the variable that operand names
    op1/op2  at the end of a gate line: the values of its first / second operand
"""
import argparse, json, os, random, sys
import numpy as np
import torch
from sklearn.linear_model import LogisticRegression
sys.path.insert(0, os.path.dirname(__file__))
from train_tiny import sample_train_circuit
from tiny_runner import load_tiny, run

GATE_ROLES = ["name", "gate", "arg1", "arg2", "nl"]
IN_ROLES = ["name", "val", "nl"]


def collect(model, circuits):
    """Rows of (circuit index, line, role, target name) -> features [L+1, d], with labels and metadata."""
    out = run(model, circuits, cache=True)
    feats, meta = [], []
    for ci, c in enumerate(circuits):
        vals, deps, eag = c.evaluate(), c.depths(), c.eager_depths()
        R, pos = out["resid"][ci], out["pos"][ci]
        for i in range(len(c)):
            roles = IN_ROLES if c.kinds[i] == "IN" else GATE_ROLES
            for role in roles:
                tg = {"own": vals[i]}
                if role in ("arg1", "arg2"):
                    j = c.args[i][0 if role == "arg1" else 1]
                    tg["ref"] = vals[j]
                if role == "nl" and c.kinds[i] != "IN":
                    tg["op1"], tg["op2"] = vals[c.args[i][0]], vals[c.args[i][1]]
                feats.append(R[:, pos[(i, role)]].numpy())
                meta.append(dict(ci=ci, line=i, role=role, kind=c.kinds[i], depth=deps[i], eager=eag[i], **tg))
    return np.stack(feats), meta


def fit_probe(Xtr, ytr, Xte):
    mu, sd = Xtr.mean(0), Xtr.std(0) + 1e-6
    clf = LogisticRegression(C=1.0, max_iter=2000)
    clf.fit((Xtr - mu) / sd, ytr)
    return clf.predict((Xte - mu) / sd), clf, mu, sd


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ckpt", required=True); ap.add_argument("--n", type=int, default=1500)
    ap.add_argument("--out", required=True); ap.add_argument("--seed", type=int, default=123)
    a = ap.parse_args()
    model = load_tiny(a.ckpt)
    rng = random.Random(a.seed)
    circuits = [sample_train_circuit(rng) for _ in range(a.n)]
    X, meta = collect(model, circuits)
    n_layers = X.shape[1]
    is_train = np.array([m["ci"] < 0.7 * a.n for m in meta])
    res = {}
    for role in GATE_ROLES + ["val"]:
        for target in ["own", "ref", "op1", "op2"]:
            sel = np.array([m["role"] == role and target in m for m in meta])
            if role in ("name", "colon", "nl"):
                pass
            if sel.sum() < 200:
                continue
            y = np.array([m[target] for m in meta if m["role"] == role and target in m])
            dep = np.array([m["depth"] for m in meta if m["role"] == role and target in m])
            kind = np.array([m["kind"] for m in meta if m["role"] == role and target in m])
            tr = is_train[sel]
            for l in range(n_layers):
                Xs = X[sel, l]
                pred, *_ = fit_probe(Xs[tr], y[tr], Xs[~tr])
                ok = pred == y[~tr]
                rec = dict(all=float(ok.mean()), n=int(ok.size))
                rec["by_depth"] = {int(d): [float(ok[dep[~tr] == d].mean()), int((dep[~tr] == d).sum())]
                                   for d in sorted(set(dep[~tr])) if (dep[~tr] == d).sum() >= 20}
                rec["by_kind"] = {k: float(ok[kind[~tr] == k].mean()) for k in sorted(set(kind[~tr]))}
                # XOR gates are the control for "the probe computes the gate itself from the operand values":
                # AND and OR of two values are linear threshold functions of them, XOR is not
                rec["by_depth_kind"] = {f"{int(d)}|{k}": [float(ok[(dep[~tr] == d) & (kind[~tr] == k)].mean()),
                                                           int(((dep[~tr] == d) & (kind[~tr] == k)).sum())]
                                        for d in sorted(set(dep[~tr])) for k in sorted(set(kind[~tr]))
                                        if ((dep[~tr] == d) & (kind[~tr] == k)).sum() >= 20}
                res[f"{role}|{target}|{l - 1}"] = rec
            print(role, target, " ".join(f"{res[f'{role}|{target}|{l - 1}']['all']:.2f}" for l in range(n_layers)), flush=True)
    json.dump(res, open(a.out, "w"))


if __name__ == "__main__":
    main()
