"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  write-ins that use no fitted or chosen direction.

Why.  Every targeted write-in of Part 3 moves a token along one direction (the held-out read-off direction of the
middle gate's value), and that carries less than half of what the whole state of the same tokens carries.  This
script asks what the rest is, without adding parameters: every vector written here is a plain mean difference of
saved states, so nothing is fitted to the answer, and a condition differs from the next one only in WHICH prompts
the mean is taken over.  What a condition carries is then a statement about the model: the answer follows a written
vector only if the model reads, in the base prompt, the thing that distinguishes the prompts the vector came from.

A run.  The base prompt has the operands x = (a, b) of the middle gate; the target is y, another assignment of (a, b)
in the same cell (form, placement of the middle gate, value of c).  The state of each chosen token is set, at every
layer from `first` on, to the base's unedited state plus  dose * v,  with v by kind:

    own     v = state(target prompt) - state(base prompt): the whole state becomes the target's (the reference)
    cell    v = the same difference, state(y) - state(x), averaged over the placements whose middle gate reads ANOTHER
            pair of input lines (same form, same c): what moving from x to y does to a state wherever the operands sit
    cellc   as cell, from the cells with the other value of c
    xcell   as cell, from the OTHER form (the middle gate has the other gate word; same c)
    xcellc  as xcell, from the cells with the other value of c
    val     v = (value of the gate at y - value at x) * g,  g = mean(states with the gate at 1) - mean(states with the
            gate at 0) over the other placements (same form, same c): the least-squares vector of the gate's value
    xval    as val with g from the other form (the vector of the other gate word's value)
    cnt     v = mean(states with as many operands at 1 as y) - mean(states with as many as x), other placements, same
            form and c: the difference between the classes "none", "one", "both" of the operands at 1
    xcnt    as cnt, from the other form
    dd      v = (value of the gate at y - value at x) * v_word,  the gate WORD's own vector by a difference in
            differences (lm_depth2_geom.py, `contrast`): with "lo > hi" the step of the operands' count at which this
            word's gate turns on and the other word's gate does not change (AND: one > both; OR: none > one),
                v_word = [state(hi) - state(lo) in this form] - [state(hi) - state(lo) in the other form],
            class means over the other placements, same c.  The change of the inputs is the same in both brackets, so
            whatever the state holds about the inputs that does not depend on the gate word cancels.
    xdd     as dd with the OTHER word's vector (would do the same if "the gate is on" were one code for both words)
    ddc     as dd, with the word's vector taken from the cells with the other value of c
    xddc    as xdd, with the other word's vector taken from the cells with the other value of c: for a base in an open
            cell these are the other form's OPEN cells, where its middle gate decides the answer as the base's does
    inp     (only at the token that names the middle gate in the last line)  v = (value of the gate at y - value at x)
            * i,  i = the effect of the GIVEN input c on the state of the token that names c in the last line: the mean
            state with c at 1 minus the mean with c at 0, over the placements on another pair of input lines in which
            c stands in the slot of the last line that the middle gate has in the base prompt (same form, all four
            assignments of the operands).  It asks whether what reads the gate's value at that token takes the code of
            a given input's value for it.  Its vector is made of the states of ANOTHER token than the one it is
            written to (SOURCE below).
    inpa    as inp, with the code of a given input's value taken where no output can be mixed into it: the effect of
            the input a on the token that names a as the FIRST operand of the middle gate (mean state with a at 1 minus
            mean with a at 0, over the placements on another pair of input lines, same form, every value of b and c).
            At that token the line has not yet named its second operand.
    none    v = 0: the tokens are set to their own saved states (a check of the stored precision)

Every v is a weighted sum of saved states with weights that add to zero (weights() below), and the same weights are
used at every token and layer of the condition.  The tokens are named by the labels of lm_depth2_tokens.py, whose
saved states (16 bits, from its first saved layer on) are the only states used.

What separates two accounts.  If a token holds the gate's VALUE (and codes of the operands that later tokens do not
use), then the other form's difference between "one operand at 1" and "both at 1" carries nothing in a prompt with an
AND (an OR is 1 in both), and the other form's value vector carries the value if the two gate words share a code.
If the token holds the COUNT of operands at 1 and the gate word is applied by what reads it, the other form's
difference between two classes does in the base prompt what the base form's own difference does.  (The runs of the
report make this comparison with xcell, the other form's difference between the two assignments; no xcnt run was
made.  A pooled figure hides what a write-in does on single moves: read these runs by ordered pair of assignments,
table nl_moves of report_tables.py.)

Conditions are written  kind[*dose]@tokens:first , tokens being labels joined by + or one of
three (m_b+m_nl+use), midline, outline, lines (both gate lines).

  python src/lm_depth2_write.py --model <gguf> --acts runs/acts/<tag>_depth2.npz --tokens_acts runs/acts/<tag>_tokens \
      --conds own@three:26,cell@three:26,xcell@three:26 --out results/lm_depth2_write_<tag>.json
  python src/lm_depth2_write.py --selftest 1
"""
import argparse, itertools, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

AB = [(0, 0), (0, 1), (1, 0), (1, 1)]
# kind -> (what is averaged, from the other form, from the other value of c)
KIND = dict(own=("own", False, False), none=("none", False, False),
            cell=("cell", False, False), cellc=("cell", False, True), xcell=("cell", True, False), xcellc=("cell", True, True),
            val=("val", False, False), xval=("val", True, False), valc=("val", False, True),
            cnt=("cnt", False, False), xcnt=("cnt", True, False), cntc=("cnt", False, True),
            dd=("dd", False, False), xdd=("dd", True, False), ddc=("dd", False, True), xddc=("dd", True, True),
            inp=("inp", False, False), inpa=("inpa", False, False))
SOURCE = dict(inp=dict(use="cuse"), inpa=dict(use="m_a"))   # kind -> {written token: the token whose saved states its vector is made of}
MID = ["m_var", "m_name", "m_colon", "m_gate", "m_comma1", "m_a_var", "m_a", "m_comma2", "m_b_var", "m_b", "m_nl"]
OUT = ["o_var", "o_name", "o_colon", "o_gate", "o_comma1", "use_var", "use", "c_var", "cuse", "o_comma2", "o_nl"]
ALIAS = dict(three=["m_b", "m_nl", "use"], midline=MID, outline=OUT, lines=MID + OUT)


def gate_value(word, x):
    return (x[0] & x[1]) if word == "AND" else (x[0] | x[1])


def weights(kind, n, idx, two, other, f, p, c, x, y):
    """The vector written by `kind` for a base in the cell (f, p, c) with operands x and target y, as weights over the
    n prompts: v = sum_i w[i] * state(i).  idx[(form, placement, c, (a, b))] -> prompt.  None: nothing is written."""
    what, xform, xc = KIND[kind]
    form = (two[1] if f == two[0] else two[0]) if xform else f
    cc = 1 - c if xc else c
    w = np.zeros(n)
    if what == "none":
        return w
    if what == "own":
        w[idx[(f, p, c, y)]] += 1.0; w[idx[(f, p, c, x)]] -= 1.0
        return w
    qs = other[p]
    if what == "cell":
        for q in qs:
            w[idx[(form, q, cc, y)]] += 1.0 / len(qs); w[idx[(form, q, cc, x)]] -= 1.0 / len(qs)
        return w
    if what == "val":
        dv = gate_value(f[0], y) - gate_value(f[0], x)                # the change of the BASE form's gate
        if dv == 0:
            return None
        on = [z for z in AB if gate_value(form[0], z) == 1]; off = [z for z in AB if gate_value(form[0], z) == 0]
        for q in qs:
            for z in on:
                w[idx[(form, q, cc, z)]] += dv / (len(qs) * len(on))
            for z in off:
                w[idx[(form, q, cc, z)]] -= dv / (len(qs) * len(off))
        return w
    if what == "cnt":
        if sum(x) == sum(y):
            return None
        up = [z for z in AB if sum(z) == sum(y)]; dn = [z for z in AB if sum(z) == sum(x)]
        for q in qs:
            for z in up:
                w[idx[(form, q, cc, z)]] += 1.0 / (len(qs) * len(up))
            for z in dn:
                w[idx[(form, q, cc, z)]] -= 1.0 / (len(qs) * len(dn))
        return w
    if what == "dd":
        dv = gate_value(f[0], y) - gate_value(f[0], x)                # the change of the BASE form's gate
        if dv == 0:
            return None
        oth = two[1] if form == two[0] else two[0]                    # `form` is the form whose word's vector is written
        lo, hi = (1, 2) if form[0] == "AND" else (0, 1)               # the step of the count at which that word's gate turns on
        for q in qs:
            for sgn, F in ((1.0, form), (-1.0, oth)):
                for k, s2 in ((hi, 1.0), (lo, -1.0)):
                    zs = [z for z in AB if sum(z) == k]
                    for z in zs:
                        w[idx[(F, q, cc, z)]] += dv * sgn * s2 / (len(qs) * len(zs))
        return w
    if what == "inp":
        dv = gate_value(f[0], y) - gate_value(f[0], x)                # the change of the BASE form's gate
        if dv == 0:
            return None
        qq = [q for q in qs if q[2] == 1 - p[2]]                      # c stands where the middle gate stands in the base
        assert qq, "no placement on another pair of input lines has c in that slot"
        for q in qq:
            for z in AB:
                w[idx[(form, q, 1, z)]] += dv / (len(qq) * len(AB)); w[idx[(form, q, 0, z)]] -= dv / (len(qq) * len(AB))
        return w
    if what == "inpa":
        dv = gate_value(f[0], y) - gate_value(f[0], x)                # the change of the BASE form's gate
        if dv == 0:
            return None
        for q in qs:
            for cv in (0, 1):
                for bv in (0, 1):
                    w[idx[(form, q, cv, (1, bv))]] += dv / (len(qs) * 4); w[idx[(form, q, cv, (0, bv))]] -= dv / (len(qs) * 4)
        return w
    raise ValueError(kind)


def parse(item, first_saved, last):
    kind, rest = item.split("@")
    dose = 1.0
    if "*" in kind:
        kind, d_ = kind.split("*"); dose = float(d_)
    toks, l0 = rest.split(":")
    labels = []
    for t in toks.split("+"):
        labels += ALIAS.get(t, [t])
    l0 = int(l0)
    assert kind in KIND and first_saved <= l0 <= last, item
    assert kind not in SOURCE or all(t in SOURCE[kind] for t in labels), f"{kind} is defined at {list(SOURCE[kind])} only: {item}"
    return kind, dose, labels, l0


def index_of(L):
    """{(form, placement, c, (a, b)): prompt}."""
    idx = {}
    for f in L.two:
        for p in L.places:
            for i in L.sel[(f, p)]:
                idx[(f, p, int(L.cv[i]), (int(L.av[i]), int(L.bv[i])))] = int(i)
    assert len(idx) == L.n
    return idx


def moves_of(L, idx, opens, which):
    """[(base prompt, target prompt, form, placement, c, x, y)]: every ordered pair of assignments in every chosen cell."""
    out = []
    for f in L.two:
        for p in L.places:
            for c in (0, 1):
                o = bool(opens[idx[(f, p, c, (0, 0))]])
                if (which == "open" and not o) or (which == "hidden" and o):
                    continue
                for x, y in itertools.permutations(AB, 2):
                    out.append((idx[(f, p, c, x)], idx[(f, p, c, y)], f, p, c, x, y))
    return out


def move_class(f, x, y):
    """`0>1` etc. by the number of operands at 1, and the change of the base form's gate."""
    return f"{sum(x)}>{sum(y)}", gate_value(f[0], y) - gate_value(f[0], x)


def cell_gaps(idx, ld, opens):
    """{(form, placement, c): gap}: the answer with the middle gate at 1 minus at 0 (means over the cell's prompts) in
    the cell where the last gate lets the middle gate through; a cell where it is hidden gets the gap of the open
    cell of the same form and placement, so that a shift there is in the same units."""
    own = {}
    for (f, p, c, z), i in idx.items():
        own.setdefault((f, p, c), {})[z] = i
    g = {}
    for k, cell in own.items():
        on = [ld[i] for z, i in cell.items() if gate_value(k[0][0], z) == 1]; off = [ld[i] for z, i in cell.items() if gate_value(k[0][0], z) == 0]
        g[k] = (float(np.mean(on) - np.mean(off)), bool(opens[cell[(0, 0)]]))
    out = {}
    for (f, p, c), (v, o) in g.items():
        out[(f, p, c)] = v if o else g[(f, p, 1 - c)][0]
        assert o or g[(f, p, 1 - c)][1], "neither cell of this form and placement is open"
    return out


def stored_moves(r, key):
    """The moves of a result file as tuples (base, target, form, placement, c, x, y)."""
    return [(m[0], m[1], tuple(m[2].split(">")), tuple(m[3]), m[4], tuple(m[5]), tuple(m[6])) for m in r[key]]


def stored_gaps(r):
    """The gaps of the cells of a result file {(form, placement, c): gap}.  A file written before the gaps were stored
    has open cells only: there the gap is worked out from the unedited answers of the prompts of its moves."""
    if "gaps" in r:
        return {(tuple(g[0].split(">")), tuple(g[1]), g[2]): g[3] for g in r["gaps"]}
    ld, cells = np.array(r["ld"]), {}
    for key in [k for k in r if k.startswith("moves_")]:
        for m in stored_moves(r, key):
            cells.setdefault((m[2], m[3], m[4]), {}).update({m[5]: m[0], m[6]: m[1]})
    return {k: float(np.mean([ld[i] for z, i in cell.items() if gate_value(k[0][0], z) == 1])
                     - np.mean([ld[i] for z, i in cell.items() if gate_value(k[0][0], z) == 0])) for k, cell in cells.items()}


def ratio_by(num, den, grp):
    """Pooled ratio sum(num) / sum(den) and a standard error from leaving one GROUP out at a time.  The groups here are
    the cells (form, placement, c): the moves of a cell share its four prompts, so they are not independent runs."""
    num, den = np.asarray(num, float), np.asarray(den, float)
    ids = sorted(set(grp))
    if len(ids) < 2 or abs(den.sum()) < 1e-12:
        return float("nan"), float("nan")
    at = {g: k for k, g in enumerate(ids)}
    k = np.array([at[g] for g in grp])
    N = np.bincount(k, weights=num, minlength=len(ids)); D = np.bincount(k, weights=den, minlength=len(ids))
    loo = (N.sum() - N) / (D.sum() - D)
    return float(N.sum() / D.sum()), float(np.sqrt((len(ids) - 1) / len(ids) * ((loo - loo.mean()) ** 2).sum()))


def mean_by(v, grp):
    """Mean of v and a standard error from the means of the groups (cells), each weighted by its number of moves."""
    v = np.asarray(v, float)
    return ratio_by(v, np.ones(len(v)), grp)


def summarise(moves, ld, new, opens, gaps):
    """Per form and class of move: the pooled share of the way from the base's to the target's answer where the gate
    changes (open cells); the mean shift in units of the gap (cell_gaps) for every class; and, over the moves that
    change the gate, the mean shift towards the target's value of the gate in those units (`toward`: about 1 in an open
    cell for a whole-state write that works, 0 in a hidden cell if the answer is left alone).  Standard errors leave
    one cell (form, placement, c) out at a time."""
    out = {}
    code = lambda keys: np.array([{k: i for i, k in enumerate(dict.fromkeys(keys))}[k] for k in keys])
    cell = code([(tuple(m[2]), tuple(m[3]), m[4]) for m in moves])
    # every kind but `own` writes the same vector in the cells of a form whose middle gate reads the same pair of input
    # lines (the mean is over the same other placements), so that pair is a second, coarser unit: three per form
    lines = code([(tuple(m[2]), tuple(sorted(m[3][:2]))) for m in moves])
    B = np.array([m[0] for m in moves]); S = np.array([m[1] for m in moves])
    cls = [move_class(m[2], m[5], m[6]) for m in moves]
    forms = sorted({f"{m[2][0]}>{m[2][1]}" for m in moves})
    fm = np.array([f"{m[2][0]}>{m[2][1]}" for m in moves])
    gap = np.array([gaps[(m[2], m[3], m[4])] for m in moves])
    dvs = np.array([c[1] for c in cls], dtype=float)
    ok = np.isfinite(new)
    for grp, sel in [("all", np.ones(len(moves), bool))] + [(f, fm == f) for f in forms]:
        e = {}
        for name in sorted({c[0] for c in cls}) if grp != "all" else ():      # a class has one change of the gate within a form only
            for dv in (-1, 0, 1):
                m_ = sel & ok & np.array([c == (name, dv) for c in cls])
                if not m_.any():
                    continue
                d = dict(n=int(m_.sum()), dv=dv, shift_in_gaps=float(np.mean((new - ld[B])[m_] / gap[m_])),
                         target_in_gaps=float(np.mean((ld[S] - ld[B])[m_] / gap[m_])))
                if dv != 0 and opens[B[m_]].all():
                    sg = np.sign(ld[S] - ld[B])
                    d["way"], d["se"] = ratio_by(((new - ld[B]) * sg)[m_], ((ld[S] - ld[B]) * sg)[m_], cell[m_])
                e[name] = d
        # every move that changes the gate, and every move that does not
        for nm, want in (("gate changes", lambda dv: dv != 0), ("gate stays", lambda dv: dv == 0)):
            m_ = sel & ok & np.array([want(c[1]) for c in cls])
            if not m_.any():
                continue
            d = dict(n=int(m_.sum()), mean_abs_shift_in_gaps=float(np.mean(np.abs(new - ld[B])[m_] / np.abs(gap[m_]))))
            if nm == "gate changes":
                t_ = ((new - ld[B]) * dvs / gap)[m_]
                d["toward"], d["toward_se"] = mean_by(t_, cell[m_])
                d["sign_changed"] = float(np.mean((new[m_] > 0) != (ld[B][m_] > 0)))
            if nm == "gate changes" and opens[B[m_]].all():
                sg = np.sign(ld[S] - ld[B])
                d["way"], d["se"] = ratio_by(((new - ld[B]) * sg)[m_], ((ld[S] - ld[B]) * sg)[m_], cell[m_])
                d["se_lines"] = ratio_by(((new - ld[B]) * sg)[m_], ((ld[S] - ld[B]) * sg)[m_], lines[m_])[1]
                rt = (ld[B] > 0) != (ld[S] > 0)
                d["follows"] = float(np.mean((new[m_ & rt] > 0) == (ld[S][m_ & rt] > 0))) if (m_ & rt).any() else float("nan")
                d["n_follow"] = int((m_ & rt).sum())
            e[nm] = d
        out[grp] = e
    return out


def selftest(d=96, seed=0):
    """Made-up states with a planted structure: the written vectors must be what the structure says."""
    from types import SimpleNamespace
    rng = np.random.default_rng(seed)
    unit = lambda: (lambda v: v / np.linalg.norm(v))(rng.standard_normal(d))
    places = [(a_, b_, s) for a_, b_ in itertools.permutations(range(3), 2) for s in (0, 1)]
    two = (("AND", "OR"), ("OR", "AND"))
    other = {p: [q for q in places if {q[0], q[1]} != {p[0], p[1]}] for p in places}
    ok = True

    def check(name, cond, text=""):
        nonlocal ok
        ok &= bool(cond)
        print(("PASS  " if cond else "FAIL  ") + name + (": " + text if text else ""))

    def build(make):
        H, idx = [], {}
        for f in two:
            for p in places:
                for c in (0, 1):
                    for z in AB:
                        idx[(f, p, c, z)] = len(H); H.append(make(f, p, c, z))
        return np.array(H), idx

    ctx = {(f, p, c): rng.standard_normal(d) for f in two for p in places for c in (0, 1)}
    # 1. a count code shared by the two gate words, plus a code of each operand that differs by placement
    E = [unit() * 3, unit() * 3, unit() * 3]
    opc = {(p, k): unit() for p in places for k in (0, 1)}
    H, idx = build(lambda f, p, c, z: ctx[(f, p, c)] + E[sum(z)] + z[0] * opc[(p, 0)] + z[1] * opc[(p, 1)])
    f, p, c = two[0], places[0], 0
    v = lambda kind, x, y: (lambda w: None if w is None else w @ H)(weights(kind, len(H), idx, two, other, f, p, c, x, y))
    tr = E[2] - E[1]
    check("count code: the other form's class difference is the same vector",
          np.linalg.norm(v("xcnt", (0, 1), (1, 1)) - tr) < 0.75 and np.linalg.norm(v("cnt", (0, 1), (1, 1)) - tr) < 0.75
          and np.allclose(v("cnt", (0, 1), (1, 1)), v("xcnt", (0, 1), (1, 1)), atol=0.75),
          f"distance from the planted difference: same form {np.linalg.norm(v('cnt', (0, 1), (1, 1)) - tr):.2f}, other form {np.linalg.norm(v('xcnt', (0, 1), (1, 1)) - tr):.2f} (its length {np.linalg.norm(tr):.2f})")
    check("own is the target's state minus the base's", np.allclose(v("own", (0, 1), (1, 1)), H[idx[(f, p, c, (1, 1))]] - H[idx[(f, p, c, (0, 1))]]))
    check("nothing is written where a kind has nothing to say", v("val", (0, 0), (0, 1)) is None and v("cnt", (0, 1), (1, 0)) is None and not v("none", (0, 0), (1, 1)).any())
    # 2. the gate's value on one vector per gate word, nothing else that repeats
    gA, gO = unit() * 4, unit() * 4
    H, idx = build(lambda f, p, c, z: ctx[(f, p, c)] + gate_value(f[0], z) * (gA if f[0] == "AND" else gO))
    check("value code: val is the planted vector, signed by the change", np.allclose(v("val", (0, 1), (1, 1)), gA) and np.allclose(v("val", (1, 1), (0, 0)), -gA))
    check("value code: the other form's value vector is the other word's", np.allclose(v("xval", (0, 1), (1, 1)), gO))
    check("value code: the other form's difference between one and both at 1 is zero (an OR is 1 in both)", np.allclose(v("xcell", (0, 1), (1, 1)), 0) and np.allclose(v("xcnt", (0, 1), (1, 1)), 0))
    check("value code: the same form's difference is the value vector", np.allclose(v("cell", (0, 1), (1, 1)), gA) and np.allclose(v("cellc", (0, 1), (1, 1)), gA))
    check("value code: the difference in differences is the word's own vector", np.allclose(v("dd", (0, 1), (1, 1)), gA) and np.allclose(v("dd", (1, 1), (0, 0)), -gA)
          and np.allclose(v("xdd", (0, 1), (1, 1)), gO) and v("dd", (0, 0), (0, 1)) is None)
    # 2b. the value on top of a count code shared by the gate words and of the operands' codes: the plain value
    #     vector holds the count code too, the difference in differences does not
    H, idx = build(lambda f, p, c, z: ctx[(f, p, c)] + E[sum(z)] + z[0] * opc[(p, 0)] + z[1] * opc[(p, 1)] + gate_value(f[0], z) * (gA if f[0] == "AND" else gO))
    check("value on top of a count code: dd is the word's vector, val is not",
          np.allclose(v("dd", (0, 1), (1, 1)), gA) and np.allclose(v("xdd", (1, 1), (0, 1)), -gO) and np.linalg.norm(v("val", (0, 1), (1, 1)) - gA) > 1.0,
          f"distance from the planted vector: dd {np.linalg.norm(v('dd', (0, 1), (1, 1)) - gA):.2f}, val {np.linalg.norm(v('val', (0, 1), (1, 1)) - gA):.2f}")
    f = two[1]
    check("the same for a base with an OR", np.allclose(v("dd", (0, 0), (1, 0)), gO) and np.allclose(v("dd", (1, 1), (0, 0)), -gO) and np.allclose(v("xdd", (0, 0), (1, 0)), gA)
          and v("dd", (0, 1), (1, 1)) is None)
    f = two[0]
    # 3. every weight vector adds to zero and uses no prompt of the base's own pair of input lines (but for own)
    for kind in KIND:
        w = weights(kind, len(H), idx, two, other, f, p, c, (0, 0), (1, 1))
        if w is None or kind in ("own", "none", "inp", "inpa"):
            continue
        used = {k for k, i in idx.items() if w[i] != 0}
        check(f"weights of {kind}", abs(w.sum()) < 1e-12 and all({k[1][0], k[1][1]} != {p[0], p[1]} for k in used)
              and (KIND[kind][0] == "dd" or all((k[0] == f) == (not KIND[kind][1]) for k in used)) and all((k[2] == c) == (not KIND[kind][2]) for k in used)
              and (KIND[kind][0] != "dd" or {k[0] for k in used} == set(two)))
    wa, wb = weights("xddc", len(H), idx, two, other, f, p, c, (0, 1), (1, 1)), weights("xdd", len(H), idx, two, other, f, p, 1 - c, (0, 1), (1, 1))
    check("xddc is the other word's vector at the other value of c", wa is not None and np.array_equal(wa, wb) and np.abs(wa).sum() > 0)
    # 3b. the given input's code: states of the token naming c that hold c's value on one vector per slot of the last line
    cA = {0: unit() * 5, 1: unit() * 5}
    Hc, idx = build(lambda f_, p_, c_, z_: ctx[(f_, p_, c_)] + c_ * cA[1 - p_[2]])
    for p_ in (places[0], places[1]):
        w = weights("inp", len(Hc), idx, two, other, f, p_, 0, (0, 1), (1, 1))
        used = {k for k, i in idx.items() if w[i] != 0}
        ctxd = np.mean([ctx[(f, q, 1)] - ctx[(f, q, 0)] for q in other[p_] if q[2] == 1 - p_[2]], axis=0)
        check(f"weights of inp, middle gate in slot {p_[2]}", abs(w.sum()) < 1e-12 and all({k[1][0], k[1][1]} != {p_[0], p_[1]} and k[1][2] == 1 - p_[2] and k[0] == f for k in used)
              and len(used) == 4 * 2 * 4 and np.allclose(w @ Hc, cA[p_[2]] + ctxd) and np.allclose(weights("inp", len(Hc), idx, two, other, f, p_, 0, (1, 1), (0, 1)) @ Hc, -(cA[p_[2]] + ctxd))
              and weights("inp", len(Hc), idx, two, other, f, p_, 0, (0, 0), (0, 1)) is None,
              f"{len(used)} prompts; the vector is c's planted code for the slot the middle gate has in the base")
    aV = unit() * 5
    Ha, idx = build(lambda f_, p_, c_, z_: ctx[(f_, p_, c_)] + z_[0] * aV + z_[1] * opc[(p_, 1)])
    w = weights("inpa", len(Ha), idx, two, other, f, p, 0, (0, 1), (1, 1))
    used = {k for k, i in idx.items() if w[i] != 0}
    check("weights of inpa", abs(w.sum()) < 1e-12 and all({k[1][0], k[1][1]} != {p[0], p[1]} and k[0] == f for k in used) and len(used) == 8 * 8
          and np.allclose(w @ Ha, aV) and weights("inpa", len(Ha), idx, two, other, f, p, 0, (0, 0), (0, 1)) is None
          and np.allclose(weights("inpa", len(Ha), idx, two, other, f, p, 1, (1, 1), (1, 0)) @ Ha, -aV),
          f"{len(used)} prompts; the vector is a's planted code, with b's and the cell's codes cancelled")
    check("inp is written at the token naming the middle gate only", SOURCE["inp"] == dict(use="cuse") and parse("inp@use:26", 22, 46)[2] == ["use"]
          and SOURCE["inpa"] == dict(use="m_a") and parse("inpa*0.5@use:26", 22, 46)[:2] == ("inpa", 0.5))
    try:
        parse("inp@three:26", 22, 46); bad = False
    except AssertionError:
        bad = True
    check("inp at another token is refused", bad)
    # 4. the summary: a planted edit that goes all the way gives way 1 and the classes are named by the counts
    L = SimpleNamespace(two=two, places=places, n=len(H))
    opens = np.array([(f_[1] == "OR" and c_ == 0) or (f_[1] == "AND" and c_ == 1) for (f_, p_, c_, z_) in idx])
    L.sel = {(f_, p_): np.array([idx[(f_, p_, c_, z_)] for c_ in (0, 1) for z_ in AB]) for f_ in two for p_ in places}
    inv = {i: k for k, i in idx.items()}
    L.cv = np.array([inv[i][2] for i in range(len(H))]); L.av = np.array([inv[i][3][0] for i in range(len(H))]); L.bv = np.array([inv[i][3][1] for i in range(len(H))])
    assert index_of(L) == idx
    mv = moves_of(L, idx, opens, "open")
    ld = np.array([4.0 * gate_value(inv[i][0][0], inv[i][3]) - 2.0 + 0.3 * sum(inv[i][3]) for i in range(len(H))])
    new = np.array([ld[m[1]] for m in mv])
    gaps = cell_gaps(idx, ld, opens)
    s = summarise(mv, ld, new, opens, gaps)
    check("moves and summary", len(mv) == 24 * 12 and abs(s["all"]["gate changes"]["way"] - 1) < 1e-9 and s["AND>OR"]["1>2"]["dv"] == 1
          and s["OR>AND"]["1>2"]["dv"] == 0 and abs(s["OR>AND"]["1>2"]["shift_in_gaps"] - 0.3 / 4.4) < 0.02 and s["all"]["gate changes"]["n"] == 144,
          f"{len(mv)} moves, way {s['all']['gate changes']['way']:.3f}")
    # hidden cells: the planted answer does not depend on the gate there, and a shift is in the open cell's units
    ldh = np.array([(4.0 * gate_value(inv[i][0][0], inv[i][3]) - 2.0 if opens[i] else 1.0) for i in range(len(H))])
    gh = cell_gaps(idx, ldh, opens)
    mh = moves_of(L, idx, opens, "hidden")
    newh = np.array([ldh[m[0]] + 2.0 * (gate_value(m[2][0], m[6]) - gate_value(m[2][0], m[5])) for m in mh])   # a shift of half a gap towards the target
    sh = summarise(mh, ldh, newh, opens, gh)
    check("hidden cells are scored in the open cell's units", all(abs(v - 4.0) < 1e-9 for v in gh.values()) and abs(sh["all"]["gate changes"]["toward"] - 0.5) < 1e-9
          and "way" not in sh["all"]["gate changes"], f"gap {list(gh.values())[0]:.1f} in every cell, a planted shift of half a gap is read as {sh['all']['gate changes']['toward']:.2f}")
    # 5. the standard error leaves one cell out: with one move per cell it is the plain leave-one-out error, and
    #    repeating every move within its cell leaves it unchanged (a leave-one-move-out error would shrink)
    from lm_depth2_swap import ratio
    num, den = rng.standard_normal(40) + 1.0, rng.standard_normal(40) * 0.2 + 2.0
    r1, e1 = ratio(num, den); r2, e2 = ratio_by(num, den, list(range(40)))
    r3, e3 = ratio_by(np.repeat(num, 6), np.repeat(den, 6), list(np.repeat(np.arange(40), 6))); _r, e4 = ratio(np.repeat(num, 6), np.repeat(den, 6))
    check("error by cells", abs(r1 - r2) < 1e-12 and abs(e1 - e2) < 1e-12 and abs(r3 - r1) < 1e-12 and abs(e3 - e1) < 1e-12 and e4 < 0.5 * e1,
          f"one move per cell {e2:.4f} (leave one move out {e1:.4f}); six copies per cell {e3:.4f} (leave one move out {e4:.4f})")
    m1, s1 = mean_by(num, list(range(40)))
    # the coarser unit: a planted edit whose strength differs between the pairs of input lines; the error by those
    # pairs is the leave-one-out error over the six (form, pair of lines) sums, worked out here from the moves
    lp = [(m[2], tuple(sorted(m[3][:2]))) for m in mv]
    strength = {k: 0.3 + 0.1 * j for j, k in enumerate(dict.fromkeys(lp))}
    newl = np.array([ld[m[0]] + strength[k] * (ld[m[1]] - ld[m[0]]) for m, k in zip(mv, lp)])
    sl = summarise(mv, ld, newl, opens, gaps)["all"]["gate changes"]
    chg = np.array([gate_value(m[2][0], m[5]) != gate_value(m[2][0], m[6]) for m in mv])
    sgn = np.sign(np.array([ld[m[1]] - ld[m[0]] for m in mv]))
    N = {k: 0.0 for k in strength}; D = {k: 0.0 for k in strength}
    for m, k, c_, g_, x_ in zip(mv, lp, chg, sgn, newl):
        if c_:
            N[k] += (x_ - ld[m[0]]) * g_; D[k] += (ld[m[1]] - ld[m[0]]) * g_
    loo = np.array([(sum(N.values()) - N[k]) / (sum(D.values()) - D[k]) for k in strength])
    want = float(np.sqrt((len(loo) - 1) / len(loo) * ((loo - loo.mean()) ** 2).sum()))
    check("error by pairs of input lines", len(strength) == 6 and abs(sl["se_lines"] - want) < 1e-12 and sl["se_lines"] > 2 * sl["se"],
          f"way {sl['way']:.3f}, by cells {sl['se']:.4f}, by pairs of input lines {sl['se_lines']:.4f} (worked out from the moves: {want:.4f})")
    check("mean by cells", abs(m1 - num.mean()) < 1e-12 and abs(s1 - num.std(ddof=1) / np.sqrt(40)) < 1e-9, f"{s1:.4f} against {num.std(ddof=1) / np.sqrt(40):.4f}")
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=""); ap.add_argument("--acts", default=""); ap.add_argument("--tokens_acts", default="")
    ap.add_argument("--conds", default=""); ap.add_argument("--cells", default="open", choices=("open", "hidden", "all"))
    ap.add_argument("--moves", default="all", choices=("all", "pairs"),
                    help="all: every ordered pair of assignments in a cell; pairs: the pairs of lm_depth2_swap.py, both directions (the gate changes in each)")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7); ap.add_argument("--naming", default="seq")
    ap.add_argument("--forms", default="AND>OR,OR>AND"); ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", default=""); ap.add_argument("--selftest", type=int, default=0)
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    import torch
    from prompts import make_prefix, circuit_block
    from lm import LM
    from lm_tools import default_shots, circuit_positions
    from lm_depth2_forms import all_circuits
    from lm_depth2_classes import layout, lets_through
    from lm_depth2_tokens import LABELS, tokens_of
    t0 = time.time()
    z = np.load(a.acts, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]], "the saved states are not those of these prompts"
    ld = z["ld"].astype(np.float64)
    L = layout(z)
    idx = index_of(L)
    opens = np.array([lets_through(m["g2"], int(L.cv[i])) for i, m in enumerate(meta)])
    tinfo = json.load(open(os.path.join(a.tokens_acts, "info.json")))
    assert tinfo["done"] == len(cs) and tinfo["labels"] == list(LABELS)
    TM = np.load(os.path.join(a.tokens_acts, "tokens.f16"), mmap_mode="r")
    tl = tinfo["layers"]; NL = z["X_mid_nl"].shape[1]
    gaps = cell_gaps(idx, ld, opens)
    moves = moves_of(L, idx, opens, a.cells)
    if a.moves == "pairs":
        from lm_depth2_swap import make_pairs
        want = {(b, s) for (x, y, _k) in make_pairs(L, meta) for (b, s) in ((x, y), (y, x))}
        moves = [m for m in moves if (m[0], m[1]) in want]
    if a.limit:
        moves = moves[:a.limit]
    a.threads = a.threads or 4                                   # the wrapper's default for a quantized file, written down so that the result file records it
    lm = LM(a.model, threads=a.threads)
    assert lm.n_layers == NL
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
    pos_all = circuit_positions(lm, cs)
    where = [dict(zip(LABELS, tokens_of(pos_all[i], meta[i]))) for i in range(len(cs))]
    last = min(NL - 2, tl[-1])
    res = json.load(open(a.out)) if os.path.exists(a.out) else dict(conds={}, ld_edit={})
    key = f"moves_{a.cells}" + ("" if a.moves == "all" else "_pairs")
    res.update(args=vars(a), ld=ld.tolist(), opens=opens.tolist(), n_layers=NL,
               gaps=[[f"{f[0]}>{f[1]}", list(p), int(c), float(v)] for (f, p, c), v in gaps.items()])
    res[key] = [[int(m[0]), int(m[1]), f"{m[2][0]}>{m[2][1]}", list(m[3]), int(m[4]), list(m[5]), list(m[6])] for m in moves]
    print(f"{len(moves)} moves in {a.cells} cells ({time.time() - t0:.0f}s)", flush=True)
    for item in [c for c in a.conds.split(",") if c]:
        kind, dose, labels, l0 = parse(item, tl[0], last)
        t1 = time.time()
        new = np.full(len(moves), np.nan)
        seen = {}                                                 # kind none: one run per base prompt
        for n_, (b, s, f, p, c, x, y) in enumerate(moves):
            w = weights(kind, L.n, idx, L.two, L.other, f, p, c, x, y)
            if w is None:
                continue
            if kind == "none" and b in seen:
                new[n_] = seen[b]
                continue
            nz = np.nonzero(w)[0]
            edits = []
            for lab in labels:
                k_ = LABELS.index(lab)
                k_src = LABELS.index(SOURCE.get(kind, {}).get(lab, lab))     # the token whose saved states the vector is made of
                for l in range(l0, last + 1):
                    hb = TM[b, l - tl[0], k_].astype(np.float32)
                    if len(nz):
                        hb = hb + dose * (w[nz] @ TM[nz, l - tl[0], k_src].astype(np.float64)).astype(np.float32)
                    edits.append((l, where[b][lab], "set", torch.from_numpy(hb)))
            new[n_] = float(lm.run([texts[b]], edits=[edits])["ld"][0])
            seen[b] = new[n_]
        name = item + ("" if a.cells == "open" else f" [{a.cells}]") + ("" if a.moves == "all" else " [pairs]")
        summ = summarise(moves, ld, new, opens, gaps)
        res["conds"][name] = dict(kind=kind, dose=dose, labels=labels, first=l0, last=last, cells=a.cells, moves=key, summary=summ, seconds=time.time() - t1)
        if kind == "none":
            # the tokens set to their own stored states (16 bits): what the stored precision alone does to the answer
            d_ = np.abs(new - ld[[m[0] for m in moves]])
            res["conds"][name]["own_states"] = dict(max=float(d_.max()), mean=float(d_.mean()), n_prompts=len(seen))
            print(f"{name}: tokens set to their own stored states, {len(seen)} prompts: the logit difference moves by {d_.mean():.3f} on average, {d_.max():.3f} at most", flush=True)
            assert d_.max() < 1.0, "the stored states do not reproduce the answers"
        res["ld_edit"][name] = [None if not np.isfinite(v) else float(v) for v in new]
        json.dump(res, open(a.out, "w"))
        for grp in summ:
            e = summ[grp]
            line = f"{name:28s} {grp:7s}"
            if "gate changes" in e and "way" in e["gate changes"]:
                g = e["gate changes"]
                line += f" gate changes: way {g['way']:+.3f}±{g['se']:.3f} (n={g['n']}), follows {g['follows']:.2f} of {g['n_follow']};"
            elif "gate changes" in e:
                g = e["gate changes"]
                line += f" gate changes: shift towards the target's value {g['toward']:+.3f}±{g['toward_se']:.3f} gaps (n={g['n']}), sign changed {g['sign_changed']:.2f};"
            if "gate stays" in e:
                line += f" gate stays: mean |shift| {e['gate stays']['mean_abs_shift_in_gaps']:.3f} gaps (n={e['gate stays']['n']});"
            line += "  " + "  ".join(f"{k} {v['shift_in_gaps']:+.2f} (target {v['target_in_gaps']:+.2f})" for k, v in e.items() if "shift_in_gaps" in v)
            print(line, flush=True)
        print(f"   ({time.time() - t1:.0f}s)", flush=True)
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
