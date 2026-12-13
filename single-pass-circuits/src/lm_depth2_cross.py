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
circuit's answer does not depend on (a, b)).

  python src/lm_depth2_cross.py --model <gguf> --acts runs/acts/<tag>_depth2.npz --out results/lm_depth2_cross_<tag>.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from lm_depth2_classes import layout, lets_through

AB = ((0, 0), (0, 1), (1, 0), (1, 1))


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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=""); ap.add_argument("--acts", default="")
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--forms", default="AND>OR,OR>AND")
    ap.add_argument("--hidden", type=int, default=0); ap.add_argument("--limit", type=int, default=0, help="only the first cells (a test)")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", default="")
    ap.add_argument("--selftest", type=int, default=0); ap.add_argument("--reanalyse", type=int, default=0)
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    if a.reanalyse:
        res = json.load(open(a.out)); res["summary"] = summarise(res); json.dump(res, open(a.out, "w")); report(res); return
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
                if not opens and not a.hidden:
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
    for n_, cell in enumerate(cells):
        P = cell["prompts"]
        lines = [(lambda s: s["midline"] + s["outline"])(token_sets(pos[i], meta[i])) for i in P]
        assert all(l_ == lines[0] for l_ in lines)
        toks = lines[0]
        st, T = [], np.zeros((4, 4))
        for k, i in enumerate(P):
            o = lm.run([texts[i]], cache=layers, keep=[toks])
            st.append(o["resid"][0].float())                                # [layers, tokens, d]
            T[k, k] = float(o["ld"][0])
            res["max_ld_diff"] = max(res["max_ld_diff"], abs(T[k, k] - ld[i]))
        for x in range(4):
            for y in range(4):
                if x == y:
                    continue
                edits = [(l, t, "set", st[y][l, q]) for q, t in enumerate(toks) for l in layers]
                T[x, y] = float(lm.run([texts[P[x]]], edits=[edits])["ld"][0])
        cell = dict(cell, table=T.tolist())
        res["cells"].append(cell)
        if (n_ + 1) % 4 == 0 or n_ + 1 == len(cells):
            res["summary"] = summarise(res)
            json.dump(res, open(a.out, "w"))
            print(f"{n_ + 1}/{len(cells)} cells ({time.time() - t0:.0f}s); the unedited runs differ from the saved logit differences by at most {res['max_ld_diff']:.4f}", flush=True)
    assert res["max_ld_diff"] < 0.05
    report(res)
    print(f"done in {time.time() - t0:.0f}s", flush=True)


def report(res):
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
