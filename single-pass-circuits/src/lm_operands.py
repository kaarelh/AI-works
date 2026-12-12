"""Are the operands of the last gate variables at the answer tokens of a pretrained LM?

Depth-1 circuits: a few inputs and one gate, out = G(x, y), G in {AND, OR, XOR}; the other inputs are unused.
With --prompt asym the gates GT (x and not y) and LT (not x and y) are available as well: for them a count of
the operands that are 1 cannot give the answer, so the model has to tell the first operand from the second.

For each variable (x = first operand, y = second operand, u = an unused input) a direction is computed at every
layer and answer token as a difference of class means that cannot contain the answer: inside a cell with the
gate type and the other operand fixed, and for AND, OR, GT and LT only in the cell where the other operand
absorbs the variable (so the answer is constant); for XOR the two cells are averaged, which cancels the answer
because the answer moves in opposite directions in them.  Directions for a test prompt leave that prompt out.

Edits at the answer tokens push the variable to its other value:
    held    at every layer >= L0, the coordinate along that layer's direction is set to the prompt's own
            coordinate moved by the gap between the class means
    add     at one layer, the class-mean difference is added (times a scale)
and the model's answer is compared with the circuit's counterfactual.  The XOR prompts are the decisive ones:
there the answer must flip whatever the other operand is, upwards for one value of the other operand and
downwards for the other.  A direction that merely pushes the answer logit one way cannot do that; it would flip
at most the half of the prompts in which it happens to push towards the other answer.  Controls: the direction
of an unused input (the answer must never change), a random direction with the same step, the direction
of the answer itself (which, pushed towards the other answer, shows how large a step a plain logit push needs),
and the held edit with a step of zero, which must change nothing.

x and y are roles: over the prompts, each of the four input lines is the first operand equally often.  A class
mean over a role therefore averages over the lines, and cannot tell one direction shared by all variables from
one direction per named variable (referee B, F2).  Two things address that:
    line_geometry   the effect of each input line's value, taken separately for every gate line, and the inner
                    products between effects of the same line and of different lines in different gate lines
    xline, xother   edit directions for the first operand taken only from prompts in which the same line is an
                    operand in another gate line (xline), or only from the two lines the test prompt does not
                    use, as operands of other gate lines (xother).  If every variable had its own direction,
                    xother would move variables the test prompt does not read.

A logit difference of exactly zero (16-bit logits sit on a grid) counts as half a correct answer and half a
flip; test prompts are the ones answered correctly with a nonzero logit difference.
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix, circuit_block, INSTRUCTIONS_ASYM
from lm import LM
from lm_tools import default_shots, run_circuits

# CELLS[gate][variable]: the values of the OTHER operand used for the variable's direction (the cells in which
# the answer does not depend on the variable; for XOR there is none, and both cells are averaged).
CELLS = {"XOR": dict(x=(0, 1), y=(0, 1)), "AND": dict(x=(0,), y=(0,)), "OR": dict(x=(1,), y=(1,)),
         "GT": dict(x=(1,), y=(0,)), "LT": dict(x=(0,), y=(1,))}
ALL_GATES = ("AND", "OR", "XOR", "GT", "LT")
XLIKE = ("rand", "xo", "cell", "xline", "xother", "zero")   # directions that act on the first operand


def roles(c):
    last = len(c) - 1
    x_, y_ = c.args[last]
    unused = [j for j in range(last) if j not in (x_, y_)]
    v = c.evaluate()
    g = c.kinds[last]
    r = dict(line=dict(x=x_, y=y_, u=unused[0]), g=g, val=dict(x=v[x_], y=v[y_], u=v[unused[0]], out=v[last]),
             unused=[v[j] for j in unused])
    # does the answer change when the variable is set to its other value?  (from the circuit itself)
    r["flips"] = {k: c.evaluate(do={r["line"][k]: 1 - r["val"][k]})[-1] != v[last] for k in ("x", "y", "u")}
    r["flips"]["out"] = True
    assert not r["flips"]["u"]
    for k, other in (("x", "y"), ("y", "x")):  # the cells used for directions are the ones where the answer is fixed
        assert g == "XOR" or r["flips"][k] == (r["val"][other] not in CELLS[g][k]), (c.text(), k)
    return r


def direction(XA, rs, var, leave, only_g=None, cell=None):
    """Class-mean difference [L, K, d] (value 1 minus value 0) of `var`, without prompt `leave`, and the midpoint.
    only_g: use prompts of one gate type only.  cell: use only the cell with this value of the other operand
    (then the difference is between two cells of the truth table and contains the answer when the answer differs)."""
    n = len(rs)
    diffs, mids = [], []
    for g in ([only_g] if only_g else sorted({r["g"] for r in rs})):
        if cell is not None:
            other = "y" if var == "x" else "x"
            cells = [[i for i in range(n) if i != leave and rs[i]["g"] == g and rs[i]["val"][other] == cell]]
        elif var in ("x", "y"):
            other = "y" if var == "x" else "x"
            cells = [[i for i in range(n) if i != leave and rs[i]["g"] == g and rs[i]["val"][other] == ov] for ov in CELLS[g][var]]
        else:  # the unused input, or the answer: all prompts of the gate type
            cells = [[i for i in range(n) if i != leave and rs[i]["g"] == g]]
        ds, ms = [], []
        for sel in cells:
            y = np.array([rs[i]["val"][var] for i in sel])
            if min((y == 1).sum(), (y == 0).sum()) < 3:
                continue
            sel = np.array(sel)
            m1, m0 = XA[sel[y == 1]].mean(0), XA[sel[y == 0]].mean(0)
            ds.append(m1 - m0); ms.append((m1 + m0) / 2)
        if len(ds) == len(cells):
            diffs.append(np.mean(ds, 0)); mids.append(np.mean(ms, 0))
    return np.mean(diffs, 0), np.mean(mids, 0)


def count_check(XA, rs, layers, seed=0):
    """Is the direction of an operand at the last prompt token a count of the inputs that are 1?

    Per gate type and layer: the direction of the first operand (class means in the cells where it cannot change
    the answer, see CELLS) is taken from one half of the prompts, and on the other half the projection onto it is
    regressed on the values of the two operands and of the unused inputs (then the halves are swapped and the
    results averaged).  Returned per gate and layer: the regression coefficients (activation units per input),
    the share of variance explained in sample (r2) and on prompts the regression was not fitted to (r2_out, two
    folds inside the second half), and the mean projection of each truth-table cell (x, y) relative to the cell
    (0, 0), in units of the first operand's coefficient."""
    out = {}
    rng = np.random.default_rng(seed)
    for g in sorted({r["g"] for r in rs}):
        idx = np.array([i for i in range(len(rs)) if rs[i]["g"] == g])
        idx = idx[rng.permutation(len(idx))]
        halves = [idx[: len(idx) // 2], idx[len(idx) // 2:]]
        nu = len(rs[idx[0]]["unused"])
        feats = lambda sel: np.array([[1, rs[i]["val"]["x"], rs[i]["val"]["y"]] + list(rs[i]["unused"]) for i in sel], dtype=float)
        for l in layers:
            coefs, r2s, r2o, cells = [], [], [], []
            for A, B in (halves, halves[::-1]):
                ds = []
                for ov in CELLS[g]["x"]:
                    a1 = [i for i in A if rs[i]["val"]["y"] == ov and rs[i]["val"]["x"] == 1]
                    a0 = [i for i in A if rs[i]["val"]["y"] == ov and rs[i]["val"]["x"] == 0]
                    ds.append(XA[a1, l, -1].mean(0) - XA[a0, l, -1].mean(0))
                d = np.mean(ds, 0)
                u = d / np.linalg.norm(d)
                proj = XA[B, l, -1] @ u
                F = feats(B)
                b, *_ = np.linalg.lstsq(F, proj, rcond=None)
                r2s.append(1 - ((proj - F @ b) ** 2).sum() / ((proj - proj.mean()) ** 2).sum())
                h = len(B) // 2
                res_out = []
                for fit, held in ((slice(0, h), slice(h, None)), (slice(h, None), slice(0, h))):
                    b2, *_ = np.linalg.lstsq(F[fit], proj[fit], rcond=None)
                    res_out.append(((proj[held] - F[held] @ b2) ** 2).sum())
                r2o.append(1 - sum(res_out) / ((proj - proj.mean()) ** 2).sum())
                coefs.append(b[1:])
                cm = {}
                for (cx, cy) in ((0, 0), (0, 1), (1, 0), (1, 1)):
                    sel = [k for k, i in enumerate(B) if rs[i]["val"]["x"] == cx and rs[i]["val"]["y"] == cy]
                    cm[(cx, cy)] = proj[sel].mean() if sel else np.nan
                cells.append([(cm[k] - cm[(0, 0)]) / b[1] for k in ((0, 1), (1, 0), (1, 1))])
            c = np.mean(coefs, 0)
            out[f"{g}|{l}"] = dict(coef=dict(x=float(c[0]), y=float(c[1]), unused=[float(v) for v in c[2:2 + nu]]),
                                   r2=float(np.mean(r2s)), r2_out=float(np.mean(r2o)), cells=dict(zip(("01", "10", "11"), [float(v) for v in np.nanmean(cells, 0)])),
                                   n=int(len(idx)))
    return out


# Effects of one operand that cannot contain the answer, as combinations of the three cell differences
# v01 = m(0,1) - m(0,0), v10 = m(1,0) - m(0,0), v11 = m(1,1) - m(0,0): the operand is changed in the cell where
# the other operand makes it irrelevant (see CELLS); for XOR the two cells are averaged.
FREE = {"AND": dict(x=(0, 1, 0), y=(1, 0, 0)), "OR": dict(x=(-1, 0, 1), y=(0, -1, 1)),
        "GT": dict(x=(-1, 0, 1), y=(1, 0, 0)), "LT": dict(x=(0, 1, 0), y=(0, -1, 1)),
        "XOR": dict(x=(-.5, .5, .5), y=(.5, -.5, .5))}


def _gram(S, Q, N, POP=None):
    """Inner products of the cell differences (rows and columns: 01, 10, 11), from the sums S[k], the sums of
    squared norms Q[k] and the counts N[k] of the four cells k = 00, 01, 10, 11.
    Products of the means of two different cells need no correction.  The squared length of one cell's mean
    carries the sampling noise of that mean, which is removed: for n prompts drawn without replacement from
    the POP[k] prompts the cell has, the noise term is (1 - n / POP[k]) s^2 / n, with s^2 the sample variance
    summed over dimensions.  When every prompt of the cell is present (n = POP[k]) nothing is subtracted, and
    the result is the plain Gram matrix of the exact cell means.  POP = None takes the cells as infinite."""
    M = S / N[:, None]
    P = M @ M.T
    for k in range(4):
        s2 = (Q[k] - S[k] @ S[k] / N[k]) / (N[k] - 1)
        f = 0.0 if POP is None else min(1.0, N[k] / POP[k])
        P[k, k] -= (1 - f) * s2 / N[k]
    return np.array([[P[a, b] - P[a, 0] - P[0, b] + P[0, 0] for b in (1, 2, 3)] for a in (1, 2, 3)])


def _geom_stats(G, g):
    fx, fy = np.array(FREE[g]["x"], float), np.array(FREE[g]["y"], float)
    q = lambda u, w: float(u @ G @ w)
    e01, e10, e11 = np.eye(3)
    out = dict(len2_x=q(fx, fx), len2_y=q(fy, fy), dot_xy=q(fx, fy))
    out["cos_free"] = out["dot_xy"] / np.sqrt(out["len2_x"] * out["len2_y"]) if min(out["len2_x"], out["len2_y"]) > 0 else float("nan")
    d_swap, d_both = q(e01 - e10, e01 - e10), q(e11, e11)   # (0,1) against (1,0); (0,0) against (1,1)
    out["d2_swap"], out["d2_both"] = d_swap, d_both
    out["swap_share"] = d_swap / (d_swap + d_both) if d_swap + d_both > 0 else float("nan")
    return out


def cell_geometry(XA, rs, layers, pop=None):
    """Where the four truth-table cells sit at the last prompt token, without choosing a direction first.

    Per gate type and layer, with m(x, y) the mean activation of the prompts in a cell: the inner products of
    m(0,1) - m(0,0), m(1,0) - m(0,0), m(1,1) - m(0,0) with one another (see _gram), and from them
      cos_free    cosine between the effect of the first operand and the effect of the second, each taken where
                  the other operand makes it irrelevant to the answer (so neither contains the answer):
                  +1 if both operands move the activation the same way (a count), 0 if they are held on
                  separate axes, -1 if they move it in opposite ways (a difference);
      swap_share  d2((0,1), (1,0)) / (d2((0,1), (1,0)) + d2((0,0), (1,1))): 0 if swapping the operands'
                  values leaves the activation where it was, 1/2 for two separate axes of equal length, 1 if
                  the activation only holds the difference of the operands.  This one contains the answer
                  whenever the answer differs between the cells compared.
    pop is the number of distinct prompts a cell has.  If a run holds all of them the cell means are exact and
    there is no sampling error; otherwise the squared lengths are corrected for the noise of the cell means
    and the standard errors come from the delete-one jackknife within cells, both with the finite-population
    factor 1 - n / pop."""
    out = {}
    cells = ((0, 0), (0, 1), (1, 0), (1, 1))
    for g in sorted({r["g"] for r in rs}):
        idx = [np.array([i for i in range(len(rs)) if rs[i]["g"] == g and (rs[i]["val"]["x"], rs[i]["val"]["y"]) == c]) for c in cells]
        if min(len(v) for v in idx) < 4:
            continue
        for l in layers:
            X = [XA[v, l, -1].astype(np.float64) for v in idx]
            S = np.stack([x.sum(0) for x in X]); Q = np.array([(x ** 2).sum() for x in X]); N = np.array([len(x) for x in X], float)
            POP = None if pop is None else np.full(4, float(pop))
            G = _gram(S, Q, N, POP)
            st = _geom_stats(G, g)
            var = {k: 0.0 for k in ("cos_free", "swap_share")}
            for k in range(4):
                f = 0.0 if POP is None else min(1.0, N[k] / POP[k])
                if f >= 1.0:
                    continue                              # every prompt of the cell is present: no sampling error from it
                loo = {key: [] for key in var}
                for x in X[k]:
                    S2, Q2, N2 = S.copy(), Q.copy(), N.copy()
                    S2[k] -= x; Q2[k] -= x @ x; N2[k] -= 1
                    s2 = _geom_stats(_gram(S2, Q2, N2, POP), g)
                    for key in loo:
                        loo[key].append(s2[key])
                for key, v in loo.items():
                    v = np.array(v); m = len(v)
                    var[key] += (1 - f) * (m - 1) / m * np.nansum((v - np.nanmean(v)) ** 2)
            for key in var:
                st[key + "_se"] = float(np.sqrt(var[key]))
            out[f"{g}|{l}"] = dict(gram=G.tolist(), gram_plain=_gram(S, Q, N, N).tolist(), n=[int(x) for x in N],
                                   pop=None if pop is None else int(pop), complete=bool(POP is not None and (N >= POP).all()), **st)
    return out


def line_effects(XA, cs, idx, g):
    """Effects of single input lines, separately for every gate line, from the prompts `idx` of gate type g.

    XA[i] is an array whose first axis runs over prompts (any trailing shape).  Returns
      E[(i, j, pos)]  the effect of the value of the operand in slot pos (0: line i, 1: line j) of the gate line
                      "G, var_i, var_j": class-mean difference inside the cell(s) where the other operand makes
                      it irrelevant to the answer (CELLS; for XOR both cells, averaged, so the answer cancels)
      F[(i, j, k)]    the effect of the value of line k, which that gate line does not use
    Each uses only the prompts with that gate line; entries with an empty class are left out."""
    by = {}
    for n in idx:
        by.setdefault(tuple(cs[n].args[len(cs[n]) - 1]), []).append(n)
    E, F = {}, {}
    for (i, j), sel in by.items():
        iv = np.array([cs[n].in_vals[: len(cs[n]) - 1] for n in sel])
        sel = np.array(sel)
        for pos, (op, other, var) in enumerate(((i, j, "x"), (j, i, "y"))):
            ds = []
            for ov in CELLS[g][var]:
                a1, a0 = sel[(iv[:, other] == ov) & (iv[:, op] == 1)], sel[(iv[:, other] == ov) & (iv[:, op] == 0)]
                if len(a1) and len(a0):
                    ds.append(XA[a1].mean(0) - XA[a0].mean(0))
            if len(ds) == len(CELLS[g][var]):
                E[(i, j, pos)] = np.mean(ds, 0)
        for k in range(iv.shape[1]):
            if k not in (i, j):
                a1, a0 = sel[iv[:, k] == 1], sel[iv[:, k] == 0]
                if len(a1) and len(a0):
                    F[(i, j, k)] = XA[a1].mean(0) - XA[a0].mean(0)
    return E, F


def line_geometry(XA, cs, rs, layers):
    """Do different input lines move the last prompt token along one direction, or along one direction each?

    Per gate type and layer, from the effects of line_effects.  Every inner product is between two effects
    measured in different gate lines, so the two never share a prompt and the noise of single prompts does not
    add to it.  Mean inner products of operand effects, by whether the two effects are of the same input line
    and of the same operand slot:
        ss  same line, same slot      sd  same line, other slot
        ds  other line, same slot     dd  other line, other slot
    A direction shared by all operands gives four equal numbers; one direction per named variable gives
    ds = dd = 0; one direction per operand slot gives sd = dd = 0; a difference of the operands gives sd and dd
    negative.  Reported as ratios to ss, and for the pairs of lines one by one (ds over the geometric mean of
    the two lines' ss).  The same for the unused lines (us, ud), and operand against unused effects of the same
    line (ou_s) and of different lines (ou_d), as cosines with the lengths taken from ss and us."""
    out = {}
    for g in sorted({r["g"] for r in rs}):
        idx = [n for n in range(len(rs)) if rs[n]["g"] == g]
        for l in layers:
            E, F = line_effects(XA[:, l, -1].astype(np.float64), cs, idx, g)
            if len(E) < 8:
                continue
            ops = [(v, (i if pos == 0 else j), pos, (i, j)) for (i, j, pos), v in E.items()]
            uns = [(v, k, (i, j)) for (i, j, k), v in F.items()]
            acc = {k: [] for k in ("ss", "sd", "ds", "dd", "us", "ud", "ou_s", "ou_d")}
            pair, own = {}, {}
            for a_ in range(len(ops)):
                for b_ in range(a_ + 1, len(ops)):
                    va, la, pa, ga = ops[a_]; vb, lb, pb, gb = ops[b_]
                    if ga == gb:
                        continue                                    # the two effects share prompts
                    ip = float(va @ vb)
                    acc[("s" if la == lb else "d") + ("s" if pa == pb else "d")].append(ip)
                    if pa == pb:
                        (own.setdefault(la, []) if la == lb else pair.setdefault((min(la, lb), max(la, lb)), [])).append(ip)
            for a_ in range(len(uns)):
                for b_ in range(a_ + 1, len(uns)):
                    va, la, ga = uns[a_]; vb, lb, gb = uns[b_]
                    if ga != gb:
                        acc["us" if la == lb else "ud"].append(float(va @ vb))
            for va, la, pa, ga in ops:
                for vb, lb, gb in uns:
                    if ga != gb:
                        acc["ou_s" if la == lb else "ou_d"].append(float(va @ vb))
            m = {k: float(np.mean(v)) if v else float("nan") for k, v in acc.items()}
            st = dict(mean_ip=m, n_pairs={k: len(v) for k, v in acc.items()})
            pos_ = lambda x: x if x > 0 else float("nan")
            st["other_line"] = m["ds"] / pos_(m["ss"])                 # 1: shared direction, 0: one per variable
            st["other_slot"] = m["sd"] / pos_(m["ss"])                 # 1: slot does not matter, 0: one per slot, <0: difference
            st["other_both"] = m["dd"] / pos_(m["ss"])
            st["unused_other_line"] = m["ud"] / pos_(m["us"])
            st["len_unused_over_operand"] = float(np.sqrt(pos_(m["us"]) / pos_(m["ss"])))
            st["cos_operand_unused_same_line"] = m["ou_s"] / float(np.sqrt(pos_(m["ss"]) * pos_(m["us"])))
            st["cos_operand_unused_other_line"] = m["ou_d"] / float(np.sqrt(pos_(m["ss"]) * pos_(m["us"])))
            pc = {f"{a_}-{b_}": float(np.mean(v)) / float(np.sqrt(pos_(np.mean(own.get(a_, [np.nan]))) * pos_(np.mean(own.get(b_, [np.nan])))))
                  for (a_, b_), v in sorted(pair.items())}
            st["by_pair_of_lines"] = pc
            out[f"{g}|{l}"] = st
    return out


def side(v):
    """+1, 0 or -1: which answer a logit difference favours (0: a tie on the 16-bit grid)."""
    return int(v > 0) - int(v < 0)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=240)
    ap.add_argument("--n_in", type=int, default=4); ap.add_argument("--n_test", type=int, default=96)
    ap.add_argument("--gates", default="AND,OR,XOR"); ap.add_argument("--naming", default="seq")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--seed", type=int, default=51)
    ap.add_argument("--held_from", default="0,20,24"); ap.add_argument("--add_layers", default="22,24,26")
    ap.add_argument("--scales", default="1,2"); ap.add_argument("--vars", default="x,xo,cell,y,u,out,rand")
    ap.add_argument("--dirs_from", default="own", help="own: directions from prompts with the test prompt's gate type; pooled: all")
    ap.add_argument("--held_scales", default="1,2")
    ap.add_argument("--base_only", type=int, default=0, help="1: unedited runs only (logit differences by prompt, count check)")
    ap.add_argument("--count_layers", default="8,16,20,24,26,28,32")
    ap.add_argument("--prompt", default="default", help="asym: instructions and solved examples that include GT and LT")
    ap.add_argument("--shot_seed", type=int, default=7, help="seed of the solved examples in the prompt")
    ap.add_argument("--held_from_short", default="", help="starting layers for the directions not in --held_full (default: all of --held_from)")
    ap.add_argument("--held_full", default="x,y,out", help="directions that get every starting layer of --held_from")
    ap.add_argument("--test_per_gate", default="", help='e.g. "XOR:192,AND:96": most test prompts per gate type (default n_test / number of gates)')
    ap.add_argument("--save_acts", default="", help="file (.npz) for the last prompt token's activations at all layers, 16-bit")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", required=True)
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    if a.prompt == "asym":
        lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming, gates=ALL_GATES), instructions=INSTRUCTIONS_ASYM))
    else:
        lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    rng = random.Random(a.seed)
    gates = tuple(a.gates.split(","))
    cs, seen, tries = [], set(), 0
    while len(cs) < a.n and tries < 200 * a.n:  # distinct prompts, the same number for each gate type
        tries += 1
        c = sample_circuit(rng, a.n_in, 1, naming=a.naming, name_pool=range(1, 10), gates=gates)
        if c.text() in seen or sum(x.kinds[-1] == c.kinds[-1] for x in cs) >= a.n // len(gates):
            continue
        seen.add(c.text()); cs.append(c)
    n = len(cs)
    rs = [roles(c) for c in cs]
    texts = [circuit_block(c)[0] for c in cs]
    t0 = time.time()
    base = run_circuits(lm, cs)
    ans_pos = [p[("ans", "ans")] for p in base["pos"]]
    K = len(ans_pos[0])
    assert all(len(p) == K for p in ans_pos)
    NL = lm.n_layers
    out = lm.run(texts, cache=list(range(NL)), keep=ans_pos)
    XA = torch.stack(out["resid"]).float().numpy()  # [n, layers, answer tokens, d]
    ld = np.array(out["ld"])
    # right: the logit difference has the sign of the answer; a tie (exactly zero) is not right and scores one half
    right = np.array([side(ld[i]) == (1 if rs[i]["val"]["out"] else -1) for i in range(n)])
    tie = ld == 0
    pts = right + 0.5 * tie
    acc_g = {g: float(pts[[i for i in range(n) if rs[i]["g"] == g]].mean()) for g in gates}
    print(f"ran {n} prompts in {time.time() - t0:.0f}s; accuracy {pts.mean():.3f} {acc_g}; ties {int(tie.sum())}; answer tokens {K}", flush=True)
    res = dict(args=vars(a), n=n, n_ans=K, accuracy=float(pts.mean()), acc_by_gate=acc_g, n_ties=int(tie.sum()),
               mean_abs_ld={g: float(np.abs(ld[[i for i in range(n) if rs[i]["g"] == g]]).mean()) for g in gates})
    if a.save_acts:
        os.makedirs(os.path.dirname(a.save_acts) or ".", exist_ok=True)
        np.savez_compressed(a.save_acts, X=XA[:, :, -1].astype(np.float16), ld=ld, texts=np.array(texts),
                            gate=np.array([r["g"] for r in rs]), args=np.array([cs[i].args[len(cs[i]) - 1] for i in range(n)]),
                            in_vals=np.array([cs[i].in_vals[: a.n_in] for i in range(n)]))
    res["all"] = [dict(g=rs[i]["g"], val=rs[i]["val"], unused=rs[i]["unused"], ld=float(ld[i]), right=bool(right[i]),
                       gate_line=list(cs[i].args[len(cs[i]) - 1])) for i in range(n)]
    count_layers = [int(x) for x in a.count_layers.split(",") if int(x) < NL]
    res["count"] = count_check(XA, rs, count_layers, seed=a.seed)
    # a cell of the truth table has n_in (n_in - 1) ordered operand pairs times 2^(n_in - 2) values of the unused inputs
    pop_cell = a.n_in * (a.n_in - 1) * 2 ** (a.n_in - 2)
    res["geometry"] = cell_geometry(XA, rs, count_layers, pop=pop_cell)
    for k, v in res["geometry"].items():
        print(f"cell geometry {k:7s} cos of the two operands' effects {v['cos_free']:+.2f} ± {v['cos_free_se']:.2f}   "
              f"share separating (0,1) from (1,0) {v['swap_share']:.2f} ± {v['swap_share_se']:.2f}", flush=True)
    line_layers = sorted(set(range(0, NL, 2)) | set(count_layers) | {NL - 1})
    res["lines"] = line_geometry(XA, cs, rs, line_layers)
    for k, v in res["lines"].items():
        if int(k.split("|")[1]) in count_layers:
            print(f"lines {k:7s} other line {v['other_line']:+.2f}  other slot {v['other_slot']:+.2f}  both {v['other_both']:+.2f}   "
                  f"unused: other line {v['unused_other_line']:+.2f}, length {v['len_unused_over_operand']:.2f} of an operand's, "
                  f"cos with the operand effect of the same line {v['cos_operand_unused_same_line']:+.2f}, of another {v['cos_operand_unused_other_line']:+.2f}   "
                  f"pairs of lines {min(v['by_pair_of_lines'].values()):+.2f} to {max(v['by_pair_of_lines'].values()):+.2f}", flush=True)
    for g in gates:
        by = {c: [i for i in range(n) if rs[i]["g"] == g and (rs[i]["val"]["x"], rs[i]["val"]["y"]) == c]
              for c in ((0, 0), (0, 1), (1, 0), (1, 1))}
        print(f"{g:3s} by cell (x, y): " + "  ".join(f"{c}: ld {ld[v].mean():+.2f} right {pts[v].mean():.2f} (n={len(v)})"
                                                    for c, v in by.items() if v), flush=True)
    for k, v in res["count"].items():
        print(f"count check {k:7s} coef x {v['coef']['x']:+.2f} y {v['coef']['y']:+.2f} unused " + " ".join(f"{u_:+.2f}" for u_ in v["coef"]["unused"])
              + f"  R2 {v['r2']:.2f} (held out {v['r2_out']:.2f})  cells (0,1) {v['cells']['01']:+.2f} (1,0) {v['cells']['10']:+.2f} (1,1) {v['cells']['11']:+.2f}", flush=True)
    if a.base_only:
        json.dump(res, open(a.out, "w"))
        print(f"done in {time.time() - t0:.0f}s", flush=True)
        return
    # test prompts: answered correctly, the same number for each gate type
    per_gate = {g: a.n_test // len(gates) for g in gates}
    for item in [x for x in a.test_per_gate.split(",") if x]:
        per_gate[item.split(":")[0]] = int(item.split(":")[1])
    test = []
    for g in gates:
        ok = [i for i in range(n) if right[i] and rs[i]["g"] == g]
        random.Random(a.seed).shuffle(ok)
        test += ok[:per_gate[g]]
    test = sorted(test)
    g_rand = np.random.default_rng(a.seed)
    names = a.vars.split(",")
    # directions for every test prompt: unit vector and gap [L, K], and readoff accuracy of the direction
    #   x, y, u, out  differences of class means (see the top of the file)
    #   xo            x minus u: what being an operand adds to the effect any input value has on the answer tokens
    #   cell          the difference between the prompt's own cell of the truth table and the cell with x flipped
    #                 (unlike x, it contains the answer whenever the two cells have different answers)
    #   xline         the effect of the first operand's own line, from the other gate lines that use it
    #   xother        the effect of the two lines the prompt does not use, as operands of other gate lines
    #   rand          one random direction per prompt, the same at every layer and token, moved as far as x
    U, GAP, read = {}, {}, {v: np.zeros((NL, K)) for v in ("x", "y", "u", "out")}
    D = {}
    want_lines = any(v in names for v in ("xline", "xother"))
    LE = {g: line_effects(XA, cs, [m for m in range(n) if rs[m]["g"] == g], g)[0] for g in gates} if want_lines else {}
    for i in test:
        og = rs[i]["g"] if a.dirs_from == "own" else None
        for var in ("x", "y", "u", "out"):
            d, mid = direction(XA, rs, var, i, only_g=og)
            D[var] = d
            pred = ((XA[i] - mid) * d).sum(-1) > 0               # [L, K]
            read[var] += (pred == bool(rs[i]["val"][var])) / len(test)
        D["xo"] = D["x"] - D["u"]
        D["cell"], _ = direction(XA, rs, "x", i, only_g=rs[i]["g"], cell=rs[i]["val"]["y"])
        if want_lines:
            li, lj = cs[i].args[len(cs[i]) - 1]
            E = LE[rs[i]["g"]]
            same = [v for (p_, q_, pos), v in E.items() if (p_, q_) != (li, lj) and (p_, q_)[pos] == li]
            oth = [v for (p_, q_, pos), v in E.items() if li not in (p_, q_) and (p_, q_)[pos] not in (li, lj)]
            assert len(same) == 2 * a.n_in - 3 and len(oth) == 2 * (a.n_in - 2) * (a.n_in - 2), (len(same), len(oth))
            D["xline"], D["xother"] = np.mean(same, 0), np.mean(oth, 0)
        for var, d in D.items():
            gap = np.linalg.norm(d, axis=-1)                    # [L, K]
            U[(i, var)], GAP[(i, var)] = d / np.maximum(gap, 1e-9)[..., None], gap
        r = g_rand.standard_normal(U[(i, "x")].shape[-1]).astype(np.float32)
        U[(i, "rand")], GAP[(i, "rand")] = np.broadcast_to(r / np.linalg.norm(r), U[(i, "x")].shape).copy(), GAP[(i, "x")]
        U[(i, "zero")], GAP[(i, "zero")] = U[(i, "x")], 0.0 * GAP[(i, "x")]
    res["readoff"] = {v: read[v].tolist() for v in read}
    res["gap"] = {v: np.mean([GAP[(i, v)] for i in test], 0).tolist() for v in D}
    res["cos"] = {}
    gates_t = [g for g in gates if any(rs[i]["g"] == g for i in test)]   # gate types that have test prompts
    for g in gates_t:  # cosines between the directions, by gate type of the test prompt
        sel = [i for i in test if rs[i]["g"] == g]
        pairs = [("x", "y"), ("x", "u"), ("x", "out"), ("xo", "out"), ("xo", "u"), ("cell", "x"), ("cell", "out")]
        pairs += [("xline", "xother"), ("xline", "x"), ("xother", "x"), ("xother", "u"), ("xline", "out"), ("xother", "out")] if want_lines else []
        for p, q in pairs:
            res["cos"][f"{g}|{p}|{q}"] = np.mean([(U[(i, p)] * U[(i, q)]).sum(-1) for i in sel], 0).tolist()
    for v in read:
        print(f"readoff {v:3s} last token, every 2nd layer:", " ".join(f"{x:.2f}" for x in read[v][::2, -1]), flush=True)
    for g in gates_t:
        for p, q in (("x", "y"), ("x", "u"), ("x", "out"), ("xo", "out")):
            print(f"{g} cos({p}, {q}) last token:", " ".join(f"{x:+.2f}" for x in np.array(res["cos"][f"{g}|{p}|{q}"])[::2, -1]), flush=True)
    print(f"directions for {len(test)} test prompts ({time.time() - t0:.0f}s)", flush=True)

    def score(o_ld, name):
        """Flip rates against the circuit's counterfactual, by gate type; for XOR also by the other operand."""
        var = "x" if name in XLIKE else name
        rec = {}
        for g in gates:
            for case in ("flip", "same"):
                sel = [m for m, i in enumerate(test) if rs[i]["g"] == g and rs[i]["flips"][var] == (case == "flip")]
                if not sel:
                    continue
                # a flip: the edited logit difference has the other sign; an edited value of exactly zero is half
                fl = [1.0 if side(o_ld[m]) == -side(ld[test[m]]) else 0.5 if o_ld[m] == 0 else 0.0 for m in sel]
                # shift of the logit difference towards the other answer
                tow = [float((ld[test[m]] - o_ld[m]) * np.sign(ld[test[m]])) for m in sel]
                e = dict(flip_rate=float(np.mean(fl)), toward=float(np.mean(tow)), n=len(sel))
                for cx in (0, 1):                      # by truth-table cell: the answer of a cell fixes the way a flip goes
                    for cy in (0, 1):
                        s2 = [k for k, m in enumerate(sel) if (rs[test[m]]["val"]["x"], rs[test[m]]["val"]["y"]) == (cx, cy)]
                        if s2:
                            e[f"cell={cx}{cy}"] = [float(np.mean([fl[k] for k in s2])), len(s2),
                                                   float(np.mean([o_ld[sel[k]] - ld[test[sel[k]]] for k in s2]))]
                if var in ("x", "y"):
                    other = "y" if var == "x" else "x"
                    for ov in (0, 1):
                        s2 = [k for k, m in enumerate(sel) if rs[test[m]]["val"][other] == ov]
                        if s2:
                            e[f"other={ov}"] = [float(np.mean([fl[k] for k in s2])), len(s2)]
                    # raw shift of the logit difference per unit of the push (push to value 1 counts positive)
                    e["raw_per_push"] = float(np.mean([(o_ld[m] - ld[test[m]]) * (1.0 - 2.0 * rs[test[m]]["val"][var]) for m in sel]))
                rec[f"{g}|{case}"] = e
        return rec

    def show(tag, rec):
        print(tag + "  " + "  ".join(f"{k}: {v['flip_rate']:.2f} ({v['toward']:+.1f}, n={v['n']})" for k, v in rec.items())
              + f"  ({time.time() - t0:.0f}s)", flush=True)

    res["held"], res["add"], res["held_ld"], res["add_ld"] = {}, {}, {}, {}
    res["test"] = [dict(i=i, g=rs[i]["g"], val=rs[i]["val"], ld=float(ld[i]), gate_line=list(cs[i].args[len(cs[i]) - 1])) for i in test]
    full = set(a.held_full.split(","))
    for name in names:
        var = "x" if name in XLIKE else name
        starts = a.held_from if (name in full or not a.held_from_short) else a.held_from_short
        for l0 in [int(x) for x in starts.split(",") if x]:
            for hs in ([float(x) for x in a.held_scales.split(",")] if name != "zero" else [1.0]):
                edits = []
                for i in test:
                    sign = 1.0 - 2.0 * rs[i]["val"][var]
                    u, gap = U[(i, name)], GAP[(i, name)]
                    edits.append([(l, ans_pos[i][k], "proj", (torch.tensor(u[l, k])[None], torch.tensor(
                        [float(XA[i, l, k] @ u[l, k]) + hs * sign * float(gap[l, k])]))) for l in range(l0, NL) for k in range(K)])
                o = lm.run([texts[i] for i in test], edits=edits, batch_size=16)
                res["held"][f"{name}|{l0}|{hs}"] = score(o["ld"], name)
                res["held_ld"][f"{name}|{l0}|{hs}"] = [float(v) for v in o["ld"]]
                show(f"held from L{l0:2d} x{hs:g} {name:6s}", res["held"][f"{name}|{l0}|{hs}"])
                if name == "zero":  # the step is zero: any change is an error of the edit itself
                    res["zero_max_change"] = max(res.get("zero_max_change", 0.0), float(np.max(np.abs(np.array(o["ld"]) - ld[test]))))
                    print(f"step-zero held edit from L{l0}: largest change of a logit difference {res['zero_max_change']:.3f}", flush=True)
                json.dump(res, open(a.out, "w"))
    for name in names:
        if name == "zero":
            continue
        var = "x" if name in XLIKE else name
        for l in [int(x) for x in a.add_layers.split(",") if x]:
            for s in [float(x) for x in a.scales.split(",")]:
                edits = []
                for i in test:
                    sign = 1.0 - 2.0 * rs[i]["val"][var]
                    u, gap = U[(i, name)], GAP[(i, name)]
                    edits.append([(l, ans_pos[i][k], "add", torch.tensor(s * sign * gap[l, k] * u[l, k])) for k in range(K)])
                o = lm.run([texts[i] for i in test], edits=edits, batch_size=32)
                res["add"][f"{name}|{l}|{s}"] = score(o["ld"], name)
                res["add_ld"][f"{name}|{l}|{s}"] = [float(v) for v in o["ld"]]
                show(f"add at L{l:2d} x{s:g} {name:6s}", res["add"][f"{name}|{l}|{s}"])
                json.dump(res, open(a.out, "w"))
    json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
