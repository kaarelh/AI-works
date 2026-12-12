"""Are the operands of the last gate variables at the answer tokens of a pretrained LM?

Depth-1 circuits: a few inputs and one gate, out = G(x, y), G in {AND, OR, XOR}; the other inputs are unused.

For each variable (x = first operand, y = second operand, u = an unused input) a direction is computed at every
layer and answer token as a difference of class means that cannot contain the answer: inside a cell with the
gate type and the other operand fixed, and for AND and OR only in the cell where the other operand absorbs the
variable (so the answer is constant); for XOR the two cells are averaged, which cancels the answer because
the answer moves in opposite directions in them.  Directions for a test prompt leave that prompt out.

Edits at the answer tokens push the variable to its other value:
    held    at every layer >= L0, the coordinate along that layer's direction is set to the prompt's own
            coordinate moved by the gap between the class means
    add     at one layer, the class-mean difference is added (times a scale)
and the model's answer is compared with the circuit's counterfactual.  The XOR prompts are the decisive ones:
there the answer must flip whatever the other operand is, upwards for one value of the other operand and
downwards for the other.  A direction that merely pushes the answer logit one way cannot do that; it would flip
at most the half of the prompts in which it happens to push towards the other answer.  Controls: the direction
of an unused input (the answer must never change), a random direction with the same step, and the direction
of the answer itself (which, pushed towards the other answer, shows how large a step a plain logit push needs).
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix, circuit_block
from lm import LM
from lm_tools import default_shots, run_circuits

ABSORB = {"AND": 0, "OR": 1}
CELLS = {"XOR": (0, 1), "AND": (0,), "OR": (1,)}  # values of the other operand used for a direction


def roles(c):
    last = len(c) - 1
    x_, y_ = c.args[last]
    unused = [j for j in range(last) if j not in (x_, y_)]
    v = c.evaluate()
    g = c.kinds[last]
    r = dict(line=dict(x=x_, y=y_, u=unused[0]), g=g, val=dict(x=v[x_], y=v[y_], u=v[unused[0]], out=v[last]),
             unused=[v[j] for j in unused])
    r["flips"] = dict(x=g == "XOR" or v[y_] != ABSORB[g], y=g == "XOR" or v[x_] != ABSORB[g], u=False, out=True)
    for k in ("x", "y", "u"):  # check against the circuit itself
        assert (c.evaluate(do={r["line"][k]: 1 - r["val"][k]})[-1] != v[last]) == r["flips"][k], (c.text(), k)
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
            cells = [[i for i in range(n) if i != leave and rs[i]["g"] == g and rs[i]["val"][other] == ov] for ov in CELLS[g]]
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

    Per gate type and layer: the class-mean direction of the first operand is taken from one half of the prompts,
    and on the other half the projection onto it is regressed on the values of the two operands and of the unused
    inputs (then the halves are swapped and the results averaged).  Returned per gate and layer: the regression
    coefficients (activation units per input), the share of variance explained, and the mean projection of each
    truth-table cell (x, y) relative to the cell (0, 0), in units of the first operand's coefficient."""
    out = {}
    rng = np.random.default_rng(seed)
    for g in sorted({r["g"] for r in rs}):
        idx = np.array([i for i in range(len(rs)) if rs[i]["g"] == g])
        idx = idx[rng.permutation(len(idx))]
        halves = [idx[: len(idx) // 2], idx[len(idx) // 2:]]
        nu = len(rs[idx[0]]["unused"])
        feats = lambda sel: np.array([[1, rs[i]["val"]["x"], rs[i]["val"]["y"]] + list(rs[i]["unused"]) for i in sel], dtype=float)
        for l in layers:
            coefs, r2s, cells = [], [], []
            for A, B in (halves, halves[::-1]):
                xa = np.array([rs[i]["val"]["x"] for i in A])
                d = XA[A[xa == 1], l, -1].mean(0) - XA[A[xa == 0], l, -1].mean(0)
                u = d / np.linalg.norm(d)
                proj = XA[B, l, -1] @ u
                F = feats(B)
                b, *_ = np.linalg.lstsq(F, proj, rcond=None)
                r2s.append(1 - ((proj - F @ b) ** 2).sum() / ((proj - proj.mean()) ** 2).sum())
                coefs.append(b[1:])
                cm = {}
                for (cx, cy) in ((0, 0), (0, 1), (1, 0), (1, 1)):
                    sel = [k for k, i in enumerate(B) if rs[i]["val"]["x"] == cx and rs[i]["val"]["y"] == cy]
                    cm[(cx, cy)] = proj[sel].mean() if sel else np.nan
                cells.append([(cm[k] - cm[(0, 0)]) / b[1] for k in ((0, 1), (1, 0), (1, 1))])
            c = np.mean(coefs, 0)
            out[f"{g}|{l}"] = dict(coef=dict(x=float(c[0]), y=float(c[1]), unused=[float(v) for v in c[2:2 + nu]]),
                                   r2=float(np.mean(r2s)), cells=dict(zip(("01", "10", "11"), [float(v) for v in np.nanmean(cells, 0)])),
                                   n=int(len(idx)))
    return out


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
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", required=True)
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    lm.set_prefix(make_prefix(default_shots(a.shots, naming=a.naming)))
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
    right = np.array([(ld[i] > 0) == bool(rs[i]["val"]["out"]) for i in range(n)])
    acc_g = {g: float(right[[i for i in range(n) if rs[i]["g"] == g]].mean()) for g in gates}
    print(f"ran {n} prompts in {time.time() - t0:.0f}s; accuracy {right.mean():.3f} {acc_g}; answer tokens {K}", flush=True)
    res = dict(args=vars(a), n=n, n_ans=K, accuracy=float(right.mean()), acc_by_gate=acc_g,
               mean_abs_ld={g: float(np.abs(ld[[i for i in range(n) if rs[i]["g"] == g]]).mean()) for g in gates})
    res["all"] = [dict(g=rs[i]["g"], val=rs[i]["val"], unused=rs[i]["unused"], ld=float(ld[i]), right=bool(right[i])) for i in range(n)]
    res["count"] = count_check(XA, rs, [int(x) for x in a.count_layers.split(",") if int(x) < NL], seed=a.seed)
    for k, v in res["count"].items():
        print(f"count check {k:7s} coef x {v['coef']['x']:+.2f} y {v['coef']['y']:+.2f} unused " + " ".join(f"{u_:+.2f}" for u_ in v["coef"]["unused"])
              + f"  R2 {v['r2']:.2f}  cells (0,1) {v['cells']['01']:+.2f} (1,0) {v['cells']['10']:+.2f} (1,1) {v['cells']['11']:+.2f}", flush=True)
    if a.base_only:
        json.dump(res, open(a.out, "w"))
        print(f"done in {time.time() - t0:.0f}s", flush=True)
        return
    # test prompts: answered correctly, the same number for each gate type
    test = []
    for g in gates:
        ok = [i for i in range(n) if right[i] and rs[i]["g"] == g]
        random.Random(a.seed).shuffle(ok)
        test += ok[:a.n_test // len(gates)]
    test = sorted(test)
    g_rand = np.random.default_rng(a.seed)
    names = a.vars.split(",")
    # directions for every test prompt: unit vector and gap [L, K], and readoff accuracy of the direction
    #   x, y, u, out  differences of class means (see the top of the file)
    #   xo            x minus u: what being an operand adds to the effect any input value has on the answer tokens
    #   cell          the difference between the prompt's own cell of the truth table and the cell with x flipped
    #                 (unlike x, it contains the answer whenever the two cells have different answers)
    U, GAP, read = {}, {}, {v: np.zeros((NL, K)) for v in ("x", "y", "u", "out")}
    D = {}
    for i in test:
        og = rs[i]["g"] if a.dirs_from == "own" else None
        for var in ("x", "y", "u", "out"):
            d, mid = direction(XA, rs, var, i, only_g=og)
            D[var] = d
            pred = ((XA[i] - mid) * d).sum(-1) > 0               # [L, K]
            read[var] += (pred == bool(rs[i]["val"][var])) / len(test)
        D["xo"] = D["x"] - D["u"]
        D["cell"], _ = direction(XA, rs, "x", i, only_g=rs[i]["g"], cell=rs[i]["val"]["y"])
        for var, d in D.items():
            gap = np.linalg.norm(d, axis=-1)                    # [L, K]
            U[(i, var)], GAP[(i, var)] = d / np.maximum(gap, 1e-9)[..., None], gap
        r = g_rand.standard_normal(U[(i, "x")].shape).astype(np.float32)
        U[(i, "rand")], GAP[(i, "rand")] = r / np.linalg.norm(r, axis=-1, keepdims=True), GAP[(i, "x")]
    res["readoff"] = {v: read[v].tolist() for v in read}
    res["gap"] = {v: np.mean([GAP[(i, v)] for i in test], 0).tolist() for v in ("x", "y", "u", "out", "xo", "cell")}
    res["cos"] = {}
    for g in gates:  # cosines between the directions, by gate type of the test prompt
        sel = [i for i in test if rs[i]["g"] == g]
        for p, q in (("x", "y"), ("x", "u"), ("x", "out"), ("xo", "out"), ("xo", "u"), ("cell", "x"), ("cell", "out")):
            res["cos"][f"{g}|{p}|{q}"] = np.mean([(U[(i, p)] * U[(i, q)]).sum(-1) for i in sel], 0).tolist()
    for v in read:
        print(f"readoff {v:3s} last token, every 2nd layer:", " ".join(f"{x:.2f}" for x in read[v][::2, -1]), flush=True)
    for g in gates:
        for p, q in (("x", "y"), ("x", "u"), ("x", "out"), ("xo", "out")):
            print(f"{g} cos({p}, {q}) last token:", " ".join(f"{x:+.2f}" for x in np.array(res["cos"][f"{g}|{p}|{q}"])[::2, -1]), flush=True)
    print(f"directions for {len(test)} test prompts ({time.time() - t0:.0f}s)", flush=True)

    def score(o_ld, name):
        """Flip rates against the circuit's counterfactual, by gate type; for XOR also by the other operand."""
        var = "x" if name in ("rand", "xo", "cell") else name
        rec = {}
        for g in gates:
            for case in ("flip", "same"):
                sel = [m for m, i in enumerate(test) if rs[i]["g"] == g and rs[i]["flips"][var] == (case == "flip")]
                if not sel:
                    continue
                fl = [float((o_ld[m] > 0) != (ld[test[m]] > 0)) for m in sel]
                # shift of the logit difference towards the other answer
                tow = [float((ld[test[m]] - o_ld[m]) * np.sign(ld[test[m]])) for m in sel]
                e = dict(flip_rate=float(np.mean(fl)), toward=float(np.mean(tow)), n=len(sel))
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

    res["held"], res["add"] = {}, {}
    for name in names:
        var = "x" if name in ("rand", "xo", "cell") else name
        for l0 in [int(x) for x in a.held_from.split(",")]:
            for hs in [float(x) for x in a.held_scales.split(",")]:
                edits = []
                for i in test:
                    sign = 1.0 - 2.0 * rs[i]["val"][var]
                    u, gap = U[(i, name)], GAP[(i, name)]
                    edits.append([(l, ans_pos[i][k], "proj", (torch.tensor(u[l, k])[None], torch.tensor(
                        [float(XA[i, l, k] @ u[l, k]) + hs * sign * float(gap[l, k])]))) for l in range(l0, NL) for k in range(K)])
                o = lm.run([texts[i] for i in test], edits=edits, batch_size=16)
                res["held"][f"{name}|{l0}|{hs}"] = score(o["ld"], name)
                show(f"held from L{l0:2d} x{hs:g} {name:4s}", res["held"][f"{name}|{l0}|{hs}"])
                json.dump(res, open(a.out, "w"))
    for name in names:
        var = "x" if name in ("rand", "xo", "cell") else name
        for l in [int(x) for x in a.add_layers.split(",") if x]:
            for s in [float(x) for x in a.scales.split(",")]:
                edits = []
                for i in test:
                    sign = 1.0 - 2.0 * rs[i]["val"][var]
                    u, gap = U[(i, name)], GAP[(i, name)]
                    edits.append([(l, ans_pos[i][k], "add", torch.tensor(s * sign * gap[l, k] * u[l, k])) for k in range(K)])
                o = lm.run([texts[i] for i in test], edits=edits, batch_size=32)
                res["add"][f"{name}|{l}|{s}"] = score(o["ld"], name)
                show(f"add at L{l:2d} x{s:g} {name:4s}", res["add"][f"{name}|{l}|{s}"])
                json.dump(res, open(a.out, "w"))
    res["test"] = [dict(i=i, g=rs[i]["g"], val=rs[i]["val"], ld=float(ld[i])) for i in test]
    json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
