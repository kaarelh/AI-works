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
t, off and ab_split are pooled over the groups and the two values of c as ratios of sums, so that a cell in which the
counts 0 and 2 nearly coincide (the last gate hides the middle gate) cannot dominate; t_open uses only the cells in
which the last gate lets the middle gate through (an OR with c = 0, an AND with c = 1, an XOR always).
The same quantities are given for the logit difference (a scalar, so `off` is zero and `share` is that of
lm_depth2_forms.py).

A read-off direction.  The whole state of a token also holds the operands, so the shares above can stay far from 1
while one direction of the state holds the gate's value.  `direction` looks along one candidate direction per token and
layer, found on OTHER lines: for a placement of the middle gate (its two input lines in order, and its slot in the last
line), the direction is the sum over the placements with another pair of input lines of
    D    the pair term of (a, b) with AND as the middle gate minus the pair term with OR (lm_depth2.py; d/2 for a value
         stored on a direction d whatever the gate word), or
    Dh   the same from the prompts in which the last gate hides the middle gate (an OR whose other operand is 1, an
         AND whose other operand is 0).  A token that holds the ANSWER has a pair term that depends on the middle
         gate's word as well, so at tokens that come after c is named D can be the answer's direction.  In the
         prompts used for Dh the answer does not depend on (a, b), so Dh cannot be.
    cm   the mean state with the gate's value 1 minus the mean state with the value 0, within each form, averaged over
         the two forms (what a probe for the value finds; for a count it is the count's direction).
Every state of the placement is projected on that direction.  Stored per form: the shares as above for the projection;
the mean projection at each of the four assignments of (a, b), centred within each group and value of c; the share of
the state's variance over (a, b) that lies on the direction; and, over both forms together with the projections centred
on the placement's 16 prompts, how well ONE threshold separates the gate's value 1 from 0 whatever the gate word (the
area under the curve: 1 for a value stored on one direction with no offset between the gate words).  That area is also
stored with each form's projections centred separately (`auc_formed`: an offset between the two gate words can then
not help the threshold), and among the prompts in which the last gate lets the middle gate through and among those in
which it hides it, each centred within the placement (`auc_open`, `auc_hidden`; lm_depth2_tokens.py --do sep computes
the same three numbers for the files with every token).  `means_c` holds the mean projection at the four assignments
separately for each value of c, centred within each group: every token of the gate lines has seen c's input line, and
the read-off of an AND turns out to depend on it.  Also stored: the
own-gate share separately in the cells where the last gate hides the middle gate and where it lets it through, and the
variance of the projection over (a, b) in the first over that in the second (`hidden_over_open`: 1 for the middle
gate's value, which varies whether or not it matters; 0 for the answer, which does not vary where it is hidden).  A value on the
direction gives, per form, the shares 1 (own gate), 1/9 and 1/3 and puts the count 1 with the count 0 (AND) or with
the count 2 (OR); a count gives 2/3, 2/3, 0 and puts the count 1 half way under both gate words.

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
    -> total sum of squares [...], within-class sums of squares {gate: [...]}, and the parts of the three geometric
    numbers (see pooled()): with m0, m1, m2 the means at the counts 0, 1 and 2 and d = m2 - m0, the products
    (m1 - m0).d, d.d and (m1 - m0).(m1 - m0), and the squared distance between the two assignments with count 1.
    The leading axis is the assignment; the last axis (if H has more than one) is the state's dimension."""
    H = np.asarray(H, dtype=np.float64)
    vec = H.ndim > 1
    sq = (lambda x: (x ** 2).sum(-1)) if vec else (lambda x: x ** 2)
    dot = (lambda x, y: (x * y).sum(-1)) if vec else (lambda x, y: x * y)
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
    e, d = ones.mean(0) - m0, m2 - m0
    return tot, within, dict(ed=dot(e, d), dd=dot(d, d), ee=dot(e, e), split=sq(ones[0] - ones[1]))


def pooled(parts):
    """parts: the dicts of class_stats for a set of cells -> t, off, ab_split as ratios of sums over the cells.
    t = sum (m1 - m0).d / sum d.d;  off^2 = sum |m1 - m0 - t d|^2 / sum d.d;  ab_split^2 = sum |h(1,0) - h(0,1)|^2 / sum d.d."""
    S = {k: sum(p[k] for p in parts) for k in ("ed", "dd", "ee", "split")}
    with np.errstate(invalid="ignore", divide="ignore"):
        t = S["ed"] / S["dd"]
        off = np.sqrt(np.maximum(S["ee"] - S["ed"] ** 2 / S["dd"], 0.0) / S["dd"])
        split = np.sqrt(S["split"] / S["dd"])
    return t, off, split


def lets_through(g2, c_):
    """Does the last gate let the middle gate's value through when its other operand is c_?"""
    return True if g2 == "XOR" else (c_ == 0) if g2 == "OR" else (c_ == 1)


def analyse(z):
    g1, g2, la, lb, lc, slot, vals = z["g1"], z["g2"], z["a"], z["b"], z["c"], z["slot"], z["vals"]
    n = len(g1)
    keys = sorted({(g1[i], g2[i], int(la[i]), int(lb[i]), int(slot[i])) for i in range(n)})
    sel = {k: np.where((g1 == k[0]) & (g2 == k[1]) & (la == k[2]) & (lb == k[3]) & (slot == k[4]))[0] for k in keys}
    forms = sorted({f"{k[0]}>{k[1]}" for k in keys})
    res = dict(n=n, forms=forms, positions=[p for p in POSITIONS if "X_" + p in z], gates=list(GATES), act={}, ld={})

    def run(get):
        """get(idx) -> the quantity at the prompts idx [4, ...].  -> per form: share, t, t_open, off, ab_split."""
        out = {}
        for f in forms:
            tot, within = 0.0, {g: 0.0 for g in GATES}
            parts, parts_open = [], []
            for k in [k for k in keys if f"{k[0]}>{k[1]}" == f]:
                i_ = sel[k]
                for c_ in (0, 1):
                    idx = i_[vals[i_, lc[i_]] == c_]
                    assert len(idx) == 4
                    T, W, P = class_stats(get(idx), vals[idx, la[idx]], vals[idx, lb[idx]])
                    tot = tot + T
                    for g in GATES:
                        within[g] = within[g] + W[g]
                    parts.append(P)
                    if lets_through(k[1], c_):
                        parts_open.append(P)
            t, off, split = pooled(parts)
            out[f] = dict(share={g: (1.0 - within[g] / tot).tolist() for g in GATES},
                          t=t.tolist(), t_open=pooled(parts_open)[0].tolist(), off=off.tolist(), ab_split=split.tolist())
        return out

    ld = z["ld"].astype(np.float64)
    res["ld"] = run(lambda idx: ld[idx])
    for pos in res["positions"]:
        X = z["X_" + pos]
        res["act"][pos] = run(lambda idx: X[idx].astype(np.float64))        # [4, layers, d]
        res["n_layers"] = int(X.shape[1])
    return res


def auc(x, y):
    """Area under the curve of x for y == 1 against y == 0 (ties count one half)."""
    x1, x0 = x[y == 1], x[y == 0]
    if len(x1) == 0 or len(x0) == 0:
        return float("nan")
    return float(((x1[:, None] > x0[None, :]).sum() + 0.5 * (x1[:, None] == x0[None, :]).sum()) / (len(x1) * len(x0)))


def layout(z):
    """The index sets of a saved file of two forms (one with AND, one with OR as the middle gate) that direction() and
    cv_directions() share.  A placement is (line of a, line of b, slot of the middle gate in the last gate's line)."""
    from types import SimpleNamespace
    g1, g2, la, lb, lc, slot, vals = (z[k] for k in ("g1", "g2", "a", "b", "c", "slot", "vals"))
    n = len(g1)
    forms = sorted({(str(g1[i]), str(g2[i])) for i in range(n)})
    fA = [f for f in forms if f[0] == "AND"]; fO = [f for f in forms if f[0] == "OR"]
    assert len(forms) == 2 and len(fA) == 1 and len(fO) == 1, f"need one form with AND and one with OR in the middle: {forms}"
    two = (fA[0], fO[0])
    places = sorted({(int(la[i]), int(lb[i]), int(slot[i])) for i in range(n)})
    sel = {(f, p): np.where((g1 == f[0]) & (g2 == f[1]) & (la == p[0]) & (lb == p[1]) & (slot == p[2]))[0] for f in two for p in places}
    assert all(len(v) == 8 for v in sel.values())
    ar = np.arange(n)
    av, bv, cv = vals[ar, la], vals[ar, lb], vals[ar, lc]
    return SimpleNamespace(
        n=n, two=two, names=[f"{f[0]}>{f[1]}" for f in two], places=places, sel=sel, av=av, bv=bv, cv=cv,
        mid=np.array([GATE_FN[str(g1[i])](int(av[i]), int(bv[i])) for i in range(n)]),
        # the placements whose middle gate reads another pair of input lines
        other={p: [q for q in places if {q[0], q[1]} != {p[0], p[1]}] for p in places},
        place_of=np.array([places.index((int(la[i]), int(lb[i]), int(slot[i]))) for i in range(n)]),
        # the last gate hides the middle gate: the answer does not depend on (a, b) in these prompts
        hidden=np.array([not lets_through(str(g2[i]), int(cv[i])) for i in range(n)]))


def place_vectors(H, L, kind):
    """H [prompts, d]: one token's states at one layer.  -> {placement: the vector D, Dh or cm of the module text}."""
    out = {}
    for p in L.places:
        iA, iO = L.sel[(L.two[0], p)], L.sel[(L.two[1], p)]
        if kind == "Dh":                                        # as D, from the prompts in which the last gate hides the middle gate
            iA, iO = iA[L.hidden[iA]], iO[L.hidden[iO]]
            assert len(iA) == 4 and len(iO) == 4
        if kind in ("D", "Dh"):
            sg = lambda i_: ((-1.0) ** (L.av[i_] + L.bv[i_]))[:, None]
            out[p] = (sg(iA) * H[iA]).mean(0) - (sg(iO) * H[iO]).mean(0)
        elif kind == "cm":
            out[p] = 0.5 * sum(H[i_[L.mid[i_] == 1]].mean(0) - H[i_[L.mid[i_] == 0]].mean(0) for i_ in (iA, iO))
        elif kind in ("VA", "VO", "dS"):
            # the parts of the three terms in (a, b) that depend on the gate word: dA, dB (single operands), dP (pair).
            # If the value is written along m_AND under an AND and along m_OR under an OR, and everything else about
            # the operands is written the same under both words, then dA = dB = (m_AND - m_OR)/4, dP = (m_AND + m_OR)/4,
            # so VA = dP + (dA + dB)/2 = m_AND/2 and VO = dP - (dA + dB)/2 = m_OR/2.  dS = dA + dB.
            sa = lambda i_: (2.0 * L.av[i_] - 1)[:, None]; sb = lambda i_: (2.0 * L.bv[i_] - 1)[:, None]
            dA = (sa(iA) * H[iA]).mean(0) - (sa(iO) * H[iO]).mean(0)
            dB = (sb(iA) * H[iA]).mean(0) - (sb(iO) * H[iO]).mean(0)
            dP = (sa(iA) * sb(iA) * H[iA]).mean(0) - (sa(iO) * sb(iO) * H[iO]).mean(0)
            out[p] = dP + 0.5 * (dA + dB) if kind == "VA" else dP - 0.5 * (dA + dB) if kind == "VO" else dA + dB
        else:
            raise ValueError(kind)
    return out


def held_out(vec, L, p):
    """The unit direction for the placement p: the sum of the vectors of the placements on another pair of input lines."""
    w = sum(vec[q] for q in L.other[p])
    return w / (np.linalg.norm(w) + 1e-30)


def cv_directions(z, pos, kind="D"):
    """For the token `pos`: U [placements, layers, d] the held-out unit direction of each placement (32 bits), and
    gap [placements, layers]: along that direction, the mean projection of the states with the gate's value 1 minus that
    of the states with the value 0, within each form, averaged over the two forms and over the OTHER placements (so
    that neither the direction nor the gap of a placement uses its own prompts).  For the kinds VA and VO, the direction
    of the value under one gate word, the gap is taken in the form with that gate word only.  Also returns the layout."""
    L = layout(z)
    X = z["X_" + pos]
    NL = X.shape[1]
    U = np.zeros((len(L.places), NL, X.shape[2]), dtype=np.float32); gap = np.zeros((len(L.places), NL))
    for l in range(NL):
        H = X[:, l, :].astype(np.float64)
        vec = place_vectors(H, L, kind)
        for j, p in enumerate(L.places):
            u = held_out(vec, L, p)
            U[j, l] = u
            g = []
            for q in L.other[p]:
                for f in ((L.two[0],) if kind == "VA" else (L.two[1],) if kind == "VO" else L.two):
                    i_ = L.sel[(f, q)]
                    if kind == "Dh":
                        i_ = i_[L.hidden[i_]]
                    x = H[i_] @ u
                    g.append(x[L.mid[i_] == 1].mean() - x[L.mid[i_] == 0].mean())
            gap[j, l] = np.mean(g)
    return U, gap, L


def gate_codes(z, positions=None):
    """Is the value of an AND and of an OR written along one direction or along two?  Per token and layer: the mean
    lengths of the gate-word parts of the three terms in (a, b) (dA and dB for the single operands, dP for the pair),
    and cosines between a placement's own vector and the sum over the placements on another pair of input lines:
    VA with VA and VO with VO (how well each direction repeats across placements, the ceiling for the next two), VA
    with VO and VO with VA (how alike the two directions are), dA with dB (alike if both are (m_AND - m_OR)/4)."""
    L = layout(z)
    out = {}
    cosm = lambda a_, b_: float(a_ @ b_ / (np.linalg.norm(a_) * np.linalg.norm(b_) + 1e-30))
    for pos in (positions or [q for q in POSITIONS if "X_" + q in z]):
        X = z["X_" + pos]
        o = {k: [] for k in ("len_dA", "len_dB", "len_dP", "va_va", "vo_vo", "va_vo", "vo_va", "dA_dB")}
        for l in range(X.shape[1]):
            H = X[:, l, :].astype(np.float64)
            sa = lambda i_: (2.0 * L.av[i_] - 1)[:, None]; sb = lambda i_: (2.0 * L.bv[i_] - 1)[:, None]
            dA, dB, dP = {}, {}, {}
            for p in L.places:
                iA, iO = L.sel[(L.two[0], p)], L.sel[(L.two[1], p)]
                dA[p] = (sa(iA) * H[iA]).mean(0) - (sa(iO) * H[iO]).mean(0)
                dB[p] = (sb(iA) * H[iA]).mean(0) - (sb(iO) * H[iO]).mean(0)
                dP[p] = (sa(iA) * sb(iA) * H[iA]).mean(0) - (sa(iO) * sb(iO) * H[iO]).mean(0)
            VA = {p: dP[p] + 0.5 * (dA[p] + dB[p]) for p in L.places}; VO = {p: dP[p] - 0.5 * (dA[p] + dB[p]) for p in L.places}
            ho = lambda v, p: sum(v[q] for q in L.other[p])
            mean = lambda f: float(np.mean([f(p) for p in L.places]))
            o["len_dA"].append(mean(lambda p: np.linalg.norm(dA[p]))); o["len_dB"].append(mean(lambda p: np.linalg.norm(dB[p])))
            o["len_dP"].append(mean(lambda p: np.linalg.norm(dP[p])))
            o["va_va"].append(mean(lambda p: cosm(VA[p], ho(VA, p)))); o["vo_vo"].append(mean(lambda p: cosm(VO[p], ho(VO, p))))
            o["va_vo"].append(mean(lambda p: cosm(VA[p], ho(VO, p)))); o["vo_va"].append(mean(lambda p: cosm(VO[p], ho(VA, p))))
            o["dA_dB"].append(mean(lambda p: cosm(dA[p], ho(dB, p))))
        out[pos] = o
    return out


def direction(z, kinds=("D", "Dh", "cm"), positions=None):
    """One candidate read-off direction per token and layer, found on other lines, and what lies along it (module text)."""
    L = layout(z)
    two, names, places, sel, av, bv, cv, mid = L.two, L.names, L.places, L.sel, L.av, L.bv, L.cv, L.mid
    AB = ("00", "01", "10", "11")
    res = dict(forms=names, kinds=list(kinds), n_places=len(places), pos={})
    keep = {}                                                   # (pos, kind) -> [layers, places, d] for the cosines between tokens
    for pos in (positions or [q for q in POSITIONS if "X_" + q in z]):
        X = z["X_" + pos]
        NL = X.shape[1]
        out = {k: dict(share={f: {g: [] for g in GATES} for f in names}, means={f: {ab: [] for ab in AB} for f in names},
                       means_c={f: {c_: {ab: [] for ab in AB} for c_ in ("0", "1")} for f in names},
                       frac_var={f: [] for f in names}, auc=[], auc_formed=[], auc_open=[], auc_hidden=[], cos_own=[], length=[],
                       share_hidden={f: [] for f in names}, share_open={f: [] for f in names}, hidden_over_open={f: [] for f in names})
               for k in kinds}
        for k in kinds:
            keep[(pos, k)] = np.zeros((NL, len(places), X.shape[2]), dtype=np.float32)
        for l in range(NL):
            H = X[:, l, :].astype(np.float64)
            vec = {k: place_vectors(H, L, k) for k in kinds}
            for k in kinds:
                tot = {f: 0.0 for f in names}; within = {f: {g: 0.0 for g in GATES} for f in names}
                msum = {f: {ab: 0.0 for ab in AB} for f in names}; state_tot = {f: 0.0 for f in names}
                msum_c = {f: {c_: {ab: 0.0 for ab in AB} for c_ in ("0", "1")} for f in names}
                # the form's own gate, separately in the cells where the last gate hides the middle gate and where it does not
                th = {f: [0.0, 0.0] for f in names}; wh = {f: [0.0, 0.0] for f in names}
                xs, ys, cs_, ln = [], [], [], []
                raw, hs, xf = [], [], []                        # for the three further areas under the curve
                for j, p in enumerate(places):
                    keep[(pos, k)][l, j] = vec[k][p]
                    u = held_out(vec[k], L, p)
                    cs_.append(float(vec[k][p] @ u / (np.linalg.norm(vec[k][p]) + 1e-30))); ln.append(float(np.linalg.norm(vec[k][p])))
                    both = np.concatenate([sel[(f, p)] for f in two])
                    xb = H[both] @ u
                    xs.append(xb - xb.mean()); ys.append(mid[both])
                    raw.append(xb); hs.append(L.hidden[both])
                    xf.append(np.concatenate([H[sel[(f, p)]] @ u - (H[sel[(f, p)]] @ u).mean() for f in two]))   # same order as `both`
                    for f, fn in zip(two, names):
                        i_ = sel[(f, p)]
                        for c_ in (0, 1):
                            idx = i_[cv[i_] == c_]
                            x = H[idx] @ u
                            T, W, _ = class_stats(x, av[idx], bv[idx])
                            tot[fn] += float(T); state_tot[fn] += float(((H[idx] - H[idx].mean(0)) ** 2).sum())
                            hid = int(not lets_through(f[1], c_))
                            th[fn][hid] += float(T); wh[fn][hid] += float(W[f[0]])
                            for g in GATES:
                                within[fn][g] += float(W[g])
                            for i in range(4):
                                msum[fn][f"{av[idx][i]}{bv[idx][i]}"] += float(x[i] - x.mean())
                                msum_c[fn][str(c_)][f"{av[idx][i]}{bv[idx][i]}"] += float(x[i] - x.mean())
                o = out[k]
                for fn in names:
                    for g in GATES:
                        o["share"][fn][g].append(1.0 - within[fn][g] / tot[fn] if tot[fn] > 0 else float("nan"))
                    for ab in AB:
                        o["means"][fn][ab].append(msum[fn][ab] / (2 * len(places)))
                        for c_ in ("0", "1"):
                            o["means_c"][fn][c_][ab].append(msum_c[fn][c_][ab] / len(places))
                    o["frac_var"][fn].append(tot[fn] / state_tot[fn] if state_tot[fn] > 0 else float("nan"))
                    o["share_open"][fn].append(1.0 - wh[fn][0] / th[fn][0] if th[fn][0] > 0 else float("nan"))
                    o["share_hidden"][fn].append(1.0 - wh[fn][1] / th[fn][1] if th[fn][1] > 0 else float("nan"))
                    o["hidden_over_open"][fn].append(th[fn][1] / th[fn][0] if th[fn][0] > 0 else float("nan"))
                o["auc"].append(auc(np.concatenate(xs), np.concatenate(ys)))
                o["auc_formed"].append(auc(np.concatenate(xf), np.concatenate(ys)))
                for name, flag in (("open", False), ("hidden", True)):
                    o["auc_" + name].append(auc(np.concatenate([x[h == flag] - x[h == flag].mean() if (h == flag).any() else x[:0] for x, h in zip(raw, hs)]),
                                                np.concatenate([yy[h == flag] for yy, h in zip(ys, hs)])))
                o["cos_own"].append(float(np.mean(cs_))); o["length"].append(float(np.mean(ln)))
        res["pos"][pos] = out
        res["n_layers"] = int(NL)
    # the cosine between the same placement's vectors at two tokens (is it one direction at the line and at the use site?)
    res["cos_between"] = {}
    done = sorted({q for q, _ in keep})
    for i, p1 in enumerate(done):
        for p2 in done[i + 1:]:
            for k in kinds:
                A, B = keep[(p1, k)].astype(np.float64), keep[(p2, k)].astype(np.float64)
                c_ = (A * B).sum(-1) / (np.linalg.norm(A, axis=-1) * np.linalg.norm(B, axis=-1) + 1e-30)
                res["cos_between"][f"{p1}|{p2}|{k}"] = c_.mean(1).tolist()
    return res


def along(means, form):
    """From the mean projections at the four assignments: where the count 1 lies between the counts 0 and 2 (t), and
    the gap inside the class that the form's own gate merges, over the gap between the gate's two values (`split`:
    0 for a stored value; -3/4 for a count; positive if the count that should be merged lies on the far side)."""
    x00, x1, x11 = np.array(means["00"]), 0.5 * (np.array(means["01"]) + np.array(means["10"])), np.array(means["11"])
    with np.errstate(invalid="ignore", divide="ignore"):
        t = (x1 - x00) / (x11 - x00)
        if form.startswith("AND"):
            split = (x00 - x1) / (x11 - (x00 + 2 * x1) / 3)
        else:
            split = (x11 - x1) / (x00 - (x11 + 2 * x1) / 3)
    return t, split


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
        tot, within, P = class_stats(H, av, bv)
        t, off, _ = pooled([P])
        share = {g: 1.0 - within[g] / tot for g in GATES}
        good = all(abs(share[g] - want[g]) < 1e-9 for g in GATES) and (t_want is None or abs(t - t_want) < 1e-9)
        ok &= good
        tail = f"   t {t:.3f}   off the line {off:.3f}" if t_want is not None else "   (t is undefined: the counts 0 and 2 coincide)"
        print(f"{'PASS' if good else 'FAIL'}  {name}: share " + " ".join(f"{g} {share[g]:.3f}" for g in GATES) + tail)
    # the read-off direction, on made-up prompts with the real layout of the 192 two-level prompts: every token state is
    # a base that depends on the gate word, a code for each input line's value, and either the gate's value on one
    # direction or the count of the gate's operands on one direction
    from lm_depth2 import all_circuits
    _, meta = all_circuits()
    z = {k: np.array([m[k] for m in meta]) for k in ("g1", "g2", "a", "b", "c", "slot", "vals")}
    n = len(meta); ar = np.arange(n)
    a_, b_ = z["vals"][ar, z["a"]], z["vals"][ar, z["b"]]
    val = np.array([GATE_FN[g](int(p), int(q)) for g, p, q in zip(z["g1"], a_, b_)])
    lines = rng.standard_normal((3, d)); word = {"AND": rng.standard_normal(d), "OR": rng.standard_normal(d)}
    dirn = rng.standard_normal(d)
    common = np.stack([word[g] for g in z["g1"]]) + z["vals"] @ lines
    made = {"the gate's value on one direction, next to codes for the three inputs": common + np.outer(val, 3 * dirn),
            "the count on one direction, next to codes for the three inputs": common + np.outer(a_ + b_, 3 * dirn)}
    want = {"the gate's value on one direction, next to codes for the three inputs":
                dict(D=dict(own=1.0, other=1 / 9, t=(0.0, 1.0)), cm=dict(own=1.0, other=1 / 9, t=(0.0, 1.0))),
            "the count on one direction, next to codes for the three inputs": dict(cm=dict(own=2 / 3, other=2 / 3, t=(0.5, 0.5)))}
    for name, H in made.items():
        z["X_mid_nl"] = H[:, None, :]
        r = direction(z, positions=["mid_nl"])
        for k, w in want[name].items():
            o = r["pos"]["mid_nl"][k]
            got = []
            good = True
            for f, t_want in zip(r["forms"], w["t"]):
                own = f.split(">")[0]; oth = "OR" if own == "AND" else "AND"
                t, split = along({ab: v[0] for ab, v in o["means"][f].items()}, f)
                # the inputs' own codes are not exactly orthogonal to the direction, so the tolerance is loose
                good &= abs(o["share"][f][own][0] - w["own"]) < 0.05 and abs(o["share"][f][oth][0] - w["other"]) < 0.05 and abs(t - t_want) < 0.05
                got.append(f"{f}: share own {o['share'][f][own][0]:.3f}, other {o['share'][f][oth][0]:.3f}, t {t:.3f}, split {split:+.3f}")
            ok &= good
            print(f"{'PASS' if good else 'FAIL'}  direction {k}, {name}: " + "; ".join(got) + f"; one threshold for both gate words: {o['auc'][0]:.3f}")
    # the value under an AND and the value under an OR on two different directions (orthogonal, equally long): VA
    # must find the first and VO the second, each form must be value-like along its own one, and D, their sum, must
    # still separate by value under both gate words.  With one common direction VA and VO must both find it.
    mA = rng.standard_normal(d); mO = rng.standard_normal(d)
    mO -= (mO @ mA) / (mA @ mA) * mA; mA *= 3 * np.linalg.norm(dirn) / np.linalg.norm(mA); mO *= 3 * np.linalg.norm(dirn) / np.linalg.norm(mO)
    isA = (z["g1"] == "AND")[:, None]
    for name, H, tgt in (("the value under AND and under OR on two orthogonal directions", common + val[:, None] * np.where(isA, mA, mO), dict(VA=mA, VO=mO)),
                         ("the value on one direction under both gate words", common + np.outer(val, 3 * dirn), dict(VA=3 * dirn, VO=3 * dirn))):
        z["X_mid_nl"] = H[:, None, :]
        r = direction(z, kinds=("D", "VA", "VO"), positions=["mid_nl"])
        got, good = [], True
        for k, f in (("VA", r["forms"][0]), ("VO", r["forms"][1])):
            U, gap, _ = cv_directions(z, "mid_nl", k)
            cs_ = float(np.mean(U[:, 0] @ tgt[k]) / np.linalg.norm(tgt[k]))
            own = r["pos"]["mid_nl"][k]["share"][f][f.split(">")[0]][0]
            good &= cs_ > 0.97 and abs(own - 1.0) < 0.05 and abs(gap[:, 0].mean() / np.linalg.norm(tgt[k]) - 1.0) < 0.05
            got.append(f"{k}: cosine with the planted direction {cs_:.3f}, gap over its length {gap[:, 0].mean() / np.linalg.norm(tgt[k]):.3f}, own share in {f} {own:.3f}")
        oD = r["pos"]["mid_nl"]["D"]
        ownD = [oD["share"][f][f.split(">")[0]][0] for f in r["forms"]]
        good &= all(abs(x - 1.0) < 0.05 for x in ownD) and oD["auc"][0] > 0.99
        ok &= good
        print(f"{'PASS' if good else 'FAIL'}  directions VA and VO, {name}: " + "; ".join(got) + f"; along D: own shares {ownD[0]:.3f} {ownD[1]:.3f}, one threshold {oD['auc'][0]:.3f}")
    # Three sets of made-up states in which the held-out direction D must NOT find a value.  Every planted vector is
    # orthogonal to the others, so that nothing is found through a chance overlap of two codes.
    #   noise and nothing else: no direction, so own and held-out vectors are unrelated and no threshold separates
    #   the value on a direction that is different for each pair of input lines: the direction of a placement is built
    #     from the placements on another pair, so it cannot know this one.  A direction that used the tested
    #     placement's own prompts would find it; the same sum over ALL placements is run beside it to show that
    #   the count of the operands with an offset for the gate word, and no value: a count has no pair term, so D is a
    #     direction of the noise, and what lies along it is the count's chance component: both gates' shares near 2/3.
    #     One threshold can still separate "the gate's value" here (a count that is one unit higher under OR puts the
    #     value-1 prompts of both forms above the value-0 prompts), so the threshold alone does not show a value
    rng2 = np.random.default_rng(1); d2 = 256
    Q = np.linalg.qr(rng2.standard_normal((d2, 9)))[0].T * np.sqrt(d2)              # orthogonal rows, as long as random vectors
    lines2, word2, dirn2 = Q[:3], {"AND": Q[3], "OR": Q[4]}, Q[5]
    pair_of = [tuple(sorted((int(x), int(y)))) for x, y in zip(z["a"], z["b"])]
    pdir = {pr: Q[6 + k] for k, pr in enumerate(sorted(set(pair_of)))}
    assert len(pdir) == 3
    own_dir = np.stack([pdir[pr] for pr in pair_of])
    common2 = np.stack([word2[g] for g in z["g1"]]) + z["vals"] @ lines2
    isor = (z["g1"] == "OR").astype(float)
    neg = (("noise and nothing else", 1.0 * rng2.standard_normal((n, d2))),
           ("the value on a direction that differs by pair of input lines", common2 + val[:, None] * 3 * own_dir + 0.3 * rng2.standard_normal((n, d2))),
           ("the count with an offset for the gate word, no value", common2 + np.outer(a_ + b_ + isor, 3 * dirn2) + 0.3 * rng2.standard_normal((n, d2))))
    for name, H in neg:
        z["X_mid_nl"] = H[:, None, :]
        r = direction(z, kinds=("D",), positions=["mid_nl"])
        o = r["pos"]["mid_nl"]["D"]; f = r["forms"]
        own = [o["share"][f[0]]["AND"][0], o["share"][f[1]]["OR"][0]]; oth = [o["share"][f[0]]["OR"][0], o["share"][f[1]]["AND"][0]]
        cos_, auc_ = o["cos_own"][0], o["auc"][0]
        txt = f"cosine of a placement's own vector with its held-out direction {cos_:+.3f}; one threshold {auc_:.3f}; shares own {own[0]:.3f} {own[1]:.3f}, other {oth[0]:.3f} {oth[1]:.3f}"
        if name.startswith("noise"):
            good = abs(cos_) < 0.1 and abs(auc_ - 0.5) < 0.15
        elif name.startswith("the value"):
            L_ = layout(z); vec = place_vectors(H.astype(np.float64), L_, "D")
            w_all = sum(vec.values()); u_all = w_all / np.linalg.norm(w_all)       # NOT held out: every placement, the tested one too
            xs, ys = [], []
            for p_ in L_.places:
                both = np.concatenate([L_.sel[(f_, p_)] for f_ in L_.two]); xb = H[both] @ u_all
                xs.append(xb - xb.mean()); ys.append(L_.mid[both])
            auc_all = auc(np.concatenate(xs), np.concatenate(ys))
            # The held-out direction is orthogonal to this pair's direction up to its own noise, and that noise has a
            # chance component along the tested prompts' value code: 3 * 0.42 / (6 * sqrt(2)) = 0.15 of the code's
            # unit for a noise of 0.3 per coordinate, so half a standard deviation of the projection's noise for one
            # standard deviation of the chance component.  The threshold measure therefore scatters around 0.5 by
            # about 0.14, with either sign, whatever the width and the noise level; 0.35 is two and a half times that.
            good = abs(cos_) < 0.1 and abs(auc_ - 0.5) < 0.35 and auc_all > 0.99
            txt += f"; with the direction summed over all placements, the tested one too: {auc_all:.3f}"
        else:
            good = abs(cos_) < 0.1 and all(0.5 < x < 0.72 for x in own + oth) and max(abs(x - y) for x, y in zip(own, oth)) < 0.1
        ok &= good
        print(f"{'PASS' if good else 'FAIL'}  direction D, {name}: {txt}")
    # The bounds of the count case above (shares between 0.5 and 0.72) fit its draw: along a direction of the noise the
    # count's chance component can be small, and then the shares fall.  What must hold in every draw is that no share
    # comes near a value's and that a placement's own vector does not repeat on the others.  20 more draws:
    hi, lo, cmax = 0.0, 1.0, 0.0
    for seed in range(2, 22):
        rs = np.random.default_rng(seed)
        Qs = np.linalg.qr(rs.standard_normal((d2, 9)))[0].T * np.sqrt(d2)
        com = np.stack([{"AND": Qs[3], "OR": Qs[4]}[g] for g in z["g1"]]) + z["vals"] @ Qs[:3]
        z["X_mid_nl"] = (com + np.outer(a_ + b_ + isor, 3 * Qs[5]) + 0.3 * rs.standard_normal((n, d2)))[:, None, :]
        r = direction(z, kinds=("D",), positions=["mid_nl"])
        o = r["pos"]["mid_nl"]["D"]; f = r["forms"]
        sh = [o["share"][f[0]]["AND"][0], o["share"][f[1]]["OR"][0], o["share"][f[0]]["OR"][0], o["share"][f[1]]["AND"][0]]
        hi, lo, cmax = max(hi, max(sh)), min(lo, min(sh)), max(cmax, abs(o["cos_own"][0]))
    good = hi < 0.8 and cmax < 0.1
    ok &= good
    print(f"{'PASS' if good else 'FAIL'}  direction D, the count case in 20 other draws: shares between {lo:.3f} and {hi:.3f} (none near a value's 1; "
          f"below 0.8 asked), largest cosine of a placement's own vector with its held-out direction {cmax:.3f} (below 0.1 asked)")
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
    res["direction"] = direction(z, kinds=("D", "Dh", "cm", "VA", "VO"))
    res["codes"] = gate_codes(z)
    res["args"] = vars(a)
    json.dump(res, open(a.out, "w"))
    NL = res["n_layers"]
    ls = sorted({int(round(x * (NL - 1))) for x in (0.2, 0.35, 0.5, 0.65, 0.8, 1.0)})
    for f in res["forms"]:
        d = res["ld"][f]
        print(f"logit difference {f}: share " + " ".join(f"{g} {d['share'][g]:.2f}" for g in GATES)
              + f"   t {d['t']:.2f}   t where the last gate lets the middle gate through {d['t_open']:.2f}", flush=True)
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
    dr = res["direction"]
    for k in dr["kinds"]:
        for pos in dr["pos"]:
            o = dr["pos"][pos][k]
            for f in dr["forms"]:
                own = f.split(">")[0]; oth = "OR" if own == "AND" else "AND"
                t, split = along(o["means"][f], f)
                print(f"along {k:2s} {pos:8s} {f:7s} share own " + " ".join(f"{o['share'][f][own][l]:.2f}" for l in ls)
                      + "   other " + " ".join(f"{o['share'][f][oth][l]:.2f}" for l in ls)
                      + "   t " + " ".join(f"{t[l]:+.2f}" for l in ls) + "   split " + " ".join(f"{split[l]:+.2f}" for l in ls)
                      + "   of the variance " + " ".join(f"{o['frac_var'][f][l]:.3f}" for l in ls), flush=True)
            print(f"along {k:2s} {pos:8s} one threshold " + " ".join(f"{o['auc'][l]:.2f}" for l in ls)
                  + "   cosine with the placement's own " + " ".join(f"{o['cos_own'][l]:+.2f}" for l in ls)
                  + "   variance hidden over open " + " / ".join(" ".join(f"{o['hidden_over_open'][f][l]:.2f}" for l in ls) for f in dr["forms"])
                  + "   own share where hidden " + " / ".join(" ".join(f"{o['share_hidden'][f][l]:.2f}" for l in ls) for f in dr["forms"]), flush=True)


if __name__ == "__main__":
    main()
