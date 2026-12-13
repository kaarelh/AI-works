"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  at which tokens of the prompt, and from which layer, the
middle gate's value can be read on a held-out direction.

lm_depth2.py saves six tokens.  This script saves 31: the value token and the newline of each input line (by role: the
lines of a, b and c), all eleven tokens of the middle gate's line, all eleven of the last gate's line (its two operands
by role: the one naming the middle gate, the one naming c), and the three tokens of `answer: `.  The analysis is the
one of lm_depth2_classes.py (direction): per token and layer, a direction found on the placements whose middle gate reads
another pair of input lines, and what lies along it in the left-out placement.

Why the input lines are there: a token cannot hold the value of a gate whose word comes later in the text, so the value
tokens of the input lines are a control for the method (they must show nothing).  Why the answer tokens: part of the
effect of the operands reaches the answer without the gate lines (lm_depth2_swap.py), and the question is whether the
middle gate's value shows on that route.

--do last  asks the same of the LAST gate's value, the circuit's output, from the same saved states.  Its operands are
the middle gate's value and c, so the four cells are those of (mid, c): the states of a placement are averaged within
each cell, the pair term is (m00 - m01 - m10 + m11) / 4, and the direction is that pair term in the form whose last gate
is AND minus the one in the form whose last gate is OR (o/2 for a value stored on a direction o whatever the last gate's
word; the terms of a, b and c alone cancel, because within a cell they depend on mid or on c only).  As before the
direction of a placement is the sum over the placements on another pair of input lines.  Along it: how well one
threshold separates the output over both forms (AUC), and the share of the variance over the four cells that the last
gate's value accounts for (1 for a stored value; 2/3 if the token holds mid + c on that direction).  The two forms
differ in both gate words at once, so a token that knows only the middle gate's word is not excluded by construction;
'cos' (the cosine between a placement's held-out direction and its own vector) says whether the placements agree on a
direction at all.  Two rows are by position and not by role: the first and the second operand of the last line.  The
first operand cannot know the other one, so it is the control.  The result is added to the --out file under 'last'.

  python src/lm_depth2_tokens.py --do states --model <gguf> --ref runs/acts/<tag>_depth2.npz --acts runs/acts/<tag>_tokens --out results/lm_depth2_tokens_<tag>.json
  python src/lm_depth2_tokens.py --do analyse --ref ... --acts ... --out ...
  python src/lm_depth2_tokens.py --do last --ref ... --acts ... --out ...
  python src/lm_depth2_tokens.py --do geometry --ref ... --acts ... --out ...     (cosines between the read-off directions)
  python src/lm_depth2_tokens.py --do usesites --ref ... --acts ... --out ...     (an input's value at the tokens that name it)
  python src/lm_depth2_tokens.py --do sep --ref ... --acts ... --out ...          (what the area under the curve depends on)
  python src/lm_depth2_tokens.py --do selftest
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

LABELS = (["a_val", "a_nl", "b_val", "b_nl", "c_val", "c_nl"]
          + ["m_var", "m_name", "m_colon", "m_gate", "m_comma1", "m_a_var", "m_a", "m_comma2", "m_b_var", "m_b", "m_nl"]
          + ["o_var", "o_name", "o_colon", "o_gate", "o_comma1", "use_var", "use", "c_var", "cuse", "o_comma2", "o_nl"]
          + ["ans_word", "ans_colon", "ans_last"])
SAME = dict(m_b="mid_arg2", m_nl="mid_nl", use="mid_use", cuse="c_use", o_nl="out_nl", ans_last="ans")   # tokens lm_depth2.py also saves
TEXT = dict(a_val="value of a (its input line)", a_nl="newline after a", b_val="value of b (its input line)", b_nl="newline after b",
            c_val="value of c (its input line)", c_nl="newline after c",
            m_var="middle line: `var`", m_name="middle line: its number", m_colon="middle line: `:`", m_gate="middle line: gate word",
            m_comma1="middle line: `,`", m_a_var="middle line: ` var` of a", m_a="middle line: number of a", m_comma2="middle line: `,`",
            m_b_var="middle line: ` var` of b", m_b="middle line: number of b", m_nl="middle line: newline",
            o_var="last line: `var`", o_name="last line: its number", o_colon="last line: `:`", o_gate="last line: gate word",
            o_comma1="last line: `,`", use_var="last line: ` var` of the middle gate", use="last line: number of the middle gate",
            c_var="last line: ` var` of c", cuse="last line: number of c", o_comma2="last line: `,` between the operands",
            o_nl="last line: newline", ans_word="`answer`", ans_colon="`:` of answer", ans_last="last token (the answer is read here)")


def tokens_of(pos, m):
    """The 31 token positions of one prompt, in the order of LABELS."""
    t3, t4, ta = pos[(3, "name")][0], pos[(4, "name")][0], pos[("ans", "ans")][0]
    mid, out, ans = list(range(t3, t4)), list(range(t4, ta)), list(pos[("ans", "ans")])
    assert len(mid) == 11 and len(out) == 11 and len(ans) == 3, (len(mid), len(out), len(ans))
    op1, op2 = out[5:7], out[8:10]
    assert op1[-1] == pos[(4, "arg1")][-1] and op2[-1] == pos[(4, "arg2")][-1] and mid[9] == pos[(3, "arg2")][-1] and mid[10] == pos[(3, "nl")][-1]
    use, cu = (op1, op2) if m["slot"] == 0 else (op2, op1)
    inp = [t for k in ("a", "b", "c") for t in (pos[(m[k], "val")][-1], pos[(m[k], "nl")][-1])]
    return inp + mid + out[:5] + use + cu + [out[7], out[10]] + ans


LAST_ROWS = ["m_nl", "o_gate", "arg1", "arg2", "o_nl", "ans_word", "ans_colon", "ans_last"]
LAST_TEXT = dict(m_nl="middle line: newline (cannot know the last gate)", o_gate="last line: gate word (cannot know its operands)",
                 arg1="last line: first operand (cannot know the second)", arg2="last line: second operand",
                 o_nl="last line: newline", ans_word="`answer`", ans_colon="`:` of answer", ans_last="last token (the answer is read here)")


def cells_of(v, i_, L):
    """The means of v over the prompts i_ in the four cells of (mid, c): [mid, c, ...]."""
    return np.array([[v[i_[(L.mid[i_] == m) & (L.cv[i_] == c)]].mean(0) for c in (0, 1)] for m in (0, 1)])


def last_vectors(H, L):
    """{placement: the pair term of (mid, c) in the form whose last gate is AND minus that in the form whose last gate is OR}."""
    fA = [f for f in L.two if f[1] == "AND"]; fO = [f for f in L.two if f[1] == "OR"]
    assert len(fA) == 1 and len(fO) == 1, "need one form with AND and one with OR as the last gate"
    def pair(i_):
        m = cells_of(H, i_, L)
        return (m[0, 0] - m[0, 1] - m[1, 0] + m[1, 1]) / 4
    return {p: pair(L.sel[(fA[0], p)]) - pair(L.sel[(fO[0], p)]) for p in L.places}


def last_vectors_by_word(H, L):
    """({placement: the pair term of (mid, c) in the form whose last gate is AND}, {the same with OR last})."""
    fA = [f for f in L.two if f[1] == "AND"]; fO = [f for f in L.two if f[1] == "OR"]
    def pair(i_):
        m = cells_of(H, i_, L)
        return (m[0, 0] - m[0, 1] - m[1, 0] + m[1, 1]) / 4
    return {p: pair(L.sel[(fA[0], p)]) for p in L.places}, {p: pair(L.sel[(fO[0], p)]) for p in L.places}


def unit(v):
    return v / (np.linalg.norm(v) + 1e-30)


def pair_agreement(vec, L):
    """How well a direction is determined: the cosine between the sum of its vectors over the placements whose middle
    gate reads one pair of input lines and the sum over the other placements, averaged over the pairs of lines."""
    pairs = sorted({tuple(sorted(p[:2])) for p in L.places})
    out = []
    for s in pairs:
        ins = sum(vec[p] for p in L.places if tuple(sorted(p[:2])) == s)
        oth = sum(vec[p] for p in L.places if tuple(sorted(p[:2])) != s)
        out.append(float(unit(ins) @ unit(oth)))
    return float(np.mean(out))


def geometry(M, layers, L, at, ref_layer=36):
    """Cosines between read-off directions, each the sum of its per-placement vectors over all placements: the output's
    direction O at the `:` of answer against the middle value's direction D at the end of its line and at the token
    that names the gate, against O at the other answer tokens and at the end of the last line, and against itself at
    another layer; and the cosine between the pair term of (mid, c) with an AND last and with an OR last (-1 if both
    words write the output along one direction, as the pair term has opposite signs under the two words)."""
    import lm_depth2_classes as C
    H = lambda lab, l: M[:, layers.index(l), LABELS.index(lab)].astype(np.float64)
    tot = lambda vec: unit(sum(vec.values()))
    O = {(lab, l): last_vectors(H(lab, l), L) for lab in ("ans_colon", "ans_word", "ans_last", "o_nl") for l in at}
    D = {(lab, l): C.place_vectors(H(lab, l), L, "D") for lab in ("m_nl", "use") for l in at}
    ref = tot(O[("ans_colon", ref_layer)])
    g = dict(layers=list(at), ref_layer=ref_layer, agree={}, cos={}, words=[])
    for name, d_ in (("O", O), ("D", D)):
        for (lab, l), vec in d_.items():
            g["agree"].setdefault(f"{name} at {lab}", []).append(pair_agreement(vec, L))
    for l in at:
        o = tot(O[("ans_colon", l)])
        for key, v in (("D at m_nl", D[("m_nl", l)]), ("D at use", D[("use", l)]), ("O at ans_word", O[("ans_word", l)]),
                       ("O at ans_last", O[("ans_last", l)]), ("O at o_nl", O[("o_nl", l)])):
            g["cos"].setdefault(key, []).append(float(o @ tot(v)))
        g["cos"].setdefault(f"O at ans_colon, layer {ref_layer}", []).append(float(o @ ref))
        g["cos"].setdefault(f"O at ans_last against O at ans_colon of layer {ref_layer}", []).append(float(tot(O[("ans_last", l)]) @ ref))
        pa, po = last_vectors_by_word(H("ans_colon", l), L)
        g["words"].append(float(tot(pa) @ tot(po)))
    return g


LINE_OF = dict(a=lambda p: p[0], b=lambda p: p[1], c=lambda p: ({0, 1, 2} - {p[0], p[1]}).pop())   # the input line of each input


def input_effects(H, L, v):
    """{placement: the mean state with the input v at 1 minus the mean with it at 0, over the 16 prompts of the placement}."""
    val = dict(a=L.av, b=L.bv, c=L.cv)[v]
    out = {}
    for p in L.places:
        i_ = np.concatenate([L.sel[(f, p)] for f in L.two])
        out[p] = H[i_][val[i_] == 1].mean(0) - H[i_][val[i_] == 0].mean(0)
    return out


def input_code(H, L, v):
    """Is the value of the input v on one direction of the states H, whichever input line v is?  For each placement the
    direction is the sum of the effects of v over the placements in which v is ANOTHER input line.  -> the area under
    the curve of one threshold on the projection (centred per placement), the mean cosine between a placement's own
    effect and that direction, the mean separation along it, the mean length of the effect, and the effects."""
    import lm_depth2_classes as C
    val = dict(a=L.av, b=L.bv, c=L.cv)[v]
    vec = input_effects(H, L, v)
    own, xs, ys, sep, raw = [], [], [], [], []
    for p in L.places:
        u = unit(sum(vec[q] for q in L.places if LINE_OF[v](q) != LINE_OF[v](p)))
        i_ = np.concatenate([L.sel[(f, p)] for f in L.two])
        x = H[i_] @ u
        own.append(float(unit(vec[p]) @ u)); xs.append(x - x.mean()); ys.append(val[i_]); raw.append(x)
        sep.append(float(x[val[i_] == 1].mean() - x[val[i_] == 0].mean()))
    # auc_raw: one threshold for all placements with nothing subtracted (each placement is projected on its own direction)
    return dict(auc=float(C.auc(np.concatenate(xs), np.concatenate(ys))), auc_raw=float(C.auc(np.concatenate(raw), np.concatenate(ys))),
                cos_own=float(np.mean(own)), sep=float(np.mean(sep)),
                norm=float(np.mean([np.linalg.norm(vec[p]) for p in L.places]))), vec


def usesites(M, layers, L, z, at):
    """The value of an input at the tokens that name it as an operand (its use sites): the first and the second operand
    of the middle gate (inputs a and b) and the operand c of the last gate.  For each site: input_code (is the value on
    one direction whichever input line is named).  Between sites: the cosine of the summed effects (is it the same
    direction at every use site).  Against the middle gate's value: the cosine with D, VA and VO at the token that names
    the gate in the last line and at the end of the gate's own line (is a gate's value written like an input's).
    `after`: the input a at the tokens that follow its use site in the middle gate's line.  `profile`: the two sites
    that lm_depth2.py saved at every layer (second operand of the middle gate, c in the last line), from layer 0."""
    import lm_depth2_classes as C
    H = lambda lab, l: M[:, layers.index(l), LABELS.index(lab)].astype(np.float64)
    tot = lambda vec: unit(sum(vec.values()))
    sites = (("a", "m_a"), ("b", "m_b"), ("c", "cuse"))
    res = dict(layers=list(at), sites={f"{v} at {lab}": dict(auc=[], auc_raw=[], cos_own=[], sep=[], norm=[]) for v, lab in sites},
               after={f"a at {lab}": dict(auc=[], cos_own=[], sep=[]) for lab in ("m_comma2", "m_b_var", "m_b", "m_nl")}, cos={}, profile={})
    for l in at:
        E = {}
        for v, lab in sites:
            Hl = H(lab, l)
            assert np.isfinite(Hl).all()
            o, vec = input_code(Hl, L, v)
            E[lab] = tot(vec)
            for k in ("auc", "auc_raw", "cos_own", "sep", "norm"):
                res["sites"][f"{v} at {lab}"][k].append(o[k])
        for lab in ("m_comma2", "m_b_var", "m_b", "m_nl"):
            o, _ = input_code(H(lab, l), L, "a")
            for k in ("auc", "cos_own", "sep"):
                res["after"][f"a at {lab}"][k].append(o[k])
        G = {(k, lab): tot(C.place_vectors(H(lab, l), L, k)) for k in ("D", "VA", "VO") for lab in ("use", "m_nl")}
        pairs = [("a at m_a ~ b at m_b", E["m_a"], E["m_b"]), ("a at m_a ~ c at cuse", E["m_a"], E["cuse"]), ("b at m_b ~ c at cuse", E["m_b"], E["cuse"])]
        pairs += [(f"{k} at {lab} ~ {w}", G[(k, lab)], E[e_]) for k in ("D", "VA", "VO") for lab in ("use", "m_nl")
                  for w, e_ in (("c at cuse", "cuse"), ("a at m_a", "m_a"))]
        for name, x, y in pairs:
            res["cos"].setdefault(name, []).append(float(x @ y))
    NL = z["X_mid_arg2"].shape[1]
    pl = list(range(0, NL - 1, 2))
    res["profile"] = dict(layers=pl, b={k: [] for k in ("auc", "cos_own", "sep", "norm")}, c={k: [] for k in ("auc", "cos_own", "sep", "norm")}, cos=[])
    for l in pl:
        ob, vb = input_code(z["X_mid_arg2"][:, l].astype(np.float64), L, "b")
        oc, vc = input_code(z["X_c_use"][:, l].astype(np.float64), L, "c")
        for k in ("auc", "cos_own", "sep", "norm"):
            res["profile"]["b"][k].append(ob[k]); res["profile"]["c"][k].append(oc[k])
        res["profile"]["cos"].append(float(tot(vb) @ tot(vc)))
    return res


SEP_KINDS = ("D", "Dh")


def separation_at(H, L, C, kinds=SEP_KINDS):
    """One token at one layer.  The main table gives the area under the curve (AUC) of the middle gate's value along the
    held-out direction after the projections are centred within each placement, over all prompts.  This says what that
    number depends on.  Per kind of direction (D: from all prompts; Dh: from the prompts in which the last gate hides the
    middle gate):
      placed      centred within each placement, both forms pooled (the number of the main table)
      raw         nothing subtracted: one threshold for all prompts
      formed      centred within each placement and form, so that no offset between the two gate words can help
      open, hidden          among the prompts whose last gate lets the middle gate through / hides it, centred within each placement
      open_raw, hidden_raw  the same with nothing subtracted
      share_hidden          the share of the variance over the four operand assignments that the gate's own value accounts for,
                            in the hidden cells, per form (1 for a value, 0.67 for a count)
      level       the mean centred projection by form and value of the gate
      gap         along the direction, the gate's value 1 minus 0 within each form, on the placements the direction was built
                  from: the direction edit moves the coordinate by the mean of the two forms' gaps
      pair        the combination (1,1) - (1,0) - (0,1) + (0,0) of the four assignments' projections, per form, in the hidden
                  and in the open cells: +gap for a stored AND, -gap for a stored OR, 0 for anything additive in the operands.
                  Among the hidden prompts the gate word is tied to c (an AND in the middle is hidden with c = 1, an OR with
                  c = 0), so Dh could hold something of c and the operands that does not depend on the gate word ("the two
                  operands add up to more than c").  That would give the same combination in the open cells of the OTHER form, which have the
                  same c.
    """
    out = {}
    for kind in kinds:
        vec = C.place_vectors(H, L, kind)
        xs = {k: [] for k in ("placed", "raw", "formed")}; ys = []; hid = []
        gaps = {f: [] for f in L.names}; lev = {f: {0: [], 1: []} for f in L.names}
        th = {f: 0.0 for f in L.names}; wh = {f: 0.0 for f in L.names}
        pair = {f: dict(hidden=[], open=[]) for f in L.names}
        for p in L.places:
            u = C.held_out(vec, L, p)
            both = np.concatenate([L.sel[(f, p)] for f in L.two])
            x = H[both] @ u
            xs["raw"].append(x); xs["placed"].append(x - x.mean()); ys.append(L.mid[both]); hid.append(L.hidden[both])
            xf = []
            for f, fn in zip(L.two, L.names):
                i_ = L.sel[(f, p)]
                xi = H[i_] @ u
                xf.append(xi - xi.mean())
                for v in (0, 1):
                    lev[fn][v].append(float((xi[L.mid[i_] == v] - x.mean()).mean()))
                gaps[fn].append(float(np.mean([(H[j_] @ u)[L.mid[j_] == 1].mean() - (H[j_] @ u)[L.mid[j_] == 0].mean()
                                               for j_ in (L.sel[(f, q)] for q in L.other[p])])))
                ih = i_[L.hidden[i_]]
                T, W, _ = C.class_stats(H[ih] @ u, L.av[ih], L.bv[ih])
                th[fn] += float(T); wh[fn] += float(W[f[0]])
                for hd in (True, False):
                    ic = i_[L.hidden[i_] == hd]
                    cell = {(int(a_), int(b_)): float(v_) for a_, b_, v_ in zip(L.av[ic], L.bv[ic], H[ic] @ u)}
                    assert len(ic) == 4 and len(cell) == 4
                    pair[fn]["hidden" if hd else "open"].append(cell[(1, 1)] - cell[(1, 0)] - cell[(0, 1)] + cell[(0, 0)])
            xs["formed"].append(np.concatenate(xf))
        y = np.concatenate(ys); h = np.concatenate(hid)
        o = {k: C.auc(np.concatenate(v), y) for k, v in xs.items()}
        for name, m in (("open", ~h), ("hidden", h)):
            o[name + "_raw"] = C.auc(np.concatenate(xs["raw"])[m], y[m])
            o[name] = C.auc(np.concatenate([x[hh == (name == "hidden")] - x[hh == (name == "hidden")].mean() for x, hh in zip(xs["raw"], hid)]),
                            np.concatenate([yy[hh == (name == "hidden")] for yy, hh in zip(ys, hid)]))
        o["share_hidden"] = {fn: (1.0 - wh[fn] / th[fn] if th[fn] > 0 else float("nan")) for fn in L.names}
        o["level"] = {fn: [float(np.mean(lev[fn][0])), float(np.mean(lev[fn][1]))] for fn in L.names}
        o["gap"] = {fn: float(np.mean(gaps[fn])) for fn in L.names}
        o["pair"] = {fn: {k: float(np.mean(v)) for k, v in pair[fn].items()} for fn in L.names}
        o["total"] = sum(vec[p] for p in L.places)
        out[kind] = o
    return out


def separation(M, layers, L, C, labels, kinds=SEP_KINDS):
    """separation_at for the tokens `labels` at every saved layer, and the cosines of the summed D and Dh with the summed
    direction of the output (O, from last_vectors) at the same token and layer."""
    res = dict(layers=list(layers), tokens={})
    for lab in labels:
        k = LABELS.index(lab)
        e = {kind: {} for kind in kinds}
        for li in range(len(layers)):
            H = M[:, li, k].astype(np.float64)
            r = separation_at(H, L, C, kinds)
            O = unit(sum(last_vectors(H, L).values()))
            for kind in kinds:
                o = r[kind]
                for key in ("placed", "raw", "formed", "open", "hidden", "open_raw", "hidden_raw"):
                    e[kind].setdefault(key, []).append(o[key])
                for fn in L.names:
                    e[kind].setdefault("share_hidden", {}).setdefault(fn, []).append(o["share_hidden"][fn])
                    e[kind].setdefault("level", {}).setdefault(fn, []).append(o["level"][fn])
                    e[kind].setdefault("gap", {}).setdefault(fn, []).append(o["gap"][fn])
                    for k_ in ("hidden", "open"):
                        e[kind].setdefault("pair", {}).setdefault(fn, {}).setdefault(k_, []).append(o["pair"][fn][k_])
                e[kind].setdefault("cos_O", []).append(float(unit(o["total"]) @ O))
            e.setdefault("cos_D_Dh", []).append(float(unit(r["D"]["total"]) @ unit(r["Dh"]["total"])) if "Dh" in r and "D" in r else None)
        res["tokens"][lab] = e
    # is the middle gate's value at the `:` of answer written as it is at the end of its own line?  The summed Dh at the `:`
    # against the summed D at the newline of the middle gate's line and at the token naming the gate, at the same layer.
    if "ans_colon" in labels and "Dh" in kinds:
        tot = lambda lab, li, kind: unit(sum(C.place_vectors(M[:, li, LABELS.index(lab)].astype(np.float64), L, kind).values()))
        res["colon_Dh_against"] = {f"{kind} at {lab}": [float(tot("ans_colon", li, "Dh") @ tot(lab, li, kind)) for li in range(len(layers))]
                                   for lab, kind in (("m_nl", "D"), ("use", "D"), ("m_nl", "Dh"), ("use", "Dh"))}
    return res


def last_gate(H, L, g2):
    """H [prompts, d]: one token's states at one layer.  The read-off of the last gate's value described in the module
    text.  -> dict(auc, cos, forms={form: dict(own, t, sep)}), or None where no placement has a pair term."""
    from circuits import GATE_FN
    import lm_depth2_classes as C
    out = np.array([int(GATE_FN[str(g2[i])](int(L.mid[i]), int(L.cv[i]))) for i in range(L.n)])
    cells = lambda v, i_: cells_of(v, i_, L)
    vec = last_vectors(H, L)
    if max(np.linalg.norm(v) for v in vec.values()) < 1e-9:
        return None
    x = np.zeros(L.n); cos = []
    for p in L.places:
        u = C.held_out(vec, L, p)
        cos.append(float(u @ vec[p] / (np.linalg.norm(vec[p]) + 1e-30)))
        for f in L.two:
            x[L.sel[(f, p)]] = H[L.sel[(f, p)]] @ u
    res = dict(auc=C.auc(x, out), cos=float(np.mean(cos)), forms={})
    for f in L.two:
        num = den = tn = td = 0.0; sep = []
        o = np.array([[GATE_FN[f[1]](m, c) for c in (0, 1)] for m in (0, 1)], dtype=float); oc = o - o.mean()
        for p in L.places:
            i_ = L.sel[(f, p)]
            y = cells(x, i_); yc = y - y.mean()
            num += (yc * oc).sum() ** 2 / (oc ** 2).sum(); den += (yc ** 2).sum()
            tn += 0.5 * (y[0, 1] + y[1, 0]) - y[0, 0]; td += y[1, 1] - y[0, 0]
            sep.append(x[i_[out[i_] == 1]].mean() - x[i_[out[i_] == 0]].mean())
        res["forms"][f"{f[0]}>{f[1]}"] = dict(own=float(num / den), t=float(tn / td), sep=float(np.mean(sep)))
    return res


def selftest(d=64, seed=0):
    """last_gate on made-up states of the 192 prompts."""
    import lm_depth2_classes as C
    from lm_depth2_forms import all_circuits
    from circuits import GATE_FN
    rng = np.random.default_rng(seed)
    cs, meta = all_circuits([("AND", "OR"), ("OR", "AND")])
    z = dict(g1=np.array([m["g1"] for m in meta]), g2=np.array([m["g2"] for m in meta]), a=np.array([m["a"] for m in meta]),
             b=np.array([m["b"] for m in meta]), c=np.array([m["c"] for m in meta]), slot=np.array([m["slot"] for m in meta]),
             vals=np.array([m["vals"] for m in meta]))
    L = C.layout(z)
    out = np.array([int(GATE_FN[str(z["g2"][i])](int(L.mid[i]), int(L.cv[i]))) for i in range(L.n)])
    w, e_a, e_b, e_c, e_m = np.linalg.qr(rng.normal(size=(d, 5)))[0].T          # five orthonormal directions
    base = (3 * L.av[:, None] * e_a + 3 * L.bv[:, None] * e_b + 3 * L.cv[:, None] * e_c + 4 * L.mid[:, None] * e_m
            + 0.05 * rng.normal(size=(L.n, d)))
    ok = True
    def line(name, good, text):
        nonlocal ok
        ok &= bool(good); print(f"{'PASS' if good else 'FAIL'}  {name}: {text}")
    r = last_gate(base + 5 * out[:, None] * w, L, z["g2"])
    own = [r["forms"][f]["own"] for f in r["forms"]]
    line("the output stored as a value, next to codes of a, b, c and of the middle gate", r["auc"] > 0.99 and min(own) > 0.98 and r["cos"] > 0.95,
         f"AUC {r['auc']:.3f}, shares {own[0]:.3f} and {own[1]:.3f} (1 expected), cosine between placements {r['cos']:.2f}")
    r = last_gate(base + 5 * (0.5 * (L.mid + L.cv) + 0.5 * out)[:, None] * w, L, z["g2"])
    own = [r["forms"][f]["own"] for f in r["forms"]]
    line("half a count of mid and c, half the output, on one direction", max(abs(o_ - 0.86) for o_ in own) < 0.02,
         f"shares {own[0]:.3f} and {own[1]:.3f} (0.860 expected)")
    r = last_gate(base + 5 * (L.mid + L.cv)[:, None] * w, L, z["g2"])
    line("a count of mid and c alone (nothing depends on the last gate's word)", abs(r["cos"]) < 0.3,
         f"cosine between placements {r['cos']:+.2f} (no common direction expected), AUC {r['auc']:.2f} (means nothing here)")
    r = last_gate(base, L, z["g2"])
    line("no code of the output at all", abs(r["cos"]) < 0.3, f"cosine between placements {r['cos']:+.2f}")
    # input_code: the value of the input a on one direction whichever line it is, against one direction per input line
    o, _ = input_code(base - 4 * L.mid[:, None] * e_m, L, "a")                # without the middle gate's value, which depends on a
    line("an input's value on one direction whichever input line it is", o["auc"] > 0.99 and o["cos_own"] > 0.95 and abs(o["sep"] - 3) < 0.1,
         f"AUC {o['auc']:.3f}, own effect against the direction from the other lines {o['cos_own']:+.2f}, separation {o['sep']:.2f} (3 expected)")
    o, _ = input_code(base, L, "a")                                           # with it: the effect of a includes half the gate's value
    line("the same next to the middle gate's value on a direction of its own", abs(o["sep"] - np.sqrt(13)) < 0.1,
         f"separation {o['sep']:.2f} (3.61 expected: the effect of a is 3 along its own direction and 4/2 along the gate's)")
    per_line = np.linalg.qr(rng.normal(size=(d, 3)))[0].T                      # one direction for each input line
    H = 3 * L.av[:, None] * per_line[np.array(z["a"])] + 3 * L.bv[:, None] * per_line[np.array(z["b"])] + 0.05 * rng.normal(size=(L.n, d))
    o, _ = input_code(H, L, "a")
    line("an input's value on a direction of its own input line", abs(o["cos_own"]) < 0.3 and abs(o["sep"]) < 0.5,
         f"own effect against the direction from the other lines {o['cos_own']:+.2f}, separation {o['sep']:+.2f} (none expected)")
    # two states that are not the last gate's value and still give a high number on one of the measures
    isA = np.array([str(g) == "AND" for g in z["g2"]])
    r = last_gate(base + 5 * np.where(isA, 0.5 * (L.mid + L.cv), out)[:, None] * w, L, z["g2"])
    fo, fa = [f for f in r["forms"] if f.endswith(">OR")][0], [f for f in r["forms"] if f.endswith(">AND")][0]
    line("the output under a last OR, a count of mid and c under a last AND", r["auc"] > 0.99 and abs(r["forms"][fo]["own"] - 1) < 0.02
         and abs(r["forms"][fa]["own"] - 2 / 3) < 0.02,
         f"AUC {r['auc']:.3f} although only one form holds the value; shares {r['forms'][fo]['own']:.3f} (OR last) and {r['forms'][fa]['own']:.3f} "
         f"(AND last; 1.000 and 0.667 expected): the AUC alone does not show a value")
    some = ((L.av + L.bv + L.cv) >= 1).astype(float)
    r = last_gate(base - 4 * L.mid[:, None] * e_m + 5 * some[:, None] * w, L, z["g2"])
    line("'some input is 1' on one direction, no gate computed", r["forms"][fo]["own"] > 0.98 and r["forms"][fa]["own"] < 0.2,
         f"shares {r['forms'][fo]['own']:.3f} (OR last) and {r['forms'][fa]['own']:.3f} (AND last; 1.000 and 0.111 expected): a high share under "
         f"one gate word alone does not show a value either")
    # separation_at: what the area under the curve of the middle gate's value depends on
    isO = np.array([str(g) == "OR" for g in z["g1"]]).astype(float)
    nomid = base - 4 * L.mid[:, None] * e_m
    o = separation_at(nomid + (4 * L.mid + 10 * isO)[:, None] * e_m, L, C)["D"]
    line("the middle gate's value on one direction, with an offset between the gate words along it",
         all(abs(o[k] - 0.9375) < 0.005 for k in ("placed", "raw", "open", "hidden", "open_raw", "hidden_raw")) and o["formed"] > 0.999,
         f"centred per placement {o['placed']:.4f}, nothing subtracted {o['raw']:.4f}, open prompts {o['open']:.4f}, hidden prompts {o['hidden']:.4f} "
         f"(0.9375 expected for all four: the AND prompt at 1 lies below the OR prompt at 0, one of 16 comparisons), centred per placement "
         f"and form {o['formed']:.4f} (1 expected)")
    o = separation_at(nomid + (L.av + L.bv + L.mid - 1.5 * isO)[:, None] * 4 * e_m, L, C)["D"]
    line("a count plus the value, with an offset against the OR form", abs(o["placed"] - 0.75) < 0.005 and abs(o["raw"] - 0.75) < 0.005
         and o["formed"] > 0.999, f"centred per placement {o['placed']:.4f}, nothing subtracted {o['raw']:.4f} (0.75 expected), "
         f"centred per placement and form {o['formed']:.4f} (1 expected)")
    e_h = rng.normal(size=d)
    for e_ in (w, e_a, e_b, e_c, e_m):                                        # orthogonal to every code in the made-up states
        e_h = e_h - (e_h @ e_) * e_
    e_h = unit(e_h)
    # (the hidden prompts' code is made 10 times longer than the noise needs, so that the direction found from them has
    # almost no chance component along the other codes; with equal lengths that component alone gives 0.6 to 0.7)
    r2 = separation_at(nomid + L.mid[:, None] * np.where(L.hidden[:, None], 40 * e_h, 4 * e_m), L, C)
    line("the value on one direction in the open prompts and on another in the hidden ones",
         r2["Dh"]["hidden_raw"] > 0.999 and abs(r2["Dh"]["open_raw"] - 0.5) < 0.15 and r2["Dh"]["placed"] < 0.9
         and min(r2["Dh"]["share_hidden"].values()) > 0.98,
         f"along the direction from the hidden prompts: hidden prompts {r2['Dh']['hidden_raw']:.3f} (1 expected), open prompts "
         f"{r2['Dh']['open_raw']:.3f} (0.5 expected), all prompts {r2['Dh']['placed']:.3f}; share in the hidden cells "
         + " and ".join(f"{v:.3f}" for v in r2["Dh"]["share_hidden"].values()))
    # the pair combination along Dh: the gate's value held in the hidden prompts gives +gap and -gap in the hidden cells and
    # nothing in the open ones; "the two operands add up to more than c" (an AND of the operands with c = 1, an OR with
    # c = 0), written whatever the gate word, looks the same among the hidden prompts and shows in the open cells of the
    # other form
    mA, mO = [fn for fn in L.names if fn.startswith("AND")][0], [fn for fn in L.names if fn.startswith("OR")][0]
    pr = r2["Dh"]["pair"]
    line("the pair combination along the hidden prompts' direction, value held in the hidden prompts only",
         abs(pr[mA]["hidden"] - 40) < 1 and abs(pr[mO]["hidden"] + 40) < 1 and abs(pr[mA]["open"]) < 2 and abs(pr[mO]["open"]) < 2,
         f"hidden cells {pr[mA]['hidden']:+.1f} (AND in the middle) and {pr[mO]['hidden']:+.1f} (OR; +40 and -40 expected), open cells "
         f"{pr[mA]['open']:+.1f} and {pr[mO]['open']:+.1f} (0 expected)")
    q = np.where(L.cv == 1, L.av & L.bv, L.av | L.bv)
    r3 = separation_at(nomid + 40 * q[:, None] * e_h, L, C)["Dh"]
    pr = r3["pair"]
    line("a function of c and the operands that ignores the gate word, equal to the gate's value in the hidden prompts",
         r3["hidden_raw"] > 0.999 and min(r3["share_hidden"].values()) > 0.98
         and abs(pr[mO]["open"] - 40) < 1 and abs(pr[mA]["open"] + 40) < 1 and abs(pr[mA]["hidden"] - 40) < 1 and abs(pr[mO]["hidden"] + 40) < 1,
         f"hidden prompts {r3['hidden_raw']:.3f} and shares " + " and ".join(f"{v:.3f}" for v in r3["share_hidden"].values())
         + f" (as for a stored value), and the pair combination in the open cells of the other form gives it away: {pr[mO]['open']:+.1f} "
         f"with an OR in the middle and c = 1, {pr[mA]['open']:+.1f} with an AND and c = 0 (+40 and -40 expected; 0 for the gate's value)")
    g = separation_at(nomid + (4 * L.mid * (1 + isO))[:, None] * e_m, L, C)["D"]["gap"]
    line("the gap between the gate's two values within each form", all(abs(g[fn] - (8 if fn.startswith("OR") else 4)) < 0.1 for fn in g),
         "gaps " + ", ".join(f"{fn} {v:.2f}" for fn, v in g.items()) + " (4 with an AND and 8 with an OR in the middle expected)")
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--do", default="states"); ap.add_argument("--model", default="")
    ap.add_argument("--ref", default="", help="the file lm_depth2.py saved for the same prompts")
    ap.add_argument("--acts", default=""); ap.add_argument("--out", default="")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--forms", default="AND>OR,OR>AND")
    ap.add_argument("--first_layer", type=int, default=22); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--limit", type=int, default=0, help="only the first prompts (a test of the states run)")
    a = ap.parse_args()
    if a.do == "selftest":
        sys.exit(0 if selftest() else 1)
    assert a.ref and a.acts and a.out, "--ref, --acts and --out are needed for every step but the self-test"
    from lm_depth2_forms import all_circuits
    z = np.load(a.ref, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]], "the reference file is not of these prompts"
    n = len(cs); NL = z["X_mid_nl"].shape[1]; d = z["X_mid_nl"].shape[2]
    layers = list(range(a.first_layer, NL - 1))
    shape = (n, len(layers), len(LABELS), d)
    os.makedirs(a.acts, exist_ok=True)
    info_path, mm_path = os.path.join(a.acts, "info.json"), os.path.join(a.acts, "tokens.f16")
    if "states" not in a.do and os.path.exists(info_path):    # an analysis of saved states uses the layers they were saved at
        layers = json.load(open(info_path))["layers"]
        shape = (n, len(layers), len(LABELS), d)
    t0 = time.time()

    if "states" in a.do:
        import torch
        from prompts import make_prefix, circuit_block
        from lm import LM
        from lm_tools import default_shots, circuit_positions
        lm = LM(a.model, threads=a.threads)
        assert lm.n_layers == NL and lm.d_model == d
        lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
        texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
        pos = circuit_positions(lm, cs)
        toks = [tokens_of(pos[i], meta[i]) for i in range(n)]
        info = dict(labels=list(LABELS), layers=layers, shape=list(shape), ref=a.ref, model=a.model, done=0, ld=[], max_ld_diff=0.0)
        if os.path.exists(info_path) and json.load(open(info_path))["shape"] == list(shape):
            info = json.load(open(info_path)); M = np.lib.format.open_memmap(mm_path, mode="r+")
        else:
            M = np.lib.format.open_memmap(mm_path, mode="w+", dtype=np.float16, shape=shape)
        stop = min(n, a.limit) if a.limit else n
        for i in range(info["done"], stop):
            o = lm.run([texts[i]], cache=layers, keep=[toks[i]])
            M[i] = o["resid"][0].numpy()
            info["ld"].append(float(o["ld"][0])); info["done"] = i + 1
            info["max_ld_diff"] = max(info["max_ld_diff"], abs(float(o["ld"][0]) - float(z["ld"][i])))
            if (i + 1) % 16 == 0 or i + 1 == stop:
                M.flush(); json.dump(info, open(info_path, "w"))
                print(f"states {i + 1}/{n} ({time.time() - t0:.0f}s); largest difference from the saved logit differences {info['max_ld_diff']:.4f}", flush=True)
        del M
        if stop < n:
            return

    info = json.load(open(info_path))
    assert info["done"] == n, "the states run is not complete"
    M = np.load(mm_path, mmap_mode="r")
    import lm_depth2_classes as C
    # the tokens that lm_depth2.py saved too must agree with its file
    same = {}
    for lab, key in SAME.items():
        k = LABELS.index(lab)
        same[lab] = float(np.max(np.abs(M[:, :, k].astype(np.float32) - z["X_" + key][:, layers].astype(np.float32))))
    print("largest difference from the states lm_depth2.py saved, by token:", {k: round(v, 4) for k, v in same.items()}, flush=True)
    base = {k: z[k] for k in ("g1", "g2", "a", "b", "c", "slot", "vals")}
    if a.do == "geometry":
        L = C.layout(base)
        res = json.load(open(a.out))
        res["geometry"] = geometry(M, layers, L, [l for l in (28, 30, 32, 34, 36, 38, 40, 44, 46) if l in layers])
        for k, v in res["geometry"]["cos"].items():
            print(f"O at the `:` of answer against {k}: " + " ".join(f"{l}: {x:+.2f}" for l, x in zip(res["geometry"]["layers"], v)), flush=True)
        json.dump(res, open(a.out, "w"))
        return
    if a.do == "sep":
        L = C.layout(base)
        res = json.load(open(a.out))
        res["sep"] = sp = separation(M, layers, L, C, list(LABELS))
        # the new code must reproduce the area under the curve that the main analysis stored
        worst = max(abs(x - y) for lab in LABELS for kind in SEP_KINDS
                    for x, y in zip(sp["tokens"][lab][kind]["placed"], res["tokens"][lab][kind]["auc"]) if y == y)
        print(f"'placed' differs from the stored area under the curve by at most {worst:.2e}", flush=True)
        assert worst < 1e-9
        sp["same_as_stored"] = worst
        for lab in ("m_b", "m_nl", "use", "ans_colon"):
            for kind in SEP_KINDS:
                e = sp["tokens"][lab][kind]
                print(f"{lab:10s} {kind:2s} " + " ".join(f"{l}: {e['placed'][i]:.2f}/{e['raw'][i]:.2f}/{e['formed'][i]:.2f}/h{e['hidden'][i]:.2f}"
                                                         for i, l in enumerate(layers) if l in (26, 28, 30, 33, 34, 36, 46)), flush=True)
        json.dump(res, open(a.out, "w"))
        return
    if a.do == "usesites":
        L = C.layout(base)
        res = json.load(open(a.out))
        res["usesites"] = u_ = usesites(M, layers, L, z, [l for l in range(22, NL - 1, 2) if l in layers])
        for k, v in u_["sites"].items():
            print(f"{k}: one threshold " + " ".join(f"{l}: {x:.2f}" for l, x in zip(u_["layers"], v["auc"]))
                  + "   own effect against the direction from the other lines " + " ".join(f"{x:+.2f}" for x in v["cos_own"]), flush=True)
        for k, v in u_["cos"].items():
            print(f"{k}: " + " ".join(f"{l}: {x:+.2f}" for l, x in zip(u_["layers"], v)), flush=True)
        json.dump(res, open(a.out, "w"))
        return
    if "last" in a.do:
        L = C.layout(base)
        res = json.load(open(a.out))
        iu, ic = LABELS.index("use"), LABELS.index("cuse")
        first_is_use = (np.array(z["slot"]) == 0)[:, None]
        last = {}
        for lab in LAST_ROWS:
            rows = []
            for li in range(len(layers)):
                if lab in ("arg1", "arg2"):
                    U_, C_ = M[:, li, iu].astype(np.float64), M[:, li, ic].astype(np.float64)
                    H = np.where(first_is_use, U_, C_) if lab == "arg1" else np.where(first_is_use, C_, U_)
                else:
                    H = M[:, li, LABELS.index(lab)].astype(np.float64)
                rows.append(last_gate(H, L, z["g2"]))
            forms = list(rows[0]["forms"])
            last[lab] = dict(auc=[r["auc"] for r in rows], cos=[r["cos"] for r in rows],
                             **{f: dict(own=[r["forms"][f]["own"] for r in rows], t=[r["forms"][f]["t"] for r in rows],
                                        sep=[r["forms"][f]["sep"] for r in rows]) for f in forms})
            b_ = int(np.argmax(last[lab]["auc"]))
            print(f"{lab:10s} last gate: best AUC {last[lab]['auc'][b_]:.2f} at layer {layers[b_]}; shares there "
                  + " ".join(f"{f} {last[lab][f]['own'][b_]:.2f}" for f in forms) + f"; cosine between placements {last[lab]['cos'][b_]:+.2f}", flush=True)
        res["last"] = last; res["last_text"] = LAST_TEXT
        json.dump(res, open(a.out, "w"))
        return
    kinds = ("D", "Dh", "VA", "VO")
    res = dict(args=vars(a), labels=list(LABELS), text=TEXT, layers=layers, n=n, kinds=list(kinds), same_as_saved=same,
               max_ld_diff=info["max_ld_diff"], tokens={})
    for k, lab in enumerate(LABELS):
        X = np.zeros((n, NL, d), dtype=np.float16)
        X[:, layers] = M[:, :, k]
        r = C.direction({**base, "X_tok": X}, kinds=kinds, positions=["tok"])
        forms = r["forms"]
        out = {}
        for kind in kinds:
            o = r["pos"]["tok"][kind]
            e = dict(auc=[o["auc"][l] for l in layers], cos_own=[o["cos_own"][l] for l in layers])
            for f in forms:
                g = f.split(">")[0]
                m_ = {ab: np.array([o["means"][f][ab][l] for l in layers]) for ab in ("00", "01", "10", "11")}
                with np.errstate(divide="ignore", invalid="ignore"):
                    t = (0.5 * (m_["01"] + m_["10"]) - m_["00"]) / (m_["11"] - m_["00"])
                e[f] = dict(own=[o["share"][f][g][l] for l in layers], other=[o["share"][f]["OR" if g == "AND" else "AND"][l] for l in layers],
                            hidden=[o["share_hidden"][f][l] for l in layers], open=[o["share_open"][f][l] for l in layers],
                            hidden_over_open=[o["hidden_over_open"][f][l] for l in layers], var=[o["frac_var"][f][l] for l in layers],
                            t=[None if not np.isfinite(x) else float(x) for x in t], sep=(m_["11"] - m_["00"]).tolist())
            out[kind] = e
        res["tokens"][lab] = out
        res["forms"] = forms
        best = int(np.argmax(out["D"]["auc"]))
        print(f"{lab:10s} D: best AUC {out['D']['auc'][best]:.2f} at layer {layers[best]}; own share there "
              + " ".join(f"{f} {out['D'][f]['own'][best]:.2f} (hidden cells {out['D'][f]['hidden'][best]:.2f})" for f in forms)
              + f"   ({time.time() - t0:.0f}s)", flush=True)
        json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
