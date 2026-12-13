"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  a read-off direction for the middle gate's value is moved
to the other value, and the read-offs at later tokens and the answer are compared with what the circuit says.

The direction and the size of the move come from the saved, unedited states of lm_depth2.py and never from the prompt
that is edited: for a placement of the middle gate (its two input lines in order, its slot in the last gate's line) the
direction u at a token and layer is the held-out direction D of lm_depth2_classes.py (the part of the pair term of
(a, b) that depends on the gate word, summed over the placements whose middle gate reads another pair of input lines),
and the gap g is the mean projection on u of the states with the gate's value 1 minus that of the states with the
value 0, in those other placements.

The edit.  At a token and at each layer of a range, the coordinate of the token's state along u is set to its unedited
value plus g where the prompt's middle gate is 0, and minus g where it is 1.  Everything else in the state is left to
the model, at that token and at every other one.  One coordinate of one token (or of the two or three tokens named in
the condition) is all that is written.

If the model reads the gate's value from that coordinate, then
  * the answer follows the circuit with the middle gate's value changed: it changes where the last gate lets the middle
    gate through (an OR whose other operand is 0, an AND whose other operand is 1) and stays where the last gate hides
    it.  The edited logit difference is compared with the unedited mean of the cell it should move to, the prompts of
    the same form and the same c whose middle gate has the other value;
  * the read-offs at later tokens follow: `moved` is the change of the projection of a later token's state on that
    token's own held-out direction, in units of that token's own gap, with the sign of the edit (1: the later token
    now reads the other value; 0: it did not notice).

Conditions, written  kind@tokens:first[-last]  (layers counted from 0; without `last` the range runs to the last
layer but one, since the last layer is computed at the answer token only):
    kind     D      the held-out direction
             rand   a random direction per token and layer, orthogonal to D, moved by the same amount
             V      the held-out direction of the value under the prompt's own gate word (VA for an AND, VO for an OR in
                    the middle; lm_depth2_classes.py), moved by the gap between the two values along it in that form
             Vx     the direction of the other gate word (VO for an AND, VA for an OR), moved by that word's gap
    kind*k   the same direction moved by k gaps instead of one (D*4: four times the distance between the two values)
    tokens   arg2 (the second operand in the middle gate's line), nl (the newline of that line), use (the token that
             names the middle gate in the last gate's line), joined by +
  e.g.  D@nl:26   D@arg2+nl+use:26   rand@arg2+nl+use:26   D@nl:28-28   D*4@arg2+nl+use:26

  python src/lm_depth2_dir.py --model <gguf or model> --acts runs/acts/<tag>_depth2.npz --conds D@nl:26,... --out results/lm_depth2_dir_<tag>.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from circuits import GATE_FN
from lm_depth2_classes import cv_directions, lets_through

TOK = dict(arg2="mid_arg2", nl="mid_nl", use="mid_use")
READ = ("mid_arg2", "mid_nl", "mid_use", "c_use", "out_nl")
WHERE = dict(mid_arg2=lambda m: (3, "arg2"), mid_nl=lambda m: (3, "nl"),
             mid_use=lambda m: (4, "arg1" if m["slot"] == 0 else "arg2"),
             c_use=lambda m: (4, "arg2" if m["slot"] == 0 else "arg1"), out_nl=lambda m: (4, "nl"))


def parse(item, NL):
    kind, rest = item.split("@")
    kind, mult = (kind.split("*") + ["1"])[:2]
    toks, layers = rest.split(":")
    l0, l1 = (layers.split("-") + [None])[:2]
    l0 = int(l0); l1 = NL - 2 if l1 is None else int(l1)
    assert kind in ("D", "rand", "V", "Vx") and 0 <= l0 <= l1 <= NL - 2, item
    return kind, float(mult), [TOK[t] for t in toks.split("+")], l0, l1


def cell_table(ld, new, meta, mid, cval, used):
    """By form, c and the middle gate's value: the unedited mean, the edited mean, and the unedited mean of the cell
    with the other value of the middle gate (where the edit should take the prompts if the circuit is followed)."""
    out = {}
    forms = sorted({f"{m['g1']}>{m['g2']}" for m in meta})
    fm = np.array([f"{m['g1']}>{m['g2']}" for m in meta])
    for f in forms:
        g2 = f.split(">")[1]
        for c_ in (0, 1):
            for v in (0, 1):
                s = np.where((fm == f) & (cval == c_) & (mid == v) & used)[0]
                t = np.where((fm == f) & (cval == c_) & (mid == 1 - v))[0]
                if not len(s):
                    continue
                own, tgt, ed = float(ld[s].mean()), float(ld[t].mean()), float(new[s].mean())
                right = s[(ld[s] != 0)]
                out[f"{f}|c={c_}|mid={v}"] = dict(
                    n=int(len(s)), opens=bool(lets_through(g2, c_)), unedited=own, edited=ed, other_cell=tgt,
                    part_of_the_way=(ed - own) / (tgt - own) if abs(tgt - own) > 1e-9 else float("nan"),
                    sign_changed=float(np.mean((new[right] > 0) != (ld[right] > 0))) if len(right) else float("nan"),
                    sd_edited=float(new[s].std(ddof=1)) if len(s) > 1 else float("nan"))
    return out


def sizes_only(a):
    """How far an edit displaces the state if every layer's addition were carried on unchanged by the later layers.
    At each layer the coordinate along that layer's direction is set to its unedited value plus the step, so the edit
    adds (step - what the earlier additions already have along the direction) times the direction.  Stored per condition
    of kind D or rand and per edited token: the length of the summed additions at the last edited layer, in units of
    that layer's step, mean over the placements.  One direction held over the layers would give 1; a new random
    direction at every layer gives about the root of the summed squared steps over the last step."""
    res = json.load(open(a.out))
    assert res["args"]["acts"] == a.acts, "the result file was made from other saved states"
    z = np.load(a.acts, allow_pickle=True)
    NL = res["n_layers"]
    U, gap = {}, {}
    for p in TOK.values():
        U[p], gap[p], _ = cv_directions(z, p, "D")
    rng = np.random.default_rng(res["args"]["seed"])                       # the draw of the run, in its order
    R = {p: rng.standard_normal((NL, U[p].shape[2])) for p in TOK.values()}
    for item, c in res["conds"].items():
        kind, mult, toks, l0, l1 = parse(item, NL)
        if kind not in ("D", "rand"):
            continue
        c["carried_steps"] = {}
        for p in toks:
            per = []
            for j in range(U[p].shape[0]):
                d = np.zeros(U[p].shape[2])
                for l in range(l0, l1 + 1):
                    u = U[p][j, l].astype(np.float64)
                    if kind == "rand":
                        r = R[p][l] - (R[p][l] @ u) * u
                        u = r / np.linalg.norm(r)
                    d = d + (gap[p][j, l] - d @ u) * u
                per.append(float(np.linalg.norm(d) / gap[p][j, l1]))
            c["carried_steps"][p] = float(np.mean(per))
        print(item, {p: round(v, 3) for p, v in c["carried_steps"].items()})
    json.dump(res, open(a.out, "w"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="", help="the gguf file (not needed with --sizes_only)"); ap.add_argument("--acts", required=True)
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--forms", default="AND>OR,OR>AND")
    ap.add_argument("--conds", default=""); ap.add_argument("--limit", type=int, default=0, help="only the first prompts (a test)")
    ap.add_argument("--stride", type=int, default=1, help="every k-th prompt (a quicker run over all cells)")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--out", required=True)
    ap.add_argument("--sizes_only", type=int, default=0, help="1: write the carried-on size of the D and rand edits into an existing result file (no model; --model is not read)")
    a = ap.parse_args()
    if a.sizes_only:
        return sizes_only(a)
    assert a.model and a.conds, "--model and --conds are needed for a run"
    import torch
    from prompts import make_prefix
    from lm import LM
    from lm_tools import default_shots, run_circuits, circuit_positions
    from lm_depth2_forms import all_circuits
    t0 = time.time()
    z = np.load(a.acts, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]], "the saved states are not those of these prompts"
    n = len(cs)
    ld = z["ld"].astype(np.float64)
    # directions and gaps from the saved states, per token
    X, U, gap = {}, {}, {}
    for pos in READ:
        X[pos] = z["X_" + pos]
        U[pos], gap[pos], L = cv_directions(z, pos, "D")
    NL = X["mid_nl"].shape[1]
    place_of, mid, cval = L.place_of, L.mid, L.cv
    UV, gapV = {}, {}                                        # the direction of the value under one gate word
    if any(c.split("@")[0] in ("V", "Vx") for c in a.conds.split(",") if c):
        for p in sorted({TOK[t] for c in a.conds.split(",") if c and c.split("@")[0] in ("V", "Vx") for t in c.split("@")[1].split(":")[0].split("+")}):
            for k in ("VA", "VO"):
                UV[(k, p)], gapV[(k, p)], _ = cv_directions(z, p, k)
    sign = 1.0 - 2.0 * mid                                   # +1: the edit writes the value 1
    ans = np.array([GATE_FN[m["g2"]](int(mid[i]), int(cval[i])) for i, m in enumerate(meta)])
    opens = np.array([lets_through(m["g2"], int(cval[i])) for i, m in enumerate(meta)])
    pts = np.where(ld == 0, 0.5, (ld > 0) == (ans == 1))
    print(f"directions from {a.acts}: {n} prompts, {NL} layers ({time.time() - t0:.0f}s)", flush=True)

    lm = LM(a.model, threads=a.threads)
    assert lm.n_layers == NL
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    pos_all = circuit_positions(lm, cs)
    tok = {p: [pos_all[i][WHERE[p](meta[i])][-1] for i in range(n)] for p in READ}
    idx = list(range(n))[::a.stride]
    if a.limit:
        idx = idx[:a.limit]
    used = np.zeros(n, dtype=bool); used[idx] = True
    res = dict(args=vars(a), n=n, n_layers=NL, n_used=len(idx), ld=ld.tolist(), mid=mid.tolist(), c=cval.tolist(),
               answer=ans.tolist(), opens=opens.tolist(), accuracy=float(pts.mean()), read=list(READ),
               gap={p: gap[p].mean(0).tolist() for p in READ}, conds={}, ld_edit={}, moved={})
    # the unedited model must give the saved logit differences (the same file, examples and prompts)
    chk = run_circuits(lm, [cs[i] for i in idx[:8]])
    res["unedited_max_diff"] = float(np.max(np.abs(np.array(chk["ld"]) - ld[idx[:8]])))
    print(f"unedited, {len(idx[:8])} prompts: largest difference from the saved logit differences {res['unedited_max_diff']:.4f}", flush=True)
    assert res["unedited_max_diff"] < 0.05, "the model does not reproduce the saved run"

    rng = np.random.default_rng(a.seed)
    R = {p: rng.standard_normal((NL, X[p].shape[2])) for p in TOK.values()}
    layers = list(range(NL - 1))                              # the last layer is computed at the answer token only
    for item in [c for c in a.conds.split(",") if c]:
        kind, mult, toks, l0, l1 = parse(item, NL)
        new = np.full(n, np.nan)
        moved = {p: np.full((n, NL - 1), np.nan) for p in READ}
        for i in idx:
            j = place_of[i]
            edits = []
            for p in toks:
                for l in range(l0, l1 + 1):
                    u = U[p][j, l].astype(np.float64); g = gap[p][j, l]
                    if kind == "rand":
                        r = R[p][l] - (R[p][l] @ u) * u
                        u = r / np.linalg.norm(r)
                    elif kind in ("V", "Vx"):
                        k = ("VA" if meta[i]["g1"] == "AND" else "VO") if kind == "V" else ("VO" if meta[i]["g1"] == "AND" else "VA")
                        u = UV[(k, p)][j, l].astype(np.float64); g = gapV[(k, p)][j, l]
                    x0 = float(X[p][i, l].astype(np.float64) @ u)
                    edits.append((l, tok[p][i], "proj", (torch.from_numpy(u[None].astype(np.float32)),
                                                         torch.tensor([x0 + sign[i] * g * mult], dtype=torch.float32))))
            out = run_circuits(lm, [cs[i]], cache=layers, roles={"arg1", "arg2", "nl"}, edits=[edits])
            new[i] = float(out["ld"][0])
            for p in READ:
                h = out["resid"][0][WHERE[p](meta[i])].numpy().astype(np.float64)          # [layers, d]
                x_new = np.einsum("ld,ld->l", h, U[p][j, :NL - 1].astype(np.float64))
                x_old = np.einsum("ld,ld->l", X[p][i, :NL - 1].astype(np.float64), U[p][j, :NL - 1].astype(np.float64))
                moved[p][i] = (x_new - x_old) * sign[i] / gap[p][j, :NL - 1]
        res["ld_edit"][item] = [None if np.isnan(v) else float(v) for v in new]
        filled = np.where(np.isnan(new), ld, new)
        summ = {}
        for name, m_ in (("open", opens), ("hidden", ~opens)):
            s = np.array([i for i in idx if m_[i]])
            if not len(s):
                continue
            sh = (filled[s] - ld[s]) * sign[s]
            ok = s[pts[s] == 1]
            summ[name] = dict(n=int(len(s)), shift=float(sh.mean()), se=float(sh.std(ddof=1) / np.sqrt(len(s))) if len(s) > 1 else float("nan"),
                              n_right=int(len(ok)), sign_changed=float(np.mean((filled[ok] > 0) != (ld[ok] > 0))) if len(ok) else float("nan"),
                              follows_circuit=float(np.mean((filled[s] > 0) == (ld[s] > 0) if name == "hidden" else (filled[s] > 0) != (ans[s] == 1))))
        res["conds"][item] = dict(summary=summ, cells=cell_table(ld, filled, meta, mid, cval, used), tokens=toks, first=l0, last=l1, kind=kind,
                                  mult=mult)
        fm = np.array([f"{m['g1']}>{m['g2']}" for m in meta])
        res["moved"][item] = {p: {"all": np.nanmean(moved[p], 0).tolist(),
                                  **{f: np.nanmean(moved[p][fm == f], 0).tolist() for f in sorted(set(fm))},
                                  "open": np.nanmean(moved[p][opens], 0).tolist(), "hidden": np.nanmean(moved[p][~opens], 0).tolist()}
                              for p in READ}
        lr = min(NL - 2, max(l1, l0) + 4)
        print(f"{item:24s} " + "  ".join(f"{k}: shift {v['shift']:+.2f}±{v['se']:.2f} (n={v['n']}), sign changed {v['sign_changed']:.2f} of {v['n_right']}"
                                         for k, v in summ.items())
              + f"   read-offs moved at layer {lr}: " + " ".join(f"{p} {res['moved'][item][p]['all'][lr]:+.2f}" for p in READ)
              + f"   ({time.time() - t0:.0f}s)", flush=True)
        json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
