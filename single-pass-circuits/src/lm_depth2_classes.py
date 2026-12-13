"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  does a token hold the middle gate's VALUE, or the count of
its operands that are 1?  Read off the saved, unedited states of lm_depth2.py; no model is run.

Why the count is the alternative.  AND, OR and XOR are all functions of the count a + b: AND merges the counts 0 and 1,
OR merges 1 and 2, XOR merges 0 and 2.  A token that holds the count on one direction lets a linear probe with a
threshold read AND and OR without error, and lets later layers compute any of the forms, without any gate having been
computed at that token.  The two differ in what the state distinguishes.  With c held fixed, a state that holds only
the gate's value takes two values over the four assignments of (a, b); a count takes three, equally spaced on a line;
separate codes for a and b take four, on a parallelogram.

For each token, layer and form, over the groups of the form (a group is a placement of the lines: all 8 assignments):
  share[G]     the share of the state's variance over the four assignments of (a, b), within each value of c and pooled,
               that the value of the gate G on (a, b) accounts for (the classes' means against the points).  It is 1
               for the form's own gate if the token holds that gate's value and nothing else about (a, b).  References
               (--selftest prints them from made-up states): a stored value of AND gives 1 for AND, 1/9 for OR and
               1/3 for XOR, and a stored value of OR the same with AND and OR exchanged; a count on one direction
               gives 2/3 for AND, 2/3 for OR and 0 for XOR; separate, orthogonal, equally long codes for a and b give
               1/3, 1/3 and 0.  So the mark of a stored value is the gap between the form's own gate and the other.
  t            where the mean state of the count 1 lies between the states of the counts 0 and 2, along the line that
               joins them: 0.5 for a count, 0 if the count 1 looks like the count 0 (an AND), 1 if it looks like the
               count 2 (an OR)
  off          how far that mean lies off the line, in units of the distance between the counts 0 and 2 (an XOR, or
               an "exactly one" feature, moves it off the line)
  ab_split     the distance between the two assignments with count 1, (1, 0) and (0, 1), in the same units: how much
               the token tells the operands apart
The same quantities are given for the logit difference (a scalar, so `off` is zero and `share` is that of
lm_depth2_forms.py).

  python src/lm_depth2_classes.py --acts runs/acts/coder3b_depth2.npz --out results/lm_depth2_classes_coder3b.json
  python src/lm_depth2_classes.py --selftest 1      the reference values above, on made-up states
"""
import argparse, json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from circuits import GATE_FN

GATES = ("AND", "OR", "XOR")
POSITIONS = ("mid_arg2", "mid_nl", "mid_use", "c_use", "out_nl", "ans")


def class_stats(H, av, bv):
    """H [4, ...]: a quantity at the four assignments of (a, b), in any order; av, bv [4] the two bits.
    -> total sum of squares [...], within-class sums of squares {gate: [...]}, and the three geometric numbers' parts.
    The leading axis is the assignment; the last axis (if H has more than one) is the state's dimension."""
    H = np.asarray(H, dtype=np.float64)
    vec = H.ndim > 1
    sq = (lambda x: (x ** 2).sum(-1)) if vec else (lambda x: x ** 2)
    tot = sq(H - H.mean(0)).sum(0)
    within = {}
    for g in GATES:
        gv = np.array([GATE_FN[g](int(p), int(q)) for p, q in zip(av, bv)])
        w = 0.0
        for v in (0, 1):
            if (gv == v).any():
                w = w + sq(H[gv == v] - H[gv == v].mean(0)).sum(0)
        within[g] = w
    n1 = av + bv
    m0, m2 = H[n1 == 0][0], H[n1 == 2][0]
    ones = H[n1 == 1]
    m1 = ones.mean(0)
    d = m2 - m0
    dd = (d * d).sum(-1) if vec else d * d
    t = ((m1 - m0) * d).sum(-1) / dd if vec else (m1 - m0) * d / dd
    resid = (m1 - m0) - (t[..., None] * d if vec else t * d)
    off2 = sq(resid) / dd
    split2 = sq(ones[0] - ones[1]) / dd
    return tot, within, t, off2, split2


def analyse(z):
    g1, g2, la, lb, lc, slot, vals = z["g1"], z["g2"], z["a"], z["b"], z["c"], z["slot"], z["vals"]
    n = len(g1)
    keys = sorted({(g1[i], g2[i], int(la[i]), int(lb[i]), int(slot[i])) for i in range(n)})
    sel = {k: np.where((g1 == k[0]) & (g2 == k[1]) & (la == k[2]) & (lb == k[3]) & (slot == k[4]))[0] for k in keys}
    forms = sorted({f"{k[0]}>{k[1]}" for k in keys})
    res = dict(n=n, forms=forms, positions=[p for p in POSITIONS if "X_" + p in z], gates=list(GATES), act={}, ld={})

    def run(get):
        """get(idx) -> the quantity at the prompts idx [4, ...].  -> per form: share, t, off, ab_split."""
        out = {}
        for f in forms:
            tot, within = 0.0, {g: 0.0 for g in GATES}
            ts, offs, splits = [], [], []
            for k in [k for k in keys if f"{k[0]}>{k[1]}" == f]:
                i_ = sel[k]
                for c_ in (0, 1):
                    idx = i_[vals[i_, lc[i_]] == c_]
                    assert len(idx) == 4
                    T, W, t, off2, split2 = class_stats(get(idx), vals[idx, la[idx]], vals[idx, lb[idx]])
                    tot = tot + T
                    for g in GATES:
                        within[g] = within[g] + W[g]
                    ts.append(t); offs.append(np.sqrt(off2)); splits.append(np.sqrt(split2))
            out[f] = dict(share={g: (1.0 - within[g] / tot).tolist() for g in GATES},
                          t=np.mean(ts, 0).tolist(), t_sd=np.std(ts, 0).tolist(),
                          off=np.mean(offs, 0).tolist(), ab_split=np.mean(splits, 0).tolist())
        return out

    ld = z["ld"].astype(np.float64)
    res["ld"] = run(lambda idx: ld[idx])
    for pos in res["positions"]:
        X = z["X_" + pos]
        res["act"][pos] = run(lambda idx: X[idx].astype(np.float64))        # [4, layers, d]
        res["n_layers"] = int(X.shape[1])
    return res


def selftest(d=64, seed=0):
    """The reference values of the module text, on made-up states: a stored gate value, a count on one direction,
    separate codes for a and b, and the count with noise.  Prints the shares and t; returns True if they are as stated."""
    rng = np.random.default_rng(seed)
    av, bv = np.array([0, 0, 1, 1]), np.array([0, 1, 0, 1])
    u, w = rng.standard_normal(d), rng.standard_normal(d)
    w -= (w @ u) / (u @ u) * u; w *= np.linalg.norm(u) / np.linalg.norm(w)        # orthogonal to u and as long
    base = rng.standard_normal(d)
    cases = {
        "the value of AND on one direction": (base + np.outer(av & bv, u), dict(AND=1.0, OR=1 / 9, XOR=1 / 3), 0.0),
        "the value of OR on one direction": (base + np.outer(av | bv, u), dict(AND=1 / 9, OR=1.0, XOR=1 / 3), 1.0),
        "the value of XOR on one direction": (base + np.outer(av ^ bv, u), dict(AND=1 / 3, OR=1 / 3, XOR=1.0), None),
        "the count a + b on one direction": (base + np.outer(av + bv, u), dict(AND=2 / 3, OR=2 / 3, XOR=0.0), 0.5),
        "separate codes for a and b, orthogonal and equally long": (base + np.outer(av, u) + np.outer(bv, w), dict(AND=1 / 3, OR=1 / 3, XOR=0.0), 0.5),
    }
    ok = True
    for name, (H, want, t_want) in cases.items():
        with np.errstate(invalid="ignore", divide="ignore"):
            tot, within, t, off2, split2 = class_stats(H, av, bv)
        share = {g: 1.0 - within[g] / tot for g in GATES}
        good = all(abs(share[g] - want[g]) < 1e-9 for g in GATES) and (t_want is None or abs(t - t_want) < 1e-9)
        ok &= good
        tail = f"   t {t:.3f}   off the line {np.sqrt(off2):.3f}" if t_want is not None else "   (t is undefined: the counts 0 and 2 coincide)"
        print(f"{'PASS' if good else 'FAIL'}  {name}: share " + " ".join(f"{g} {share[g]:.3f}" for g in GATES) + tail)
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", default=""); ap.add_argument("--out", default="")
    ap.add_argument("--selftest", type=int, default=0)
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    z = np.load(a.acts, allow_pickle=True)
    res = analyse(z)
    res["args"] = vars(a)
    json.dump(res, open(a.out, "w"))
    NL = res["n_layers"]
    ls = sorted({int(round(x * (NL - 1))) for x in (0.2, 0.35, 0.5, 0.65, 0.8, 1.0)})
    for f in res["forms"]:
        d = res["ld"][f]
        print(f"logit difference {f}: share " + " ".join(f"{g} {d['share'][g]:.2f}" for g in GATES) + f"   t {d['t']:.2f}", flush=True)
    print("layers " + " ".join(str(l) for l in ls))
    for pos in res["positions"]:
        for f in res["forms"]:
            d = res["act"][pos][f]
            own = f.split(">")[0]
            print(f"{pos:8s} {f:7s} share own ({own}) " + " ".join(f"{d['share'][own][l]:.2f}" for l in ls)
                  + "   other " + " ".join(f"{d['share']['OR' if own == 'AND' else 'AND'][l]:.2f}" for l in ls)
                  + "   XOR " + " ".join(f"{d['share']['XOR'][l]:.2f}" for l in ls)
                  + "   t " + " ".join(f"{d['t'][l]:.2f}" for l in ls) + "   off " + " ".join(f"{d['off'][l]:.2f}" for l in ls)
                  + "   ab_split " + " ".join(f"{d['ab_split'][l]:.2f}" for l in ls), flush=True)


if __name__ == "__main__":
    main()
