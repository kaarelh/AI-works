"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  what a token's state holds, described WITHOUT choosing a
read-off direction (no model is run; the states are those saved by lm_depth2_tokens.py).

Why.  Every read-off of Part 3 is a projection on one direction, and with binary inputs a direction can be found for
almost any function of the inputs: the 8 states of a token over the 8 assignments are 8 points in a space of
thousands of dimensions, and any split of 8 such points is separable by a plane.  So "a linear read-off exists" says
little by itself.  This script instead splits the states exactly, which needs no assumption:

    s(a, b, c) = w_0 + x_a w_a + x_b w_b + x_c w_c + x_a x_b w_ab + x_a x_c w_ac + x_b x_c w_bc + x_a x_b x_c w_abc

with x = +1 for an input at 1 and -1 for an input at 0 (the 8 states of one form and one placement give the 8 vectors
w exactly).  The variance of the state over the 8 assignments is the sum of the squared lengths of the seven terms.
Three things are then read off, none of which uses a fitted or chosen direction:

  shares      the share of that variance in each term.  A state that is additive in the inputs has no product terms.
              A gate's value cannot be additive: AND(a, b) is (1 + x_a + x_b + x_a x_b)/4, so a token that holds the
              value of an AND along a vector g has w_a = w_b = w_ab = g/4, and for an OR w_a = w_b = -w_ab = g/4.
  repeats     how much of a term is the same vector in the placements whose middle gate reads another pair of input
              lines: the mean inner product of the term between such placements over its mean squared length (1: the
              same vector for other variables; 0: unrelated vectors).  This is what "the same code for every variable"
              means, and it is the only sense in which a code of binary inputs can fail to be linear.
  patterns    which FUNCTIONS of the assignment carry the state's variance, without positing the circuit's variables:
              the 7 x 7 matrix of inner products of the terms between placements on other input lines (so only what
              repeats counts) is split into its principal axes.  Each axis is a function of (a, b, c), given by its
              values on the 8 assignments, with the share of the variance it carries.  A function of the circuit (an
              input, the gate's value, the output) is one candidate among all others.

  value       for the pair (a, b) at a fixed c, the least-squares vector of the gate's value is g = mean of the states
              with the gate at 1 minus the mean of those with the gate at 0; the share of the (a, b) variance that g
              accounts for is 1 if the token holds nothing about a and b but the gate's value.  g is compared between
              placements, between the two values of c and between the two gate words (cosines), which says how far
              "the value of the gate" is one code.

  shape       the four states of (a, b) at a fixed c, described by the three classes "no operand at 1", "one", "both"
              (class 1 is the mean of its two assignments).  With the distance between classes 0 and 2 as the unit:
              `d01` and `d12` are the distances of class 1 from classes 0 and 2, `along` is where class 1 sits along
              the line from class 0 to class 2 (-0.5: on class 0, +0.5: on class 2, 0: half way) and `height` is its
              distance from that line; `mixed` is the distance between the two assignments with one operand at 1.
                  a stored AND:  d01 = 0, d12 = 1, along = -0.5, height = 0        a stored OR:  d01 = 1, d12 = 0, along = +0.5
                  a count on a line:  d01 = d12 = 0.5, along = 0, height = 0
                  three unrelated class codes of equal length:  d01 = d12 = 1, along = 0, height = 0.87
              Each is given within a placement (`own`) and for the part that is the same vector in the placements on
              another pair of input lines (`repeating`: inner products are taken between such placements).
  steps       the three differences between classes (0 to 1, 1 to 2, 0 to 2) as vectors: the cosine of a placement's
              difference with the mean difference of the other placements in the same form, and with that of the OTHER
              form (the other gate word), and the ratio of the two lengths.  A token that holds a count that does not
              depend on the gate word gives the same vectors in both forms; a token that holds the gate's value gives
              a zero step where the other form's gate does not change.

  contrast    what the gate WORD adds, by a difference in differences.  The two forms have the same input lines, and
              at the tokens of the middle line the prompts of the two forms differ in nothing but that line's gate
              word.  With D = (state in the AND form) - (state in the OR form) at the same placement and inputs,
                  v_AND = D(both operands at 1) - D(one at 1),      v_OR = D(none at 1) - D(one at 1).
              The change of the inputs is the same in both forms; the gate's value changes in one of them only (from
              one operand at 1 to both, the AND turns on and the OR stays on; from one to none, the OR turns off and
              the AND stays off).  Whatever the state holds about the inputs that does not depend on the gate word
              (the operands, their count) cancels, with no direction chosen.  Given: the lengths of the two vectors in
              units of the distance between classes 0 and 2, their cosine with each other (one code for "the gate is
              on" whatever the word?), with the same vector in the placements on another pair of input lines, at the
              other value of c, and with the plain value vector g; and `asym`, the share of the variation of D over
              the four assignments that lies between the two assignments with one operand at 1.  The two vectors hold
              ALL that the gate word changes in the cell, not the value alone: they are not zero for any state that
              depends on the gate word.  Two more cosines pair v_AND at one value of c with v_OR at the other: in the
              two cells where the last gate lets the middle gate through (an AND with c at 0, an OR with c at 1,
              `cos_other_word_open`) and in the two hidden cells.  A code that is the same function of the inputs in
              both forms (a threshold on the number of inputs at 1, say) cancels in D and changes none of these
              cosines; a function of the number of all inputs at 1 that DIFFERS between the gate words makes the two
              vectors of the open cells exact opposites (referee N; self-test 7).  Comparisons with "the placements on
              another pair of input lines" are partly fixed by construction, because those placements share states
              with the same values on the three lines: see the comment in contrast() and self-test 7d.  For that
              reason the repetition is given for the open and the hidden cells apart, the lengths are also given in
              absolute units (`length_abs`), and `own_part` is the part of each vector, along the direction of the
              same vector in the other placements, that is the own form's step where its gate changes value.
  word_share  the share of the variation over the assignments that differs between the two gate words (word_share()).
  line_codes  whether a single input's code belongs to its line or to its role in the gate (line_codes()).
  groups      shares of the variation over the 8 assignments (one form and placement) that lie between the groups of
              a grouping of the assignments (lm_depth3_shares.py: exact, no direction, no assumption on the code):
              by the middle gate's value (`mid`) and by the value the OTHER gate word would give for the same operands
              (`mid*`: a state that holds the operands or their count gives the two alike, 2/3 each for a count on a
              line; a stored value gives 1 against 1/9); by the output, by the output with the other word in the last
              gate (`out*`) and by the output computed from mid* (`out from mid*`); by (a, b), (mid, c), (mid*, c), c
              and the number of inputs at 1.
  readable    a control of what a linear read-off shows.  For a list of functions of (a, b, c), most of which the
              circuit never computes, the direction is the difference of the class means in the placements on another
              pair of input lines (same form), as for the read-offs of Part 3, and it is scored on the left-out
              placement: `auc`, and `sep`, the difference of the two class means along the direction over the spread
              within the classes.  If functions that are not computed are read as well as the gate's value, the
              read-off does not show that the gate was computed.

  python src/lm_depth2_geom.py --acts runs/acts/<tag>_depth2.npz --tokens_acts runs/acts/<tag>_tokens --out results/lm_depth2_geom_<tag>.json
  python src/lm_depth2_geom.py --selftest 1
"""
import argparse, itertools, json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

TERMS = ("a", "b", "c", "ab", "ac", "bc", "abc")
ASSIGN = list(itertools.product((0, 1), repeat=3))                       # (a, b, c)


def chi(term, a, b, c):
    """The sign of a term at an assignment: the product of +1/-1 over the inputs in the term."""
    x = dict(a=2 * a - 1, b=2 * b - 1, c=2 * c - 1)
    out = 1
    for k in term:
        out *= x[k]
    return out


PAT = np.array([[chi(t, *v) for v in ASSIGN] for t in TERMS], dtype=float)   # [7 terms, 8 assignments]

# named functions of (a, b, c), as values on the 8 assignments, to which a principal axis is compared
NAMED = {
    "a": lambda a, b, c: a, "b": lambda a, b, c: b, "c": lambda a, b, c: c,
    "a AND b": lambda a, b, c: a & b, "a OR b": lambda a, b, c: a | b, "a XOR b": lambda a, b, c: a ^ b,
    "a AND c": lambda a, b, c: a & c, "a OR c": lambda a, b, c: a | c, "b AND c": lambda a, b, c: b & c,
    "b OR c": lambda a, b, c: b | c, "a XOR c": lambda a, b, c: a ^ c, "b XOR c": lambda a, b, c: b ^ c,
    "number of inputs at 1": lambda a, b, c: a + b + c, "number of operands at 1": lambda a, b, c: a + b,
    "all three at 0": lambda a, b, c: int(a + b + c == 0), "all three at 1": lambda a, b, c: int(a + b + c == 3),
    "at least two at 1": lambda a, b, c: int(a + b + c >= 2), "parity of the three": lambda a, b, c: a ^ b ^ c,
    "(a AND b) OR c": lambda a, b, c: (a & b) | c, "(a OR b) AND c": lambda a, b, c: (a | b) & c,
    "(a AND b) AND c": lambda a, b, c: a & b & c, "(a OR b) OR c": lambda a, b, c: a | b | c,
    "a minus b": lambda a, b, c: a - b,
}


def named_vectors():
    out = {}
    for k, f in NAMED.items():
        v = np.array([f(*x) for x in ASSIGN], dtype=float)
        v = v - v.mean()
        out[k] = v / np.linalg.norm(v)
    return out


def terms_of(H8, av, bv, cv):
    """H8 [8, d]: the states of the 8 assignments of one form and placement.  -> [7, d], the vectors of TERMS."""
    assert len(H8) == 8 and sorted(zip(av, bv, cv)) == ASSIGN
    return np.stack([np.mean([chi(t, a, b, c) * h for h, a, b, c in zip(H8, av, bv, cv)], axis=0) for t in TERMS])


def value_vector(H4, av, bv, word):
    """The states of the four assignments of (a, b) at one c.  -> (g, share): g = mean(gate at 1) - mean(gate at 0);
    share = the part of the variance over the four states that the gate's value accounts for (1: the four states
    differ only by the gate's value; 1/3: what a state with unrelated vectors of equal length for a, b and the pair gives)."""
    v = np.array([(a & b) if word == "AND" else (a | b) for a, b in zip(av, bv)])
    g = H4[v == 1].mean(0) - H4[v == 0].mean(0)
    dev = H4 - H4.mean(0)
    tot = (dev ** 2).sum()
    p1 = v.mean()
    expl = len(v) * p1 * (1 - p1) * (g ** 2).sum()                      # between-class sum of squares
    return g, float(expl / tot) if tot > 0 else float("nan")


def abp(H4, av, bv):
    """The four states of (a, b) at one c -> [3, d]: the vectors A, B, P of  s = m + x_a A + x_b B + x_a x_b P."""
    h = {(int(a), int(b)): x for x, a, b in zip(H4, av, bv)}
    assert len(h) == 4
    return np.stack([(h[1, 1] + h[1, 0] - h[0, 1] - h[0, 0]) / 4, (h[1, 1] - h[1, 0] + h[0, 1] - h[0, 0]) / 4,
                     (h[1, 1] - h[1, 0] - h[0, 1] + h[0, 0]) / 4])


def shape(G):
    """G [3, 3]: inner products of (A, B, P).  Class 0 is m - A - B + P, class 1 is m - P, class 2 is m + A + B + P, so
    class 2 minus class 0 is 2(A + B) and class 1 sits at -2P from the middle of that line; the two assignments with one
    operand at 1 differ by 2(A - B).  Lengths are in units of the distance between classes 0 and 2.  A squared length
    that comes out negative (possible for the repeating part, which is not a sum of squares) is returned with a
    minus sign."""
    s, p, d = np.array([1, 1, 0.0]), np.array([0, 0, 1.0]), np.array([1, -1, 0.0])
    root = lambda v: float(np.sign(v) * np.sqrt(abs(v)))
    base2 = 4 * s @ G @ s
    if base2 == 0:                                                 # classes 0 and 2 coincide: there is no unit of length
        return dict(base=0.0, along=float("nan"), height=float("nan"), d01=float("nan"), d12=float("nan"), mixed=float("nan"))
    along = float((-2 * p) @ G @ (2 * s) / base2)
    return dict(base=root(base2), along=along, height=root((4 * p @ G @ p) / base2 - along ** 2),
                d01=root((s - 2 * p) @ G @ (s - 2 * p) / base2), d12=root((s + 2 * p) @ G @ (s + 2 * p) / base2),
                mixed=root(4 * d @ G @ d / base2))


def class_means(H4, av, bv):
    """-> [3, d]: the mean state of the classes with 0, 1 and 2 operands at 1."""
    n = np.asarray(av) + np.asarray(bv)
    return np.stack([H4[n == k].mean(0) for k in (0, 1, 2)])


STEPS = ((0, 1), (1, 2), (0, 2))


READ_FUNCS = {
    "a": lambda a, b, c: a, "b": lambda a, b, c: b, "c": lambda a, b, c: c,
    "a AND b": lambda a, b, c: a & b, "a OR b": lambda a, b, c: a | b, "a XOR b": lambda a, b, c: a ^ b,
    "a AND NOT b": lambda a, b, c: a & (1 - b), "a XOR c": lambda a, b, c: a ^ c, "b AND c": lambda a, b, c: b & c,
    "parity of the three": lambda a, b, c: a ^ b ^ c,
}


def _auc(x1, x0):
    return float(((x1[:, None] > x0[None, :]).sum() + 0.5 * (x1[:, None] == x0[None, :]).sum()) / (len(x1) * len(x0)))


AB_FUNCS = ("a", "b", "a AND b", "a OR b", "a XOR b", "a AND NOT b")      # the functions of the two operands alone


def readable(H, L):
    """-> ({form: {function: {auc, sep, share4}}}, {function: auc over both forms}).  Held-out read-offs by a difference
    of class means, per form: the AUROC and the separation inside one placement (the threshold is free in every
    placement), and `share4`, the share of the variance of the read-off over the four assignments of the operands at
    one value of c that lies between the function's two classes (functions of the operands only).  The second dict
    asks for ONE threshold over the prompts of both forms, each form and placement centred: `own gate` scores the
    form's own gate in each form, `other gate` the other word's.  One threshold and a share above 0.9 under both gate
    words are the two things Part 3 of the report asks of a read-off of a value."""
    out, proj = {}, {}
    for f in L.two:
        e = {}
        for name, fn in READ_FUNCS.items():
            y = np.array([fn(int(a), int(b), int(c)) for a, b, c in zip(L.av, L.bv, L.cv)])
            A, S, R, xs, ys = [], [], [], [], []
            for p in L.places:
                u = sum(H[i_][y[i_] == 1].mean(0) - H[i_][y[i_] == 0].mean(0) for i_ in (L.sel[(f, q)] for q in L.other[p]))
                u = u / (np.linalg.norm(u) + 1e-30)
                i_ = L.sel[(f, p)]
                x = H[i_] @ u
                x1, x0 = x[y[i_] == 1], x[y[i_] == 0]
                A.append(_auc(x1, x0))
                sd = np.sqrt((x1.var() * len(x1) + x0.var() * len(x0)) / len(x))
                S.append((x1.mean() - x0.mean()) / (sd + 1e-30))
                xs.append(x - x.mean()); ys.append(y[i_])
                if name in AB_FUNCS:
                    for c_ in (0, 1):
                        m = L.cv[i_] == c_
                        xx, yy = x[m], y[i_][m]
                        btw = sum((yy == v).sum() * (xx[yy == v].mean() - xx.mean()) ** 2 for v in (0, 1) if (yy == v).any())
                        R.append(btw / (((xx - xx.mean()) ** 2).sum() + 1e-30))
            e[name] = dict(auc=float(np.mean(A)), sep=float(np.mean(S)), **({"share4": float(np.mean(R))} if R else {}))
            proj[(f, name)] = (np.concatenate(xs), np.concatenate(ys))
        out[f"{f[0]}>{f[1]}"] = e
    fA, fO = L.two
    gfn = {"AND": "a AND b", "OR": "a OR b"}

    def pool(na, no):
        x = np.concatenate([proj[(fA, na)][0], proj[(fO, no)][0]]); y = np.concatenate([proj[(fA, na)][1], proj[(fO, no)][1]])
        return _auc(x[y == 1], x[y == 0])
    pooled = {name: pool(name, name) for name in READ_FUNCS}
    pooled["own gate"] = pool(gfn[fA[0]], gfn[fO[0]])
    pooled["other gate"] = pool(gfn[fO[0]], gfn[fA[0]])
    return out, pooled


def word_share(H, L):
    """The share of the variation over the assignments, in the two forms of one placement, that DIFFERS between the two
    gate words (the term word by assignment): with D the state in the first form minus the state in the second at the
    same assignment, half the sum of squares of D about its mean over the two forms' sums of squares about theirs.
    0 for a state that ignores the gate word, 1/3 for the gate's value alone on one vector, 1/2 for the value on a
    vector of its own for each word.  Exact, with no direction.  -> mean over the placements."""
    fA, fO = L.two
    ss = lambda X: float(((X - X.mean(0)) ** 2).sum())
    out = []
    for p in L.places:
        st = {}
        for f in (fA, fO):
            i_ = L.sel[(f, p)]
            st[f] = {(int(a), int(b), int(c)): H[i] for i, a, b, c in zip(i_, L.av[i_], L.bv[i_], L.cv[i_])}
        keys = sorted(st[fA])
        assert keys == sorted(st[fO]) and len(keys) == 8
        A = np.stack([st[fA][k] for k in keys]); O = np.stack([st[fO][k] for k in keys])
        out.append(0.5 * ss(A - O) / (ss(A) + ss(O) + 1e-30))
    return float(np.mean(out))


def line_codes(H, L):
    """Whether the code of a single input belongs to its LINE or to its ROLE.  In one form and placement the term of an
    input in the exact split is half the difference between the mean state with the input at 1 and at 0.  An input
    sits on a line (var1 to var3) and has a role (first operand, second operand, third input).  For two placements
    on different pairs of operand lines, the cosine between the term of an input in one and the term of an input in
    the other, by whether the two are on the same line and whether they have the same role.  A code attached to the
    line gives 1 for the same line whatever the roles; a code attached to the role gives 1 for the same role whatever
    the lines; one vector for 'an input is 1' (a count) gives 1 everywhere.  `within`: the cosines between the terms
    of two inputs of one placement.  -> {form: {...}} with means over the pairs of placements."""
    cosv = lambda x, y: float(x @ y / (np.linalg.norm(x) * np.linalg.norm(y) + 1e-30))
    out = {}
    for f in L.two:
        T = {}
        for p in L.places:
            i_ = L.sel[(f, p)]
            t = terms_of(H[i_], L.av[i_], L.bv[i_], L.cv[i_])
            lines = (p[0], p[1], 3 - p[0] - p[1])                           # the lines of a, b, c
            T[p] = {(lines[r], r): t[r] for r in range(3)}
        acc = {k: [] for k in ("same line, same role", "same line, other role", "other line, same role", "other line, other role")}
        for p in L.places:
            for q in L.other[p]:
                for (lp, rp), x in T[p].items():
                    for (lq, rq), y in T[q].items():
                        acc[("same" if lp == lq else "other") + " line, " + ("same" if rp == rq else "other") + " role"].append(cosv(x, y))
        within = {k: float(np.mean([cosv(T[p][(ln[i], i)], T[p][(ln[j], j)]) for p in L.places
                                    for ln in [(p[0], p[1], 3 - p[0] - p[1])]])) for k, (i, j) in (("a, b", (0, 1)), ("a, c", (0, 2)), ("b, c", (1, 2)))}
        out[f"{f[0]}>{f[1]}"] = dict(**{k: float(np.mean(v)) for k, v in acc.items()}, n={k: len(v) for k, v in acc.items()}, within=within)
    return out


GROUPINGS = ("mid", "mid*", "(a,b)", "(mid,c)", "(mid*,c)", "c", "out", "out*", "out from mid*", "inputs at 1")


def group_shares(H, L):
    """-> {grouping: mean share over the forms and placements}, and the same by form."""
    from lm_depth3_shares import share, GATE, OTHER
    per = {k: {} for k in GROUPINGS}
    for f in L.two:
        for p in L.places:
            i_ = L.sel[(f, p)]
            a, b, c = L.av[i_].astype(int), L.bv[i_].astype(int), L.cv[i_].astype(int)
            g = lambda w, x, y: np.array([GATE[w](int(u), int(v)) for u, v in zip(x, y)])
            mid, midx = g(f[0], a, b), g(OTHER[f[0]], a, b)
            keys = {"mid": mid, "mid*": midx, "(a,b)": a * 2 + b, "(mid,c)": mid * 2 + c, "(mid*,c)": midx * 2 + c, "c": c,
                    "out": g(f[1], mid, c), "out*": g(OTHER[f[1]], mid, c), "out from mid*": g(f[1], midx, c), "inputs at 1": a + b + c}
            for k in GROUPINGS:
                per[k][(f, p)] = share(H[i_], keys[k])
    out = {k: float(np.mean(list(v.values()))) for k, v in per.items()}
    by_form = {f"{f[0]}>{f[1]}": {k: float(np.mean([s for (ff, p), s in per[k].items() if ff == f])) for k in GROUPINGS} for f in L.two}
    return dict(all=out, by_form=by_form)


def contrast(H, L):
    """The gate word's own contribution (see the header).  -> dict of means over placements and the two values of c."""
    fA, fO = L.two
    assert fA[0] == "AND" and fO[0] == "OR"
    cosv = lambda x, y: float(x @ y / (np.linalg.norm(x) * np.linalg.norm(y) + 1e-30))
    V, G, base, asym, S, S2 = {}, {}, {}, [], {}, {}
    for p in L.places:
        for c_ in (0, 1):
            h = {}
            for f in (fA, fO):
                i_ = L.sel[(f, p)]; j_ = i_[L.cv[i_] == c_]
                h[f[0]] = {(int(a), int(b)): H[i] for i, a, b in zip(j_, L.av[j_], L.bv[j_])}
                assert len(h[f[0]]) == 4
                G[(f[0], p, c_)] = value_vector(H[j_], L.av[j_], L.bv[j_], f[0])[0]
                base[(f[0], p, c_)] = float(np.linalg.norm(h[f[0]][1, 1] - h[f[0]][0, 0]))
            D = {k: h["AND"][k] - h["OR"][k] for k in h["AND"]}
            mix = 0.5 * (D[0, 1] + D[1, 0])
            V[("AND", p, c_)] = D[1, 1] - mix
            V[("OR", p, c_)] = D[0, 0] - mix
            # the part of each vector that is the OWN form's step where its gate changes value; the rest is the other
            # form's step over the same change of the operands, where the other form's gate keeps its value
            S[("AND", p, c_)] = h["AND"][1, 1] - 0.5 * (h["AND"][0, 1] + h["AND"][1, 0])
            S[("OR", p, c_)] = 0.5 * (h["OR"][0, 1] + h["OR"][1, 0]) - h["OR"][0, 0]
            # the OTHER form's step over the same change of the operands (its gate keeps its value): v = S - S2
            S2[("AND", p, c_)] = h["OR"][1, 1] - 0.5 * (h["OR"][0, 1] + h["OR"][1, 0])
            S2[("OR", p, c_)] = 0.5 * (h["AND"][0, 1] + h["AND"][1, 0]) - h["AND"][0, 0]
            dev = np.stack(list(D.values())); dev = dev - dev.mean(0)
            asym.append(float(0.5 * ((D[0, 1] - D[1, 0]) ** 2).sum() / ((dev ** 2).sum() + 1e-30)))
    out = dict(asym=float(np.mean(asym)))
    for w in ("AND", "OR"):
        oth = "OR" if w == "AND" else "AND"
        keys = [(p, c_) for p in L.places for c_ in (0, 1)]
        # The same vector in the placements on another pair of input lines, cell by cell.  Those placements share states
        # with the same values on the three input lines (all three at 1 is one state in every placement, and v_AND at
        # c = 1 starts from it; all three at 0, and v_OR at c = 0).  For a state that is the same function of the three
        # lines' values in every placement and holds no value at all, the cosine is +0.87 in those two cells (the hidden
        # ones) and +0.22 in the two open ones (referee N, finding 24; self-test 7d).  So the two kinds of cell are
        # given apart, and only the open ones say something.
        op_, hd_ = (0, 1) if w == "AND" else (1, 0)
        rep = lambda c_: float(np.mean([cosv(V[(w, p, c_)], np.mean([V[(w, q, c_)] for q in L.other[p]], axis=0)) for p in L.places]))
        single = lambda c_: float(np.mean([cosv(V[(w, p, c_)], V[(w, q, c_)]) for p in L.places for q in L.other[p]]))
        # Along the direction of the same vector in the other placements: the vector's length, and the part of it that
        # is the own form's step (referee N, finding 6: for the OR's vector much of the length is the AND form's step)
        al, ow = {0: [], 1: []}, {0: [], 1: []}
        for p in L.places:
            for c_ in (0, 1):
                u = np.mean([V[(w, q, c_)] for q in L.other[p]], axis=0); u = u / (np.linalg.norm(u) + 1e-30)
                al[c_].append(float(V[(w, p, c_)] @ u)); ow[c_].append(float(S[(w, p, c_)] @ u))
        bs = {c_: float(np.mean([base[(w, p, c_)] for p in L.places])) for c_ in (0, 1)}
        out[w] = dict(
            length_abs=float(np.mean([np.linalg.norm(V[(w, p, c_)]) for p, c_ in keys])),
            base_abs=float(np.mean([base[(w, p, c_)] for p, c_ in keys])),
            cos_other_placement_open=rep(op_), cos_other_placement_hidden=rep(hd_),
            # the same vector in ONE other placement (not the mean of four).  If the two words wrote one vector, with
            # whatever differs from placement to placement added to it, the cosine between the two words' vectors inside
            # a placement would be about the geometric mean of the two words' values of this cosine (referee N,
            # finding 3); in the hidden cells shared states raise it by construction, so there it bounds from above
            cos_single_open=single(op_), cos_single_hidden=single(hd_),
            along_abs={str(c_): float(np.mean(al[c_])) for c_ in (0, 1)},
            own_along_abs={str(c_): float(np.mean(ow[c_])) for c_ in (0, 1)},
            own_part={str(c_): float(np.mean(ow[c_]) / (np.mean(al[c_]) + 1e-30)) for c_ in (0, 1)},
            own_step={str(c_): float(np.mean(ow[c_]) / (bs[c_] + 1e-30)) for c_ in (0, 1)},
            # `own_step` is the COMPONENT of the own form's step along the direction, over the form's distance from
            # none to both.  The step's LENGTH over the same distance, the lengths of the own step and of the other
            # form's step over the same change of the operands in absolute units, and the share of |v|^2 that is the
            # own form's step (S.v / v.v, which uses no direction from other placements) (referee P, findings 2, 6, 13)
            own_len={str(c_): float(np.mean([np.linalg.norm(S[(w, p, c_)]) for p in L.places]) / (bs[c_] + 1e-30)) for c_ in (0, 1)},
            own_len_abs={str(c_): float(np.mean([np.linalg.norm(S[(w, p, c_)]) for p in L.places])) for c_ in (0, 1)},
            other_len_abs={str(c_): float(np.mean([np.linalg.norm(S2[(w, p, c_)]) for p in L.places])) for c_ in (0, 1)},
            own_sq_part={str(c_): float(np.mean([S[(w, p, c_)] @ V[(w, p, c_)] / (V[(w, p, c_)] @ V[(w, p, c_)] + 1e-30) for p in L.places]))
                         for c_ in (0, 1)},
            length=float(np.mean([np.linalg.norm(V[(w, p, c_)]) / (base[(w, p, c_)] + 1e-30) for p, c_ in keys])),
            length_by_c={str(c_): float(np.mean([np.linalg.norm(V[(w, p, c_)]) / (base[(w, p, c_)] + 1e-30) for p in L.places])) for c_ in (0, 1)},
            cos_other_word=float(np.mean([cosv(V[(w, p, c_)], V[(oth, p, c_)]) for p, c_ in keys])),
            cos_other_placement=float(np.mean([cosv(V[(w, p, c_)], np.mean([V[(w, q, c_)] for q in L.other[p]], axis=0)) for p, c_ in keys])),
            cos_other_c=float(np.mean([cosv(V[(w, p, 0)], V[(w, p, 1)]) for p in L.places])),
            # the other word's vector at the OTHER value of c.  In the two open cells (AND with c at 0, OR with c at 1)
            # both gates turn on where the number of inputs at 1 goes from one to two; a code that the two forms share
            # cancels in D, so this cosine does not test for such a code (see the header)
            cos_other_word_other_c=float(np.mean([cosv(V[(w, p, c_)], V[(oth, p, 1 - c_)]) for p, c_ in keys])),
            cos_other_word_open=float(np.mean([cosv(V[("AND", p, 0)], V[("OR", p, 1)]) for p in L.places])),
            cos_other_word_hidden=float(np.mean([cosv(V[("AND", p, 1)], V[("OR", p, 0)]) for p in L.places])),
            cos_value_vector=float(np.mean([cosv(V[(w, p, c_)], G[(w, p, c_)]) for p, c_ in keys])),
            # the other word's vector taken from the other placements: what a write-in across gate words would use
            cos_other_word_other_placement=float(np.mean([cosv(V[(w, p, c_)], np.mean([V[(oth, q, c_)] for q in L.other[p]], axis=0)) for p, c_ in keys])))
    return out


def _contrast_vectors(H, L):
    """-> {(word, placement, c): v}: the two vectors of contrast() (the header's v_AND and v_OR)."""
    fA, fO = L.two
    assert fA[0] == "AND" and fO[0] == "OR"
    V = {}
    for p in L.places:
        for c_ in (0, 1):
            h = {}
            for f in (fA, fO):
                i_ = L.sel[(f, p)]; j_ = i_[L.cv[i_] == c_]
                h[f[0]] = {(int(a), int(b)): H[i] for i, a, b in zip(j_, L.av[j_], L.bv[j_])}
            D = {k: h["AND"][k] - h["OR"][k] for k in h["AND"]}
            mix = 0.5 * (D[0, 1] + D[1, 0])
            V[("AND", p, c_)] = D[1, 1] - mix
            V[("OR", p, c_)] = D[0, 0] - mix
    return V


def value_form(H, L):
    """What the gate word changes, split exactly by whether two stored values could give it (referee P, finding 7).
    D = (state in the AND form) - (state in the OR form) at the same placement and assignment.  If the gate word did
    nothing but add its gate's value, D would be AND(a, b) x - OR(a, b) y for two vectors x and y.  In the exact split
    of D into terms of the inputs such a difference has the pair term of the operands and EQUAL single terms of the two
    operands, and nothing else; and every D with only those terms is of that form (x = 2 (s + q), y = 2 (q - s) for
    single terms s and pair term q).  -> shares of the variation of D over the 8 assignments, summed over the
    placements: `two_values` (the pair term and the symmetric part of the two single terms) and the five parts that
    no pair of values can give: `a_vs_b` (the antisymmetric part of the single terms), `c`, `ac`, `bc`, `abc`."""
    fA, fO = L.two
    acc = dict(two_values=0.0, a_vs_b=0.0, c=0.0, ac=0.0, bc=0.0, abc=0.0)
    tot = 0.0
    sq = lambda v: float(v @ v)
    av, bv, cv = zip(*ASSIGN)
    for p in L.places:
        st = {}
        for f in (fA, fO):
            i_ = L.sel[(f, p)]
            st[f] = {(int(a), int(b), int(c)): H[i] for i, a, b, c in zip(i_, L.av[i_], L.bv[i_], L.cv[i_])}
        D = np.stack([st[fA][k] - st[fO][k] for k in ASSIGN])
        t = dict(zip(TERMS, terms_of(D, av, bv, cv)))
        sym, anti = 0.5 * (t["a"] + t["b"]), 0.5 * (t["a"] - t["b"])
        acc["two_values"] += 2 * sq(sym) + sq(t["ab"]); acc["a_vs_b"] += 2 * sq(anti)
        for k in ("c", "ac", "bc", "abc"):
            acc[k] += sq(t[k])
        tot += sum(sq(v) for v in t.values())
    return {k: float(v / (tot + 1e-30)) for k, v in acc.items()}


def value_account(H, L):
    """Three ways of asking how much of a form's variation its own gate's value accounts for, with v the form's own
    contrast vector of the same placement, averaged over the two values of c (nothing is held out).  If the gate word
    did nothing but add the gate's value on v to a state that does not depend on the word and is uncorrelated with it,
    the three would be equal (referee P, finding 3).  -> {form: {...}}, means over the placements:
      `sq`       the variation of G(a, b) v over the form's variation: (3/16) |v|^2 over the variance;
      `removed`  the fall of the form's variation when G(a, b) v is taken out of its states (it can be negative);
      `beta`     the multiple of G(a, b) v that fits the form's states best (1: the form's states hold all of v with
                 the gate's value; 0: none of it), and `regress`, the share of the form's variation that this fit
                 accounts for.  removed = (2 beta - 1) sq and regress = beta^2 sq."""
    V = _contrast_vectors(H, L)
    out = {}
    for f in L.two:
        w = f[0]
        acc = dict(sq=[], removed=[], beta=[], regress=[])
        for p in L.places:
            i_ = L.sel[(f, p)]
            X = H[i_] - H[i_].mean(0)
            g = np.array([(int(a) & int(b)) if w == "AND" else (int(a) | int(b)) for a, b in zip(L.av[i_], L.bv[i_])], dtype=float)
            v = 0.5 * (V[(w, p, 0)] + V[(w, p, 1)])
            M = np.outer(g - g.mean(), v)
            ssx, ssm, xm = float((X ** 2).sum()), float((M ** 2).sum()), float((X * M).sum())
            beta = xm / (ssm + 1e-30)
            acc["sq"].append(ssm / (ssx + 1e-30)); acc["removed"].append(1 - float(((X - M) ** 2).sum()) / (ssx + 1e-30))
            acc["beta"].append(beta); acc["regress"].append(beta * beta * ssm / (ssx + 1e-30))
        out[f"{f[0]}>{f[1]}"] = {k: float(np.mean(x)) for k, x in acc.items()}
    return out


FINE_CELLS = ("same line: operand in both, same position", "same line: operand in both, other position",
              "same line: operand and third input", "other line: operand in both, same position",
              "other line: operand in both, other position", "other line: operand and third input",
              "other line: third input in both")


def line_codes_fine(H, L):
    """line_codes() with its cell "other role" split in two (the other operand; the third input), and the same cosines
    after ONE direction is taken out of every single-input term of a placement: the mean, over the placements on
    another pair of input lines, of the form's own contrast vector averaged over the two values of c (referee P,
    finding 5).  A stored value of the gate on a vector g adds g/4 to the term of each operand and nothing to the term
    of the third input, so it makes the operands' terms more alike wherever they sit and less like the third input's;
    what is left of that pattern with the direction removed is not the gate's value on that direction.
    -> {form: {plain: {cell: cosine}, removed: {cell: cosine}, within: {...}, within_removed: {...},
               along: {a, b, c: the share of the squared length of the input's term that lies along the direction}}}."""
    cosv = lambda x, y: float(x @ y / (np.linalg.norm(x) * np.linalg.norm(y) + 1e-30))
    V = _contrast_vectors(H, L)
    out = {}
    for f in L.two:
        w = f[0]
        T, T0, along = {}, {}, {r: [] for r in range(3)}
        for p in L.places:
            i_ = L.sel[(f, p)]
            t = terms_of(H[i_], L.av[i_], L.bv[i_], L.cv[i_])
            u = np.mean([0.5 * (V[(w, q, 0)] + V[(w, q, 1)]) for q in L.other[p]], axis=0)
            u = u / (np.linalg.norm(u) + 1e-30)
            lines = (p[0], p[1], 3 - p[0] - p[1])                           # the lines of a, b, c
            T[p] = {(lines[r], r): t[r] for r in range(3)}
            T0[p] = {(lines[r], r): t[r] - (t[r] @ u) * u for r in range(3)}
            for r in range(3):
                along[r].append(float((t[r] @ u) ** 2 / (t[r] @ t[r] + 1e-30)))

        def cell(lp, rp, lq, rq):
            line = "same line: " if lp == lq else "other line: "
            if rp == 2 and rq == 2:
                return line + "third input in both"
            if rp == 2 or rq == 2:
                return line + "operand and third input"
            return line + "operand in both, " + ("same position" if rp == rq else "other position")
        res = {}
        for name, TT in (("plain", T), ("removed", T0)):
            acc = {k: [] for k in FINE_CELLS}
            for p in L.places:
                for q in L.other[p]:
                    for (lp, rp), x in TT[p].items():
                        for (lq, rq), y in TT[q].items():
                            acc[cell(lp, rp, lq, rq)].append(cosv(x, y))
            res[name] = {k: float(np.mean(v)) for k, v in acc.items()}
            res["n"] = {k: len(v) for k, v in acc.items()}
            res["within" + ("" if name == "plain" else "_removed")] = {
                k: float(np.mean([cosv(TT[p][(ln[i], i)], TT[p][(ln[j], j)]) for p in L.places for ln in [(p[0], p[1], 3 - p[0] - p[1])]]))
                for k, (i, j) in (("a, b", (0, 1)), ("a, c", (0, 2)), ("b, c", (1, 2)))}
        res["along"] = {k: float(np.mean(along[r])) for r, k in enumerate("abc")}
        out[f"{f[0]}>{f[1]}"] = res
    return out


def gram_between(W, other):
    """W {placement: [7, d]}.  -> (own [7, 7], cross [7, 7]): mean inner products of the terms within a placement, and
    between a placement and each placement on another pair of input lines (symmetrised)."""
    own = np.mean([W[p] @ W[p].T for p in W], axis=0)
    cr = [W[p] @ W[q].T for p in W for q in other[p]]
    cross = np.mean(cr, axis=0)
    return own, 0.5 * (cross + cross.T)


def describe(own, cross, top=4):
    """Shares of the variance by term, how much of each term repeats, and the principal axes of what repeats."""
    tot = float(np.trace(own))
    shares = (np.diag(own) / tot).tolist()
    repeats = [float(cross[i, i] / own[i, i]) if own[i, i] > 0 else float("nan") for i in range(7)]
    ev, evec = np.linalg.eigh(cross)
    order = np.argsort(-ev)
    named = named_vectors()
    axes = []
    for k in order[:top]:
        q = evec[:, k]                                                    # weights on the 7 terms
        f = q @ PAT                                                       # the function on the 8 assignments
        f = f / np.linalg.norm(f)
        best = max(named, key=lambda n: abs(f @ named[n]))
        sgn = 1.0 if f @ named[best] >= 0 else -1.0
        axes.append(dict(share=float(ev[k] / tot), weights=(sgn * q).tolist(), function=(sgn * f).tolist(),
                         nearest=best, cosine=float(abs(f @ named[best]))))
    return dict(total=tot, shares=shares, repeats=repeats, repeated_share=float(np.trace(cross) / tot), axes=axes,
                neg=float(ev.min() / tot))


def analyse(TM, layers, labels, L, want_tokens, want_layers):
    """-> {token: {layer: {form: description}}} and the value vectors' comparison."""
    res = {}
    for tok in want_tokens:
        k = labels.index(tok)
        res[tok] = {}
        for l in want_layers:
            H = TM[:, layers.index(l), k].astype(np.float64)
            e = {}
            G = {}                                                          # (form, placement, c) -> value vector
            for f in L.two:
                W = {}
                vs = []
                for p in L.places:
                    i_ = L.sel[(f, p)]
                    W[p] = terms_of(H[i_], L.av[i_], L.bv[i_], L.cv[i_])
                    for c_ in (0, 1):
                        j_ = i_[L.cv[i_] == c_]
                        g, sh = value_vector(H[j_], L.av[j_], L.bv[j_], f[0])
                        G[(f, p, c_)] = g
                        vs.append((c_, sh))
                own, cross = gram_between(W, L.other)
                d = describe(own, cross)
                d["value_share"] = {str(c_): float(np.mean([s for cc, s in vs if cc == c_])) for c_ in (0, 1)}
                # the part of the variance of the four (a, b) states that is additive in a and b, and the pair term's
                ab = [TERMS.index(t) for t in ("a", "b", "ab")]
                d["pair_share_of_ab"] = float(own[ab[2], ab[2]] / sum(own[i, i] for i in ab))
                e[f"{f[0]}>{f[1]}"] = d
            cosv = lambda x, y: float(x @ y / (np.linalg.norm(x) * np.linalg.norm(y) + 1e-30))
            cmp_ = dict(other_placement=[], other_c=[], other_word=[], length={})
            for f in L.two:
                for c_ in (0, 1):
                    cmp_["length"][f"{f[0]}>{f[1]}, c={c_}"] = float(np.mean([np.linalg.norm(G[(f, p, c_)]) for p in L.places]))
                    for p in L.places:
                        cmp_["other_placement"] += [cosv(G[(f, p, c_)], G[(f, q, c_)]) for q in L.other[p]]
                for p in L.places:
                    cmp_["other_c"].append(cosv(G[(f, p, 0)], G[(f, p, 1)]))
            fA, fO = L.two
            for p in L.places:
                for c_ in (0, 1):
                    cmp_["other_word"].append(cosv(G[(fA, p, c_)], G[(fO, p, c_)]))
            e["value_vectors"] = dict(length=cmp_["length"], **{k_: float(np.mean(cmp_[k_])) for k_ in ("other_placement", "other_c", "other_word")})
            # the shape of the three classes of the operands, and the steps between classes as vectors
            E = {}                                                          # (form, placement, c) -> [3, d] class means
            sh, st = {}, {}
            for f in L.two:
                for c_ in (0, 1):
                    V = {}
                    for p in L.places:
                        i_ = L.sel[(f, p)]; j_ = i_[L.cv[i_] == c_]
                        V[p] = abp(H[j_], L.av[j_], L.bv[j_]); E[(f, p, c_)] = class_means(H[j_], L.av[j_], L.bv[j_])
                    own = np.mean([V[p] @ V[p].T for p in L.places], axis=0)
                    cr = np.mean([V[p] @ V[q].T for p in L.places for q in L.other[p]], axis=0)
                    sh[f"{f[0]}>{f[1]}, c={c_}"] = dict(own=shape(own), repeating=shape(0.5 * (cr + cr.T)))
            for f in L.two:
                fo = L.two[1] if f == L.two[0] else L.two[0]
                for c_ in (0, 1):
                    d_ = {}
                    for (k0, k1) in STEPS:
                        v = lambda ff, p: E[(ff, p, c_)][k1] - E[(ff, p, c_)][k0]
                        cs_, co_, cso, ln = [], [], [], []
                        for p in L.places:
                            same = np.mean([v(f, q) for q in L.other[p]], axis=0); oth = np.mean([v(fo, q) for q in L.other[p]], axis=0)
                            cs_.append(cosv(v(f, p), same)); co_.append(cosv(v(f, p), oth)); cso.append(cosv(same, oth))
                            ln.append(np.linalg.norm(oth) / (np.linalg.norm(same) + 1e-30))
                        d_[f"{k0}>{k1}"] = dict(cos_same_form=float(np.mean(cs_)), cos_other_form=float(np.mean(co_)),
                                                cos_means=float(np.mean(cso)), length_other_over_same=float(np.mean(ln)))
                    st[f"{f[0]}>{f[1]}, c={c_}"] = d_
            e["shape"] = sh; e["steps"] = st
            e["readable"], e["readable_pooled"] = readable(H, L)
            e["word_share"] = word_share(H, L)
            e["line_codes"] = line_codes(H, L)
            e["contrast"] = contrast(H, L)
            e["groups"] = group_shares(H, L)
            e["value_form"] = value_form(H, L)
            e["value_account"] = value_account(H, L)
            e["line_codes_fine"] = line_codes_fine(H, L)
            res[tok][str(l)] = e
    return res


def selftest(d=256, seed=0):
    """Made-up states with a known structure: the measures must return what was planted."""
    from types import SimpleNamespace
    rng = np.random.default_rng(seed)
    unit = lambda: (lambda v: v / np.linalg.norm(v))(rng.standard_normal(d))
    places = [(0, 1, 0), (1, 0, 0), (0, 2, 0), (2, 0, 0), (1, 2, 0), (2, 1, 0)]
    two = (("AND", "OR"), ("OR", "AND"))
    other = {p: [q for q in places if {q[0], q[1]} != {p[0], p[1]}] for p in places}

    def build(make):
        H, av, bv, cv, sel, n = [], [], [], [], {}, 0
        for f in two:
            for p in places:
                idx = []
                for a, b, c in ASSIGN:
                    H.append(make(f, p, a, b, c)); av.append(a); bv.append(b); cv.append(c); idx.append(n); n += 1
                sel[(f, p)] = np.array(idx)
        L = SimpleNamespace(two=two, places=places, sel=sel, other=other, av=np.array(av), bv=np.array(bv), cv=np.array(cv))
        TM = np.array(H)[:, None, None, :]
        return analyse(TM, [0], ["t"], L, ["t"], [0])["t"]["0"]

    ok = True

    def check(name, cond, text):
        nonlocal ok
        ok &= bool(cond)
        print(("PASS  " if cond else "FAIL  ") + name + ": " + text)

    gate = lambda f, a, b: (a & b) if f[0] == "AND" else (a | b)
    # 1. only the gate's value, on one vector per gate word, the same in every placement
    gA, gO = unit(), unit()
    r = build(lambda f, p, a, b, c: gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0)
    e = r["AND>OR"]
    check("a stored value only", abs(e["value_share"]["0"] - 1) < 1e-9 and abs(e["pair_share_of_ab"] - 1 / 3) < 1e-9
          and abs(e["axes"][0]["share"] - 1) < 1e-9 and e["axes"][0]["nearest"] == "a AND b" and e["axes"][0]["cosine"] > 0.999
          and abs(r["value_vectors"]["other_placement"] - 1) < 1e-9 and abs(r["value_vectors"]["other_word"]) < 0.3,
          f"value share {e['value_share']['0']:.3f}, pair share {e['pair_share_of_ab']:.3f}, first axis {e['axes'][0]['nearest']} "
          f"with share {e['axes'][0]['share']:.3f}; the value vector repeats {r['value_vectors']['other_placement']:.3f}")
    e = r["OR>AND"]
    check("a stored value only, OR", e["axes"][0]["nearest"] == "a OR b" and e["axes"][0]["cosine"] > 0.999,
          f"first axis {e['axes'][0]['nearest']} (cosine {e['axes'][0]['cosine']:.3f})")
    # 2. the two operands on two vectors, nothing else: additive, no pair term, value share below 1
    ua, ub = unit(), unit()
    r = build(lambda f, p, a, b, c: a * ua + b * ub)
    e = r["AND>OR"]
    check("the operands only (additive)", e["pair_share_of_ab"] < 1e-12 and abs(e["value_share"]["0"] - 1 / 3) < 0.02
          and {e["axes"][0]["nearest"], e["axes"][1]["nearest"]} <= {"a", "b", "number of operands at 1", "a minus b"}
          and abs(e["axes"][0]["share"] + e["axes"][1]["share"] - 1) < 1e-9,
          f"pair share {e['pair_share_of_ab']:.3f}, value share {e['value_share']['0']:.3f} (1/3 for unrelated vectors), "
          f"axes {e['axes'][0]['nearest']} and {e['axes'][1]['nearest']}")
    # 3. a lookup table: every assignment of (a, b) has an unrelated vector, the same in every placement
    tab = {k: unit() for k in itertools.product((0, 1), repeat=2)}
    r = build(lambda f, p, a, b, c: tab[(a, b)])
    e = r["AND>OR"]
    check("a table of the four assignments", 0.2 < e["pair_share_of_ab"] < 0.47 and 0.2 < e["value_share"]["0"] < 0.47
          and abs(e["repeated_share"] - 1) < 1e-9,
          f"pair share {e['pair_share_of_ab']:.3f}, value share {e['value_share']['0']:.3f} (near 1/3), all of it repeats {e['repeated_share']:.3f}")
    # 4. a value stored on a vector that is different for every placement: present within a placement, repeats nowhere
    gp = {(f, p): unit() for f in two for p in places}
    r = build(lambda f, p, a, b, c: gate(f, a, b) * gp[(f, p)])
    e = r["AND>OR"]
    check("a value on another vector in every placement", abs(e["value_share"]["0"] - 1) < 1e-9 and abs(e["repeated_share"]) < 0.25
          and abs(r["value_vectors"]["other_placement"]) < 0.25,
          f"value share within a placement {e['value_share']['0']:.3f}, share that repeats {e['repeated_share']:+.3f}, "
          f"cosine of the value vector between placements {r['value_vectors']['other_placement']:+.3f}")
    # 5. operands plus the value: the pair's share and the value's share lie between those of the two alone (the named
    #    axes do not show the value here: an AND is a mix of the count and the XOR, and the axes are those)
    r = build(lambda f, p, a, b, c: 2.0 * a * ua + 2.0 * b * ub + gate(f, a, b) * 2.0 * (gA if f[0] == "AND" else gO) + 0.5 * c * unit())
    e = r["AND>OR"]
    check("operands and the value", 0 < e["pair_share_of_ab"] < 1 / 3 and 1 / 3 < e["value_share"]["0"] < 1,
          f"pair share {e['pair_share_of_ab']:.3f}, value share {e['value_share']['0']:.3f}; axes: "
          + "; ".join(f"{a_['nearest']} {a_['share']:.2f}" for a_ in e["axes"][:3]))
    # 6. the shapes of planted codes
    r = build(lambda f, p, a, b, c: gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0)
    sA, sO = r["shape"]["AND>OR, c=0"]["own"], r["shape"]["OR>AND, c=0"]["own"]
    check("shape of a stored value", abs(sA["d01"]) < 1e-9 and abs(sA["d12"] - 1) < 1e-9 and abs(sA["along"] + 0.5) < 1e-9 and abs(sA["height"]) < 1e-6
          and abs(sO["d12"]) < 1e-9 and abs(sO["along"] - 0.5) < 1e-9 and abs(sA["mixed"]) < 1e-9,
          f"AND: d01 {sA['d01']:.2f}, d12 {sA['d12']:.2f}, along {sA['along']:+.2f}; OR: d01 {sO['d01']:.2f}, d12 {sO['d12']:.2f}, along {sO['along']:+.2f}")
    st = r["steps"]["AND>OR, c=0"]
    check("steps of a stored value", st["1>2"]["length_other_over_same"] < 1e-9 and abs(st["1>2"]["cos_same_form"] - 1) < 1e-9,
          f"the other form's step from one to both at 1 has {st['1>2']['length_other_over_same']:.2f} of the length of the same form's")
    cl = [unit() * 3, unit() * 3, unit() * 3]
    opc = {(p, k): unit() for p in places for k in (0, 1)}
    r = build(lambda f, p, a, b, c: cl[a + b] + a * opc[(p, 0)] + b * opc[(p, 1)])
    s1, s2 = r["shape"]["AND>OR, c=0"]["own"], r["shape"]["AND>OR, c=0"]["repeating"]
    st = r["steps"]["AND>OR, c=0"]
    check("shape of three class codes shared by the gate words", 0.6 < s2["height"] < 1.1 and abs(s2["along"]) < 0.25 and s2["mixed"] < 0.2 < s1["mixed"]
          and st["1>2"]["cos_other_form"] > 0.8 and abs(st["1>2"]["length_other_over_same"] - 1) < 1e-9,
          f"repeating part: d01 {s2['d01']:.2f}, d12 {s2['d12']:.2f}, height {s2['height']:.2f}, mixed {s2['mixed']:.2f} (within a placement {s1['mixed']:.2f}); "
          f"the other form's step: cosine {st['1>2']['cos_other_form']:.2f}")
    rd = r["readable"]["AND>OR"]
    check("three class codes: AND, OR and XOR of the operands are all read by a held-out direction, c is not",
          min(rd[k]["auc"] for k in ("a AND b", "a OR b", "a XOR b")) > 0.99 and abs(rd["c"]["auc"] - 0.5) < 0.2,
          "auc " + ", ".join(f"{k} {rd[k]['auc']:.2f}" for k in ("a AND b", "a OR b", "a XOR b", "c")))
    cnt = unit() * 3
    r = build(lambda f, p, a, b, c: (a + b) * cnt)
    rd = r["readable"]["AND>OR"]
    check("a count on a line: AND and OR are read, XOR is not", min(rd[k]["auc"] for k in ("a AND b", "a OR b")) > 0.99 and rd["a XOR b"]["auc"] < 0.6,
          "auc " + ", ".join(f"{k} {rd[k]['auc']:.2f}" for k in ("a AND b", "a OR b", "a XOR b")))
    s1 = r["shape"]["AND>OR, c=0"]["own"]
    check("shape of a count on a line", abs(s1["d01"] - 0.5) < 1e-9 and abs(s1["d12"] - 0.5) < 1e-9 and abs(s1["height"]) < 1e-6 and abs(s1["along"]) < 1e-9,
          f"d01 {s1['d01']:.2f}, d12 {s1['d12']:.2f}, height {s1['height']:.2f}")
    # 7. the gate word's contribution by a difference in differences
    pool = [unit() * 2, unit() * 5, unit() * 3]                        # a code of the operands' count, shared by the two gate words
    r = build(lambda f, p, a, b, c: pool[a + b] + 2.0 * a * opc[(p, 0)] + 2.0 * b * opc[(p, 1)] + gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0)
    cA, cO = r["contrast"]["AND"], r["contrast"]["OR"]
    check("contrast: a value on one vector per gate word, on top of a shared count code and the operands",
          abs(cA["cos_other_placement"] - 1) < 1e-9 and abs(cO["cos_other_c"] - 1) < 1e-9 and abs(cA["cos_other_word"]) < 0.3
          and r["contrast"]["asym"] < 1e-12 and cA["cos_value_vector"] < 0.9,
          f"v_AND repeats {cA['cos_other_placement']:.3f}, cosine with v_OR {cA['cos_other_word']:+.3f}, with the plain value vector {cA['cos_value_vector']:.2f} "
          f"(the plain vector also holds the count code and the operands)")
    g1 = unit()
    r = build(lambda f, p, a, b, c: pool[a + b] + gate(f, a, b) * g1 * 4.0)
    cA, cO = r["contrast"]["AND"], r["contrast"]["OR"]
    check("contrast: one vector for both gate words", abs(cA["cos_other_word"] - 1) < 1e-9 and abs(cO["cos_other_word_other_placement"] - 1) < 1e-9,
          f"cosine of v_AND with v_OR {cA['cos_other_word']:.3f}")
    r = build(lambda f, p, a, b, c: pool[a + b] + 2.0 * a * opc[(p, 0)] + 2.0 * b * opc[(p, 1)])
    cA = r["contrast"]["AND"]
    check("contrast: a token that does not depend on the gate word", cA["length"] < 1e-9, f"length of v_AND {cA['length']:.3f}")
    # a threshold on the number of ALL inputs at 1 that is the same in both forms cancels in D: no cosine between the
    # two words' vectors changes when it is added
    maj = unit() * 4
    base7 = lambda f, p, a, b, c: pool[a + b] + 2.0 * a * opc[(p, 0)] + 2.0 * b * opc[(p, 1)] + gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0
    r0 = build(base7)["contrast"]["AND"]
    r1 = build(lambda f, p, a, b, c: base7(f, p, a, b, c) + (a + b + c >= 2) * maj)["contrast"]["AND"]
    ks = ("cos_other_word", "cos_other_word_open", "cos_other_word_hidden", "cos_other_placement")
    check("contrast: a threshold on the inputs shared by the two forms changes no cosine", all(abs(r0[k] - r1[k]) < 1e-9 for k in ks),
          "; ".join(f"{k} {r0[k]:+.3f} and {r1[k]:+.3f}" for k in ks[:3]))
    # a function of the number of all inputs at 1 that differs between the gate words, and no value: the vectors of the
    # two open cells are exact opposites (v_AND at c = 0 is T(2) - T(1), v_OR at c = 1 is T(1) - T(2))
    tabw = {(w, n_): unit() * 3 for w in ("AND", "OR") for n_ in range(4)}
    r = build(lambda f, p, a, b, c: tabw[(f[0], a + b + c)])
    cA = r["contrast"]["AND"]
    check("contrast: a count of all inputs that depends on the gate word gives opposite vectors in the two open cells",
          abs(cA["cos_other_word_open"] + 1) < 1e-9, f"cosine of v_AND at c = 0 with v_OR at c = 1: {cA['cos_other_word_open']:+.3f}")
    # 7d. what the comparisons give BY CONSTRUCTION (referee N, finding 24): a table of unrelated vectors, one for each
    #     gate word and each assignment of the three input LINES, the same in every placement, and no gate value.  The
    #     placements on another pair of lines share states with the same line values, so "the same vector in the other
    #     placements" is +0.87 in the hidden cells and +0.22 in the open ones, and the other word's vector from the
    #     other placements is +0.20; inside one placement the open and the hidden cells share nothing (0), and the
    #     same c has +1/3 (both vectors end in the same mixed state).
    big = 4096
    tabl = {(w, lv): rng.standard_normal(big) / np.sqrt(big) for w in ("AND", "OR") for lv in itertools.product((0, 1), repeat=3)}

    def by_lines(f, p, a, b, c):
        lv = [0, 0, 0]
        for v, ln in zip((a, b, c), (p[0], p[1], 3 - p[0] - p[1])):
            lv[ln] = v
        return tabl[(f[0], tuple(lv))]
    r = build(by_lines)
    cA, cO = r["contrast"]["AND"], r["contrast"]["OR"]
    check("contrast: what unrelated vectors by gate word and line values give by construction",
          all(abs(x[k] - v) < 0.06 for x in (cA, cO) for k, v in (("cos_other_placement_open", 0.218), ("cos_other_placement_hidden", 0.870),
                                                                  ("cos_other_word_other_placement", 0.196), ("cos_other_word_open", 0.0),
                                                                  ("cos_other_word_hidden", 0.0), ("cos_other_word", 1 / 3))),
          f"same vector in the other placements: open cells {cA['cos_other_placement_open']:+.2f} and {cO['cos_other_placement_open']:+.2f} (0.22), "
          f"hidden {cA['cos_other_placement_hidden']:+.2f} and {cO['cos_other_placement_hidden']:+.2f} (0.87); other word's from the other placements "
          f"{cA['cos_other_word_other_placement']:+.2f} (0.20); inside a placement: open {cA['cos_other_word_open']:+.2f}, hidden {cA['cos_other_word_hidden']:+.2f} (0), "
          f"same c {cA['cos_other_word']:+.2f} (1/3)")
    # the same made-up state under the other measures that compare a placement with "the other placements"
    e = r["AND>OR"]; vv = r["value_vectors"]; sp = r["shape"]["AND>OR, c=0"]; st = r["steps"]["AND>OR, c=0"]; lc = r["line_codes"]["AND>OR"]
    rd = r["readable"]["AND>OR"]
    check("by construction, the other measures: split, value vector, class steps, line codes, read-off of the parity",
          abs(e["repeated_share"] - 0.28) < 0.06 and abs(e["repeats"][TERMS.index("abc")] - 1) < 1e-9 and abs(vv["other_placement"] - 0.5) < 0.06
          and abs(vv["other_word"]) < 0.06 and abs(st["0>1"]["cos_same_form"] - 0.87) < 0.06 and abs(st["1>2"]["cos_same_form"] - 0.22) < 0.06
          and abs(lc["same line, same role"] - 1) < 1e-9 and abs(lc["same line, other role"] - 1) < 1e-9 and abs(lc["other line, same role"]) < 0.08
          and abs(rd["parity of the three"]["auc"] - 1) < 1e-9 and abs(rd["a XOR b"]["auc"] - 0.5) < 0.1,
          f"share that repeats {e['repeated_share']:.2f} (term abc {e['repeats'][TERMS.index('abc')]:.2f}); value vector with the other placements "
          f"{vv['other_placement']:+.2f}; class steps with the other placements {st['0>1']['cos_same_form']:+.2f} (none to one, c = 0) and "
          f"{st['1>2']['cos_same_form']:+.2f} (one to both); line codes: same line {lc['same line, same role']:.2f} and {lc['same line, other role']:.2f}, "
          f"other line {lc['other line, same role']:+.2f}; held-out read-off of the parity of the three inputs: auc {rd['parity of the three']['auc']:.2f}")
    # 7e. the part of each vector that is the own form's step.  A value on a vector per word: all of it.  If the AND
    #     form also sets the class "exactly one operand at 1" apart along the OR's vector, half of v_OR is the AND form's.
    r = build(lambda f, p, a, b, c: gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0)
    cA, cO = r["contrast"]["AND"], r["contrast"]["OR"]
    r2 = build(lambda f, p, a, b, c: gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0 - (4.0 * gO if (f[0] == "AND" and a + b == 1) else 0.0))
    dA, dO = r2["contrast"]["AND"], r2["contrast"]["OR"]
    check("contrast: the own form's part of each vector", all(abs(x["own_part"][k] - 1) < 1e-9 for x in (cA, cO, dA) for k in "01")
          and all(abs(dO["own_part"][k] - 0.5) < 1e-9 for k in "01") and abs(cA["length_abs"] - 4) < 1e-9 and abs(dO["length_abs"] - 8) < 1e-9,
          f"a value on a vector per word: {cA['own_part']['0']:.3f} and {cO['own_part']['0']:.3f}; with the AND form's class of one operand set apart along "
          f"the OR's vector: v_OR is {dO['length_abs']:.1f} long and {dO['own_part']['0']:.3f} of it is the OR form's step")
    # 7f. one vector for both words plus a part that differs with the word and the placement: the cosine between the two
    #     words' vectors inside a placement is the geometric mean of the same-word cosines between two single placements
    nz = {(w, p): rng.standard_normal(big) / np.sqrt(big) for w in ("AND", "OR") for p in places}
    g1b = rng.standard_normal(big) / np.sqrt(big)
    r = build(lambda f, p, a, b, c: gate(f, a, b) * (1.5 * g1b + (1.0 if f[0] == "AND" else 2.0) * nz[(f[0], p)]))
    cA, cO = r["contrast"]["AND"], r["contrast"]["OR"]
    pred = float(np.sqrt(cA["cos_single_open"] * cO["cos_single_open"]))
    check("contrast: one shared vector plus placement noise, predicted from the same-word cosines",
          abs(cA["cos_other_word_open"] - pred) < 0.05 and abs(cA["cos_other_word_hidden"] - pred) < 0.05 and 0.3 < pred < 0.6,
          f"between the words: open {cA['cos_other_word_open']:+.3f}, hidden {cA['cos_other_word_hidden']:+.3f}; geometric mean of the same-word cosines {pred:.3f}")
    # 7b. the share that differs between the gate words (exact reference values), and Part 3's two criteria
    ws = lambda make: build(make)["word_share"]
    w0, w1, w2 = ws(lambda f, p, a, b, c: pool[a + b] + c * maj), ws(lambda f, p, a, b, c: gate(f, a, b) * g1), \
        ws(lambda f, p, a, b, c: gate(f, a, b) * (gA if f[0] == "AND" else gO))
    ortho = unit(); ortho = ortho - (ortho @ gA) * gA; ortho = ortho / np.linalg.norm(ortho)
    w3 = ws(lambda f, p, a, b, c: gate(f, a, b) * (gA if f[0] == "AND" else ortho))
    check("word share: 0 without the word, 1/3 for a value on one vector, 1/2 for a vector for each word",
          w0 < 1e-12 and abs(w1 - 1 / 3) < 1e-9 and abs(w3 - 0.5) < 1e-9 and abs(w2 - 0.5) < 0.05, f"{w0:.3f}, {w1:.3f}, {w3:.3f} (random vectors {w2:.3f})")
    r = build(lambda f, p, a, b, c: gate(f, a, b) * g1 * 4.0)
    check("two criteria: a stored value passes both", abs(r["readable_pooled"]["own gate"] - 1) < 1e-9
          and abs(r["readable"]["AND>OR"]["a AND b"]["share4"] - 1) < 1e-9 and abs(r["readable"]["OR>AND"]["a OR b"]["share4"] - 1) < 1e-9,
          f"one threshold over both forms {r['readable_pooled']['own gate']:.3f}, shares {r['readable']['AND>OR']['a AND b']['share4']:.3f} and {r['readable']['OR>AND']['a OR b']['share4']:.3f}")
    r = build(lambda f, p, a, b, c: (a + b) * cnt)
    check("two criteria: a count on a line is read in each placement and fails both",
          abs(r["readable"]["AND>OR"]["a AND b"]["auc"] - 1) < 1e-9 and abs(r["readable_pooled"]["own gate"] - 0.875) < 1e-9
          and abs(r["readable"]["AND>OR"]["a AND b"]["share4"] - 2 / 3) < 1e-9,
          f"inside a placement {r['readable']['AND>OR']['a AND b']['auc']:.3f}; one threshold over both forms {r['readable_pooled']['own gate']:.3f} (7/8); "
          f"share {r['readable']['AND>OR']['a AND b']['share4']:.3f} (2/3)")
    # 7c. a single input's code: attached to its line, to its role, or one vector for every input
    def three(cos_):
        u = [unit() for _ in range(3)]
        q, _ = np.linalg.qr(np.stack(u).T)
        e0, e1, e2 = q.T
        # three unit vectors with pairwise cosine cos_: a common part and three orthogonal parts
        com = np.sqrt(cos_); own_ = np.sqrt(1 - cos_)
        z_ = unit(); z_ = z_ - sum((z_ @ e) * e for e in (e0, e1, e2)); z_ = z_ / np.linalg.norm(z_)
        return [com * z_ + own_ * e for e in (e0, e1, e2)]
    ul = three(0.4)
    line_of = lambda p: (p[0], p[1], 3 - p[0] - p[1])
    r = build(lambda f, p, a, b, c: sum(v * ul[ln] for v, ln in zip((a, b, c), line_of(p))))
    lc = r["line_codes"]["AND>OR"]
    check("line codes: a vector for each input line", abs(lc["same line, same role"] - 1) < 1e-9 and abs(lc["same line, other role"] - 1) < 1e-9
          and abs(lc["other line, same role"] - 0.4) < 1e-9 and abs(lc["other line, other role"] - 0.4) < 1e-9 and abs(lc["within"]["a, b"] - 0.4) < 1e-9,
          f"same line {lc['same line, same role']:.3f} and {lc['same line, other role']:.3f}, other line {lc['other line, same role']:.3f} and {lc['other line, other role']:.3f}")
    # the same state (three line vectors, no gate value, no role): what a held-out class-mean direction reads from it.
    # Every placement the direction comes from shares an operand line with the left-out one, so `b AND c` and the two
    # gates are read; the XOR of the operands is not
    rd = r["readable"]["AND>OR"]
    check("line codes only: b AND c and both gates are read by a held-out direction, the XOR of the operands is not",
          abs(rd["b AND c"]["auc"] - 0.875) < 0.02 and 0.75 < rd["a AND b"]["auc"] < 0.9 and 0.75 < rd["a OR b"]["auc"] < 0.9
          and abs(rd["a XOR b"]["auc"] - 0.5) < 0.02,
          f"auc b AND c {rd['b AND c']['auc']:.3f} (separation {rd['b AND c']['sep']:.1f}), a AND b {rd['a AND b']['auc']:.2f}, "
          f"a OR b {rd['a OR b']['auc']:.2f}, a XOR b {rd['a XOR b']['auc']:.2f}")
    r = build(lambda f, p, a, b, c: a * ul[0] + b * ul[1] + c * ul[2])
    lc = r["line_codes"]["OR>AND"]
    check("line codes: a vector for each role", abs(lc["same line, same role"] - 1) < 1e-9 and abs(lc["other line, same role"] - 1) < 1e-9
          and abs(lc["same line, other role"] - 0.4) < 1e-9 and abs(lc["other line, other role"] - 0.4) < 1e-9,
          f"same role {lc['same line, same role']:.3f} and {lc['other line, same role']:.3f}, other role {lc['same line, other role']:.3f} and {lc['other line, other role']:.3f}")
    r = build(lambda f, p, a, b, c: (a + b + c) * cnt)
    lc = r["line_codes"]["AND>OR"]
    check("line codes: one vector for every input (a count)", all(abs(lc[k] - 1) < 1e-9 for k in ("same line, same role", "same line, other role",
                                                                                                "other line, same role", "other line, other role")),
          f"all four {lc['same line, same role']:.3f}, {lc['same line, other role']:.3f}, {lc['other line, same role']:.3f}, {lc['other line, other role']:.3f}")
    # 8. shares between the groups of a grouping
    r = build(lambda f, p, a, b, c: gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0)
    gs = r["groups"]["all"]
    check("groups: a stored value", abs(gs["mid"] - 1) < 1e-9 and abs(gs["mid*"] - 1 / 9) < 1e-9 and gs["c"] < 1e-12,
          f"share by the gate's value {gs['mid']:.3f}, by the other word's value {gs['mid*']:.3f} (1/9)")
    r = build(lambda f, p, a, b, c: (a + b) * cnt)
    gs = r["groups"]["all"]
    check("groups: a count on a line", abs(gs["mid"] - 2 / 3) < 1e-9 and abs(gs["mid*"] - 2 / 3) < 1e-9 and abs(gs["(a,b)"] - 1) < 1e-9,
          f"share by the gate's value {gs['mid']:.3f} and by the other word's value {gs['mid*']:.3f} (2/3 both)")
    go = unit()
    r = build(lambda f, p, a, b, c: ((gate(f, a, b) | c) if f[1] == "OR" else (gate(f, a, b) & c)) * go)
    gs = r["groups"]["all"]
    check("groups: a stored output", abs(gs["out"] - 1) < 1e-9 and gs["out*"] < 0.5 and gs["out from mid*"] < 0.7 and abs(gs["(mid,c)"] - 1) < 1e-9,
          f"share by the output {gs['out']:.3f}, with the other last word {gs['out*']:.3f}, computed from the other-word gate {gs['out from mid*']:.3f}")
    # 9. Cases added after referee P planted 15 errors in this script and 12 of them passed (finding 9).  Each case
    #    below has a value that is known in closed form and that a wrong version of the code does not give.
    basis = np.linalg.qr(rng.standard_normal((d, 20)))[0].T                # 20 orthonormal vectors
    g1o = basis[0]
    # 9a. the pooled read-off of the OTHER gate from a stored value on one vector: 0.625, not 1
    r = build(lambda f, p, a, b, c: gate(f, a, b) * g1o * 4.0)
    check("one threshold: the other word's gate read from a stored value", abs(r["readable_pooled"]["other gate"] - 0.625) < 1e-9
          and abs(r["readable_pooled"]["own gate"] - 1) < 1e-9,
          f"own gate {r['readable_pooled']['own gate']:.3f}, other gate {r['readable_pooled']['other gate']:.3f} (5/8)")
    # 9b. one threshold over both forms asks for each form and placement to be centred: a stored value with an offset
    #     along its vector that differs by form and placement still passes
    offs = {(f, p): 6.0 * i for i, (f, p) in enumerate((f, p) for f in two for p in places)}
    r = build(lambda f, p, a, b, c: (gate(f, a, b) * 4.0 + offs[(f, p)]) * g1o)
    check("one threshold: a stored value with an offset by form and placement", abs(r["readable_pooled"]["own gate"] - 1) < 1e-9,
          f"own gate {r['readable_pooled']['own gate']:.3f}")
    # 9c. the share is taken over the four assignments of the operands at ONE value of c: a stored value with a code of
    #     c along the same vector has share 1 (over all eight assignments it would be 0.32 for an AND)
    r = build(lambda f, p, a, b, c: (gate(f, a, b) * 4.0 + 5.0 * c) * g1o)
    check("share at one value of c: a stored value plus the third input along the same vector",
          abs(r["readable"]["AND>OR"]["a AND b"]["share4"] - 1) < 1e-9 and abs(r["readable"]["OR>AND"]["a OR b"]["share4"] - 1) < 1e-9,
          f"shares {r['readable']['AND>OR']['a AND b']['share4']:.3f} and {r['readable']['OR>AND']['a OR b']['share4']:.3f}")
    # 9d. the separation divides by the spread WITHIN the classes: a count on a line gives 4 / sqrt(1.5) for an AND
    r = build(lambda f, p, a, b, c: (a + b) * cnt)
    sp_ = r["readable"]["AND>OR"]["a AND b"]["sep"]
    check("separation of a count on a line", abs(sp_ - 4 / np.sqrt(1.5)) < 1e-9, f"{sp_:.4f} (4 / sqrt(1.5) = {4 / np.sqrt(1.5):.4f})")
    # 9e. the cosines inside a placement, by pair of inputs: three role vectors with cosines 0.2, 0.5 and 0.8
    e0, e1, e2 = basis[1], basis[2], basis[3]
    ur = [e0, 0.2 * e0 + np.sqrt(1 - 0.04) * e1, None]
    x2 = (0.8 - 0.5 * 0.2) / np.sqrt(1 - 0.04)
    ur[2] = 0.5 * e0 + x2 * e1 + np.sqrt(1 - 0.25 - x2 ** 2) * e2
    r = build(lambda f, p, a, b, c: a * ur[0] + b * ur[1] + c * ur[2])
    lc = r["line_codes"]["AND>OR"]; lf = r["line_codes_fine"]["AND>OR"]
    check("line codes: the pairs inside a placement and the number of pairs in each cell",
          all(abs(x["a, b"] - 0.2) < 1e-9 and abs(x["a, c"] - 0.5) < 1e-9 and abs(x["b, c"] - 0.8) < 1e-9 for x in (lc["within"], lf["within"]))
          and sum(lc["n"].values()) == 6 * 4 * 9 and sum(lf["n"].values()) == 6 * 4 * 9
          and lc["n"]["same line, same role"] == 12 and lf["n"]["other line: third input in both"] == 24,
          f"a with b {lc['within']['a, b']:.2f}, a with c {lc['within']['a, c']:.2f}, b with c {lc['within']['b, c']:.2f}; "
          f"pairs: {sum(lc['n'].values())} in all, {lc['n']['same line, same role']} on the same line in the same role")
    # 9f. the cosine with the same vector in ONE other placement, for the table of unrelated vectors of case 7d
    r = build(by_lines)
    cA, cO = r["contrast"]["AND"], r["contrast"]["OR"]
    check("contrast: unrelated vectors by gate word and line values, single other placements",
          all(abs(x["cos_single_open"] - 0.17) < 0.06 and abs(x["cos_single_hidden"] - 0.84) < 0.06 for x in (cA, cO)),
          f"open cells {cA['cos_single_open']:+.2f} and {cO['cos_single_open']:+.2f} (0.17), hidden {cA['cos_single_hidden']:+.2f} and {cO['cos_single_hidden']:+.2f} (0.84)")
    # 9g. the own form's step, its component along the direction and its length, in closed form.  OR form: a count of
    #     the operands along gO (k per operand) and the OR's value on 4 (gO + 2 E[p] + w_c F[c]), a vector with a part
    #     for each placement and a part for each value of c; AND form: the same count, and the class "one operand at
    #     1" set apart on -4 (Q + T[c]).  Then for the OR's vector, with all named vectors orthonormal:
    #         the vector 4 (gO + 2 E[p] + w_c F[c] + Q + T[c]),   own step k gO + 4 (gO + 2 E[p] + w_c F[c]),
    #         own part (k + 4 + 4 w^2) / (4 (3 + w^2)),   base sqrt((2k + 4)^2 + 64 + 16 w^2),   ...
    gOb, Qb = basis[4], basis[5]
    Eb = {p: basis[6 + i] for i, p in enumerate(places)}
    Fb, Tb = {0: basis[12], 1: basis[13]}, {0: basis[14], 1: basis[15]}
    kk, wc = 2.0, {0: 3.0, 1: 1.0}

    def planted_steps(f, p, a, b, c):
        if f[0] == "OR":
            return (a + b) * kk * gOb + (a | b) * 4.0 * (gOb + 2.0 * Eb[p] + wc[c] * Fb[c])
        return (a + b) * kk * gOb - (4.0 * (Qb + Tb[c]) if a + b == 1 else 0.0)
    cO = build(planted_steps)["contrast"]["OR"]
    want = {}
    for c_ in (0, 1):
        w_ = wc[c_]
        base_ = np.sqrt((2 * kk + 4) ** 2 + 64 + 16 * w_ ** 2)
        want[c_] = dict(own_part=(kk + 4 + 4 * w_ ** 2) / (4 * (3 + w_ ** 2)), own_step=(kk + 4 + 4 * w_ ** 2) / np.sqrt(4 + w_ ** 2) / base_,
                        own_len=np.sqrt((kk + 4) ** 2 + 64 + 16 * w_ ** 2) / base_, own_len_abs=np.sqrt((kk + 4) ** 2 + 64 + 16 * w_ ** 2),
                        other_len_abs=np.sqrt(kk ** 2 + 32), own_sq_part=(4 * kk + 80 + 16 * w_ ** 2) / (16 * (7 + w_ ** 2)))
    check("contrast: the own form's step in closed form (component, length, part; both values of c)",
          all(abs(cO[k_][str(c_)] - v_) < 1e-9 for c_ in (0, 1) for k_, v_ in want[c_].items()),
          "; ".join(f"c = {c_}: part {cO['own_part'][str(c_)]:.4f} ({want[c_]['own_part']:.4f}), component {cO['own_step'][str(c_)]:.4f} "
                    f"({want[c_]['own_step']:.4f}), length {cO['own_len'][str(c_)]:.4f} ({want[c_]['own_len']:.4f}), share of the squared length "
                    f"{cO['own_sq_part'][str(c_)]:.4f} ({want[c_]['own_sq_part']:.4f})" for c_ in (0, 1)))
    # 9h. what the gate word changes, by whether two values could give it
    xA, yO, zc = 4.0 * basis[16], 4.0 * basis[17], 4.0 * basis[18]
    vf0 = build(lambda f, p, a, b, c: gate(f, a, b) * (xA if f[0] == "AND" else yO))["value_form"]
    vf1 = build(lambda f, p, a, b, c: gate(f, a, b) * (xA if f[0] == "AND" else yO) + (c * zc if f[0] == "AND" else 0.0))["value_form"]
    vf2 = build(lambda f, p, a, b, c: gate(f, a, b) * (xA if f[0] == "AND" else yO) + (a * zc if f[0] == "AND" else 0.0))["value_form"]
    vf3 = build(lambda f, p, a, b, c: (a + b) * cnt + c * zc)["value_form"]
    check("what the gate word changes: two values give all of it; a word-dependent code of c or of one operand does not",
          abs(vf0["two_values"] - 1) < 1e-9 and abs(vf1["two_values"] - 0.6) < 1e-9 and abs(vf1["c"] - 0.4) < 1e-9
          and abs(vf2["two_values"] - 0.8) < 1e-9 and abs(vf2["a_vs_b"] - 0.2) < 1e-9 and sum(vf3.values()) < 1e-9,
          f"two values {vf0['two_values']:.3f}; with a code of c under one word {vf1['two_values']:.3f} and c {vf1['c']:.3f} (0.6, 0.4); "
          f"with a code of the first operand under one word {vf2['two_values']:.3f} and a against b {vf2['a_vs_b']:.3f} (0.8, 0.2)")
    # 9i. three accounts of the value's size: equal when the rest ignores the word and is uncorrelated with the value
    #     (the third input), unequal when the rest is a count of the operands (correlated with the value)
    va0 = build(lambda f, p, a, b, c: gate(f, a, b) * (xA if f[0] == "AND" else yO) + c * zc)["value_account"]["AND>OR"]
    va1 = build(lambda f, p, a, b, c: gate(f, a, b) * (xA if f[0] == "AND" else yO) + (a + b) * 0.75 * xA)["value_account"]["AND>OR"]
    # the value's vector with a part that changes sign with c: the vector averaged over c is the part that does not
    va2 = build(lambda f, p, a, b, c: gate(f, a, b) * ((xA + (2 * c - 1) * zc) if f[0] == "AND" else yO))["value_account"]["AND>OR"]
    check("accounts of the value's size: equal for an uncorrelated rest, unequal for a count of the operands",
          all(abs(va0[k_] - 24 / 56) < 1e-9 for k_ in ("sq", "removed", "regress")) and abs(va0["beta"] - 1) < 1e-9
          and abs(va2["beta"] - 1) < 1e-9 and abs(va2["sq"] - 24 / 56) < 1e-9
          and abs(va1["beta"] - 2) < 1e-9 and abs(va1["sq"] - 3 / 13.5) < 1e-9 and abs(va1["removed"] - 3 * 3 / 13.5) < 1e-9
          and abs(va1["regress"] - 4 * 3 / 13.5) < 1e-9,
          f"uncorrelated rest: {va0['sq']:.3f}, {va0['removed']:.3f}, {va0['regress']:.3f} (3/7), multiple {va0['beta']:.2f}; "
          f"a count on the value's vector: {va1['sq']:.3f}, {va1['removed']:.3f}, {va1['regress']:.3f}, multiple {va1['beta']:.2f}")
    # 9j. line codes and a stored value: the value makes the operands' terms alike and unlike the third input's; with
    #     the direction of the contrast vector removed the line codes are back
    lA, lO = basis[16], basis[17]
    zz = basis[19]
    ulo = [np.sqrt(0.4) * zz + np.sqrt(0.6) * e for e in (basis[1], basis[2], basis[3])]
    r = build(lambda f, p, a, b, c: sum(v * ulo[ln] for v, ln in zip((a, b, c), line_of(p))) + gate(f, a, b) * 3.0 * (lA if f[0] == "AND" else lO))
    lf = r["line_codes_fine"]["AND>OR"]
    pl, rm = lf["plain"], lf["removed"]
    o_t = np.sqrt(13 / 16 * 1 / 4)
    exp_plain = {"same line: operand in both, same position": 1.0, "same line: operand in both, other position": 1.0,
                 "same line: operand and third input": 0.25 / o_t, "other line: operand in both, same position": (0.1 + 9 / 16) / (13 / 16),
                 "other line: operand in both, other position": (0.1 + 9 / 16) / (13 / 16), "other line: operand and third input": 0.1 / o_t,
                 "other line: third input in both": 0.4}
    check("line codes with a stored value 3 long: the finer cells, and the same with the contrast vector's direction removed",
          all(abs(pl[k_] - v_) < 1e-9 for k_, v_ in exp_plain.items())
          and all(abs(rm[k_] - (1.0 if k_.startswith("same") else 0.4)) < 1e-9 for k_ in FINE_CELLS)
          and abs(lf["along"]["a"] - 9 / 13) < 1e-9 and abs(lf["along"]["b"] - 9 / 13) < 1e-9 and lf["along"]["c"] < 1e-12
          and abs(lf["within"]["a, b"] - (0.1 + 9 / 16) / (13 / 16)) < 1e-9 and abs(lf["within_removed"]["a, b"] - 0.4) < 1e-9,
          f"same line, operand and third input {pl['same line: operand and third input']:.3f}; other line, both operands "
          f"{pl['other line: operand in both, same position']:.3f}, operand and third input {pl['other line: operand and third input']:.3f}; "
          f"removed: {rm['same line: operand and third input']:.3f}, {rm['other line: operand in both, same position']:.3f}, "
          f"{rm['other line: operand and third input']:.3f}; share of an operand's term along the direction {lf['along']['a']:.3f} (9/13)")
    # 9k. the XOR of the operands read by a held-out direction from a stored value of the gate and nothing else: 0.75 in
    #     both forms (the two assignments with one operand at 1 sit with one of the other two)
    r = build(lambda f, p, a, b, c: gate(f, a, b) * (lA if f[0] == "AND" else lO))
    xA, xO = r["readable"]["AND>OR"]["a XOR b"]["auc"], r["readable"]["OR>AND"]["a XOR b"]["auc"]
    check("the XOR of the operands read from a stored value alone", abs(xA - 0.75) < 1e-9 and abs(xO - 0.75) < 1e-9, f"auc {xA:.3f} and {xO:.3f} (3/4)")
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", default=""); ap.add_argument("--tokens_acts", default=""); ap.add_argument("--out", default="")
    ap.add_argument("--tokens", default="m_a,m_b,m_nl,use,cuse,o_nl,ans_word,ans_colon,ans_last")
    ap.add_argument("--layers", default="24,26,28,30,34,40,46")
    ap.add_argument("--selftest", type=int, default=0)
    ap.add_argument("--npz_first_layer", type=int, default=0, help="without --tokens_acts: the layer number of X_*[:, 0]")
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    from lm_depth2_classes import layout
    z = np.load(a.acts, allow_pickle=True)
    L = layout(z)
    if not a.tokens_acts:
        # No per-token file: the states that lm_depth2_classes.py saved in the .npz itself (six tokens, every layer;
        # the second draw of the solved examples has only these).  X_<name>[:, j] is the state that the per-token file
        # calls layer j (src/check_draw2_states.py; verification/check_draw2_states.txt).
        names = {"m_b": "X_mid_arg2", "m_nl": "X_mid_nl", "use": "X_mid_use", "cuse": "X_c_use", "o_nl": "X_out_nl", "ans_last": "X_ans"}
        want = a.tokens.split(",")
        assert all(t in names for t in want), "the .npz holds only " + ", ".join(names)
        n_l = z[names[want[0]]].shape[1]
        info = dict(labels=want, layers=list(range(a.npz_first_layer, a.npz_first_layer + n_l)), shape=None, done=L.n)
        TM = np.stack([z[names[t]] for t in want], axis=2)                      # [prompts, layers, tokens, d]
    else:
        info = json.load(open(os.path.join(a.tokens_acts, "info.json")))
        path = os.path.join(a.tokens_acts, "tokens.f16")
        if not os.path.exists(path):             # the states that lm_chat_report.py stores (chat format): the two gate lines
            from lm_chat_report import KEEP, FIRST_LAYER
            path = os.path.join(a.tokens_acts, "lines.f16")
            info = dict(info, labels=KEEP, layers=list(range(FIRST_LAYER, FIRST_LAYER + info["shape"][1])))
        TM = np.load(path, mmap_mode="r")                                       # a .npy file: its header gives shape and type
        assert TM.shape == tuple(info["shape"]) and info["done"] == L.n, "the token states are not complete or not of these prompts"
    layers = [int(x) for x in a.layers.split(",") if int(x) in info["layers"]]
    res = dict(args=vars(a), terms=list(TERMS), assignments=[list(v) for v in ASSIGN], layers=layers,
               by_token=analyse(TM, info["layers"], info["labels"], L, a.tokens.split(","), layers))
    json.dump(res, open(a.out, "w"))
    for tok in a.tokens.split(","):
        for l in layers:
            e = res["by_token"][tok][str(l)]
            for f in ("AND>OR", "OR>AND"):
                d = e[f]
                print(f"{tok:9s} L{l} {f}: shares " + " ".join(f"{t}={s:.2f}" for t, s in zip(TERMS, d["shares"]))
                      + f" | repeats {d['repeated_share']:.2f} | value share c0 {d['value_share']['0']:.2f} c1 {d['value_share']['1']:.2f} | "
                      + "; ".join(f"{x['nearest']} ({x['cosine']:.2f}) {x['share']:.2f}" for x in d["axes"][:3]))
            v = e["value_vectors"]
            print(f"{'':9s} L{l} value vector: cosine with other placements {v['other_placement']:.2f}, other c {v['other_c']:.2f}, other gate word {v['other_word']:.2f}")
            for f in ("AND>OR", "OR>AND"):
                print(f"{'':9s} L{l} readable {f} (auc/sep): " + "; ".join(f"{k_} {x_['auc']:.2f}/{x_['sep']:.1f}" for k_, x_ in e["readable"][f].items()))
            print(f"{'':9s} L{l} shares between groups: " + "  ".join(f"{k_} {v_:.2f}" for k_, v_ in e["groups"]["all"].items()))
            ct = e["contrast"]
            print(f"{'':9s} L{l} gate word's contribution (asym {ct['asym']:.2f}): " + "; ".join(
                f"v_{w}: length {x_['length']:.2f} (c=0 {x_['length_by_c']['0']:.2f}, c=1 {x_['length_by_c']['1']:.2f}), cosines: other word {x_['cos_other_word']:+.2f}, "
                f"other placements {x_['cos_other_placement']:+.2f}, other c {x_['cos_other_c']:+.2f}, plain value vector {x_['cos_value_vector']:+.2f}, "
                f"other word at the other c {x_['cos_other_word_other_c']:+.2f} (open cells {x_['cos_other_word_open']:+.2f}, hidden {x_['cos_other_word_hidden']:+.2f})"
                for w, x_ in ((w, ct[w]) for w in ("AND", "OR"))))
            for k_, sh in e["shape"].items():
                o_, r_ = sh["own"], sh["repeating"]
                st = e["steps"][k_]
                print(f"{'':9s} L{l} shape {k_}: d01 {o_['d01']:.2f} d12 {o_['d12']:.2f} along {o_['along']:+.2f} height {o_['height']:.2f} mixed {o_['mixed']:.2f}"
                      f" | repeating: d01 {r_['d01']:.2f} d12 {r_['d12']:.2f} along {r_['along']:+.2f} height {r_['height']:.2f} mixed {r_['mixed']:.2f}"
                      " | steps (cosine with the same form's, the other form's; length other/same): "
                      + "; ".join(f"{s_} {x_['cos_same_form']:.2f}, {x_['cos_other_form']:.2f}; {x_['length_other_over_same']:.2f}" for s_, x_ in st.items()))


if __name__ == "__main__":
    main()
