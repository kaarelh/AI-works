"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b)  over three inputs, with AND and OR: every prompt of this
form, unedited, and the exact dependence of the model's states and of its logit difference on the three inputs.

There are 192 such prompts with sequential names (the sampler keeps AND>OR and OR>AND only: an AND of an AND is 1
on one assignment in eight).  A group is a gate pair, an ordered pair of input lines for the middle gate, and the
slot of the middle gate in the last gate line: 24 groups, each with all 8 input assignments, one prompt per
assignment.  Within a group a state h(v), and the logit difference, is an exact sum over the 7 non-empty subsets S
of the inputs of a term c_S times (-1)^(number of inputs in S that are 1); nothing is fitted.  Subsets are named by
role: a and b are the operands of the middle gate, c is the other operand of the last gate.

What the decomposition can show about the middle gate.  A token that held the gate's value on a direction m, and
nothing else about a and b, would have terms a, b and ab of equal length, all along m.  A token that holds a and b
separately (one direction each, or a count of the two) has no ab term at all, although a linear probe with a
threshold reads AND and OR off a count without error.  So the length of the ab term against the a term says
whether the gate was computed at that token, which a probe cannot say.

Positions: the middle gate's line (second operand, newline), the token of the last gate line that names the middle
gate (its use site), the token that names c, the last gate line's newline, and the last prompt token.

The same decomposition of the circuit's own answer is stored for comparison: 0.60 of its variance is in c alone,
0.067 in each of a, b, ab, ac, bc and abc.

  python src/lm_depth2.py --model Qwen/Qwen2.5-Coder-3B-Instruct --out results/lm_depth2_coder3b.json \
      --save_acts runs/acts/coder3b_depth2.npz
  python src/lm_depth2.py --acts runs/acts/coder3b_depth2.npz --out results/lm_depth2_coder3b.json   # analysis only
"""
import argparse, itertools, json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from circuits import Circuit, GATE_FN

FORMS = (("AND", "OR"), ("OR", "AND"))
SUBSETS = ("a", "b", "c", "ab", "ac", "bc", "abc")
POSITIONS = ("mid_arg2", "mid_nl", "mid_use", "c_use", "out_nl", "ans")


def all_circuits():
    """Every circuit of the form, with what each line is.  Lines 0-2 are the inputs, 3 the middle gate, 4 the last."""
    cs, meta = [], []
    for g1, g2 in FORMS:
        for a_, b_ in itertools.permutations(range(3), 2):
            c_ = 3 - a_ - b_
            for slot in (0, 1):
                for vals in itertools.product((0, 1), repeat=3):
                    args = [None, None, None, (a_, b_), (3, c_) if slot == 0 else (c_, 3)]
                    cs.append(Circuit([1, 2, 3, 4, 5], ["IN", "IN", "IN", g1, g2], args, list(vals) + [None, None]))
                    meta.append(dict(g1=g1, g2=g2, a=a_, b=b_, c=c_, slot=slot, vals=list(vals)))
    return cs, meta


def walsh3(H, V, roles):
    """H [8, ...] at the 8 assignments, V [8, 3] the input bits by line, roles = (line of a, line of b, line of c).
    -> {role subset: coefficient}, e.g. "ab" for the subset {a, b}."""
    assert len(V) == 8 and len({tuple(v) for v in V.tolist()}) == 8
    out = {}
    for name in SUBSETS:
        cols = [roles["abc".index(ch)] for ch in name]
        sgn = (-1.0) ** V[:, cols].sum(1)
        out[name] = (sgn.reshape((-1,) + (1,) * (H.ndim - 1)) * H).mean(0)
    return out


def cos(x, y):
    return float(x @ y / (np.linalg.norm(x) * np.linalg.norm(y) + 1e-30))


def mean(v):
    return float(np.mean(v)) if len(v) else float("nan")


def analyse(z, out_path, args):
    ld = z["ld"].astype(np.float64)
    g1, g2, la, lb, lc, slot, vals = z["g1"], z["g2"], z["a"], z["b"], z["c"], z["slot"], z["vals"]
    n = len(ld)
    keys = sorted({(g1[i], g2[i], int(la[i]), int(lb[i]), int(slot[i])) for i in range(n)})
    assert len(keys) == 24, len(keys)
    sel = {k: np.where((g1 == k[0]) & (g2 == k[1]) & (la == k[2]) & (lb == k[3]) & (slot == k[4]))[0] for k in keys}
    roles = {k: (k[2], k[3], 3 - k[2] - k[3]) for k in keys}
    form = lambda k: f"{k[0]}>{k[1]}"
    forms = sorted({form(k) for k in keys})
    res = dict(args=args, n=n, n_groups=len(keys), forms=forms, subsets=list(SUBSETS), positions=list(POSITIONS))

    # ---- the circuit's own answer and the model's logit difference
    ans = np.array([GATE_FN[g2[i]](GATE_FN[g1[i]](vals[i, la[i]], vals[i, lb[i]]), vals[i, lc[i]]) for i in range(n)])
    mid = np.array([GATE_FN[g1[i]](vals[i, la[i]], vals[i, lb[i]]) for i in range(n)])
    cval = np.array([vals[i, lc[i]] for i in range(n)])
    pts = np.where(ld == 0, 0.5, (ld > 0) == (ans == 1))
    res["accuracy"] = float(pts.mean()); res["n_ties"] = int((ld == 0).sum())
    res["acc_by_form"] = {f: float(pts[[i for i in range(n) if f == f"{g1[i]}>{g2[i]}"]].mean()) for f in forms}
    res["mean_abs_ld"] = float(np.abs(ld).mean())
    cells = {}
    for f in forms:
        idx = np.array([i for i in range(n) if f == f"{g1[i]}>{g2[i]}"])
        for m_ in (0, 1):
            for c_ in (0, 1):
                s = idx[(mid[idx] == m_) & (cval[idx] == c_)]
                cells[f"{f}|{m_}{c_}"] = dict(n=int(len(s)), ld=float(ld[s].mean()), right=float(pts[s].mean()),
                                              answer=int(ans[s][0]))
        for av in (0, 1):                                  # by the three inputs in their roles
            for bv in (0, 1):
                for c_ in (0, 1):
                    s = idx[(vals[idx, la[idx]] == av) & (vals[idx, lb[idx]] == bv) & (cval[idx] == c_)]
                    cells[f"{f}|abc={av}{bv}{c_}"] = dict(n=int(len(s)), ld=float(ld[s].mean()), right=float(pts[s].mean()),
                                                          answer=int(ans[s][0]))
    res["cells"] = cells
    L, Lc, groups_out = {}, {}, {}
    for k in keys:
        L[k] = {s: float(v) for s, v in walsh3(ld[sel[k]], vals[sel[k]], roles[k]).items()}
        Lc[k] = {s: float(v) for s, v in walsh3(ans[sel[k]].astype(float), vals[sel[k]], roles[k]).items()}
        v_m, v_c = np.array([L[k][s] for s in SUBSETS]), np.array([Lc[k][s] for s in SUBSETS])
        groups_out["|".join(str(x) for x in k)] = dict(
            accuracy=float(pts[sel[k]].mean()), terms=L[k], circuit=Lc[k], variance=float((v_m ** 2).sum()),
            cos_with_circuit=cos(v_m, v_c), mean_ld=float(ld[sel[k]].mean()))
    res["ld_groups"] = groups_out
    res["ld"] = {}
    for f in forms:
        ks = [k for k in keys if form(k) == f]
        M = np.array([[L[k][s] for s in SUBSETS] for k in ks]); C = np.array([[Lc[k][s] for s in SUBSETS] for k in ks])
        res["ld"][f] = dict(
            mean_term={s: float(M[:, j].mean()) for j, s in enumerate(SUBSETS)},
            sd_term={s: float(M[:, j].std()) for j, s in enumerate(SUBSETS)},
            circuit_term={s: float(C[:, j].mean()) for j, s in enumerate(SUBSETS)},
            share_pooled={s: float((M[:, j] ** 2).sum() / (M ** 2).sum()) for j, s in enumerate(SUBSETS)},
            circuit_share={s: float((C[:, j] ** 2).sum() / (C ** 2).sum()) for j, s in enumerate(SUBSETS)},
            cos_with_circuit=mean([groups_out["|".join(str(x) for x in k)]["cos_with_circuit"] for k in ks]),
            # the best multiple of the circuit's answer, fitted to the logit difference over the 8 assignments of a group
            share_explained_by_answer=mean([cos(np.array([L[k][s] for s in SUBSETS]), np.array([Lc[k][s] for s in SUBSETS])) ** 2
                                            for k in ks]),
            share_single=float((M[:, :3] ** 2).sum() / (M ** 2).sum()))

    # the part of the logit's pair term that depends on the gate words: two groups on the same lines, AND>OR against
    # OR>AND.  For the circuit's own answer D = ab(AND>OR) - ab(OR>AND) = 1/4 and the single-input terms summed over
    # the two forms are S_a = S_b = 1/4, S_c = 3/4.
    pairs = [(p, q) for p in keys for q in keys if p[0] == "AND" and q[0] == "OR" and p[2:] == q[2:]]
    assert len(pairs) == 12
    gsl = {}
    for name, T in (("model", L), ("circuit", Lc)):
        D = np.array([T[p]["ab"] - T[q]["ab"] for p, q in pairs])
        S = {r: np.array([-(T[p][r] + T[q][r]) for p, q in pairs]) for r in "abc"}
        gsl[name] = dict(D=float(D.mean()), D_sd=float(D.std()), **{f"S_{r}": float(S[r].mean()) for r in "abc"},
                         **{f"D_over_S_{r}": float(D.mean() / S[r].mean()) for r in "abc"},
                         D_n_pos=int((D > 0).sum()), n_pairs=len(pairs))
    # the gate words' move of the threshold: the mean logit difference of a group with AND as the middle gate minus that
    # of the group on the same lines with OR, pair by pair
    mv = np.array([ld[sel[p]].mean() - ld[sel[q]].mean() for p, q in pairs])
    gsl["model"].update(mean_move=float(mv.mean()), mean_move_sd=float(mv.std()), mean_move_n_pos=int((mv > 0).sum()))
    res["ld_gate_specific"] = gsl

    # ---- the states
    sign_gate = {"AND": -1.0, "OR": 1.0}        # sign of the a term relative to the ab term in the gate's own value
    res["act"] = {}
    for pos in POSITIONS:
        X = z["X_" + pos].astype(np.float64)                       # [prompts, layers, d]
        NL = X.shape[1]
        C = {k: walsh3(X[sel[k]], vals[sel[k]], roles[k]) for k in keys}      # group -> {subset: [layers, d]}
        out = dict(share={}, total={}, ab_over_a={}, ab_over_b={}, gate_like_a={}, gate_like_b={}, cos={}, roles={})
        for f in forms:
            ks = [k for k in keys if form(k) == f]
            sq = np.array([[(C[k][s] ** 2).sum(-1) for s in SUBSETS] for k in ks])   # [groups, subsets, layers]
            tot = sq.sum(1)
            out["share"][f] = {s: (sq[:, j] / tot).mean(0).tolist() for j, s in enumerate(SUBSETS)}
            out["total"][f] = tot.mean(0).tolist()
            na, nb, nab = (np.sqrt(sq[:, SUBSETS.index(s)]) for s in ("a", "b", "ab"))
            out["ab_over_a"][f] = (nab / na).mean(0).tolist(); out["ab_over_b"][f] = (nab / nb).mean(0).tolist()
            sg = sign_gate[f.split(">")[0]]
            # projection of the a term on the ab term, in units of the ab term's length and with the sign set so that
            # +1 is what a stored gate value gives
            out["gate_like_a"][f] = [mean([sg * (C[k]["a"][l] @ C[k]["ab"][l]) / (C[k]["ab"][l] @ C[k]["ab"][l]) for k in ks])
                                     for l in range(NL)]
            out["gate_like_b"][f] = [mean([sg * (C[k]["b"][l] @ C[k]["ab"][l]) / (C[k]["ab"][l] @ C[k]["ab"][l]) for k in ks])
                                     for l in range(NL)]
            cc = dict(ab_other_pair=[], ab_same_pair=[], ab_vs_a=[], ab_vs_b=[], ab_vs_c=[])
            rr = dict(same_line_same_role=[], same_line_a_vs_b=[], same_line_ab_vs_c=[], other_line_same_role_ab=[],
                      other_line_a_vs_b=[], other_line_c_vs_c=[], other_line_ab_vs_c=[])
            single = [(k, r) for k in ks for r in "abc"]            # (group, role); the line is roles[k]["abc".index(r)]
            line = lambda k, r: roles[k]["abc".index(r)]
            for l in range(NL):
                acc = {key: [] for key in cc}
                for p, q in itertools.combinations(ks, 2):
                    if (p[2], p[3]) == (q[2], q[3]):
                        continue                                   # the two groups differ in the slot only
                    key = "ab_same_pair" if {p[2], p[3]} == {q[2], q[3]} else "ab_other_pair"
                    acc[key].append(cos(C[p]["ab"][l], C[q]["ab"][l]))
                for k in ks:
                    for r in "abc":
                        acc["ab_vs_" + r].append(cos(C[k]["ab"][l], C[k][r][l]))
                for key in cc:
                    cc[key].append(mean(acc[key]))
                acc = {key: [] for key in rr}
                for (p, r1), (q, r2) in itertools.combinations(single, 2):
                    if (p[2], p[3]) == (q[2], q[3]):
                        continue                                   # same gate line for the middle gate: not independent before the last line
                    same = line(p, r1) == line(q, r2)
                    kind = "".join(sorted(r1 + r2))
                    if same:
                        key = ("same_line_same_role" if r1 == r2 else "same_line_a_vs_b" if kind == "ab" else "same_line_ab_vs_c")
                    else:
                        key = ("other_line_same_role_ab" if kind in ("aa", "bb") else "other_line_a_vs_b" if kind == "ab"
                               else "other_line_c_vs_c" if kind == "cc" else "other_line_ab_vs_c")
                    acc[key].append(cos(C[p][r1][l], C[q][r2][l]))
                for key in rr:
                    rr[key].append(mean(acc[key]))
            out["cos"][f] = cc; out["roles"][f] = rr
        # the ab term under the two gate words: the same line pair, AND against OR
        both = []
        for l in range(NL):
            v = [cos(C[p]["ab"][l], C[q]["ab"][l]) for p in keys for q in keys
                 if p[0] == "AND" and q[0] == "OR" and p[2:] == q[2:]]
            both.append(mean(v))
        out["ab_and_vs_or_same_lines"] = both
        # The part of the pair term that depends on the gate word.  Two groups on the same lines, one with AND and one
        # with OR as the middle gate.  If the token held the middle gate's value v on a direction d(gate word), the
        # terms would be A = -d/4 + (whatever a contributes itself), AB = +d/4 under AND and -d/4 under OR, plus any
        # pair feature that does not depend on the gate word.  So D = AB(AND) - AB(OR) = (d(AND) + d(OR))/4, and the
        # operands' own terms summed over the two gate words, S_r = -(R(AND) + R(OR)) for r = a, b, contain exactly D:
        # their projection on D, in units of D's length, is 1 (if what an input contributes itself is orthogonal to D).
        # The same holds for a token that holds the circuit's answer.  len_over_a is |D| / |S_a|: the largest share
        # of a's own term that a stored value could be.
        #
        # What the projections can and cannot show (referee C, finding 1).  They are 1, 1, 0 for a stored gate value only
        # if what the inputs contribute themselves is orthogonal to D, and if nothing else in the pair term depends on
        # the gate word.  So next to them the code stores what does not need those conditions: the length of D against
        # the operands' summed terms; the same difference for the pair terms ac and bc, which a stored value of
        # G1(a, b) does not have (their lengths against D's, and the projections with them in D's place); whether D is
        # one direction (its cosine between pairs of groups on different lines, and on the same two lines in the other
        # order); and the projections as a ratio of sums over the pairs, which a few short D's cannot dominate.
        # Before the last gate's line the two slots of the middle gate give the same prompt prefix, so the 12 pairs are 6.
        names = ["proj_a", "proj_b", "proj_c", "cos_a", "cos_b", "len_over_a", "len_over_ab", "len_D", "len_Dac", "len_Dbc"]
        names += [f"sub_{t}_proj_{r}" for t in ("ac", "bc") for r in "abc"]
        gs = {k: [] for k in names}
        for k in ["proj_a_sum", "proj_b_sum", "proj_c_sum", "cos_D_other_lines", "cos_D_same_lines_other_order", "n_distinct"]:
            gs[k] = []
        gs.update({f"sub_{t}_proj_{r}_sum": [] for t in ("ac", "bc") for r in "abc"})
        for l in range(NL):
            acc = {k: [] for k in names}
            num = {r: 0.0 for r in "abc"}; den = 0.0
            nsub = {(t, r): 0.0 for t in ("ac", "bc") for r in "abc"}; dsub = {t: 0.0 for t in ("ac", "bc")}
            Ds = []
            for p, q in pairs:
                D = C[p]["ab"][l] - C[q]["ab"][l]
                Ds.append(D)
                dd = float(D @ D)
                S = {r: -(C[p][r][l] + C[q][r][l]) for r in "abc"}
                for r in "abc":
                    acc["proj_" + r].append(float(S[r] @ D) / dd if dd > 1e-20 else float("nan"))
                    num[r] += float(S[r] @ D)
                den += dd
                for r in "ab":
                    acc["cos_" + r].append(cos(S[r], D))
                acc["len_over_a"].append(float(np.sqrt(dd) / (np.linalg.norm(S["a"]) + 1e-30)))
                acc["len_over_ab"].append(float(np.sqrt(dd) / (0.5 * (np.linalg.norm(C[p]["ab"][l]) + np.linalg.norm(C[q]["ab"][l])) + 1e-30)))
                acc["len_D"].append(float(np.sqrt(dd)))
                for t in ("ac", "bc"):
                    Dt = C[p][t][l] - C[q][t][l]
                    tt = float(Dt @ Dt)
                    acc["len_D" + t].append(float(np.sqrt(tt)))
                    dsub[t] += tt
                    for r in "abc":
                        acc[f"sub_{t}_proj_{r}"].append(float(S[r] @ Dt) / tt if tt > 1e-20 else float("nan"))
                        nsub[(t, r)] += float(S[r] @ Dt)
            for k in names:
                gs[k].append(float(np.nanmean(acc[k])) if np.isfinite(acc[k]).any() else float("nan"))
            for r in "abc":
                gs[f"proj_{r}_sum"].append(num[r] / den if den > 1e-20 else float("nan"))
                for t in ("ac", "bc"):
                    gs[f"sub_{t}_proj_{r}_sum"].append(nsub[(t, r)] / dsub[t] if dsub[t] > 1e-20 else float("nan"))
            other, order = [], []
            for (i1, (p1, _q1)), (i2, (p2, _q2)) in itertools.combinations(list(enumerate(pairs)), 2):
                if {p1[2], p1[3]} != {p2[2], p2[3]}:
                    other.append(cos(Ds[i1], Ds[i2]))
                elif (p1[2], p1[3]) != (p2[2], p2[3]):
                    order.append(cos(Ds[i1], Ds[i2]))
            gs["cos_D_other_lines"].append(mean(other)); gs["cos_D_same_lines_other_order"].append(mean(order))
            gs["n_distinct"].append(len({tuple(np.round(D, 6)) for D in Ds}))
        out["gate_specific"] = gs
        res["act"][pos] = out
        res["n_layers"] = int(NL)
    json.dump(res, open(out_path, "w"))
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=""); ap.add_argument("--acts", default="", help="analyse this saved file instead of running the model")
    ap.add_argument("--save_acts", default=""); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--shot_seed", type=int, default=7); ap.add_argument("--naming", default="seq")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", required=True)
    ap.add_argument("--forms", default="AND>OR,OR>AND",
                    help="two forms, one with AND and one with OR as the middle gate, e.g. AND>XOR,OR>XOR (the last gate fixed)")
    a = ap.parse_args()
    if a.acts:
        z = np.load(a.acts, allow_pickle=True)
    else:
        import torch
        from prompts import make_prefix
        from lm import LM
        from lm_tools import default_shots, run_circuits
        lm = LM(a.model, threads=a.threads)
        lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
        cs, meta = all_circuits()
        if a.forms != "AND>OR,OR>AND":
            from lm_depth2_forms import all_circuits as forms_circuits
            cs, meta = forms_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
        assert len({c.text() for c in cs}) == len(cs) == 192
        where = dict(mid_arg2=lambda m: (3, "arg2"), mid_nl=lambda m: (3, "nl"),
                     mid_use=lambda m: (4, "arg1" if m["slot"] == 0 else "arg2"),
                     c_use=lambda m: (4, "arg2" if m["slot"] == 0 else "arg1"), out_nl=lambda m: (4, "nl"),
                     ans=lambda m: ("ans", "ans"))
        # In pieces of 16 prompts (the batch size, so the batches are the same as in one call): the states of all layers
        # at every kept token of all 192 prompts at once do not fit in memory next to a large model.
        ld, X = [], {pos: [] for pos in POSITIONS}
        for s in range(0, len(cs), 16):
            out = run_circuits(lm, cs[s:s + 16], cache=list(range(lm.n_layers)), roles={"arg1", "arg2", "nl", "ans"})
            n_ = len(cs[s:s + 16])
            ld += [float(x) for x in out["ld"]]
            for pos in POSITIONS:
                X[pos].append(torch.stack([out["resid"][i][where[pos](meta[s + i])] for i in range(n_)]).numpy().astype(np.float16))
            # the last token of the answer line must be the last prompt token
            assert all(out["pos"][i][("ans", "ans")][-1] == max(max(v) for v in out["pos"][i].values()) for i in range(n_))
            del out
        if hasattr(lm, "close"):
            lm.close()                                     # the analysis below needs the memory
        z = dict(ld=np.array(ld), texts=np.array([c.text() for c in cs]))
        for k in ("g1", "g2", "a", "b", "c", "slot", "vals"):
            z[k] = np.array([m[k] for m in meta])
        for pos in POSITIONS:
            z["X_" + pos] = np.concatenate(X[pos])
        del X
        if a.save_acts:
            os.makedirs(os.path.dirname(a.save_acts) or ".", exist_ok=True)
            np.savez_compressed(a.save_acts, **z)
    args = {k: v for k, v in vars(a).items()}
    res = analyse(z, a.out, args)
    print(f"{res['n']} prompts; accuracy {res['accuracy']:.3f} {res['acc_by_form']}; ties {res['n_ties']}", flush=True)
    for f in res["forms"]:
        d = res["ld"][f]
        print(f"logit difference {f}: terms " + "  ".join(f"{s} {d['mean_term'][s]:+.2f} ({d['circuit_term'][s]:+.3f})" for s in SUBSETS)
              + f"   share in single inputs {d['share_single']:.2f}   cos with the circuit {d['cos_with_circuit']:+.2f}", flush=True)
    g = res["ld_gate_specific"]
    print("logit difference, pair term of a and b with AND as the middle gate minus with OR: "
          + "; ".join(f"{k}: D {g[k]['D']:+.3f}, over the summed own term of a {g[k]['D_over_S_a']:.2f}, of b {g[k]['D_over_S_b']:.2f}, "
                      f"of c {g[k]['D_over_S_c']:.2f}" for k in ("model", "circuit")), flush=True)
    for pos in POSITIONS:
        for f in res["forms"]:
            o = res["act"][pos]
            ls = [l for l in (8, 16, 20, 24, 28, 32) if l < res["n_layers"]]
            print(f"{pos:8s} {f:7s} |ab|/|a| " + " ".join(f"{o['ab_over_a'][f][l]:.2f}" for l in ls)
                  + "   share ab " + " ".join(f"{o['share'][f]['ab'][l]:.2f}" for l in ls)
                  + "   ab other pair " + " ".join(f"{o['cos'][f]['ab_other_pair'][l]:+.2f}" for l in ls)
                  + "   gate-like a " + " ".join(f"{o['gate_like_a'][f][l]:+.2f}" for l in ls)
                  + "   b " + " ".join(f"{o['gate_like_b'][f][l]:+.2f}" for l in ls), flush=True)
        o = res["act"][pos]["gate_specific"]
        print(f"{pos:8s} gate-word part of the pair term: a's term along it " + " ".join(f"{o['proj_a'][l]:+.2f}" for l in ls)
              + "   b's " + " ".join(f"{o['proj_b'][l]:+.2f}" for l in ls) + "   c's " + " ".join(f"{o['proj_c'][l]:+.2f}" for l in ls)
              + "   length over a's term " + " ".join(f"{o['len_over_a'][l]:.2f}" for l in ls), flush=True)


if __name__ == "__main__":
    main()
