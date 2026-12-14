#!/usr/bin/env python
"""Where var4's own line puts the prompts whose spoken report of var4 is at chance (no model; referee Q, finding 2.3).

For one form and placement the 8 input assignments make two cells of 4 prompts: the cell in which the last gate lets
the middle gate through (open) and the cell in which it hides it.  In each cell one prompt has the middle gate at its
rare value (the AND of two 1s, the OR of two 0s): the odd prompt.  Asked in words for var4, the 14B model is at chance
in the open cells' odd prompts and right elsewhere (table nl_chat).  Is that an error of the report alone, or do the
states of var4's line already differ in those prompts?

Nothing is fitted.  For each form, placement, token and layer:

  step_h = state(hidden cell, odd prompt) - mean state(hidden cell, the three other prompts)
  coordinate of a state x = (x - mean state(hidden cell, the three others)) . step_h / |step_h|^2

so 0 is where the hidden cell's other prompts are on average and 1 is its odd prompt.  The open cell's odd prompt has
the same value of var4 as the hidden cell's odd prompt, so a line that held var4's value and nothing of the third input
would put it at 1 and the open cell's other prompts at 0.

Also computed: the cosine between the open cell's own step and step_h and the ratio of their lengths; the distance of
the open cell's odd prompt from the line through 0 and 1; and, over the 24 open-cell odd prompts, the correlation
between the coordinate and the unedited reply to `value` (logits towards the true value), plain and with the means of
the two forms removed, each with a permutation test (the second permutes within a form, because the two forms differ in
both quantities).  The same coordinates are computed on the raw-text prompts' states, where there is no report.
"""
import argparse, json, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))


def cells(L):
    """One entry per form and placement: the indices of the odd prompt and of the three others in the hidden and in
    the open cell."""
    out = []
    for fi, f in enumerate(L.two):
        rare = 1 if f[0] == "AND" else 0
        for pi, p in enumerate(L.places):
            idx = np.asarray(L.sel[(f, p)])
            hid, opn = idx[L.hidden[idx]], idx[~L.hidden[idx]]
            assert len(hid) == 4 and len(opn) == 4
            ho, oo = hid[L.mid[hid] == rare], opn[L.mid[opn] == rare]
            assert len(ho) == 1 and len(oo) == 1, "each cell has one prompt with the gate at its rare value"
            out.append(dict(form=fi, place=pi, rare=rare, ho=int(ho[0]), hr=[int(i) for i in hid if i != ho[0]],
                            oo=int(oo[0]), orest=[int(i) for i in opn if i != oo[0]]))
    return out


def place(H, cs):
    """H [prompts, d], one token at one layer -> per form and placement the coordinates along the hidden cell's step."""
    H = np.asarray(H, dtype=np.float64)
    res = []
    for c in cs:
        o = H[c["hr"]].mean(0)
        s = H[c["ho"]] - o
        ss = float(s @ s)
        q = lambda i: float((H[i] - o) @ s / ss)
        so = H[c["oo"]] - H[c["orest"]].mean(0)                 # the open cell's own step
        x = H[c["oo"]] - o
        res.append(dict(odd=q(c["oo"]), rest=[q(i) for i in c["orest"]], hrest=[q(i) for i in c["hr"]],
                        cos=float(so @ s / np.sqrt(float(so @ so) * ss)), length=float(np.sqrt(float(so @ so) / ss)),
                        off=float(np.sqrt(max(float(x @ x) - float(x @ s) ** 2 / ss, 0.0) / ss))))
    return res


def calibrate(H, cs, reply):
    """Does one read-off along the hidden cell's step give the reply in the open cell?  Per form: the straight line
    through the hidden cell's two kinds of prompt (mean coordinate, mean reply towards the gate's rare value), and what
    that line gives at the mean coordinates of the open cell's two kinds.  reply: {prompt: `1` minus `0` of the unedited
    reply to `value`}; of the three other prompts of a cell, the one that was asked is used.  Two points fix the line,
    so nothing is fitted to the open cell."""
    H = np.asarray(H, dtype=np.float64)
    out = []
    for f in sorted({c["form"] for c in cs}):
        X = {k: [] for k in ("ho", "hr", "oo", "or")}; Y = {k: [] for k in X}
        for c in cs:
            if c["form"] != f:
                continue
            o = H[c["hr"]].mean(0); s = H[c["ho"]] - o; ss = float(s @ s)
            hr = [i for i in c["hr"] if i in reply]; orr = [i for i in c["orest"] if i in reply]
            assert len(hr) == 1 and len(orr) == 1 and c["ho"] in reply and c["oo"] in reply, "one other prompt of each cell was asked"
            sgn = 1.0 if c["rare"] == 1 else -1.0                # towards the rare value
            for k, i in (("ho", c["ho"]), ("hr", hr[0]), ("oo", c["oo"]), ("or", orr[0])):
                X[k].append(float((H[i] - o) @ s / ss)); Y[k].append(sgn * reply[i])
        mx = {k: float(np.mean(v)) for k, v in X.items()}; my = {k: float(np.mean(v)) for k, v in Y.items()}
        slope = (my["ho"] - my["hr"]) / (mx["ho"] - mx["hr"])
        pred = {k: my["hr"] + slope * (mx[k] - mx["hr"]) for k in ("oo", "or")}
        xo = np.array(X["oo"]) - mx["oo"]; yo = np.array(Y["oo"]) - my["oo"]
        out.append(dict(x=mx, y=my, slope=float(slope), pred=pred, slope_odd=float(xo @ yo / (xo @ xo)), n=len(X["oo"])))
    return out


def corr(x, y):
    x = np.asarray(x, float) - np.mean(x); y = np.asarray(y, float) - np.mean(y)
    return float(x @ y / np.sqrt(float(x @ x) * float(y @ y)))


def centre(x, g):
    """x with the mean of each group of g removed."""
    x = np.asarray(x, float).copy()
    for v in np.unique(g):
        x[g == v] -= x[g == v].mean()
    return x


def perm_p(x, y, g, n=20000, seed=0):
    """Two-sided: the share of orders of y, permuted within the groups of g, whose |r| reaches the observed one.  The
    observed order counts as one of them, so the smallest value is 1/(n + 1)."""
    rng = np.random.default_rng(seed)
    x = np.asarray(x, float); y = np.asarray(y, float)
    r0 = abs(corr(x, y)); k = 1
    groups = [np.where(g == v)[0] for v in np.unique(g)]
    for _ in range(n):
        yp = y.copy()
        for m in groups:
            yp[m] = y[rng.permutation(m)]
        k += abs(corr(x, yp)) >= r0 - 1e-12
    return k / (n + 1)


def mse(v):
    v = np.asarray(v, float)
    return [float(v.mean()), float(v.std(ddof=1) / np.sqrt(len(v)))]


def summarise(P, form, y=None, ya=None, n_perm=20000):
    """P: the list place() returns; form [cells]; y, ya: the report and the answer of the open cells' odd prompts."""
    odd = np.array([p["odd"] for p in P]); rest = np.array([np.mean(p["rest"]) for p in P])
    o = dict(odd=mse(odd), odd_min=float(odd.min()), odd_max=float(odd.max()), odd_above_half=int((odd > 0.5).sum()), n=len(P),
             odd_by_form=[mse(odd[form == f]) for f in (0, 1)], rest=mse(rest), rest_by_form=[mse(rest[form == f]) for f in (0, 1)],
             diff=mse(odd - rest), cos=mse([p["cos"] for p in P]), length=mse([p["length"] for p in P]),
             off=mse([p["off"] for p in P]), hrest_spread=float(np.mean([np.std(p["hrest"]) for p in P])),
             coords=[float(v) for v in odd])
    if y is not None:
        zero = np.zeros(len(P), int)
        xw, yw = centre(odd, form), centre(y, form)
        o.update(r=corr(odd, y), p=perm_p(odd, y, zero, n_perm), r_within=corr(xw, yw), p_within=perm_p(xw, yw, form, n_perm),
                 slope_within=float(xw @ yw / (xw @ xw)), r_by_form=[corr(odd[form == f], y[form == f]) for f in (0, 1)])
    if ya is not None:
        o.update(r_answer=corr(odd, ya), r_answer_within=corr(centre(odd, form), centre(ya, form)))
    return o


class _Fake:
    """A layout of 2 forms x 3 placements x 8 assignments for the self-test."""
    def __init__(self):
        self.two = (("AND", "OR"), ("OR", "AND")); self.places = [(0, 1, 0), (0, 2, 0), (1, 2, 1)]
        self.sel = {}; mid, hidden = [], []
        k = 0
        for f in self.two:
            for p in self.places:
                self.sel[(f, p)] = np.arange(k, k + 8); k += 8
                for a in (0, 1):
                    for b in (0, 1):
                        for c in (0, 1):
                            mid.append((a & b) if f[0] == "AND" else (a | b))
                            hidden.append(c == 1 if f[1] == "OR" else c == 0)       # OR hides with c = 1, AND with c = 0
        self.mid = np.array(mid); self.hidden = np.array(hidden)


def selftest():
    ok = True
    def check(name, cond):
        nonlocal ok
        ok &= bool(cond)
        print(("PASS " if cond else "FAIL ") + name)
    rng = np.random.default_rng(0)
    L = _Fake(); cs = cells(L); d = 30
    check("cells: 6 form-placement groups, each with one odd prompt per cell", len(cs) == 6 and all(len(c["hr"]) == 3 and len(c["orest"]) == 3 for c in cs))
    check("cells: the odd prompts have the gate's rare value and the others do not",
          all(L.mid[c["ho"]] == L.mid[c["oo"]] == (1 if L.two[c["form"]][0] == "AND" else 0) and
              all(L.mid[i] != L.mid[c["ho"]] for i in c["hr"] + c["orest"]) for c in cs))
    check("cells: hidden and open prompts are told apart", all(L.hidden[c["ho"]] and all(L.hidden[c["hr"]]) and not L.hidden[c["oo"]] and not any(L.hidden[c["orest"]]) for c in cs))
    H = np.zeros((48, d)); plant = []
    for n_, c in enumerate(cs):
        o = rng.normal(size=d); s = rng.normal(size=d)
        w = rng.normal(size=d); w -= (w @ s) / (s @ s) * s; w *= np.sqrt((s @ s) / (w @ w))          # orthogonal to s, as long
        u = rng.normal(size=d); u -= (u @ s) / (s @ s) * s                                           # the third input's own shift
        off = rng.normal(size=(3, d)); off -= off.mean(0)                                             # the three others: mean zero
        off2 = rng.normal(size=(3, d)); off2 -= off2.mean(0)
        q = 0.4 + 0.1 * n_
        H[c["ho"]] = o + s
        H[c["hr"]] = o + off
        H[c["oo"]] = o + u + 0.1 * s + q * s + 0.3 * w
        H[c["orest"]] = o + u + 0.1 * s + off2
        plant.append(q)
    P = place(H, cs)
    check("place: the open cell's odd prompt lies at the planted coordinate", np.allclose([p["odd"] for p in P], [0.1 + q for q in plant], atol=1e-9))
    check("place: the open cell's other prompts lie at the planted shift on average", np.allclose([np.mean(p["rest"]) for p in P], 0.1, atol=1e-9))
    check("place: the hidden cell's other prompts lie at 0 on average", np.allclose([np.mean(p["hrest"]) for p in P], 0.0, atol=1e-9))
    check("place: cosine of the two steps", np.allclose([p["cos"] for p in P], [q / np.sqrt(q * q + 0.09) for q in plant], atol=1e-9))
    check("place: length of the open step over the hidden step", np.allclose([p["length"] for p in P], [np.sqrt(q * q + 0.09) for q in plant], atol=1e-9))
    H2 = H.copy(); H2[cs[0]["oo"]] += 0.5 * (H[cs[0]["ho"]] - H[cs[0]["hr"]].mean(0))
    check("place: moving one odd prompt half a step moves its coordinate by 0.5 and no other", np.isclose(place(H2, cs)[0]["odd"] - P[0]["odd"], 0.5)
          and np.allclose([a["odd"] for a in place(H2, cs)[1:]], [a["odd"] for a in P[1:]]))
    form = np.array([c["form"] for c in cs]); x = np.array([p["odd"] for p in P])
    y = 3 * x - 2 + np.where(form == 0, 5.0, -5.0)                                                    # a form offset hides the relation
    S = summarise(P, form, y, -y, n_perm=2000)
    check("summarise: r within the forms is 1 for a planted line with a form offset, and the plain r is not", np.isclose(S["r_within"], 1.0) and S["r"] < 0.9)
    check("summarise: slope within the forms", np.isclose(S["slope_within"], 3.0))
    check("summarise: the answer's r has the planted sign", np.isclose(S["r_answer_within"], -1.0))
    check("summarise: mean, range and count of the odd prompts' coordinates", np.isclose(S["odd"][0], x.mean()) and np.isclose(S["odd_min"], x.min())
          and np.isclose(S["odd_max"], x.max()) and S["odd_above_half"] == int((x > 0.5).sum()))
    check("summarise: the difference is odd minus the others", np.isclose(S["diff"][0], np.mean(x) - 0.1))
    # calibrate: a reply that is a straight line in the coordinate is given back exactly in the open cell
    sg = lambda c: 1.0 if c["rare"] == 1 else -1.0
    qq = lambda c, i: float((H[i] - H[c["hr"]].mean(0)) @ (H[c["ho"]] - H[c["hr"]].mean(0)) / np.sum((H[c["ho"]] - H[c["hr"]].mean(0)) ** 2))
    line = {0: (2.0, -3.0), 1: (5.0, 1.0)}                                                            # per form: slope, value at 0
    reply = {}
    for c in cs:
        for i in (c["ho"], c["hr"][1], c["oo"], c["orest"][2]):
            reply[i] = sg(c) * (line[c["form"]][1] + line[c["form"]][0] * qq(c, i))
    C = calibrate(H, cs, reply)
    check("calibrate: a planted line is given back (slope, and the open cell's two kinds)", all(np.isclose(C[f]["slope"], line[f][0]) and
          np.isclose(C[f]["pred"]["oo"], C[f]["y"]["oo"]) and np.isclose(C[f]["pred"]["or"], C[f]["y"]["or"]) and np.isclose(C[f]["slope_odd"], line[f][0]) for f in (0, 1)))
    reply2 = dict(reply)
    for c in cs:
        reply2[c["oo"]] += sg(c) * 1.5                                                                # the open cell's odd prompts reply 1.5 higher
    C2 = calibrate(H, cs, reply2)
    check("calibrate: a reply 1.5 above the line in the open cell's odd prompts shows as observed minus predicted = 1.5",
          all(np.isclose(C2[f]["y"]["oo"] - C2[f]["pred"]["oo"], 1.5) and np.isclose(C2[f]["pred"]["or"], C2[f]["y"]["or"]) for f in (0, 1)))
    check("calibrate: the reply is counted towards the rare value (an OR's sign is turned)", np.isclose(C[1]["y"]["ho"], line[1][1] + line[1][0] * 1.0))
    x24 = rng.normal(size=24); g24 = np.repeat([0, 1], 12)
    check("perm_p: a planted line gives the smallest possible p", np.isclose(perm_p(x24, 2 * x24 + 1, np.zeros(24, int), 2000), 1 / 2001))
    check("perm_p: an unrelated order gives no small p", perm_p(x24, rng.normal(size=24), g24, 2000) > 0.05)
    check("perm_p: two-sided (a reversed line is as extreme)", np.isclose(perm_p(x24, -x24, g24, 2000), 1 / 2001))
    check("corr and centre", np.isclose(corr([1, 2, 3], [2, 4, 7]), np.corrcoef([1, 2, 3], [2, 4, 7])[0, 1]) and np.allclose(centre(np.array([1., 3, 5, 9]), np.array([0, 0, 1, 1])), [-1, 1, -2, 2]))
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def states(path):
    """-> (memory-mapped states [prompts, layers, tokens, d], labels, layers) of a per-token file or of the chat lines' file."""
    info = json.load(open(os.path.join(path, "info.json")))
    f = os.path.join(path, "tokens.f16")
    if os.path.exists(f):
        labels, layers = info["labels"], info["layers"]
    else:
        from lm_chat_report import KEEP, FIRST_LAYER
        f = os.path.join(path, "lines.f16")
        labels, layers = KEEP, list(range(FIRST_LAYER, FIRST_LAYER + info["shape"][1]))
    TM = np.load(f, mmap_mode="r")
    assert TM.shape == tuple(info["shape"]) and info["done"] == TM.shape[0], "the stored states are not complete"
    return TM, labels, layers


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", default=""); ap.add_argument("--states", default=""); ap.add_argument("--raw", default="")
    ap.add_argument("--chat", default=""); ap.add_argument("--out", default="")
    ap.add_argument("--tokens", default="m_nl,m_b"); ap.add_argument("--layers", default="26,28,30,34,40")
    ap.add_argument("--perms", type=int, default=20000); ap.add_argument("--selftest", type=int, default=0)
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    from lm_depth2_classes import layout
    z = np.load(a.acts, allow_pickle=True)
    L = layout(z)
    cs = cells(L)
    form = np.array([c["form"] for c in cs])
    r = json.load(open(a.chat))
    assert list(r["mid"]) == [int(v) for v in L.mid] and list(r["opens"]) == [bool(not h) for h in L.hidden], "the chat file is of other prompts"
    # the unedited reply to `value` of the open cells' odd prompts: each is the base of one run
    base = {d[0]: k for k, d in enumerate(r["directed"]) if k % 2 == 0}
    assert all(c["oo"] in base for c in cs), "an open cell's odd prompt was not asked"
    sign = lambda i: 2 * int(L.mid[i]) - 1
    y = np.array([r["runs"]["none"][base[c["oo"]]]["value"]["digit"] * sign(c["oo"]) for c in cs])
    truth = np.array(r["truth"])
    reply = {d[0]: r["runs"]["none"][k]["value"]["digit"] for k, d in enumerate(r["directed"])}      # every asked prompt is the base of one run
    assert len(reply) == len(r["directed"])
    ya = np.array([r["first_turn"][c["oo"]]["digit"] * (2 * int(truth[c["oo"]]) - 1) for c in cs])
    toks = a.tokens.split(","); want = [int(v) for v in a.layers.split(",")]
    res = dict(args=vars(a), names=L.names, n=len(cs), report=[float(v) for v in y], answer=[float(v) for v in ya],
               report_right=int((y > 0).sum()), prompts=[c["oo"] for c in cs], form=[int(v) for v in form])
    # the same replies by the input line on which the third input stands (line 1 is var1)
    third = np.array([int(z["c"][c["oo"]]) for c in cs])
    res["by_third_line"] = [[dict(line=int(l) + 1, n=int(m.sum()), right=int((y[m] > 0).sum()), mean=float(y[m].mean()),
                                  lo=float(y[m].min()), hi=float(y[m].max()))
                             for l in sorted(set(third.tolist())) for m in [(form == f) & (third == l)]] for f in (0, 1)]
    allx = []
    for key, path in (("chat", a.states), ("raw", a.raw)):
        if not path:
            continue
        TM, labels, layers = states(path)
        assert TM.shape[0] == L.n
        res[key] = {}
        for t in toks:
            res[key][t] = {}
            for l in want:
                if l not in layers:
                    continue
                H = np.asarray(TM[:, layers.index(l), labels.index(t), :], dtype=np.float64)
                P = place(H, cs)
                S = summarise(P, form, y if key == "chat" else None, ya if key == "chat" else None, a.perms)
                res[key][t][str(l)] = S
                if key == "chat":
                    S["calib"] = calibrate(H, cs, reply)
                    allx.append(centre(np.array(S["coords"]), form) / np.std(centre(np.array(S["coords"]), form)))
                    print(f"{key} {t} L{l}: odd {S['odd'][0]:.3f} +- {S['odd'][1]:.3f} ({S['odd_min']:.2f} to {S['odd_max']:.2f}; {S['odd_above_half']} of {S['n']} above 0.5), "
                          f"others {S['rest'][0]:+.3f} +- {S['rest'][1]:.3f}, cos {S['cos'][0]:.3f} +- {S['cos'][1]:.3f}, length {S['length'][0]:.2f}, "
                          f"r {S['r']:+.2f} (p {S['p']:.4f}), within forms {S['r_within']:+.2f} (p {S['p_within']:.4f}), by form {S['r_by_form'][0]:+.2f} {S['r_by_form'][1]:+.2f}, "
                          f"answer r {S['r_answer']:+.2f}", flush=True)
                    print("   line through the hidden cell: " + "; ".join(
                        f"{L.names[f]} slope {c_['slope']:.2f}, open odd at {c_['x']['oo']:.2f}: {c_['y']['oo']:+.2f} (line {c_['pred']['oo']:+.2f}), "
                        f"open other at {c_['x']['or']:+.2f}: {c_['y']['or']:+.2f} (line {c_['pred']['or']:+.2f}), slope among the odd {c_['slope_odd']:+.1f}"
                        for f, c_ in enumerate(S["calib"])), flush=True)
                else:
                    print(f"{key} {t} L{l}: odd {S['odd'][0]:.3f} +- {S['odd'][1]:.3f}, others {S['rest'][0]:+.3f} +- {S['rest'][1]:.3f}, cos {S['cos'][0]:.3f}, length {S['length'][0]:.2f}", flush=True)
    if allx:
        # one test over all tokens and layers: the mean of the standardised coordinates (form means removed) against the report
        xm = np.mean(allx, axis=0); yw = centre(y, form)
        res["combined"] = dict(n_pairs=len(allx), r_within=corr(xm, yw), p_within=perm_p(xm, yw, form, a.perms),
                               r_by_form=[corr(xm[form == f], y[form == f]) for f in (0, 1)],
                               r_answer_within=corr(xm, centre(ya, form)))
        print("combined:", res["combined"])
    json.dump(res, open(a.out, "w"))


if __name__ == "__main__":
    main()
