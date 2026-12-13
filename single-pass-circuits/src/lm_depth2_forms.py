"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b)  over three inputs, for every pair of gate words from AND, OR
and XOR: every prompt of each form, unedited, and the exact dependence of the logit difference on the three inputs.

lm_depth2.py does this for the two forms AND>OR and OR>AND and looks at the states as well.  Those two forms cannot
tell a gate from a threshold on a weighted count of the inputs, because each of them is such a threshold:
(a AND b) OR c = [a + b + 2c >= 2],  (a OR b) AND c = [a + b + 2c >= 3].  A form with an XOR is not: the best
threshold on a weighted count gets 7 of the 8 assignments right with one XOR and 6 of 8 for XOR>XOR (enumerated below),
so the accuracy alone separates little and the cells and the terms have to be read.  With an XOR as the last gate the
middle gate's value is never hidden by the other operand, and the single inputs a and b have no term of their own in
the answer (for AND>XOR and OR>XOR the answer's terms are c, ac, bc and abc, each a quarter of the variance).

A form is a pair of gate words G1>G2.  A group is a form, an ordered pair of input lines for the middle gate, and the
slot of the middle gate in the last gate line: 12 groups per form, each with all 8 input assignments, so 96 prompts per
form and 864 in all (--pairs unordered keeps the 3 pairs with the lower line first: 48 per form, 432 in all).  Within
a group the logit difference is an exact sum over the 7 non-empty subsets S of the inputs of a term c_S times
(-1)^(number of inputs in S that are 1); nothing is fitted.  Subsets are named by role: a and b are the operands of
the middle gate, c is the other operand of the last gate.

Reported for each form:
  accuracy              share of the prompts with the right sign (a tie counts one half), and by the cell (mid, c)
  terms                 the mean term of each subset over the groups, next to the term of the circuit's own answer
  share_single          share of the variance of the logit difference (over the 8 assignments, summed over groups)
                        in the single inputs a, b and c
  cos_with_circuit      cosine between the model's 7 terms and the circuit's, per group, averaged
  r2_answer             the squared cosine: the share of the variance that the best multiple of the right answer explains
  best_count_acc        the best accuracy any weighted count of the three inputs with a threshold reaches on the form,
                        by enumeration: 1 for the four forms of AND and OR, 0.875 with one XOR, 0.75 for XOR>XOR
  level2                the interaction between the middle gate's VALUE and c in the logit difference,
                        ld(1,1) - ld(1,0) - ld(0,1) + ld(0,0) over the cell means, which is positive for a last AND,
                        negative for a last OR and (most strongly) for a last XOR
  mid_share             Does the answer depend on a and b through the middle gate's value alone?  Every form here is
                        some function of the count a + b and of c, so getting the answers right does not show a stored
                        gate value.  A stored value merges two of the three counts (AND: 0 with 1; OR: 1 with 2; XOR: 0
                        with 2), so with c held fixed the logit difference would take two values over the four
                        assignments of (a, b).  mid_share[G] is the share of the variance of the logit difference over
                        (a, b), within each value of c and pooled over c and the groups, that the value of the gate G
                        on (a, b) accounts for.  For the form's own middle gate it is 1 if the answer depends on (a, b)
                        through the gate's value alone (and then 1/9 for the other of AND and OR, 1/3 for XOR).  An
                        answer that is linear in the count gives 2/3 for AND, 2/3 for OR and 0 for XOR whatever the
                        form's gate.

  python src/lm_depth2_forms.py --model <model or .gguf file> --out results/lm_depth2_forms_<tag>.json
"""
import argparse, itertools, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from circuits import Circuit, GATE_FN
from lm_depth2 import SUBSETS, walsh3, cos, mean

GATES = ("AND", "OR", "XOR")


def all_circuits(forms, ordered=True):
    """Every circuit of the given forms, with what each line is.  Lines 0-2 are the inputs, 3 the middle gate, 4 the last."""
    cs, meta = [], []
    for g1, g2 in forms:
        for a_, b_ in itertools.permutations(range(3), 2):
            if not ordered and a_ > b_:
                continue
            c_ = 3 - a_ - b_
            for slot in (0, 1):
                for vals in itertools.product((0, 1), repeat=3):
                    args = [None, None, None, (a_, b_), (3, c_) if slot == 0 else (c_, 3)]
                    cs.append(Circuit([1, 2, 3, 4, 5], ["IN", "IN", "IN", g1, g2], args, list(vals) + [None, None]))
                    meta.append(dict(g1=g1, g2=g2, a=a_, b=b_, c=c_, slot=slot, vals=list(vals)))
    return cs, meta


def best_count_accuracy(g1, g2):
    """The best accuracy of sign(w_a a + w_b b + w_c c - t) over the 8 assignments of (a, b, c), for the answer
    G2(G1(a, b), c): enumerated over the linear threshold functions of three inputs with small integer weights
    (weights in -3..3 and half-integer thresholds reach every linear threshold function of three inputs)."""
    V = np.array(list(itertools.product((0, 1), repeat=3)))
    y = np.array([GATE_FN[g2](GATE_FN[g1](a, b), c) for a, b, c in V])
    best = 0.0
    for w in itertools.product(range(-3, 4), repeat=3):
        s = V @ np.array(w)
        for t in np.arange(-9.5, 10, 1.0):
            best = max(best, float(((s > t) == (y == 1)).mean()))
    return best


def analyse(ld, meta, args):
    ld = np.asarray(ld, dtype=np.float64)
    n = len(ld)
    g1 = np.array([m["g1"] for m in meta]); g2 = np.array([m["g2"] for m in meta])
    la = np.array([m["a"] for m in meta]); lb = np.array([m["b"] for m in meta]); lc = np.array([m["c"] for m in meta])
    slot = np.array([m["slot"] for m in meta]); vals = np.array([m["vals"] for m in meta])
    keys = sorted({(g1[i], g2[i], int(la[i]), int(lb[i]), int(slot[i])) for i in range(n)})
    sel = {k: np.where((g1 == k[0]) & (g2 == k[1]) & (la == k[2]) & (lb == k[3]) & (slot == k[4]))[0] for k in keys}
    assert all(len(v) == 8 for v in sel.values())
    roles = {k: (k[2], k[3], 3 - k[2] - k[3]) for k in keys}
    form = lambda k: f"{k[0]}>{k[1]}"
    forms = [f"{a}>{b}" for a in GATES for b in GATES if any(form(k) == f"{a}>{b}" for k in keys)]
    ans = np.array([GATE_FN[g2[i]](GATE_FN[g1[i]](vals[i, la[i]], vals[i, lb[i]]), vals[i, lc[i]]) for i in range(n)])
    mid = np.array([GATE_FN[g1[i]](vals[i, la[i]], vals[i, lb[i]]) for i in range(n)])
    cval = np.array([vals[i, lc[i]] for i in range(n)])
    pts = np.where(ld == 0, 0.5, (ld > 0) == (ans == 1))
    res = dict(args=args, n=n, n_groups=len(keys), forms=forms, subsets=list(SUBSETS), accuracy=float(pts.mean()),
               n_ties=int((ld == 0).sum()), mean_abs_ld=float(np.abs(ld).mean()), form={}, groups={},
               raw=[[float(ld[i]), int(ans[i]), f"{g1[i]}>{g2[i]}", int(la[i]), int(lb[i]), int(slot[i]),
                     "".join(str(int(v)) for v in vals[i])] for i in range(n)])
    L, Lc = {}, {}
    for k in keys:
        L[k] = {s: float(v) for s, v in walsh3(ld[sel[k]], vals[sel[k]], roles[k]).items()}
        Lc[k] = {s: float(v) for s, v in walsh3(ans[sel[k]].astype(float), vals[sel[k]], roles[k]).items()}
        v_m, v_c = np.array([L[k][s] for s in SUBSETS]), np.array([Lc[k][s] for s in SUBSETS])
        res["groups"]["|".join(str(x) for x in k)] = dict(
            accuracy=float(pts[sel[k]].mean()), terms=L[k], circuit=Lc[k], variance=float((v_m ** 2).sum()),
            cos_with_circuit=cos(v_m, v_c), mean_ld=float(ld[sel[k]].mean()))
    for f in forms:
        ks = [k for k in keys if form(k) == f]
        idx = np.concatenate([sel[k] for k in ks])
        M = np.array([[L[k][s] for s in SUBSETS] for k in ks]); C = np.array([[Lc[k][s] for s in SUBSETS] for k in ks])
        cs_ = [cos(M[j], C[j]) for j in range(len(ks))]
        cell = {}
        for m_ in (0, 1):
            for c_ in (0, 1):
                s = idx[(mid[idx] == m_) & (cval[idx] == c_)]
                cell[f"{m_}{c_}"] = dict(n=int(len(s)), ld=float(ld[s].mean()), right=float(pts[s].mean()), answer=int(ans[s][0]))
        # per group: the interaction of the middle gate's value with c (cell means within the group, then averaged)
        lv2 = []
        for k in ks:
            i_ = sel[k]
            mm = {(m_, c_): ld[i_][(mid[i_] == m_) & (cval[i_] == c_)] for m_ in (0, 1) for c_ in (0, 1)}
            if all(len(v) for v in mm.values()):
                lv2.append(float(mm[(1, 1)].mean() - mm[(1, 0)].mean() - mm[(0, 1)].mean() + mm[(0, 0)].mean()))
        g1_, g2_ = f.split(">")
        # the share of the variance over (a, b), within c, that each gate's value on (a, b) accounts for
        tot, within = 0.0, {g: 0.0 for g in GATES}
        counts = {(c_, n1): [] for c_ in (0, 1) for n1 in (0, 1, 2)}       # by c and the count a + b: group means
        for k in ks:
            i_ = sel[k]
            av, bv = vals[i_, la[i_]], vals[i_, lb[i_]]
            for c_ in (0, 1):
                m_ = cval[i_] == c_
                x = ld[i_][m_]
                tot += float(((x - x.mean()) ** 2).sum())
                for g in GATES:
                    gv = np.array([GATE_FN[g](int(p), int(q)) for p, q in zip(av[m_], bv[m_])])
                    for v in (0, 1):
                        if (gv == v).any():
                            within[g] += float(((x[gv == v] - x[gv == v].mean()) ** 2).sum())
                for n1 in (0, 1, 2):
                    counts[(c_, n1)].append(float(x[(av[m_] + bv[m_]) == n1].mean()))
        mid_share = {g: (1.0 - within[g] / tot) if tot > 0 else float("nan") for g in GATES}
        by_count = {f"c{c_}|{n1}": mean(v) for (c_, n1), v in counts.items()}
        res["form"][f] = dict(
            mid_share=mid_share, mid_share_own=mid_share[g1_], ld_by_count=by_count,
            n=int(len(idx)), n_groups=len(ks), accuracy=float(pts[idx].mean()),
            acc_group_sd=float(np.std([pts[sel[k]].mean() for k in ks])),
            mean_ld=float(ld[idx].mean()), cells=cell,
            mean_term={s: float(M[:, j].mean()) for j, s in enumerate(SUBSETS)},
            sd_term={s: float(M[:, j].std()) for j, s in enumerate(SUBSETS)},
            circuit_term={s: float(C[:, j].mean()) for j, s in enumerate(SUBSETS)},
            share_pooled={s: float((M[:, j] ** 2).sum() / (M ** 2).sum()) for j, s in enumerate(SUBSETS)},
            circuit_share={s: float((C[:, j] ** 2).sum() / (C ** 2).sum()) for j, s in enumerate(SUBSETS)},
            share_single=float((M[:, :3] ** 2).sum() / (M ** 2).sum()),
            circuit_share_single=float((C[:, :3] ** 2).sum() / (C ** 2).sum()),
            cos_with_circuit=mean(cs_), cos_sd=float(np.std(cs_)), r2_answer=mean([c_ ** 2 for c_ in cs_]),
            best_count_acc=best_count_accuracy(g1_, g2_),
            level2=mean(lv2), level2_sd=float(np.std(lv2)) if lv2 else float("nan"))
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--shot_seed", type=int, default=7); ap.add_argument("--naming", default="seq")
    ap.add_argument("--forms", default="all", help="'all' or a list like AND>XOR,OR>XOR")
    ap.add_argument("--pairs", default="ordered", choices=["ordered", "unordered"])
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", required=True)
    ap.add_argument("--reanalyse", default="", help="a result file of this script: analyse its stored logit differences again")
    a = ap.parse_args()
    if a.reanalyse:
        old = json.load(open(a.reanalyse))
        meta = [dict(g1=x[2].split(">")[0], g2=x[2].split(">")[1], a=x[3], b=x[4], c=3 - x[3] - x[4], slot=x[5],
                     vals=[int(ch) for ch in x[6]]) for x in old["raw"]]
        res = analyse([x[0] for x in old["raw"]], meta, old["args"])
        res["seconds"] = old.get("seconds")
        json.dump(res, open(a.out, "w"))
        report(res)
        return
    from prompts import make_prefix
    from lm import LM
    from lm_tools import default_shots, run_circuits
    forms = [(x, y) for x in GATES for y in GATES] if a.forms == "all" else [tuple(f.split(">")) for f in a.forms.split(",")]
    cs, meta = all_circuits(forms, ordered=a.pairs == "ordered")
    assert len({c.text() for c in cs}) == len(cs)
    t0 = time.time()
    lm = LM(a.model, threads=a.threads)
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    out = run_circuits(lm, cs)
    res = analyse([float(x) for x in out["ld"]], meta, vars(a))
    res["seconds"] = time.time() - t0
    json.dump(res, open(a.out, "w"))
    report(res)


def report(res):
    print(f"{res['n']} prompts; accuracy {res['accuracy']:.3f}; ties {res['n_ties']}; {res['seconds'] or 0:.0f}s", flush=True)
    for f in res["forms"]:
        d = res["form"][f]
        print(f"{f:8s} acc {d['accuracy']:.2f} (count {d['best_count_acc']:.2f})  cells (mid,c) "
              + " ".join(f"{k}:{v['right']:.2f}" for k, v in d["cells"].items())
              + f"  cos {d['cos_with_circuit']:+.2f}  single {d['share_single']:.2f} ({d['circuit_share_single']:.2f})"
              + f"  level2 {d['level2']:+.2f}  through gate " + " ".join(f"{g} {d['mid_share'][g]:.2f}" for g in GATES)
              + "  by count c=0: " + " ".join(f"{d['ld_by_count'][f'c0|{n1}']:+.2f}" for n1 in (0, 1, 2))
              + "  c=1: " + " ".join(f"{d['ld_by_count'][f'c1|{n1}']:+.2f}" for n1 in (0, 1, 2)), flush=True)


if __name__ == "__main__":
    main()
