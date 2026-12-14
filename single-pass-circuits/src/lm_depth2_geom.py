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
              the four assignments that lies between the two assignments with one operand at 1.  One more cosine
              separates the gate's value from a threshold on all three inputs: in the cells where the last gate lets
              the middle gate through (an AND with c at 0, an OR with c at 1) both gates turn on exactly where the
              number of inputs at 1 goes from one to two, so a code of "at least two inputs at 1" shared by the two
              forms makes v_AND at c = 0 and v_OR at c = 1 the same vector (`cos_other_word_open`).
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


def readable(H, L):
    """-> {form: {function: {auc, sep}}}: held-out read-offs by a difference of class means, per form."""
    out = {}
    for f in L.two:
        e = {}
        for name, fn in READ_FUNCS.items():
            y = np.array([fn(int(a), int(b), int(c)) for a, b, c in zip(L.av, L.bv, L.cv)])
            A, S = [], []
            for p in L.places:
                u = sum(H[i_][y[i_] == 1].mean(0) - H[i_][y[i_] == 0].mean(0) for i_ in (L.sel[(f, q)] for q in L.other[p]))
                u = u / (np.linalg.norm(u) + 1e-30)
                i_ = L.sel[(f, p)]
                x = H[i_] @ u
                x1, x0 = x[y[i_] == 1], x[y[i_] == 0]
                A.append(_auc(x1, x0))
                sd = np.sqrt((x1.var() * len(x1) + x0.var() * len(x0)) / len(x))
                S.append((x1.mean() - x0.mean()) / (sd + 1e-30))
            e[name] = dict(auc=float(np.mean(A)), sep=float(np.mean(S)))
        out[f"{f[0]}>{f[1]}"] = e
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
    V, G, base, asym = {}, {}, {}, []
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
            dev = np.stack(list(D.values())); dev = dev - dev.mean(0)
            asym.append(float(0.5 * ((D[0, 1] - D[1, 0]) ** 2).sum() / ((dev ** 2).sum() + 1e-30)))
    out = dict(asym=float(np.mean(asym)))
    for w in ("AND", "OR"):
        oth = "OR" if w == "AND" else "AND"
        keys = [(p, c_) for p in L.places for c_ in (0, 1)]
        out[w] = dict(
            length=float(np.mean([np.linalg.norm(V[(w, p, c_)]) / (base[(w, p, c_)] + 1e-30) for p, c_ in keys])),
            length_by_c={str(c_): float(np.mean([np.linalg.norm(V[(w, p, c_)]) / (base[(w, p, c_)] + 1e-30) for p in L.places])) for c_ in (0, 1)},
            cos_other_word=float(np.mean([cosv(V[(w, p, c_)], V[(oth, p, c_)]) for p, c_ in keys])),
            cos_other_placement=float(np.mean([cosv(V[(w, p, c_)], np.mean([V[(w, q, c_)] for q in L.other[p]], axis=0)) for p, c_ in keys])),
            cos_other_c=float(np.mean([cosv(V[(w, p, 0)], V[(w, p, 1)]) for p in L.places])),
            # the other word's vector at the OTHER value of c: in the two open cells (AND with c at 0, OR with c at 1)
            # both gates turn on exactly where the number of inputs at 1 goes from one to two
            cos_other_word_other_c=float(np.mean([cosv(V[(w, p, c_)], V[(oth, p, 1 - c_)]) for p, c_ in keys])),
            cos_other_word_open=float(np.mean([cosv(V[("AND", p, 0)], V[("OR", p, 1)]) for p in L.places])),
            cos_other_word_hidden=float(np.mean([cosv(V[("AND", p, 1)], V[("OR", p, 0)]) for p in L.places])),
            cos_value_vector=float(np.mean([cosv(V[(w, p, c_)], G[(w, p, c_)]) for p, c_ in keys])),
            # the other word's vector taken from the other placements: what a write-in across gate words would use
            cos_other_word_other_placement=float(np.mean([cosv(V[(w, p, c_)], np.mean([V[(oth, q, c_)] for q in L.other[p]], axis=0)) for p, c_ in keys])))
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
            e["readable"] = readable(H, L)
            e["contrast"] = contrast(H, L)
            e["groups"] = group_shares(H, L)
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
    # 5. operands plus the value: the value's axis is found beside the operands'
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
    # a code of "at least two of the three inputs at 1" that the gate word switches on (AND form) or leaves alone would
    # be one vector in the two open cells; planted here: the gate's value on gA or gO plus that threshold on one vector
    maj = unit() * 4
    opn = lambda f, c: (f[1] == "OR" and c == 0) or (f[1] == "AND" and c == 1)
    r = build(lambda f, p, a, b, c: pool[a + b] + (gate(f, a, b) * maj if opn(f, c) else gate(f, a, b) * (gA if f[0] == "AND" else gO) * 4.0))
    cA = r["contrast"]["AND"]
    check("contrast: one vector for the two open cells is seen by the cosine across words and c", cA["cos_other_word_open"] > 0.999 and abs(cA["cos_other_word_hidden"]) < 0.3,
          f"cosine of v_AND at c = 0 with v_OR at c = 1: {cA['cos_other_word_open']:.3f}; in the hidden cells {cA['cos_other_word_hidden']:+.3f}")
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
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", default=""); ap.add_argument("--tokens_acts", default=""); ap.add_argument("--out", default="")
    ap.add_argument("--tokens", default="m_a,m_b,m_nl,use,cuse,o_nl,ans_word,ans_colon,ans_last")
    ap.add_argument("--layers", default="24,26,28,30,34,40,46")
    ap.add_argument("--selftest", type=int, default=0)
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    from lm_depth2_classes import layout
    z = np.load(a.acts, allow_pickle=True)
    L = layout(z)
    info = json.load(open(os.path.join(a.tokens_acts, "info.json")))
    path = os.path.join(a.tokens_acts, "tokens.f16")
    if not os.path.exists(path):                 # the states that lm_chat_report.py stores (chat format): the two gate lines
        from lm_chat_report import KEEP, FIRST_LAYER
        path = os.path.join(a.tokens_acts, "lines.f16")
        info = dict(info, labels=KEEP, layers=list(range(FIRST_LAYER, FIRST_LAYER + info["shape"][1])))
    TM = np.load(path, mmap_mode="r")                                           # a .npy file: its header gives shape and type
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
