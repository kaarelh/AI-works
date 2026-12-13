"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  states of chosen tokens are taken from the same prompt with
other operands of the middle gate (a source prompt in which the middle gate has the other value), and the answer and
the read-offs at later tokens are compared with the unedited base and source prompts.

Why.  lm_depth2_dir.py moves one coordinate, the held-out read-off direction D of the middle gate's value.  This
script gives the reference for it: what the answer does when the WHOLE state of the same tokens is the source's, and
how that splits into the coordinate along D and the rest of the state.  It also gives the routes: how much of the
effect of the middle gate's operands on the answer passes through the gate lines at all.

Pairs.  In a cell (form, placement of the middle gate, value of c) the four assignments of (a, b) give the middle gate
one value three times and the other value once (AND: 1 only for (1,1); OR: 0 only for (0,0)).  A pair is that odd
assignment and one of the other three, rotating over the cells, so the two prompts differ in one input in two thirds
of the pairs and in both inputs in one third.  Each pair is run in both directions (base <- source).  The answers of
base and source differ where the last gate lets the middle gate through ("open") and agree where it hides it.

Conditions, written  kind@tokens:first[-last]  (layers from 0; without `last` up to the last layer but one, since the
last layer is computed at the answer token only):
    kind    full    the state of the tokens is set to the source's state (same token, same layer)
            Dfix    the coordinate along D is the source's; the rest of the state is held at the base's unedited state
            rest    everything but the coordinate along D is the source's; that coordinate is held at the base's
            Dproj   the coordinate along D is set to the source's; the rest of the state is left to the model
            Vfix, Vrest, Vproj   the same with V in place of D: the held-out direction of the value under the prompt's own
                    gate word (VA for an AND in the middle, VO for an OR; lm_depth2_classes.py)
            Gfix, Grest, Gproj   the same with the plane of VA and VO (two coordinates; it contains D)
            Ofix, Orest, Oproj   the same with the held-out read-off direction of the LAST gate's value (the output),
                    which exists at the answer tokens answord, anscolon and anslast only (needs --tokens_acts)
            (without --tokens_acts the directions exist for arg2, nl, use, cuse, outnl and other tokens in the set are
            left alone by these kinds; with --tokens_acts, the folder of lm_depth2_tokens.py, every token of the two gate
            lines has its own held-out directions from the layer that run starts at, by the token's role in the line)
    tokens  midline, outline: all tokens of the middle gate's line and of the last gate's line, separators included
            arg2, nl, midarg1, midgate, midname: tokens of the middle gate's line (second operand, newline, ...)
            midpre: every token of the middle gate's line before the last token of its second operand, so the tokens
            of that line that cannot hold the gate's value (midline = midpre + arg2 + nl)
            use, cuse, outnl, outgate, outname: tokens of the last gate's line (the token naming the middle gate, the
            token naming c, the newline, ...)
            answord, anscolon, anslast: the three answer tokens (`answer`, `:`, and the last token), with --tokens_acts;
            their unedited states are those stored by lm_depth2_tokens.py (16 bits);   joined by +
  e.g.  full@midline:0   full@arg2+nl+use:26   Dfix@arg2+nl+use:26   rest@arg2+nl+use:26

Measures.  open pairs: `way` = sum of (edited - base) over sum of (source - base), each taken with the sign of
(source - base), so 0 is "nothing happened" and 1 is "the answer is the source's"; `follows` = share of the pairs the
model has right on both sides whose edited answer has the source's sign.  hidden pairs: the mean shift of the logit
difference in the direction of the source's value of the middle gate (the circuit says 0).  `moved` = the same ratio
for the projections of the read-off tokens on their own held-out directions (1: the token now reads what it reads
in the source prompt).

That ratio is taken on each layer's own direction and against the unedited difference AT THAT LAYER, which grows and
turns over the layers.  So a falling ratio after an edit ends does not show that what was written is removed: it can
fall because the later layers add to the code and what they add does not follow the written coordinate.  With
--tokens_acts the result therefore also keeps, for the output's read-off at the answer tokens: the unedited difference
and the edited change in the state's own units ("open_den_raw", "open_num_raw"); for a coordinate written up to a layer
l1, what the token would read later if the vector written at l1 were carried on unchanged ("left_alone", from the
saved states alone); and, from the edited run, how much of the amount written at l1 is still read on the direction of
l1 at each later layer ("on_end_dir").  --raw_only 1 adds the first three to the conditions of an existing result file
without loading a model.

  python src/lm_depth2_swap.py --model <gguf> --acts runs/acts/<tag>_depth2.npz --cache runs/acts/<tag>_swap \
      --conds full@midline:0,... --out results/lm_depth2_swap_<tag>.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from lm_depth2_classes import cv_directions, lets_through

READ = ("mid_arg2", "mid_nl", "mid_use", "c_use", "out_nl")
DTOK = dict(arg2="mid_arg2", nl="mid_nl", use="mid_use", cuse="c_use", outnl="out_nl")
KINDS = ("full", "Dfix", "rest", "Dproj", "Vfix", "Vrest", "Vproj", "Gfix", "Grest", "Gproj", "Ofix", "Orest", "Oproj")
ANS = dict(answord="ans_word", anscolon="ans_colon", anslast="ans_last")      # token set -> label of lm_depth2_tokens.py
OUT_TOK = ("ans_word", "ans_colon", "ans_last")  # where the last gate's value is read (with --tokens_acts)
OUT_LAYER = lambda NL: NL - 8                    # the layer whose output read-off is printed (40 of 48: the value is formed by then)


def token_sets(pos, m):
    """Token positions by name for one prompt (the last token of an operand: the digit of its name)."""
    t3, t4, ta = pos[(3, "name")][0], pos[(4, "name")][0], pos[("ans", "ans")][0]
    use, cuse = ("arg1", "arg2") if m["slot"] == 0 else ("arg2", "arg1")
    return dict(midline=list(range(t3, t4)), outline=list(range(t4, ta)),
                arg2=list(pos[(3, "arg2")][-1:]), nl=list(pos[(3, "nl")][-1:]), midarg1=list(pos[(3, "arg1")][-1:]),
                midpre=list(range(t3, pos[(3, "arg2")][-1])),
                midgate=list(pos[(3, "gate")]), midname=list(pos[(3, "name")]) + list(pos[(3, "colon")]),
                use=list(pos[(4, use)][-1:]), cuse=list(pos[(4, cuse)][-1:]), outnl=list(pos[(4, "nl")][-1:]),
                outgate=list(pos[(4, "gate")]), outname=list(pos[(4, "name")]) + list(pos[(4, "colon")]))


def make_pairs(L, meta):
    """[(odd prompt, other prompt, number of inputs that differ)]: one pair per cell (form, placement, c)."""
    pairs = []
    for f in L.two:
        odd = (1, 1) if f[0] == "AND" else (0, 0)
        others = [(1 - odd[0], odd[1]), (odd[0], 1 - odd[1]), (1 - odd[0], 1 - odd[1])]
        k = 0
        for p in L.places:
            idx = L.sel[(f, p)]
            for c_ in (0, 1):
                cell = {(int(L.av[i]), int(L.bv[i])): int(i) for i in idx if L.cv[i] == c_}
                o = others[k % 3]; k += 1
                pairs.append((cell[odd], cell[o], 1 if k % 3 != 0 else 2))
    return pairs


def parse(item, NL):
    kind, rest = item.split("@")
    toks, layers = rest.split(":")
    l0, l1 = (layers.split("-") + [None])[:2]
    l0 = int(l0); l1 = NL - 2 if l1 is None else int(l1)
    assert kind in KINDS and 0 <= l0 <= l1 <= NL - 2, item
    return kind, toks.split("+"), l0, l1


def ratio(num, den):
    """Pooled ratio and a standard error from leaving one pair out at a time."""
    num, den = np.asarray(num, float), np.asarray(den, float)
    if len(num) < 2 or abs(den.sum()) < 1e-12:
        return float("nan"), float("nan")
    r = num.sum() / den.sum()
    loo = (num.sum() - num) / (den.sum() - den)
    return float(r), float(np.sqrt((len(num) - 1) / len(num) * ((loo - loo.mean()) ** 2).sum()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=""); ap.add_argument("--acts", required=True)
    ap.add_argument("--cache", default="", help="folder for the states of the gate lines of the paired prompts")
    ap.add_argument("--raw_only", type=int, default=0, help="1: add the read-offs in the state's own units to an existing result file, from the saved states (no model)")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--forms", default="AND>OR,OR>AND")
    ap.add_argument("--conds", default=""); ap.add_argument("--limit", type=int, default=0, help="only the first pairs (a test)")
    ap.add_argument("--layout_only", type=int, default=0, help="1: write the operands' values of every prompt into an existing result file and stop (no model)")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", required=True)
    ap.add_argument("--tokens_acts", default="", help="folder of lm_depth2_tokens.py: directions for every token of the gate lines")
    a = ap.parse_args()
    import torch
    from prompts import make_prefix, circuit_block
    from lm import LM
    from lm_tools import default_shots, circuit_positions
    from lm_depth2_forms import all_circuits
    t0 = time.time()
    z = np.load(a.acts, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]], "the saved states are not those of these prompts"
    ld = z["ld"].astype(np.float64)
    if a.layout_only:
        from lm_depth2_classes import layout
        L = layout(z)
        res = json.load(open(a.out))
        assert res["ld"] == ld.tolist(), "the result file is not of these prompts"
        res.update(a=[int(v) for v in L.av], b=[int(v) for v in L.bv])
        json.dump(res, open(a.out, "w"))
        print(f"operands' values of {len(res['a'])} prompts written into {a.out}")
        return
    assert a.conds or a.raw_only, "--conds is needed"
    assert a.raw_only or (a.model and a.cache), "--model and --cache are needed to run edits"
    X, U, gap = {}, {}, {}
    if a.raw_only:                                           # no edits are run: only the layout and the width are needed
        from lm_depth2_classes import layout
        L = layout(z); X["mid_nl"] = z["X_mid_nl"]
    for p in () if a.raw_only else READ:
        X[p] = z["X_" + p]
        U[p], gap[p], L = cv_directions(z, p, "D")
    NL = X["mid_nl"].shape[1]
    layers = list(range(NL - 1))
    UV = {}                                                  # the directions of the value under each gate word
    need = [] if a.tokens_acts else sorted({DTOK[t] for c in a.conds.split(",") if c and c[0] in "VG" for t in c.split("@")[1].split(":")[0].split("+") if t in DTOK})
    for p in need:
        for k in ("VA", "VO"):
            UV[(k, p)] = cv_directions(z, p, k)[0]

    TM = None                                                # the states of lm_depth2_tokens.py, for directions at every token
    if a.tokens_acts:
        import lm_depth2_classes as CL
        from lm_depth2_tokens import LABELS, tokens_of
        tinfo = json.load(open(os.path.join(a.tokens_acts, "info.json")))
        assert tinfo["done"] == len(cs) and tinfo["labels"] == list(LABELS)
        TM = np.load(os.path.join(a.tokens_acts, "tokens.f16"), mmap_mode="r")
        tl0 = tinfo["layers"][0]
        Ulab = {}
        # read-offs of the LAST gate's value (the output) at the three answer tokens
        from lm_depth2_tokens import last_vectors
        from circuits import GATE_FN
        outv = np.array([int(GATE_FN[m["g2"]](int(L.mid[i]), int(L.cv[i]))) for i, m in enumerate(meta)])
        Uo, gapo = {}, {}
        for tok in OUT_TOK:
            k_ = LABELS.index(tok)
            Uo[tok] = np.zeros((len(L.places), NL - 1, X["mid_nl"].shape[2]), dtype=np.float32); gapo[tok] = np.full((len(L.places), NL - 1), np.nan)
            for l in tinfo["layers"]:
                H = TM[:, l - tl0, k_].astype(np.float64)
                vec = last_vectors(H, L)
                for j_, p_ in enumerate(L.places):
                    u = CL.held_out(vec, L, p_)
                    Uo[tok][j_, l] = u
                    g_ = []
                    for q_ in L.other[p_]:
                        for f_ in L.two:
                            i_ = L.sel[(f_, q_)]; x_ = H[i_] @ u
                            g_.append(x_[outv[i_] == 1].mean() - x_[outv[i_] == 0].mean())
                    gapo[tok][j_, l] = np.mean(g_)

    def lab_dir(kind, label, j, l):
        """The held-out unit direction of `kind` (D, VA, VO) for a token label, placement j and layer l (None: none)."""
        key = (kind, label, l)
        if key not in Ulab:
            H = TM[:, l - tl0, LABELS.index(label)].astype(np.float64)
            vec = CL.place_vectors(H, L, kind)
            Ulab[key] = None if max(np.linalg.norm(v) for v in vec.values()) < 1e-9 else np.stack([CL.held_out(vec, L, p_) for p_ in L.places]).astype(np.float32)
        return None if Ulab[key] is None else Ulab[key][j].astype(np.float64)

    def basis(kind, name, i, j, l, label=None):
        """Orthonormal rows spanning the edited coordinates of a token for the base prompt i (None: no direction there)."""
        k0 = "D" if kind[0] in "Dr" else kind[0]
        if k0 == "O":                                            # the output's direction: at the answer tokens only
            assert TM is not None and l >= tl0, "the output's direction needs --tokens_acts and a layer it covers"
            return Uo[label][j, l].astype(np.float64)[None] if label in Uo else None
        if name in ANS:
            return None                                          # the middle gate's directions are not defined there
        if TM is not None:
            assert l >= tl0, "the token states start at a later layer than this condition"
            get = lambda k_: lab_dir(k_, label, j, l)
        else:
            if name not in DTOK:
                return None
            p = DTOK[name]
            get = lambda k_: (U[p][j, l] if k_ == "D" else UV[(k_, p)][j, l]).astype(np.float64)
        if k0 == "D":
            u = get("D")
            return None if u is None else u[None]
        va, vo = get("VA"), get("VO")
        if va is None or vo is None:
            return None
        if k0 == "V":
            return (va if meta[i]["g1"] == "AND" else vo)[None]
        w = vo - (vo @ va) * va
        return np.stack([va, w / np.linalg.norm(w)])
    pairs = make_pairs(L, meta)
    if a.limit:
        pairs = pairs[:a.limit]
    prompts = sorted({i for pr in pairs for i in pr[:2]})
    row = {i: r for r, i in enumerate(prompts)}
    mid, cval = L.mid, L.cv
    opens = np.array([lets_through(m["g2"], int(cval[i])) for i, m in enumerate(meta)])
    form = np.array([f"{m['g1']}>{m['g2']}" for m in meta])
    print(f"{len(pairs)} pairs of {len(prompts)} prompts; directions from {a.acts} ({time.time() - t0:.0f}s)", flush=True)

    def raw_part(kind, toks, l1, B, S):
        """From the saved states alone, per answer token: the unedited difference between source and base on each layer's
        output direction in the state's own units (mean over the open directed pairs, counted towards the source's
        value).  For a coordinate that the condition writes at this token up to layer l1: the amount written at l1,
        the cosine of each layer's direction with that of l1, and `left_alone`: what the read-off ratio would be at each
        layer if the vector written at l1 were carried on unchanged while the later layers added what they add in the
        unedited base run."""
        tl_ = np.array(tinfo["layers"])
        assert (np.diff(tl_) == 1).all()
        sgm, op, out = 2.0 * mid[S] - 1.0, opens[B], {}
        for tok in OUT_TOK:
            k_ = LABELS.index(tok)
            wrote = kind == "Oproj" and any(ANS.get(n_) == tok for n_ in toks) and tl_[0] <= l1 < tl_[-1]
            den = np.full((len(B), NL - 1), np.nan); la = np.full((len(B), NL - 1), np.nan); wr = np.full(len(B), np.nan)
            cs_ = np.full((len(L.places), NL - 1), np.nan)
            for n_, (b, s) in enumerate(zip(B, S)):
                if not op[n_]:
                    continue
                j = L.place_of[b]
                u = Uo[tok][j, tl_].astype(np.float64)
                d_ = TM[s, :, k_].astype(np.float64) - TM[b, :, k_].astype(np.float64)       # [layers, d]
                den[n_, tl_] = np.einsum("ld,ld->l", d_, u) * sgm[n_]
                if wrote:
                    u1 = Uo[tok][j, l1].astype(np.float64)
                    wr[n_] = float(d_[l1 - tl_[0]] @ u1) * sgm[n_]
                    la[n_, tl_] = wr[n_] * (u @ u1)
                    cs_[j, tl_] = u @ u1
            with np.errstate(invalid="ignore", divide="ignore"):
                e = dict(open_den_raw=(np.nansum(den[op], 0) / op.sum()).tolist())
                e["open_den_raw"] = [x if l in tl_ else float("nan") for l, x in enumerate(e["open_den_raw"])]
                if wrote:
                    e.update(written_raw=float(np.nansum(wr[op]) / op.sum()), written_layer=int(l1),
                             left_alone=[float(x) if l in tl_ else float("nan") for l, x in enumerate(np.nansum(la[op], 0) / np.nansum(den[op], 0))],
                             cos_end=[float(np.nanmean(cs_[:, l])) if l in tl_ else float("nan") for l in range(NL - 1)])
            out[tok] = e
        return out

    if a.raw_only:
        assert TM is not None, "--raw_only needs --tokens_acts"
        res = json.load(open(a.out))
        assert res["ld"] == ld.tolist() and res["pairs"] == [list(p) for p in pairs], "the result file is not of these prompts"
        B = np.array([d_[0] for d_ in res["directed"]]); S = np.array([d_[1] for d_ in res["directed"]])
        done = []
        for item, mo in res.get("moved_out", {}).items():
            kind, toks, l0, l1 = parse(item, NL)
            for tok, e in raw_part(kind, toks, l1, B, S).items():
                if tok not in mo:                                # an earlier run stored fewer answer tokens
                    continue
                mo[tok].update(e)
                mo[tok]["open_num_raw"] = (np.array(mo[tok]["open"], dtype=float) * np.array(e["open_den_raw"])).tolist()
            done.append(item)
        json.dump(res, open(a.out, "w"))
        print(f"read-offs in the state's own units written into {a.out} for: {', '.join(done)}")
        return

    lm = LM(a.model, threads=a.threads)
    assert lm.n_layers == NL
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
    pos_all = circuit_positions(lm, cs)
    sets = [token_sets(pos_all[i], meta[i]) for i in range(len(cs))]
    lines = [sets[i]["midline"] + sets[i]["outline"] for i in range(len(cs))]
    T0, nt = lines[0][0], len(lines[0])
    assert all(l_ == list(range(T0, T0 + nt)) for l_ in lines), "the gate lines do not sit at the same tokens in every prompt"
    read_tok = [[sets[i][k][0] for k in DTOK] for i in range(len(cs))]          # in the order of READ
    lab_of = [dict(zip(tokens_of(pos_all[i], meta[i]), LABELS)) for i in range(len(cs))] if TM is not None else None
    if TM is not None:                                                         # then the answer tokens, in the order of OUT_TOK
        for i in range(len(cs)):
            where = {lab: t for t, lab in lab_of[i].items()}
            read_tok[i] = read_tok[i] + [where[tok] for tok in OUT_TOK]
            for name, lab in ANS.items():
                sets[i][name] = [where[lab]]

    # the unedited states of the gate lines of every paired prompt: [prompt, layer, token, d], 32 bits
    lm.cache_dtype = torch.float32
    # conditions that write at the answer tokens only take every state from the folder of --tokens_acts: no cache then
    only_ans = TM is not None and all(n_ in ANS for c in a.conds.split(",") if c for n_ in c.split("@")[1].split(":")[0].split("+"))
    C, own = None, None
    if not only_ans:
        os.makedirs(a.cache, exist_ok=True)
        shape = (len(prompts), NL - 1, nt, lm.d_model)
        info_path, mm_path = os.path.join(a.cache, "info.json"), os.path.join(a.cache, "lines.f32")
        info = dict(prompts=prompts, shape=list(shape), acts=a.acts, done=0)
        if os.path.exists(info_path) and json.load(open(info_path))["prompts"] == prompts and json.load(open(info_path))["shape"] == list(shape):
            info = json.load(open(info_path))
            C = np.lib.format.open_memmap(mm_path, mode="r+")
        else:
            C = np.lib.format.open_memmap(mm_path, mode="w+", dtype=np.float32, shape=shape)
        chk = 0.0
        for r in range(info["done"], len(prompts)):
            i = prompts[r]
            o = lm.run([texts[i]], cache=layers, keep=[lines[i]])
            C[r] = o["resid"][0].float().numpy()
            chk = max(chk, abs(float(o["ld"][0]) - ld[i]))
            info["done"] = r + 1
            if (r + 1) % 16 == 0 or r + 1 == len(prompts):
                C.flush(); json.dump(info, open(info_path, "w"))
                print(f"states of the gate lines: {r + 1}/{len(prompts)} prompts ({time.time() - t0:.0f}s)", flush=True)
        assert np.isfinite(C[:info["done"]]).all()
        if chk:
            print(f"largest difference of the unedited logit differences from the saved ones: {chk:.4f}", flush=True)
            assert chk < 0.05, "the model does not reproduce the saved run"

        # a prompt whose gate lines are set to their own saved states must give its own logit difference
        own = [abs(float(lm.run([texts[i]], edits=[[(l, t, "set", torch.from_numpy(C[row[i], l, t - T0].astype(np.float32)))
                                                     for t in lines[i] for l in layers]])["ld"][0]) - ld[i]) for i in prompts[:6]]
        print(f"gate lines set to their own saved states, {len(own)} prompts: largest change of the logit difference {max(own):.4f}", flush=True)
        assert max(own) < 0.02

    def state(i, l, t):
        """The unedited state of token t of prompt i after layer l: 32 bits for the gate lines, the stored 16 bits for
        the answer tokens."""
        if T0 <= t < T0 + nt:
            assert C is not None, "this condition needs the states of the gate lines"
            return C[row[i], l, t - T0].astype(np.float32)
        assert TM is not None and l >= tl0, "the states of the answer tokens are stored from a later layer on"
        return TM[i, l - tl0, LABELS.index(lab_of[i][t])].astype(np.float32)

    if TM is not None and any(n_ in ANS for c in a.conds.split(",") if c for n_ in c.split("@")[1].split(":")[0].split("+")):
        own2 = [abs(float(lm.run([texts[i]], edits=[[(l, t, "set", torch.from_numpy(state(i, l, t)))
                                                      for n_ in ANS for t in sets[i][n_] for l in range(tl0, NL - 1)]])["ld"][0]) - ld[i])
                for i in prompts[:6]]
        print(f"answer tokens set to their own stored states (16 bits), {len(own2)} prompts: largest change of the logit difference {max(own2):.4f}", flush=True)
        assert max(own2) < 0.05

    res = json.load(open(a.out)) if os.path.exists(a.out) else dict(conds={}, ld_edit={}, moved={})
    if own is not None:
        res["own_states_max_change"] = float(max(own))
    res.update(args=vars(a), n_layers=NL, pairs=[list(p) for p in pairs], ld=ld.tolist(), mid=mid.tolist(), c=cval.tolist(),
               a=[int(v) for v in L.av], b=[int(v) for v in L.bv],
               opens=opens.tolist(), form=form.tolist(), read=list(READ), tokens_of_lines=[T0, nt])
    directed = [(b, s, k) for (x, y, k) in pairs for (b, s) in ((x, y), (y, x))]
    for item in [c for c in a.conds.split(",") if c]:
        kind, toks, l0, l1 = parse(item, NL)
        t1 = time.time()
        new = np.zeros(len(directed))
        xs = {p: np.zeros((len(directed), 3, NL - 1)) for p in READ}       # projections: base, source, edited
        xo = {tok: np.full((len(directed), 3, NL - 1), np.nan) for tok in OUT_TOK} if TM is not None else {}
        # for a written coordinate: base, source and edited on the direction of the window's LAST layer, at every saved layer
        xe = {tok: np.full((len(directed), 3, NL - 1), np.nan) for tok in OUT_TOK
              if kind == "Oproj" and any(ANS.get(n__) == tok for n__ in toks) and tinfo["layers"][0] <= l1 < tinfo["layers"][-1]} if TM is not None else {}
        for n_, (b, s, _k) in enumerate(directed):
            j = L.place_of[b]
            assert L.place_of[s] == j and form[s] == form[b] and cval[s] == cval[b] and mid[s] != mid[b]
            edits = []
            for name in toks:
                for t in sets[b][name]:
                    for l in range(l0, l1 + 1):
                        hs = state(s, l, t)
                        if kind == "full":
                            edits.append((l, t, "set", torch.from_numpy(hs)))
                            continue
                        Bq = basis(kind, name, b, j, l, label=lab_of[b].get(t) if TM is not None else None)   # [k, d]
                        if Bq is None:
                            continue
                        hb = state(b, l, t)
                        inside = (((hs - hb).astype(np.float64) @ Bq.T) @ Bq).astype(np.float32)
                        if kind.endswith("fix"):
                            edits.append((l, t, "set", torch.from_numpy(hb + inside)))
                        elif kind.endswith("rest"):
                            edits.append((l, t, "set", torch.from_numpy(hs - inside)))
                        else:
                            edits.append((l, t, "proj", (torch.from_numpy(Bq.astype(np.float32)),
                                                         torch.from_numpy((hs.astype(np.float64) @ Bq.T).astype(np.float32)))))
            o = lm.run([texts[b]], cache=layers, keep=[read_tok[b]], edits=[edits])
            new[n_] = float(o["ld"][0])
            h = o["resid"][0].numpy().astype(np.float64)                    # [layers, 5 tokens, d]
            for q, p in enumerate(READ):
                u = U[p][j, :NL - 1].astype(np.float64)
                xs[p][n_, 0] = np.einsum("ld,ld->l", X[p][b, :NL - 1].astype(np.float64), u)
                xs[p][n_, 1] = np.einsum("ld,ld->l", X[p][s, :NL - 1].astype(np.float64), u)
                xs[p][n_, 2] = np.einsum("ld,ld->l", h[:, q], u)
            for q, tok in enumerate(OUT_TOK if TM is not None else ()):
                k_ = LABELS.index(tok); tl = tinfo["layers"]
                u = Uo[tok][j, tl].astype(np.float64)
                xo[tok][n_, 0, tl] = np.einsum("ld,ld->l", TM[b, :, k_].astype(np.float64), u)
                xo[tok][n_, 1, tl] = np.einsum("ld,ld->l", TM[s, :, k_].astype(np.float64), u)
                xo[tok][n_, 2, tl] = np.einsum("ld,ld->l", h[tl, len(READ) + q], u)
                if tok in xe:
                    u1 = Uo[tok][j, l1].astype(np.float64)
                    xe[tok][n_, 0, tl] = TM[b, :, k_].astype(np.float64) @ u1
                    xe[tok][n_, 1, tl] = TM[s, :, k_].astype(np.float64) @ u1
                    xe[tok][n_, 2, tl] = h[tl, len(READ) + q] @ u1
        B = np.array([d_[0] for d_ in directed]); S = np.array([d_[1] for d_ in directed]); K = np.array([d_[2] for d_ in directed])
        sg = np.sign(ld[S] - ld[B])
        right = ((ld[B] > 0) == (L_ans(meta, mid, cval, B) == 1)) & ((ld[S] > 0) == (L_ans(meta, mid, cval, S) == 1))
        summ = {}
        groups = {"open": opens[B], "hidden": ~opens[B]}
        for f in sorted(set(form)):
            groups[f"open {f}"] = opens[B] & (form[B] == f)
        for k_ in (1, 2):
            groups[f"open, {k_} input{'s' if k_ > 1 else ''} differ"] = opens[B] & (K == k_)
        groups["open, base has the odd value"] = opens[B] & (np.arange(len(directed)) % 2 == 0)
        groups["open, source has the odd value"] = opens[B] & (np.arange(len(directed)) % 2 == 1)
        for name, m_ in groups.items():
            if not m_.any():
                continue
            if name.startswith("open"):
                way, se = ratio(((new - ld[B]) * sg)[m_], ((ld[S] - ld[B]) * sg)[m_])
                ok = m_ & right
                summ[name] = dict(n=int(m_.sum()), way=way, se=se, n_right=int(ok.sum()),
                                  follows=float(np.mean((new[ok] > 0) == (ld[S][ok] > 0))) if ok.any() else float("nan"),
                                  base=float(np.mean((ld[B] * sg)[m_])), source=float(np.mean((ld[S] * sg)[m_])),
                                  edited=float(np.mean((new * sg)[m_])))
            else:
                sh = ((new - ld[B]) * (2.0 * mid[S] - 1.0))[m_]
                summ[name] = dict(n=int(m_.sum()), shift=float(sh.mean()), se=float(sh.std(ddof=1) / np.sqrt(len(sh))),
                                  mean_abs=float(np.abs(new - ld[B])[m_].mean()),
                                  sign_changed=float(np.mean((new[m_] > 0) != (ld[B][m_] > 0))))
        mv = {}
        for p in READ:
            sgm = (2.0 * mid[S] - 1.0)[:, None]
            num, den = (xs[p][:, 2] - xs[p][:, 0]) * sgm, (xs[p][:, 1] - xs[p][:, 0]) * sgm
            mv[p] = {"all": (num.sum(0) / den.sum(0)).tolist(), "open": (num[opens[B]].sum(0) / den[opens[B]].sum(0)).tolist(),
                     "hidden": (num[~opens[B]].sum(0) / den[~opens[B]].sum(0)).tolist(),
                     "source_minus_base_in_gaps": (den / np.array([gap[p][L.place_of[b], :NL - 1] for b in B])).mean(0).tolist()}
        mo = {}
        for tok in xo:                      # the output's read-off: in open pairs the output differs between source and base
            sgm = (2.0 * mid[S] - 1.0)[:, None]
            num, den = (xo[tok][:, 2] - xo[tok][:, 0]) * sgm, (xo[tok][:, 1] - xo[tok][:, 0]) * sgm
            G = np.array([gapo[tok][L.place_of[b]] for b in B])
            op, hd = opens[B], ~opens[B]
            with np.errstate(invalid="ignore", divide="ignore"):
                mo[tok] = {"open": (num[op].sum(0) / den[op].sum(0)).tolist(),
                           "open_source_minus_base_in_gaps": (den[op] / G[op]).mean(0).tolist(),
                           "hidden_shift_in_gaps": (num[hd] / G[hd]).mean(0).tolist() if hd.any() else None,
                           "hidden_source_minus_base_in_gaps": (den[hd] / G[hd]).mean(0).tolist() if hd.any() else None,
                           "open_num_raw": num[op].mean(0).tolist()}
                if tok in xe:               # of the amount written at l1 (source minus base on that direction): what is read on it later
                    ne, de = (xe[tok][:, 2] - xe[tok][:, 0]) * sgm, (xe[tok][:, 1] - xe[tok][:, 0]) * sgm
                    w_ = de[op][:, l1].sum()
                    mo[tok]["on_end_dir"] = (ne[op].sum(0) / w_).tolist()
                    mo[tok]["source_on_end_dir"] = (de[op].sum(0) / w_).tolist()
        if mo:
            for tok, e in raw_part(kind, toks, l1, B, S).items():
                if tok in mo:
                    mo[tok].update(e)
        if mo:
            res.setdefault("moved_out", {})[item] = mo
        res["conds"][item] = dict(summary=summ, tokens=toks, first=l0, last=l1, kind=kind, seconds=time.time() - t1,
                                  directions="every token of the gate lines (lm_depth2_tokens.py)" if TM is not None else "the saved tokens (lm_depth2.py)")
        res["ld_edit"][item] = new.tolist()
        res["moved"][item] = mv
        res["directed"] = [[int(b), int(s), int(k)] for b, s, k in directed]
        lr = NL - 2
        o_, h_ = summ.get("open"), summ.get("hidden")
        print(f"{item:26s} open: way {o_['way']:+.3f}±{o_['se']:.3f} (n={o_['n']}), follows the source {o_['follows']:.2f} of {o_['n_right']}"
              + (f"   hidden: shift {h_['shift']:+.2f}±{h_['se']:.2f}, mean |shift| {h_['mean_abs']:.2f}, sign changed {h_['sign_changed']:.2f}" if h_ else "")
              + f"   read-offs at layer {lr}: " + " ".join(f"{p} {mv[p]['all'][lr]:+.2f}" for p in READ)
              + ("   output read at layer %d (open pairs; hidden pairs in gaps): " % OUT_LAYER(NL)
                 + " ".join(f"{tok} {mo[tok]['open'][OUT_LAYER(NL)]:+.2f}; {(mo[tok]['hidden_shift_in_gaps'] or [float('nan')] * NL)[OUT_LAYER(NL)]:+.2f}" for tok in mo) if mo else "")
              + f"   ({time.time() - t1:.0f}s)", flush=True)
        json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


def L_ans(meta, mid, cval, idx):
    from circuits import GATE_FN
    return np.array([GATE_FN[meta[i]["g2"]](int(mid[i]), int(cval[i])) for i in idx])


if __name__ == "__main__":
    main()
