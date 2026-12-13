"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  the two routes of the operands (a, b) to the answer, crossed.

lm_depth2_swap.py shows that only part of the effect of (a, b) on the answer passes through the gate lines; the rest
reaches the answer tokens straight from the input lines.  This script asks what each route computes.  In a cell
(form, placement of the middle gate, value of c) every one of the four assignments x of (a, b) is run with the states
of all tokens of both gate lines, at every layer, taken from the unedited run of every assignment y.  So the input
lines (and everything the answer tokens read from them) say x, and the gate lines say y: a 4 x 4 table of the logit
difference per cell, whose diagonal is the unedited model.

Read as a two-way layout, the table gives
    direct(x)  = mean over y of ld(x, y) - grand mean     what the answer gets from the input lines, gate lines averaged out
    lines(y)   = mean over x of ld(x, y) - grand mean     what it gets through the gate lines
    the rest   = ld - grand mean - direct - lines         how far the two do not add up
and for each route its profile over the number of operands at 1 (0, 1, 2): a route that carries the middle gate's
value gives a step at the gate's threshold (the one-operand mean sits at the no-operand mean under AND, at the
two-operand mean under OR: t = 0 and 1), a route that carries a count gives a ramp (t = 0.5).

Only the cells where the last gate lets the middle gate through are run unless --hidden 1 (in the others the
circuit's answer does not depend on (a, b)); --hidden 2 runs only those others.

--conds  crosses something smaller than the two gate lines, in the notation of lm_depth2_swap.py
(kind@tokens:first layer, joined by commas; kinds full, Dproj, Dfix, rest), each condition with its own table:
    Dproj@arg2+nl+use:26   only the coordinate along the held-out direction D of the middle gate's value, at the
                           three tokens, from layer 26 on, is set to what it is in the unedited run of assignment y;
                           everything else is left to the model.  The columns then say what that one coordinate says.
    Iproj@midarg1:16       do(input) at a use site.  At the token that names the middle gate's first operand (midarg1;
                           arg2: its second operand), from layer 16 on, the coordinate along the direction of "the value
                           of the named input" is set to what it is in the prompt with that operand flipped and the other
                           operand unchanged.  The direction is taken from ANOTHER use site and ANOTHER variable: the
                           effect of c's value on the token that names c in the last gate's line (mean state with c = 1
                           minus mean with c = 0), summed over the placements in which c is another input line than the
                           one named at the edited token (8 of the 12; they include the edited prompt's own placement,
                           so the direction is held out by input line, not by prompt).  Only the four flips per cell are run.  Stored next to the logit
                           difference: the read-off of the middle gate's value (the coordinate along its held-out
                           direction D) at the newline of the gate's line and at the token naming the gate in the last
                           line, at a few later layers, in units of the gap between the gate's two values.
    Iset@midarg1:16        the same flips with the whole state of the token taken from the flipped prompt
    Istep@midarg1:16       the same flips with a fixed step: the coordinate is set to the prompt's own value plus (the
                           operand goes from 0 to 1) or minus the gap of that coordinate between an input at 1 and at 0,
                           taken like the direction from c's token (the same placements as the direction).  What is written then
                           does not depend on the other operand or on the gate word, which the flipped prompt's
                           coordinate can (at the second operand's token the state already knows both operands).
    Irand@midarg1:16       the control for Istep: the same step with the same signs along a random direction that is
                           orthogonal to the input-value direction of every edited layer; one direction per operand and
                           placement (--seed), held over the layers, so the state is displaced by one step throughout
    Irandl@midarg1:16      the same with a new random direction at every layer, each orthogonal to that layer's
                           input-value direction; the displacements of the layers add up, so this control is larger
                           than the edit.  The step grows with the layer, so the sum is less than the square root of
                           the number of layers: in the 14B model 2.2 steps of the layer reached after 15 layers and
                           4.1 after 31 ("carried_steps" in the result file)
For the do(input) conditions the result also keeps, per flip, the difference of the coordinate between the flipped
prompt and the prompt at the edited token ("step_real") and the difference that the edit writes ("step_written").
With a coordinate the diagonal is run as well in the first cells (a coordinate set to its own value must change
nothing).  The result file keeps the first condition at the top level and all of them under "by_cond".

  python src/lm_depth2_cross.py --model <gguf> --acts runs/acts/<tag>_depth2.npz --out results/lm_depth2_cross_<tag>.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from lm_depth2_classes import layout, lets_through

AB = ((0, 0), (0, 1), (1, 0), (1, 1))
OPERAND = dict(midarg1=0, arg2=1)        # the operand of the middle gate that a token names: a (first) or b (second)


def profile(v):
    """v[4] over AB -> the means by the number of operands at 1 and t (None if the ends coincide)."""
    m = [float(v[0]), float(0.5 * (v[1] + v[2])), float(v[3])]
    return dict(by_count=m, t=(m[1] - m[0]) / (m[2] - m[0]) if abs(m[2] - m[0]) > 1e-9 else None, a_minus_b=float(v[2] - v[1]))


def two_way(T):
    """T[4, 4] (rows: input lines say x; columns: gate lines say y) -> the parts of the two-way layout."""
    g = T.mean()
    direct, lines = T.mean(1) - g, T.mean(0) - g
    rest = T - g - direct[:, None] - lines[None, :]
    ss = lambda x: float((x ** 2).sum())
    tot = ss(T - g)
    return dict(grand=float(g), direct=direct.tolist(), lines=lines.tolist(), rest=rest.tolist(),
                share_direct=4 * ss(direct) / tot, share_lines=4 * ss(lines) / tot, share_rest=ss(rest) / tot,
                direct_profile=profile(direct), lines_profile=profile(lines), diag_profile=profile(np.diag(T) - np.diag(T).mean()))


def summarise(res):
    """Tables averaged over the cells of each form (and c), and their two-way parts, with the spread over cells."""
    out = {}
    cells = res["cells"]
    keys = sorted({(c["form"], c["c"]) for c in cells})
    for f, c_ in keys:
        sel = [c for c in cells if c["form"] == f and c["c"] == c_]
        T = np.mean([np.array(c["table"]) for c in sel], 0)
        e = two_way(T)
        e["table"] = T.tolist(); e["n_cells"] = len(sel); e["opens"] = bool(sel[0]["opens"])
        per = [two_way(np.array(c["table"])) for c in sel]
        for k in ("share_direct", "share_lines", "share_rest"):
            e[k + "_cells"] = [float(np.mean([p[k] for p in per])), float(np.std([p[k] for p in per], ddof=1) / np.sqrt(len(per)))]
        for k in ("direct_profile", "lines_profile"):
            ts = [p[k]["t"] for p in per if p[k]["t"] is not None]
            e[k]["t_cells"] = [float(np.median(ts)), float(np.percentile(ts, 25)), float(np.percentile(ts, 75))] if ts else None
        out[f"{f}|c={c_}"] = e
    return out


def summarise_do(rc):
    """do(input) at a use site: by form and by (operands at 1 in the prompt -> after the flip), the shift of the logit
    difference and of the read-offs of the middle gate's value, with what the really flipped prompt does."""
    out = {}
    cells = rc["cells"]
    for f, c_ in sorted({(c["form"], c["c"]) for c in cells}):
        sel = [c for c in cells if c["form"] == f and c["c"] == c_]
        g1 = f.split(">")[0]
        val = lambda ab: (ab[0] & ab[1]) if g1 == "AND" else (ab[0] | ab[1])
        e = {}
        for n0, n1 in ((0, 1), (1, 0), (1, 2), (2, 1)):
            per = []                                                         # one entry per cell: means over the flips of this kind
            for c in sel:
                T = np.array(c["table"]); rows = [d_ for d_ in c["do"] if sum(AB[d_["x"]]) == n0 and sum(AB[d_["y"]]) == n1]
                if not rows:
                    continue
                r0 = c["read0"]
                per.append(dict(
                    step={k_: np.mean([np.array(d_[k_]) * (1 if n1 > n0 else -1) for d_ in rows], 0)    # counted in the direction of the flip
                          for k_ in ("step_real", "step_written") if k_ in rows[0]},
                    shift=np.mean([d_["ld"] - T[d_["x"], d_["x"]] for d_ in rows]), real=np.mean([T[d_["y"], d_["y"]] - T[d_["x"], d_["x"]] for d_ in rows]),
                    read={t: np.mean([np.array(d_["read"][t]) - np.array(r0[t][d_["x"]]) for d_ in rows], 0) for t in r0},
                    read_real={t: np.mean([np.array(r0[t][d_["y"]]) - np.array(r0[t][d_["x"]]) for d_ in rows], 0) for t in r0}))
            if not per:
                continue
            se = lambda v: float(np.std(v, ddof=1) / np.sqrt(len(v))) if len(v) > 1 else float("nan")
            sh, re = np.array([p_["shift"] for p_ in per]), np.array([p_["real"] for p_ in per])
            e[f"{n0}>{n1}"] = dict(
                n_cells=len(per), gate_changes=bool(val((1,) * n0 + (0,) * (2 - n0)) != val((1,) * n1 + (0,) * (2 - n1))),
                shift=[float(sh.mean()), se(sh)], real=[float(re.mean()), se(re)], ratio=float(sh.sum() / re.sum()) if abs(re.sum()) > 1e-9 else None,
                step={k_: np.mean([p_["step"][k_] for p_ in per], 0).tolist() for k_ in per[0]["step"]},
                read={t: [np.mean([p_["read"][t] for p_ in per], 0).tolist(), (np.std([p_["read"][t] for p_ in per], 0, ddof=1) / np.sqrt(len(per))).tolist()] for t in per[0]["read"]},
                read_real={t: np.mean([p_["read_real"][t] for p_ in per], 0).tolist() for t in per[0]["read"]})
        out[f"{f}|c={c_}"] = e
    return out


def selftest():
    """Made-up tables with known parts."""
    ok = True
    val = lambda g: np.array([float(a & b) if g == "AND" else float(a | b) for a, b in AB])
    cnt = np.array([float(a + b) for a, b in AB])
    for name, T, want in (
            ("the gate lines carry an AND value, the direct route a count", 3.0 * val("AND")[None, :] + 1.0 * cnt[:, None], (0.5, 0.0)),
            ("the gate lines carry an OR value, the direct route an OR value", 2.0 * val("OR")[None, :] + 2.0 * val("OR")[:, None], (1.0, 1.0)),
            ("only the direct route, a count", 0.0 * val("OR")[None, :] + cnt[:, None], (0.5, None))):
        e = two_way(T + 0.7)
        got = (e["direct_profile"]["t"], e["lines_profile"]["t"])
        good = all((w is None and (g is None or e["share_lines"] < 1e-12)) or (w is not None and g is not None and abs(g - w) < 1e-9) for g, w in zip(got, want)) \
            and e["share_rest"] < 1e-12 and abs(e["share_direct"] + e["share_lines"] - 1) < 1e-9
        ok &= good
        print(f"{'PASS' if good else 'FAIL'}  {name}: t of the direct route {got[0]}, of the gate lines {got[1]}; shares {e['share_direct']:.3f} {e['share_lines']:.3f} {e['share_rest']:.3f}")
    T = np.outer(cnt, val("AND"))                               # a product: nothing additive about it beyond the margins
    e = two_way(T)
    good = e["share_rest"] > 0.05
    ok &= good
    print(f"{'PASS' if good else 'FAIL'}  a product of the two routes leaves a rest: share {e['share_rest']:.3f}")
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def read_layers(NL):
    return sorted({NL * 7 // 12, NL * 5 // 8, NL * 17 // 24, NL * 5 // 6})


def input_directions(z, L, lmin, NL, seed=0, random=False):
    """The direction of "the value of the named input", from the token naming c in the last line, for the layers lmin to
    NL - 2:  UI [operand, placement, layer, d] (unit), GI [operand, placement, layer] the gap of the coordinate between
    an input at 1 and at 0, and for the controls RI: random unit directions of the same shape (Irand: one per operand
    and placement, orthogonal to the input's direction of every edited layer; Irandl: a new one at every layer,
    orthogonal to that layer's input direction)."""
    Xc = z["X_c_use"]
    line_c = lambda p_: ({0, 1, 2} - {p_[0], p_[1]}).pop()
    UI = np.zeros((2, len(L.places), NL, Xc.shape[2]), dtype=np.float32)
    GI = np.zeros((2, len(L.places), NL))                            # the gap of the coordinate between an input at 1 and at 0
    for l in range(lmin, NL - 1):
        eff = []
        for p_ in L.places:
            i_ = np.concatenate([L.sel[(f, p_)] for f in L.two])
            H = Xc[i_, l].astype(np.float64)
            eff.append(H[L.cv[i_] == 1].mean(0) - H[L.cv[i_] == 0].mean(0))
        for j_, p_ in enumerate(L.places):
            for w in (0, 1):                                        # w = 0: the line that a names; 1: the line that b names
                inc = [e_ for e_, q_ in zip(eff, L.places) if line_c(q_) != p_[w]]
                v = sum(inc)
                UI[w, j_, l] = v / np.linalg.norm(v)
                GI[w, j_, l] = np.linalg.norm(v) / len(inc)         # the mean of the summed effects' projections
    RI = {}                                                         # random directions for the controls
    if random:
        rng = np.random.default_rng(seed)
        RI["Irand"] = np.zeros_like(UI); RI["Irandl"] = np.zeros_like(UI)
        for w in (0, 1):
            for j_ in range(len(L.places)):
                Q = np.linalg.qr(UI[w, j_, lmin:NL - 1].astype(np.float64).T)[0]      # the span of the edited layers' directions
                g = rng.standard_normal(Xc.shape[2]); g -= Q @ (Q.T @ g)
                RI["Irand"][w, j_, :] = (g / np.linalg.norm(g)).astype(np.float32)   # one direction, the same at every layer
                for l in range(lmin, NL - 1):
                    u_ = UI[w, j_, l].astype(np.float64)
                    g = rng.standard_normal(Xc.shape[2]); g -= (g @ u_) * u_
                    RI["Irandl"][w, j_, l] = (g / np.linalg.norm(g)).astype(np.float32)
    return UI, GI, RI


def carried_steps(kind, w, l0, NL, UI, GI, RI, at):
    """How far a fixed-step edit displaces the state, if every layer's addition were carried on unchanged by the later
    layers: at each layer the coordinate along that layer's direction is set to its own value plus the step, so the
    edit adds (step - what the earlier additions already have along the direction) times the direction.  Returned: the
    length of the summed additions at the layers `at` and at the last edited layer, in units of that layer's step, mean
    over the placements.  One direction held over the layers gives 1; directions that turn give more."""
    D = RI[kind] if kind in ("Irand", "Irandl") else UI
    out = {}
    for j in range(UI.shape[1]):
        d = np.zeros(UI.shape[3])
        for l in range(l0, NL - 1):
            u = D[w, j, l].astype(np.float64)
            d = d + (GI[w, j, l] - d @ u) * u
            if l in at or l == NL - 2:
                out.setdefault(l, []).append(float(np.linalg.norm(d) / GI[w, j, l]))
    return {str(l): float(np.mean(v)) for l, v in out.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=""); ap.add_argument("--acts", default="")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--forms", default="AND>OR,OR>AND")
    ap.add_argument("--hidden", type=int, default=0, help="1: also the cells where the last gate hides the middle gate; 2: only those"); ap.add_argument("--limit", type=int, default=0, help="only the first cells (a test)")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", default="")
    ap.add_argument("--selftest", type=int, default=0); ap.add_argument("--reanalyse", type=int, default=0)
    ap.add_argument("--conds", default="", help="what is crossed instead of both gate lines, e.g. Dproj@arg2+nl+use:26")
    ap.add_argument("--seed", type=int, default=0, help="for the random directions of Irand and Irandl")
    ap.add_argument("--sizes_only", type=int, default=0, help="1: write the carried-on size of the fixed-step edits into an existing result file (no model)")
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    if a.sizes_only:
        res = json.load(open(a.out))
        z = np.load(a.acts, allow_pickle=True)
        assert res["args"]["acts"] == a.acts, "the result file was made from other saved states"
        L = layout(z); NL = res["n_layers"]
        items = {item: (item.split("@")[0], item.split("@")[1].split(":")[0], int(item.split(":")[1])) for item in res["by_cond"]}
        fixed = {item: v for item, v in items.items() if v[0] in ("Istep", "Irand", "Irandl")}
        lmin = min(v[2] for v in items.values() if v[0][0] == "I")
        UI, GI, RI = input_directions(z, L, lmin, NL, res["args"].get("seed", 0), any(v[0] in ("Irand", "Irandl") for v in fixed.values()))
        for item, (k_, name_, l0_) in fixed.items():
            res["by_cond"][item]["carried_steps"] = carried_steps(k_, OPERAND[name_], l0_, NL, UI, GI, RI, read_layers(NL))
            print(item, res["by_cond"][item]["carried_steps"])
        json.dump(res, open(a.out, "w"))
        return
    if a.reanalyse:
        res = json.load(open(a.out))
        res["summary"] = {} if res.get("by_cond") and next(iter(res["by_cond"].values())).get("do") else summarise(res)
        for r_ in res.get("by_cond", {}).values():
            r_["summary"] = summarise_do(r_) if r_.get("do") else summarise(r_)
        json.dump(res, open(a.out, "w")); report(res); return
    import torch
    from prompts import make_prefix, circuit_block
    from lm import LM
    from lm_tools import default_shots, circuit_positions
    from lm_depth2_forms import all_circuits
    from lm_depth2_swap import token_sets
    t0 = time.time()
    z = np.load(a.acts, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]], "the saved file is not of these prompts"
    ld = z["ld"].astype(np.float64)
    L = layout(z)
    cells = []
    for f in L.two:
        for p in L.places:
            for c_ in (0, 1):
                opens = lets_through(f[1], c_)
                if (not opens and not a.hidden) or (opens and a.hidden == 2):
                    continue
                idx = [int(i) for i in L.sel[(f, p)] if L.cv[i] == c_]
                by = {(int(L.av[i]), int(L.bv[i])): i for i in idx}
                cells.append(dict(form=f"{f[0]}>{f[1]}", place=list(p), c=c_, opens=bool(opens), prompts=[by[ab] for ab in AB]))
    if a.limit:
        cells = cells[:a.limit]
    lm = LM(a.model, threads=a.threads)
    lm.cache_dtype = torch.float32
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    NL = lm.n_layers
    layers = list(range(NL - 1))
    texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
    pos = circuit_positions(lm, cs)
    res = dict(args=vars(a), n_layers=NL, cells=[], max_ld_diff=0.0)
    conds = [c for c in a.conds.split(",") if c]
    if conds:                                                               # held-out directions of the middle gate's value
        from lm_depth2_classes import cv_directions
        from lm_depth2_swap import DTOK
        parsed = {}
        for item in conds:
            kind, rest_ = item.split("@"); names, l0 = rest_.split(":")
            assert kind in ("full", "Dproj", "Dfix", "rest", "Iproj", "Iset", "Istep", "Irand", "Irandl"), item
            parsed[item] = (kind, names.split("+"), int(l0))
            assert kind[0] != "I" or all(n_ in OPERAND for n_ in parsed[item][1]), item
        U = {n_: cv_directions(z, DTOK[n_], "D")[0] for k_, ns, _ in parsed.values() if k_ in ("Dproj", "Dfix", "rest") for n_ in ns}
        res["by_cond"] = {item: dict(cells=[], own_value_max_change=0.0, do=k_[0] == "I") for item, (k_, _, _) in parsed.items()}
        if any(k_[0] == "I" for k_, _, _ in parsed.values()):
            lmin = min([l0 for k_, _, l0 in parsed.values() if k_[0] == "I"])
            UI, GI, RI = input_directions(z, L, lmin, NL, a.seed, any(k_ in ("Irand", "Irandl") for k_, _, _ in parsed.values()))
            # read-offs of the middle gate's value downstream of the edit
            READ_L = read_layers(NL)
            UD = {t: cv_directions(z, DTOK[t], "D")[:2] for t in ("nl", "use")}
            res["read_layers"] = READ_L
            for item, (k_, names_, l0_) in parsed.items():
                if k_ in ("Istep", "Irand", "Irandl"):
                    res["by_cond"][item]["carried_steps"] = carried_steps(k_, OPERAND[names_[0]], l0_, NL, UI, GI, RI, READ_L)

    def edits_for(item, x, y, st, sets_, toks, j):
        """The edits that give prompt x what `item` names from the unedited run y (st: the unedited states of the cell)."""
        kind, names, l0 = parsed[item]
        out = []
        for name in names:
            for t in sets_[name]:
                q = t - toks[0]
                for l in range(l0, NL - 1):
                    hs = st[y][l, q]
                    if kind in ("full", "Iset"):
                        out.append((l, t, "set", hs)); continue
                    u = torch.from_numpy((RI[kind][OPERAND[name], j, l] if kind in ("Irand", "Irandl") else
                                          UI[OPERAND[name], j, l] if kind[0] == "I" else U[name][j, l]).astype(np.float32))
                    if kind in ("Istep", "Irand", "Irandl"):                # the prompt's own coordinate, plus or minus the gap
                        w_ = OPERAND[name]
                        step = float(AB[y][w_] - AB[x][w_]) * float(GI[w_, j, l])
                        out.append((l, t, "proj", (u[None], ((st[x][l, q] @ u) + step)[None])))
                    elif kind in ("Dproj", "Iproj"):
                        out.append((l, t, "proj", (u[None], (hs @ u)[None])))
                    else:
                        hb = st[x][l, q]
                        inside = ((hs - hb) @ u) * u
                        out.append((l, t, "set", hb + inside if kind == "Dfix" else hs - inside))
        return out

    for n_, cell in enumerate(cells):
        P = cell["prompts"]
        sets_ = [token_sets(pos[i], meta[i]) for i in P]
        lines = [s_["midline"] + s_["outline"] for s_ in sets_]
        assert all(l_ == lines[0] for l_ in lines)
        toks = lines[0]
        st, T = [], np.zeros((4, 4))
        for k, i in enumerate(P):
            o = lm.run([texts[i]], cache=layers, keep=[toks])
            st.append(o["resid"][0].float())                                # [layers, tokens, d]
            T[k, k] = float(o["ld"][0])
            res["max_ld_diff"] = max(res["max_ld_diff"], abs(T[k, k] - ld[i]))
        if not conds:
            for x in range(4):
                for y in range(4):
                    if x == y:
                        continue
                    edits = [(l, t, "set", st[y][l, q]) for q, t in enumerate(toks) for l in layers]
                    T[x, y] = float(lm.run([texts[P[x]]], edits=[edits])["ld"][0])
            res["cells"].append(dict(cell, table=T.tolist()))
        for item in conds:
            j = L.place_of[P[0]]
            assert all(L.place_of[i] == j for i in P) and all(s_[nm] == sets_[0][nm] for s_ in sets_ for nm in parsed[item][1])
            Tc = T.copy()
            rc = res["by_cond"][item]
            if rc["do"]:                                                    # do(input): the flips of the operand named at the token
                assert len(parsed[item][1]) == 1
                w = OPERAND[parsed[item][1][0]]
                rt = [sets_[0]["nl"][0], sets_[0]["use"][0]]
                proj = lambda h, t, l: float(h.double().numpy() @ UD[t][0][j, l].astype(np.float64)) / float(UD[t][1][j, l])
                read0 = {t: [[proj(st[k][l, rt[n2] - toks[0]], t, l) for l in READ_L] for k in range(4)] for n2, t in enumerate(("nl", "use"))}
                do = []
                for x in range(4):
                    for y in ((x, x ^ (2 >> w)) if n_ < 2 else (x ^ (2 >> w),)):
                        o = lm.run([texts[P[x]]], cache=READ_L, keep=[rt], edits=[edits_for(item, x, y, st, sets_[x], toks, j)])
                        v = float(o["ld"][0])
                        h = o["resid"][0].float()
                        if x == y:                                          # own value written back: same answer, same read-offs
                            rc["own_value_max_change"] = max(rc["own_value_max_change"], abs(v - T[x, x]))
                            rc["own_read_max_change"] = max([rc.get("own_read_max_change", 0.0)] + [
                                abs(proj(h[k_, n2], t, l) - read0[t][x][k_]) for k_, l in enumerate(READ_L) for n2, t in enumerate(("nl", "use"))])
                            continue
                        qe = sets_[x][parsed[item][1][0]][0] - toks[0]         # the edited token
                        real = [float((st[y][l, qe] - st[x][l, qe]).double().numpy() @ UI[w, j, l].astype(np.float64)) for l in READ_L]
                        sgn = float(AB[y][w] - AB[x][w])
                        do.append(dict(x=x, y=y, ld=v, read={t: [proj(h[k_, n2], t, l) for k_, l in enumerate(READ_L)] for n2, t in enumerate(("nl", "use"))},
                                       step_real=real, step_written=[sgn * float(GI[w, j, l]) for l in READ_L] if parsed[item][0] in ("Istep", "Irand", "Irandl") else real))
                rc["cells"].append(dict(cell, table=T.tolist(), do=do, read0=read0))
                continue
            for x in range(4):
                for y in range(4):
                    if x == y and n_ >= 2:
                        continue
                    v = float(lm.run([texts[P[x]]], edits=[edits_for(item, x, y, st, sets_[x], toks, j)])["ld"][0])
                    if x == y:                                              # the prompt's own states or coordinates written back
                        rc["own_value_max_change"] = max(rc["own_value_max_change"], abs(v - T[x, x]))
                    else:
                        Tc[x, y] = v
            rc["cells"].append(dict(cell, table=Tc.tolist()))
        if conds:
            res["cells"] = res["by_cond"][conds[0]]["cells"]
        if (n_ + 1) % 4 == 0 or n_ + 1 == len(cells):
            res["summary"] = {} if conds and res["by_cond"][conds[0]]["do"] else summarise(res)
            for rc in res.get("by_cond", {}).values():
                rc["summary"] = summarise_do(rc) if rc["do"] else summarise(rc)
            json.dump(res, open(a.out, "w"))
            print(f"{n_ + 1}/{len(cells)} cells ({time.time() - t0:.0f}s); the unedited runs differ from the saved logit differences by at most {res['max_ld_diff']:.4f}"
                  + "".join(f"; {item}: own values written back change the logit difference by at most {rc['own_value_max_change']:.4f}"
                            + (f" and the read-offs by at most {rc['own_read_max_change']:.4f} gaps" if "own_read_max_change" in rc else "")
                            for item, rc in res.get("by_cond", {}).items()), flush=True)
    assert res["max_ld_diff"] < 0.05
    # A whole state set to itself changes nothing.  A coordinate set to its own value changes the last bits of the state,
    # and in a quantized model run by llama.cpp that alone moves the answer (see lm_noise_floor.py), so no bound is asserted.
    for item, rc in res.get("by_cond", {}).items():
        if rc["own_value_max_change"] >= 0.05:
            print(f"note: {item}: the prompt's own values written back change the logit difference by up to {rc['own_value_max_change']:.4f}; "
                  f"compare with the changes that lm_noise_floor.py measures for this model", flush=True)
    report(res)
    print(f"done in {time.time() - t0:.0f}s", flush=True)


def report(res):
    if "by_cond" in res and "summary" in res and not res.get("_inner"):
        for item, rc in res["by_cond"].items():
            if rc.get("do"):
                print(f"== do(input) at a use site: {item}; read-offs of the middle gate's value at layers {res['read_layers']}, in gaps")
                for key, e in rc["summary"].items():
                    for g, v in e.items():
                        print(f"  {key}  operands at 1 {g}  gate {'changes' if v['gate_changes'] else 'stays'}: shift {v['shift'][0]:+.2f}±{v['shift'][1]:.2f}"
                              f" (really flipped {v['real'][0]:+.2f}; ratio {'n/a' if v['ratio'] is None else format(v['ratio'], '.2f')});  newline "
                              + " ".join(f"{x_:+.2f}" for x_ in v["read"]["nl"][0]) + " (really " + " ".join(f"{x_:+.2f}" for x_ in v["read_real"]["nl"]) + ");  use "
                              + " ".join(f"{x_:+.2f}" for x_ in v["read"]["use"][0]) + " (really " + " ".join(f"{x_:+.2f}" for x_ in v["read_real"]["use"]) + ")", flush=True)
                continue
            print(f"== crossed: {item} (the columns say what this says)")
            report(dict(rc, _inner=True))
        return
    for key, e in res["summary"].items():
        f = lambda v: " ".join(f"{x:+6.2f}" for x in v)
        print(f"{key} ({e['n_cells']} cells, last gate {'open' if e['opens'] else 'hides the middle gate'}): rows = what the input lines say, columns = what the gate lines say (00 01 10 11)")
        for x, ab in enumerate(AB):
            print(f"    inputs {ab[0]}{ab[1]}: {f(e['table'][x])}")
        dp, lp, gp = e["direct_profile"], e["lines_profile"], e["diag_profile"]
        tt = lambda p: "n/a" if p["t"] is None else f"{p['t']:+.2f}"
        print(f"  shares of the variation: direct {e['share_direct']:.3f}, gate lines {e['share_lines']:.3f}, not additive {e['share_rest']:.3f}"
              f"  (per cell: {e['share_direct_cells'][0]:.3f}±{e['share_direct_cells'][1]:.3f}, {e['share_lines_cells'][0]:.3f}±{e['share_lines_cells'][1]:.3f}, {e['share_rest_cells'][0]:.3f}±{e['share_rest_cells'][1]:.3f})")
        print(f"  by the number of operands at 1:  direct {f(dp['by_count'])} (t {tt(dp)})   gate lines {f(lp['by_count'])} (t {tt(lp)})   unedited {f(gp['by_count'])} (t {tt(gp)})", flush=True)


if __name__ == "__main__":
    main()
