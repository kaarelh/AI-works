"""Three-level chains  out = G3(v2, d),  v2 = G2(v1, c),  v1 = G1(a, b)  over four inputs, with AND and OR:
read-off directions for the two inner variables v1 and v2, and edits of them with the read-offs downstream.

The prompts.  Lines 1-4 are the inputs, line 5 is v1, line 6 is v2 (v1 in its first slot), line 7 is the output (v2 in
its first slot).  A placement is the pair of input lines that v1 reads (6 pairs, lower line first); c and d are the two
remaining lines in order.  With the 8 choices of the three gate words and all 16 input assignments that is 768 prompts.

A read-off direction for an inner variable v = G(x, y) at a token and layer (x, y: its two operands; for v2 they are
v1 and c).  Within a group (a placement and the three gate words) the states are averaged in the four cells of (x, y)
and the pair term is (m00 - m01 - m10 + m11) / 4.  D is that pair term with G = AND minus the pair term with G = OR,
everything else the same: d/2 for a value stored on a direction d whatever the gate word, and zero for anything that
does not depend on the gate's word.  The direction used for a placement is the sum of D over the OTHER five placements
(whose v1 reads another pair of input lines) and over the four choices of the other two gate words.  The gap is the
mean projection of the cells with the variable at 1 minus that of the cells with it at 0, in those other placements.

The output is treated as a third variable, out = G3(v2, d), read at the end of the last line and at the first two
answer tokens (`answer` and its `:`).

--do states    run every prompt unedited and save the states of ten tokens at the layers from --first_layer on
               (16-bit files under --acts), the logit differences and the layout
--do analyse   from the saved files (no model): for the three variables, every token and layer, along the held-out
               direction: the share of the variance over the four cells of (x, y) that the gate's value accounts for
               (1 for a stored value, 2/3 for a count of the operands, as in lm_depth2_classes.py), where the cell with
               one operand at 1 lies between none and both (t), and how well one threshold separates the value over
               both gate words
--do edit      conditions  variable@tokens:first[-last]  or  rand:variable@tokens:first[-last]:  the coordinate of
               the named tokens along the variable's direction is set to its unedited value plus or minus the gap
               (towards the other value), at each layer of the range.  Stored for every edited prompt: the logit
               difference, and the change of each later read-off in units of its own gap.  What the circuit says
               should happen is stored next to them: v1 edited changes v2 where G2 lets v1 through, and the answer
               where G3 lets v2 through as well.  The output can be edited too (out@ans_word+ans_colon:36).

--do selftest  the analysis on made-up states in which both variables are stored as values

  python src/lm_depth3_chain.py --do states --model <gguf> --acts runs/acts/<tag>_depth3 --out results/lm_depth3_<tag>.json
  python src/lm_depth3_chain.py --do analyse --acts runs/acts/<tag>_depth3 --out results/lm_depth3_dirs_<tag>.json
  python src/lm_depth3_chain.py --do edit --model <gguf> --acts runs/acts/<tag>_depth3 --conds v1@g1_nl+v1_use:26,... --out results/lm_depth3_edit_<tag>.json
"""
import argparse, itertools, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from circuits import Circuit, GATE_FN
from lm_depth2_classes import class_stats, pooled, auc, lets_through

WORDS = ("AND", "OR")
# token name -> (line index, part)
TOKENS = dict(g1_arg2=(4, "arg2"), g1_nl=(4, "nl"), v1_use=(5, "arg1"), g2_arg2=(5, "arg2"), g2_nl=(5, "nl"),
              v2_use=(6, "arg1"), g3_arg2=(6, "arg2"), g3_nl=(6, "nl"), ans_word=("ans", 0), ans_colon=("ans", 1))
# the tokens at which each variable is looked for (all tokens from the end of its own line on)
VAR_TOKENS = dict(v1=("g1_arg2", "g1_nl", "v1_use", "g2_arg2", "g2_nl", "v2_use", "g3_nl", "ans_word", "ans_colon"),
                  v2=("g2_arg2", "g2_nl", "v2_use", "g3_arg2", "g3_nl", "ans_word", "ans_colon"),
                  out=("g3_arg2", "g3_nl", "ans_word", "ans_colon"))
VARS = ("v1", "v2", "out")


def token_of(pos, t):
    """The position of the saved token t in one prompt (pos: of lm_tools.circuit_positions)."""
    line, part = TOKENS[t]
    if line == "ans":
        assert len(pos[("ans", "ans")]) == 3, "the answer line is not three tokens"
        return pos[("ans", "ans")][part]
    return pos[(line, part)][-1]


def all_circuits():
    cs, meta = [], []
    for g1, g2, g3 in itertools.product(WORDS, repeat=3):
        for a_, b_ in itertools.combinations(range(4), 2):
            c_, d_ = [x for x in range(4) if x not in (a_, b_)]
            for vals in itertools.product((0, 1), repeat=4):
                cs.append(Circuit([1, 2, 3, 4, 5, 6, 7], ["IN"] * 4 + [g1, g2, g3],
                                  [None] * 4 + [(a_, b_), (4, c_), (5, d_)], list(vals) + [None] * 3))
                v1 = GATE_FN[g1](vals[a_], vals[b_]); v2 = GATE_FN[g2](v1, vals[c_])
                meta.append(dict(g1=g1, g2=g2, g3=g3, a=a_, b=b_, c=c_, d=d_, vals=list(vals), v1=v1, v2=v2,
                                 out=GATE_FN[g3](v2, vals[d_])))
    return cs, meta


class Layout:
    """Index sets over the 768 prompts.  For a variable: its gate word, its operands' values (x, y), the 'rest' (the
    inputs that are not below it: (c, d) for v1, d for v2), and the block it varies in (placement and the other words)."""

    def __init__(self, meta):
        self.meta = meta
        self.n = len(meta)
        g = lambda k: np.array([m[k] for m in meta])
        self.g1, self.g2, self.g3 = g("g1"), g("g2"), g("g3")
        self.vals = g("vals")
        ar = np.arange(self.n)
        self.av, self.bv, self.cv, self.dv = (self.vals[ar, g(k)] for k in "abcd")
        self.v1, self.v2, self.out = g("v1"), g("v2"), g("out")
        self.place = np.array([(m["a"], m["b"]) for m in meta])
        self.places = sorted({(m["a"], m["b"]) for m in meta})
        self.place_of = np.array([self.places.index((m["a"], m["b"])) for m in meta])
        self.var = dict(
            v1=dict(word=self.g1, x=self.av, y=self.bv, val=self.v1, rest=self.cv * 2 + self.dv, n_rest=4,
                    others=[(w2, w3) for w2 in WORDS for w3 in WORDS], other_of=lambda i: (self.g2[i], self.g3[i])),
            v2=dict(word=self.g2, x=self.v1, y=self.cv, val=self.v2, rest=self.dv, n_rest=2,
                    others=[(w1, w3) for w1 in WORDS for w3 in WORDS], other_of=lambda i: (self.g1[i], self.g3[i])),
            out=dict(word=self.g3, x=self.v2, y=self.dv, val=self.out, rest=np.zeros(self.n, dtype=int), n_rest=1,
                     others=[(w1, w2) for w1 in WORDS for w2 in WORDS], other_of=lambda i: (self.g1[i], self.g2[i])))
        # the next gate hides the variable: nothing downstream depends on it in these prompts
        self.var["v1"]["hidden"] = np.array([not lets_through(m["g2"], int(self.cv[i])) for i, m in enumerate(meta)])
        self.var["v2"]["hidden"] = np.array([not lets_through(m["g3"], int(self.dv[i])) for i, m in enumerate(meta)])
        self.var["out"]["hidden"] = np.zeros(self.n, dtype=bool)              # nothing is computed from the output
        for v, d in self.var.items():
            oth = np.array([WORDS.index(d["other_of"](i)[0]) * 2 + WORDS.index(d["other_of"](i)[1]) for i in range(self.n)])
            d["oth"] = oth
            # sel[(placement index, other-words index, word)] -> the 16 prompts of the group
            d["sel"] = {(j, o, w): np.where((self.place_of == j) & (oth == o) & (d["word"] == w))[0]
                        for j in range(len(self.places)) for o in range(4) for w in WORDS}
            assert all(len(s) == 16 for s in d["sel"].values())


def cell_means(H, x, y):
    """H [prompts, ...] of one group -> [4, ...] the means in the cells (x, y) = 00, 01, 10, 11."""
    return np.stack([H[(x == p) & (y == q)].mean(0) for p in (0, 1) for q in (0, 1)])


def pair_term(H, x, y):
    m = cell_means(H, x, y)
    return (m[0] - m[1] - m[2] + m[3]) / 4.0


def held_out(H, L, v, clean=True):
    """H [prompts, d] one token's states at one layer.  -> U [placements, d] the unit held-out direction of the variable
    v for each placement, gap [placements], own [placements] (cosine with the placement's own vector).
    clean: direction and gap come from the prompts in which the next gate hides the variable.  A later variable is a
    function of this one, so its pair term over (x, y) depends on this gate's word too, and at a token that holds the
    later variable (or the answer) the direction would be a mix of the two.  In the prompts where the next gate hides
    the variable nothing downstream depends on it, so the direction found there is the variable's own."""
    d = L.var[v]
    P = len(L.places)
    keep = d["hidden"] if clean and d["hidden"].any() else np.ones(L.n, dtype=bool)     # the output: all prompts
    D = np.zeros((P, H.shape[1]))
    for j in range(P):
        for o in range(4):
            iA, iO = d["sel"][(j, o, "AND")], d["sel"][(j, o, "OR")]
            iA, iO = iA[keep[iA]], iO[keep[iO]]
            D[j] += pair_term(H[iA], d["x"][iA], d["y"][iA]) - pair_term(H[iO], d["x"][iO], d["y"][iO])
    tot = D.sum(0)
    U = np.zeros_like(D); gap = np.zeros(P); own = np.zeros(P)
    for j in range(P):
        w = tot - D[j]
        U[j] = w / (np.linalg.norm(w) + 1e-30)
        own[j] = float(D[j] @ U[j] / (np.linalg.norm(D[j]) + 1e-30))
        g = []
        for q in range(P):
            if q == j:
                continue
            for o in range(4):
                for w_ in WORDS:
                    i_ = d["sel"][(q, o, w_)]
                    i_ = i_[keep[i_]]
                    m = cell_means(H[i_] @ U[j], d["x"][i_], d["y"][i_])
                    gv = np.array([GATE_FN[w_](p_, q_) for p_ in (0, 1) for q_ in (0, 1)])
                    g.append(m[gv == 1].mean() - m[gv == 0].mean())
        gap[j] = np.mean(g)
    return U, gap, own


def held_out_ortho(H, L, v, clean=True):
    """As held_out, with the operands' own codes taken out of the direction.  In a group whose states are
    h = base + x ex + y ey + G(x, y) m, the pair term P is +m/4 under an AND and -m/4 under an OR, and the main effect of
    y, ((m01 - m00) + (m11 - m10)) / 2, is ey + m/2 under both words; so ey = (main effect of y) - 2 s P with s = +1 for an
    AND and -1 for an OR, and the same for x.  For each placement the summed codes ex and ey of the OTHER placements are
    projected out of the summed D of the other placements.  A read-off along the plain direction moves with an operand
    whose code is not orthogonal to the value's direction; along this one it does not, if the states are of that form.
    -> U [placements, d] unit directions, gap [placements], cos [3]: the mean cosines (D, ey), (D, ex), (ex, ey)."""
    d = L.var[v]
    P = len(L.places)
    keep = d["hidden"] if clean and d["hidden"].any() else np.ones(L.n, dtype=bool)
    D = np.zeros((P, H.shape[1])); EX = np.zeros_like(D); EY = np.zeros_like(D)
    for j in range(P):
        for o in range(4):
            for w, s in (("AND", 1.0), ("OR", -1.0)):
                i_ = d["sel"][(j, o, w)]
                i_ = i_[keep[i_]]
                m = cell_means(H[i_], d["x"][i_], d["y"][i_])
                p = (m[0] - m[1] - m[2] + m[3]) / 4.0
                D[j] += s * p
                EY[j] += ((m[1] - m[0]) + (m[3] - m[2])) / 2.0 - 2.0 * s * p
                EX[j] += ((m[2] - m[0]) + (m[3] - m[1])) / 2.0 - 2.0 * s * p
    cosv = lambda a_, b_: float(a_ @ b_ / (np.linalg.norm(a_) * np.linalg.norm(b_) + 1e-30))
    U = np.zeros_like(D); gap = np.zeros(P); cs = []
    for j in range(P):
        u = D.sum(0) - D[j]; ex = EX.sum(0) - EX[j]; ey = EY.sum(0) - EY[j]
        cs.append((cosv(u, ey), cosv(u, ex), cosv(ex, ey)))
        Q, _ = np.linalg.qr(np.stack([ex, ey]).T)
        u = u - Q @ (Q.T @ u)
        U[j] = u / (np.linalg.norm(u) + 1e-30)
        g = []
        for q in range(P):
            if q == j:
                continue
            for o in range(4):
                for w_ in WORDS:
                    i_ = d["sel"][(q, o, w_)]
                    i_ = i_[keep[i_]]
                    m = cell_means(H[i_] @ U[j], d["x"][i_], d["y"][i_])
                    gv = np.array([GATE_FN[w_](p_, q_) for p_ in (0, 1) for q_ in (0, 1)])
                    g.append(m[gv == 1].mean() - m[gv == 0].mean())
        gap[j] = np.mean(g)
    return U, gap, np.mean(cs, 0)


def along(H, L, v, U, gap):
    """Along the unit directions U [placements, d] of the variable v: the area under the curve of one threshold over both
    gate words, the share of the variance over the four cells of (x, y) that the gate's value accounts for under each
    word, and the mean projections of the four cells 00, 01, 10, 11 relative to the cell 00, in units of the gap."""
    d = L.var[v]
    tot = {w: 0.0 for w in WORDS}; within = {w: 0.0 for w in WORDS}; cells = {w: [] for w in WORDS}
    xs, ys = [], []
    for j in range(len(L.places)):
        for o_ in range(4):
            both = np.concatenate([d["sel"][(j, o_, w)] for w in WORDS])
            xb = H[both] @ U[j]
            xs.append(xb - xb.mean()); ys.append(d["val"][both])
            for w in WORDS:
                i_ = d["sel"][(j, o_, w)]
                for r in range(d["n_rest"]):
                    idx = i_[d["rest"][i_] == r]
                    m = cell_means(H[idx] @ U[j], d["x"][idx], d["y"][idx])
                    T, W, _ = class_stats(m, np.array([0, 0, 1, 1]), np.array([0, 1, 0, 1]))
                    tot[w] += float(T); within[w] += float(W[w])
                    cells[w].append((m - m[0]) / gap[j])
    return dict(auc=auc(np.concatenate(xs), np.concatenate(ys)),
                share={w: (1.0 - within[w] / tot[w] if tot[w] > 0 else float("nan")) for w in WORDS},
                cells={w: np.mean(cells[w], 0).tolist() for w in WORDS})


def total_direction(H, L, v, clean=True):
    """The sum over all placements of the gate-word difference of the pair term (not held out; for cosines)."""
    d = L.var[v]
    keep = d["hidden"] if clean and d["hidden"].any() else np.ones(L.n, dtype=bool)
    D = np.zeros(H.shape[1])
    for j in range(len(L.places)):
        for o in range(4):
            iA, iO = d["sel"][(j, o, "AND")], d["sel"][(j, o, "OR")]
            iA, iO = iA[keep[iA]], iO[keep[iO]]
            D += pair_term(H[iA], d["x"][iA], d["y"][iA]) - pair_term(H[iO], d["x"][iO], d["y"][iO])
    return D


# pairs of (variable, token) whose directions are compared, layer by layer
COS_PAIRS = (("v1@g1_nl", "v2@g2_nl"), ("v2@g2_nl", "out@g3_nl"), ("v1@g1_nl", "out@g3_nl"), ("v1@v1_use", "v2@v2_use"),
             ("v1@g1_nl", "v1@v1_use"), ("v2@g2_nl", "v2@v2_use"), ("out@g3_nl", "out@ans_colon"), ("v2@g2_nl", "out@ans_colon"))


def open_acts(path, mode="r"):
    info = json.load(open(os.path.join(path, "info.json")))
    X = {t: np.memmap(os.path.join(path, t + ".f16"), dtype=np.float16, mode=mode, shape=tuple(info["shape"])) for t in info["tokens"]}
    return info, X


def directions(X, L, v, tokens, layers, clean=True):
    """-> U {token: [placements, layers, d] 32-bit}, gap {token: [placements, layers]}, own {token: [layers]}"""
    U, gap, own = {}, {}, {}
    for t in tokens:
        U[t] = np.zeros((len(L.places), len(layers), X[t].shape[2]), dtype=np.float32)
        gap[t] = np.zeros((len(L.places), len(layers))); own[t] = np.zeros(len(layers))
        for k in range(len(layers)):
            H = np.asarray(X[t][:, k, :], dtype=np.float64)
            u, g, o = held_out(H, L, v, clean)
            U[t][:, k] = u; gap[t][:, k] = g; own[t][k] = o.mean()
    return U, gap, own


def analyse(path, out_path, clean=True):
    info, X = open_acts(path)
    cs, meta = all_circuits()
    L = Layout(meta)
    layers = info["layers"]
    ld = np.array(info["ld"])
    pts = np.where(ld == 0, 0.5, (ld > 0) == (L.out == 1))
    forms = [f"{a}>{b}>{c}" for a in WORDS for b in WORDS for c in WORDS]
    fm = np.array([f"{m['g1']}>{m['g2']}>{m['g3']}" for m in meta])
    res = dict(n=L.n, layers=layers, accuracy=float(pts.mean()), acc_by_form={f: float(pts[fm == f].mean()) for f in forms},
               n_ties=int((ld == 0).sum()), var={}, clean=clean, mean_abs_ld=float(np.abs(ld).mean()),
               acc_by_cell={f"v2={p}|d={q}": float(pts[(L.v2 == p) & (L.dv == q)].mean()) for p in (0, 1) for q in (0, 1)})
    # the answer by the two inner variables' cells: does the logit difference follow the circuit?
    res["groups_all_right"] = int(sum(pts[(fm == f) & (L.place_of == j)].min() == 1 for f in forms for j in range(len(L.places))))
    res["n_groups"] = len(forms) * len(L.places)
    TOT = {}
    for v in VARS:
        d = L.var[v]
        res["var"][v] = {}
        for t in VAR_TOKENS[v]:
            o = dict(share={w: {g: [] for g in ("AND", "OR", "XOR")} for w in WORDS}, t={w: [] for w in WORDS}, auc=[], cos_own=[],
                     frac_var={w: [] for w in WORDS}, gap=[], share_hidden={w: [] for w in WORDS}, share_open={w: [] for w in WORDS},
                     hidden_over_open={w: [] for w in WORDS}, cells={w: [] for w in WORDS},
                     ortho=dict(share={w: [] for w in WORDS}, cells={w: [] for w in WORDS}, auc=[], cos=[]))
            for k in range(len(layers)):
                H = np.asarray(X[t][:, k, :], dtype=np.float64)
                U, gap, own = held_out(H, L, v, clean)
                tot = {w: 0.0 for w in WORDS}; within = {w: {g: 0.0 for g in ("AND", "OR", "XOR")} for w in WORDS}
                parts = {w: [] for w in WORDS}; stot = {w: 0.0 for w in WORDS}
                th = {w: [0.0, 0.0] for w in WORDS}; wh = {w: [0.0, 0.0] for w in WORDS}; nh = {w: [0, 0] for w in WORDS}
                xs, ys = [], []
                for j in range(len(L.places)):
                    for o_ in range(4):
                        both = np.concatenate([d["sel"][(j, o_, w)] for w in WORDS])
                        xb = H[both] @ U[j]
                        xs.append(xb - xb.mean()); ys.append(d["val"][both])
                        for w in WORDS:
                            i_ = d["sel"][(j, o_, w)]
                            for r in range(d["n_rest"]):
                                idx = i_[d["rest"][i_] == r]
                                x = H[idx] @ U[j]
                                m = cell_means(x, d["x"][idx], d["y"][idx])            # the four cells of (x, y)
                                T, W, Pp = class_stats(m, np.array([0, 0, 1, 1]), np.array([0, 1, 0, 1]))
                                tot[w] += float(T); parts[w].append(Pp)
                                hid = int(d["hidden"][idx[0]])
                                assert (d["hidden"][idx] == hid).all()
                                th[w][hid] += float(T); wh[w][hid] += float(W[w]); nh[w][hid] += 1
                                for g in within[w]:
                                    within[w][g] += float(W[g])
                                Hm = cell_means(H[idx], d["x"][idx], d["y"][idx])
                                stot[w] += float(((Hm - Hm.mean(0)) ** 2).sum())
                for w in WORDS:
                    for g in within[w]:
                        o["share"][w][g].append(1.0 - within[w][g] / tot[w] if tot[w] > 0 else float("nan"))
                    o["t"][w].append(float(pooled(parts[w])[0]))
                    o["share_open"][w].append(1.0 - wh[w][0] / th[w][0] if th[w][0] > 0 else float("nan"))
                    o["share_hidden"][w].append(1.0 - wh[w][1] / th[w][1] if th[w][1] > 0 else float("nan"))
                    o["hidden_over_open"][w].append((th[w][1] / nh[w][1]) / (th[w][0] / nh[w][0]) if th[w][0] > 0 and nh[w][1] else float("nan"))
                    o["frac_var"][w].append(tot[w] / stot[w] if stot[w] > 0 else float("nan"))
                o["auc"].append(auc(np.concatenate(xs), np.concatenate(ys)))
                o["cos_own"].append(float(own.mean())); o["gap"].append(float(gap.mean()))
                al = along(H, L, v, U, gap)
                assert abs(al["auc"] - o["auc"][-1]) < 1e-9 and all(abs(al["share"][w] - o["share"][w][w][-1]) < 1e-9 for w in WORDS)
                U2, gap2, cs2 = held_out_ortho(H, L, v, clean)
                al2 = along(H, L, v, U2, gap2)
                for w in WORDS:
                    o["cells"][w].append(al["cells"][w]); o["ortho"]["share"][w].append(al2["share"][w]); o["ortho"]["cells"][w].append(al2["cells"][w])
                o["ortho"]["auc"].append(al2["auc"]); o["ortho"]["cos"].append([float(x) for x in cs2])
                if any(f"{v}@{t}" in pr for pr in COS_PAIRS):
                    TOT.setdefault(f"{v}@{t}", []).append(total_direction(H, L, v, clean).astype(np.float32))
            res["var"][v][t] = o
    cosv = lambda a_, b_: float(a_ @ b_ / (np.linalg.norm(a_) * np.linalg.norm(b_) + 1e-30))
    res["cos"] = {f"{p} ~ {q}": [cosv(TOT[p][k].astype(np.float64), TOT[q][k].astype(np.float64)) for k in range(len(layers))] for p, q in COS_PAIRS}
    json.dump(res, open(out_path, "w"))
    return res


def report(res):
    layers = res["layers"]
    print(f"{res['n']} prompts; accuracy {res['accuracy']:.3f}; groups with all 16 right {res['groups_all_right']} of {res['n_groups']}; "
          + " ".join(f"{f} {a:.2f}" for f, a in res["acc_by_form"].items()), flush=True)
    ks = list(range(0, len(layers), max(1, len(layers) // 10)))
    print("layers " + " ".join(str(layers[k]) for k in ks))
    for v in res["var"]:
        for t, o in res["var"][v].items():
            print(f"{v} at {t:8s} one threshold " + " ".join(f"{o['auc'][k]:.2f}" for k in ks)
                  + "   own gate (AND word) " + " ".join(f"{o['share']['AND']['AND'][k]:.2f}" for k in ks)
                  + "   own gate (OR word) " + " ".join(f"{o['share']['OR']['OR'][k]:.2f}" for k in ks)
                  + "   t (AND word) " + " ".join(f"{o['t']['AND'][k]:+.2f}" for k in ks)
                  + "   t (OR word) " + " ".join(f"{o['t']['OR'][k]:+.2f}" for k in ks)
                  + "   own gate where open (AND, OR) " + " ".join(f"{o['share_open']['AND'][k]:.2f}" for k in ks) + " / " + " ".join(f"{o['share_open']['OR'][k]:.2f}" for k in ks)
                  + "   same as own " + " ".join(f"{o['cos_own'][k]:+.2f}" for k in ks), flush=True)


def selftest(d=96, seed=0):
    """Made-up states with the real layout: a base that depends on the three gate words, a code for each input line,
    and the two inner variables and the output each stored as a value on one direction (lengths 3, 2 and 2.5; all
    planted vectors orthogonal).  The analysis must find all three variables: own-gate share 1, one threshold 1, t 0
    under AND and 1 under OR, gaps equal to the planted lengths, and the planted directions themselves."""
    import tempfile
    rng = np.random.default_rng(seed)
    cs, meta = all_circuits()
    L = Layout(meta)
    unit = lambda v: v / np.linalg.norm(v)
    Q = np.linalg.qr(rng.standard_normal((d, 12)))[0].T        # 12 orthonormal vectors
    d1, d2, d3 = 3.0 * Q[0], 2.0 * Q[1], 2.5 * Q[2]            # the values of v1, v2 and the output
    lines = 0.7 * Q[3:7]
    word = {(k, w): 0.5 * Q[7 + k] * (1 if w == "AND" else -1) for k in range(3) for w in WORDS}
    H = np.stack([word[(0, m["g1"])] + word[(1, m["g2"])] + word[(2, m["g3"])] for m in meta]) + L.vals @ lines \
        + np.outer(L.v1, d1) + np.outer(L.v2, d2) + np.outer(L.out, d3)
    ok = True
    with tempfile.TemporaryDirectory() as tmp:
        shape = (L.n, 2, d)
        for t in TOKENS:
            X = np.memmap(os.path.join(tmp, t + ".f16"), dtype=np.float16, mode="w+", shape=shape)
            X[:] = H[:, None, :].astype(np.float16); X.flush()
        ld = np.where(L.out == 1, 1.0, -1.0)
        json.dump(dict(tokens=list(TOKENS), layers=[0, 1], shape=list(shape), ld=ld.tolist(), texts=[c.text() for c in cs]),
                  open(os.path.join(tmp, "info.json"), "w"))
        res = analyse(tmp, os.path.join(tmp, "out.json"))
        info, X = open_acts(tmp)
        for v, dv in (("v1", d1), ("v2", d2), ("out", d3)):
            t = VAR_TOKENS[v][1]
            o = res["var"][v][t]
            U, gap, _ = directions(X, L, v, [t], [0, 1])
            got = dict(own_and=o["share"]["AND"]["AND"][0], own_or=o["share"]["OR"]["OR"][0], other_and=o["share"]["AND"]["OR"][0],
                       auc=o["auc"][0], t_and=o["t"]["AND"][0], t_or=o["t"]["OR"][0], gap=float(gap[t][:, 0].mean()),
                       cos=float(np.mean(U[t][:, 0] @ unit(dv))))
            good = (abs(got["own_and"] - 1) < 0.01 and abs(got["own_or"] - 1) < 0.01 and abs(got["other_and"] - 1 / 9) < 0.01 and got["auc"] > 0.999
                    and abs(got["t_and"]) < 0.01 and abs(got["t_or"] - 1) < 0.01 and abs(got["gap"] - np.linalg.norm(dv)) < 0.01 and got["cos"] > 0.999)
            ok &= good
            print(f"{'PASS' if good else 'FAIL'}  planted value of {v} on one direction of length {np.linalg.norm(dv):g}, next to the values of the "
                  f"other variable and of the output: " + ", ".join(f"{k} {x:.3f}" for k, x in got.items()))
            if v == "out":
                continue
            # without `clean` the direction is a mix with what is computed from the variable
            Um, _, _ = directions(X, L, v, [t], [0, 1], clean=False)
            mix = float(np.mean(Um[t][:, 0] @ unit(dv)))
            good = mix < 0.97
            ok &= good
            print(f"{'PASS' if good else 'FAIL'}  the same from all prompts: cosine with the planted direction {mix:.3f} (below 1: the later "
                  f"variables' directions are mixed in)")
    # the operand's own code overlaps the value's direction: the plain read-off moves with the operand, the other does not
    e_c = 1.5 * (0.6 * unit(d2) + 0.8 * Q[10])
    H2 = H + np.outer(L.cv, e_c)
    U, gap, _ = held_out(H2, L, "v2")
    al = along(H2, L, "v2", U, gap)
    U2, gap2, cs2 = held_out_ortho(H2, L, "v2")
    al2 = along(H2, L, "v2", U2, gap2)
    want = 1.0 - 0.54 / 5.61                      # cells 0, 0.9, 0, 2.9 along the planted direction under an AND
    good = (abs(al["share"]["AND"] - want) < 0.02 and al["cells"]["AND"][1] > 0.25 and abs(al2["share"]["AND"] - 1) < 0.01
            and abs(al2["share"]["OR"] - 1) < 0.01 and al2["auc"] > 0.999 and max(abs(x) for x in al2["cells"]["AND"][:3]) < 0.05
            and abs(al2["cells"]["AND"][3] - 1) < 0.05 and min(al2["cells"]["OR"][1:]) > 0.95)
    ok &= good
    print(f"{'PASS' if good else 'FAIL'}  the code of v2's operand c overlaps the direction of v2's value: along the plain direction the share "
          f"under an AND is {al['share']['AND']:.3f} (expected {want:.3f}) and c alone moves the read-off by {al['cells']['AND'][1]:.2f} of a gap; "
          f"with the operands' codes projected out the shares are {al2['share']['AND']:.3f} and {al2['share']['OR']:.3f} and the cells under an AND "
          + " ".join(f"{x:+.2f}" for x in al2["cells"]["AND"])
          + " (the made-up states also give each input line a code of its own, which the other placements cannot remove: hence not exactly 0, 0, 0, 1)")
    # states without such an overlap: the two directions give the same
    U2, gap2, _ = held_out_ortho(H, L, "v2")
    al2 = along(H, L, "v2", U2, gap2)
    good = abs(al2["share"]["AND"] - 1) < 0.01 and abs(al2["share"]["OR"] - 1) < 0.01 and float(np.mean(U2 @ unit(d2))) > 0.999
    ok &= good
    print(f"{'PASS' if good else 'FAIL'}  without the overlap the direction with the operands' codes projected out is the planted one: "
          f"cosine {float(np.mean(U2 @ unit(d2))):.4f}, shares {al2['share']['AND']:.3f} and {al2['share']['OR']:.3f}")
    # a negative case: v2's token holds a count of v2's operands next to the value (v1 + c + v2 along the planted
    # direction).  One threshold still separates the value over both gate words, and the share stays below a value's:
    # the cells along the direction are 0, 1, 1, 3 under an AND and 0, 2, 2, 3 under an OR, so 1 - (2/3) / 4.75 = 0.860
    H3 = H + np.outer(L.v1 + L.cv, d2)
    U3, gap3, _ = held_out(H3, L, "v2")
    al3 = along(H3, L, "v2", U3, gap3)
    want3 = 1.0 - (2.0 / 3.0) / 4.75
    good = (al3["auc"] > 0.999 and abs(al3["share"]["AND"] - want3) < 0.01 and abs(al3["share"]["OR"] - want3) < 0.01
            and abs(al3["cells"]["AND"][1] - 3.0 / 7.0) < 0.02 and abs(al3["cells"]["OR"][1] - 6.0 / 7.0) < 0.02)
    ok &= good
    print(f"{'PASS' if good else 'FAIL'}  a count of v2's operands next to v2's value: one threshold {al3['auc']:.3f} (1 expected) and shares "
          f"{al3['share']['AND']:.3f} and {al3['share']['OR']:.3f} ({want3:.3f} expected, below the 0.9 asked of a stored value); the fresh input "
          f"alone moves the read-off by {al3['cells']['AND'][1]:.2f} of a gap under an AND and {al3['cells']['OR'][1]:.2f} under an OR (0.43 and 0.86 expected)")
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def parse(item, last):
    rand = item.startswith("rand:")
    if rand:
        item = item[5:]
    v, rest = item.split("@")
    toks, lay = rest.split(":")
    l0, l1 = (lay.split("-") + [None])[:2]
    return rand, v, toks.split("+"), int(l0), (last if l1 is None else int(l1))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--do", required=True, choices=["states", "analyse", "edit", "selftest"])
    ap.add_argument("--model", default=""); ap.add_argument("--acts", default=""); ap.add_argument("--out", default="")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--first_layer", type=int, default=16); ap.add_argument("--conds", default="")
    ap.add_argument("--stride", type=int, default=1); ap.add_argument("--offset", type=int, default=0)
    ap.add_argument("--limit", type=int, default=0); ap.add_argument("--seed", type=int, default=0)
    a = ap.parse_args()
    if a.do == "selftest":
        sys.exit(0 if selftest() else 1)
    if a.do == "analyse":
        report(analyse(a.acts, a.out))
        return
    import torch
    from prompts import make_prefix, circuit_block
    from lm import LM
    from lm_tools import default_shots, circuit_positions
    t0 = time.time()
    cs, meta = all_circuits()
    assert len({c.text() for c in cs}) == len(cs) == 768
    L = Layout(meta)
    lm = LM(a.model, threads=a.threads)
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    NL = lm.n_layers
    texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
    pos_all = circuit_positions(lm, cs)
    tok = {t: [token_of(pos_all[i], t) for i in range(L.n)] for t in TOKENS}

    def run_one(i, cache=None, edits=None):
        """-> the logit difference and, with cache, the states [layers, saved tokens, d] of prompt i."""
        kw = {}
        if cache is not None:
            kw.update(cache=cache, keep=[[tok[t][i] for t in TOKENS]])
        if edits:
            kw.update(edits=[edits])
        o = lm.run([texts[i]], **kw)
        return float(o["ld"][0]), (o["resid"][0].float().numpy() if cache is not None else None)

    if a.do == "states":
        layers = list(range(a.first_layer, NL - 1))            # the last layer is computed at the answer token only
        os.makedirs(a.acts, exist_ok=True)
        idx = list(range(len(cs)))[:a.limit or None]
        shape = (len(cs), len(layers), lm.d_model)
        X = {t: np.memmap(os.path.join(a.acts, t + ".f16"), dtype=np.float16, mode="w+", shape=shape) for t in TOKENS}
        ld = np.full(len(cs), np.nan)
        for i in idx:
            ld[i], h = run_one(i, cache=layers)
            for q, t in enumerate(TOKENS):
                X[t][i] = h[:, q].astype(np.float16)
            if (i + 1) % 96 == 0:
                print(f"{i + 1} prompts ({time.time() - t0:.0f}s)", flush=True)
        for t in X:
            X[t].flush()
        info = dict(tokens=list(TOKENS), layers=layers, shape=list(shape), ld=[None if np.isnan(v) else float(v) for v in ld],
                    texts=[c.text() for c in cs], args=vars(a), seconds=time.time() - t0)
        json.dump(info, open(os.path.join(a.acts, "info.json"), "w"))
        if hasattr(lm, "close"):
            lm.close()
        if not a.limit:
            res = analyse(a.acts, a.out)
            report(res)
        return

    # ---- edit
    info, X = open_acts(a.acts)
    assert info["texts"] == [c.text() for c in cs], "the saved states are not those of these prompts"
    layers = info["layers"]; k_of = {l: k for k, l in enumerate(layers)}
    ld = np.array(info["ld"], dtype=np.float64)
    pts = np.where(ld == 0, 0.5, (ld > 0) == (L.out == 1))
    U, gap = {}, {}
    for v in VARS:
        U[v], gap[v], _ = directions(X, L, v, VAR_TOKENS[v], layers)
    print(f"directions from {a.acts} ({time.time() - t0:.0f}s)", flush=True)
    idx = list(range(L.n))[a.offset::a.stride]
    if a.limit:
        idx = idx[:a.limit]
    diff = float(np.max(np.abs(np.array([run_one(i)[0] for i in idx[:6]]) - ld[idx[:6]])))
    print(f"unedited, {len(idx[:6])} prompts: largest difference from the saved logit differences {diff:.4f}", flush=True)
    assert diff < 0.05, "the model does not reproduce the saved run"
    rng = np.random.default_rng(a.seed)
    R = {t: rng.standard_normal((len(layers), lm.d_model)) for t in TOKENS}
    res = dict(args=vars(a), n=L.n, used=idx, layers=layers, ld=ld.tolist(), unedited_max_diff=diff, accuracy=float(pts.mean()),
               meta=[dict(g1=m["g1"], g2=m["g2"], g3=m["g3"], v1=int(m["v1"]), v2=int(m["v2"]), out=int(m["out"]),
                          c=int(L.cv[i]), d=int(L.dv[i])) for i, m in enumerate(meta)], conds={})
    for item in [c for c in a.conds.split(",") if c]:
        rand, v, toks, l0, l1 = parse(item, layers[-1])
        assert all(t in VAR_TOKENS[v] for t in toks) and l0 in k_of and l1 in k_of, item
        val = L.var[v]["val"]
        sign = 1.0 - 2.0 * val                                   # +1: the edit writes the value 1
        new = np.full(L.n, np.nan)
        reads = [(w, t) for w in VARS for t in VAR_TOKENS[w]]
        q_of = {t: q for q, t in enumerate(TOKENS)}
        moved = {f"{w}@{t}": np.full((L.n, len(layers)), np.nan) for w, t in reads}
        for n_done, i in enumerate(idx):
            j = L.place_of[i]
            edits = []
            for t in toks:
                for l in range(l0, l1 + 1):
                    k = k_of[l]
                    u = U[v][t][j, k].astype(np.float64)
                    if rand:
                        r = R[t][k] - (R[t][k] @ u) * u
                        u = r / np.linalg.norm(r)
                    x0 = float(np.asarray(X[t][i, k], dtype=np.float64) @ u)
                    edits.append((l, tok[t][i], "proj", (torch.from_numpy(u[None].astype(np.float32)),
                                                         torch.tensor([x0 + sign[i] * gap[v][t][j, k]], dtype=torch.float32))))
            new[i], hh = run_one(i, cache=layers, edits=edits)
            for w, t in reads:
                h = hh[:, q_of[t]].astype(np.float64)
                Uw = U[w][t][j].astype(np.float64)
                x_new = np.einsum("ld,ld->l", h, Uw)
                x_old = np.einsum("ld,ld->l", np.asarray(X[t][i], dtype=np.float64), Uw)
                moved[f"{w}@{t}"][i] = (x_new - x_old) / gap[w][t][j]
            if (n_done + 1) % 64 == 0:
                print(f"  {item}: {n_done + 1} of {len(idx)} ({time.time() - t0:.0f}s)", flush=True)
        # what the circuit says: the variable flipped, everything downstream recomputed
        exp_v2, exp_out = np.zeros(L.n), np.zeros(L.n)
        for i, m in enumerate(meta):
            if v == "out":                                       # the output itself is written: nothing upstream changes
                exp_out[i] = 1 - 2 * m["out"]
                continue
            if v == "v1":
                v2n = GATE_FN[m["g2"]](1 - m["v1"], int(L.cv[i]))
            else:
                v2n = 1 - m["v2"]
            exp_v2[i] = v2n - m["v2"]
            exp_out[i] = GATE_FN[m["g3"]](v2n, int(L.dv[i])) - m["out"]
        used = np.array(idx)
        shift = new[used] - ld[used]
        summ = {}
        for name, e in (("answer should change", exp_out[used] != 0), ("answer should stay", exp_out[used] == 0)):
            s = used[e]
            if not len(s):
                continue
            sh = (new[s] - ld[s]) * np.where(exp_out[s] != 0, exp_out[s], sign[s])
            ok = s[pts[s] == 1]
            summ[name] = dict(n=int(len(s)), shift=float(sh.mean()), se=float(sh.std(ddof=1) / np.sqrt(len(s))),
                              n_right=int(len(ok)), sign_changed=float(np.mean((new[ok] > 0) != (ld[ok] > 0))) if len(ok) else float("nan"),
                              as_circuit=float(np.mean((new[s] > 0) == ((L.out[s] + exp_out[s]) == 1))))
        # the answer by what should happen to v2 as well (v1 edits): v2 should change but the answer should not, etc.
        by = {}
        for e2 in (-1, 0, 1):
            for eo in (-1, 0, 1):
                s = used[(exp_v2[used] == e2) & (exp_out[used] == eo)]
                if len(s):
                    # read-offs of the edited variable: towards the value written (1 = it now reads that value);
                    # read-offs of the other variable: the raw change in units of its gap (to compare with e2)
                    by[f"v2 {e2:+d}|out {eo:+d}"] = dict(
                        n=int(len(s)), ld_shift=float((new[s] - ld[s]).mean()), sign_changed=float(np.mean((new[s] > 0) != (ld[s] > 0))),
                        moved={k_: np.nanmean(mv[s] * (sign[s][:, None] if k_.startswith(v + "@") else 1.0), 0).tolist()
                               for k_, mv in moved.items()})
        res["conds"][item] = dict(variable=v, tokens=toks, first=l0, last=l1, rand=rand, summary=summ, by_expected=by,
                                  ld_edit=[None if np.isnan(x) else float(x) for x in new],
                                  exp_v2=exp_v2.tolist(), exp_out=exp_out.tolist())
        kk = k_of[min(l1 + 4, layers[-1])]
        print(f"{item:34s} " + "  ".join(f"{k_}: shift {s_['shift']:+.2f}±{s_['se']:.2f} (n={s_['n']}), sign changed {s_['sign_changed']:.2f} of {s_['n_right']}, "
                                         f"as the circuit {s_['as_circuit']:.2f}" for k_, s_ in summ.items()) + f"   ({time.time() - t0:.0f}s)", flush=True)
        for key_, b in by.items():
            print(f"    {key_}: n={b['n']}, ld shift {b['ld_shift']:+.2f}, sign changed {b['sign_changed']:.2f}; read-offs at the last kept layer: "
                  + " ".join(f"{k_} {b['moved'][k_][kk]:+.2f}" for k_ in ("v1@g1_nl", "v1@v1_use", "v2@g2_nl", "v2@v2_use", "v2@g3_nl", "out@ans_colon"))
                  + f" (layer {layers[kk]})", flush=True)
        json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
