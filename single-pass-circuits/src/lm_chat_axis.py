#!/usr/bin/env python
"""Where var4's own line puts the prompts whose spoken report of var4 is at chance (no model; referee Q, finding 2.3;
the unit of observation, the exact test and the two further steps after referee S, findings 1 and 3; the test that
does not take the two gate words as independent and the figures by state after referee T, findings 1, 3 and 12).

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

The unit of observation.  Two placements that differ only in the order of the last gate's two operands have the same
text up to the end of the middle gate's line, so a model that reads from left to right has the same states there in
both.  The 24 forms and placements are therefore 12 distinct states of the line, each present twice (line_states()).
Every standard error and test below is over the 12, with the two reports of a state averaged, and main() asserts
that the stored states of the two are identical.  calibrate() and calibrate_axis() take plain means over the 12
entries of a form; each state has two entries there, so those means equal the means over the 6 states, and they
carry no error.

The 12 states are 6 layouts (the lines of the two operands, in order), each under an AND and under an OR.  The exact
test within the forms reorders the reports of the two forms separately, which takes the two gate words as independent.
combined() therefore also gives the test in which the six layouts are reordered alike under both words (720 orders),
the correlation over the six layouts with the two words averaged, and the correlation between the two words over the
layouts.  The sign count over the pairs of states with the same operand lines in the other order is given per pair of
lines as well: a pair of lines counts once if both gate words agree in it.

Also computed: the cosine between the open cell's own step and step_h and the ratio of their lengths; the distance of
the open cell's odd prompt from the line through 0 and 1; and, over the 12 states, the correlation between the
coordinate and the unedited reply to `value` of the open cells' odd prompts (logits towards the true value), plain and
with the means of the two forms removed.  The test of the second is exact: every order of the reports within a form
(720 x 720).  The same coordinates are computed on the raw-text prompts' states, where there is no report.

The step is a choice.  Two others are computed next to it (AXES): the open cell's own step, and the step of var4's
value whatever the third input (from the mean of both cells' six other prompts to the mean of their two odd prompts).
For each, the straight line through two kinds of prompt and what it gives for the reports of the remaining kinds.
"""
import argparse, json, os, sys
from itertools import permutations
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))

AXES = ("hidden", "open", "value")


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


def line_states(cs, L):
    """-> (for each entry of cs the index of its distinct state of the middle gate's line, the list of those states as
    (form, line of a, line of b)).  Entries that differ only in the slot of the middle gate in the last gate's line
    have the same text up to the end of the middle gate's line, and so the same states there."""
    key = [(c["form"], int(L.places[c["place"]][0]), int(L.places[c["place"]][1])) for c in cs]
    ks = sorted(set(key))
    return np.array([ks.index(k) for k in key]), ks


def twin_of(L, cs):
    """-> for every prompt of cs the prompt with the same form, operand lines and input values and the other slot
    (-1 where the layout has none)."""
    tw = np.full(L.n, -1)
    by = {}
    for c in cs:
        p = L.places[c["place"]]
        for i in [c["ho"], c["oo"]] + c["hr"] + c["orest"]:
            by[(c["form"], int(p[0]), int(p[1]), int(p[2]), int(L.av[i]), int(L.bv[i]), int(L.cv[i]))] = i
    for (f, la, lb, sl, a, b, c_), i in by.items():
        j = by.get((f, la, lb, 1 - sl, a, b, c_))
        if j is not None:
            tw[i] = j
    return tw


def _step(H, c, axis):
    """The origin and the step of one of the three axes, for one form and placement."""
    if axis == "hidden":
        o = H[c["hr"]].mean(0); tip = H[c["ho"]]
    elif axis == "open":
        o = H[c["orest"]].mean(0); tip = H[c["oo"]]
    elif axis == "value":
        o = H[c["hr"] + c["orest"]].mean(0); tip = 0.5 * (H[c["ho"]] + H[c["oo"]])
    else:
        raise ValueError(axis)
    return o, tip - o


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


def place_axis(H, cs, axis):
    """As place(), along one of the three steps: per form and placement the coordinate of the hidden cell's odd prompt
    (ho), of the open cell's (oo), and the mean coordinates of each cell's three other prompts (hr, or)."""
    H = np.asarray(H, dtype=np.float64)
    res = []
    for c in cs:
        o, s = _step(H, c, axis); ss = float(s @ s)
        q = lambda i: float((H[i] - o) @ s / ss)
        res.append(dict(ho=q(c["ho"]), oo=q(c["oo"]), hr=float(np.mean([q(i) for i in c["hr"]])),
                        **{"or": float(np.mean([q(i) for i in c["orest"]]))}))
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


def calibrate_axis(H, cs, reply, axis):
    """As calibrate(), along one of the three steps.  The line goes through the two kinds of prompt that define the
    step: the hidden cell's (axis `hidden`), the open cell's (`open`), or both cells' pooled (`value`: the asked other
    prompts of both cells against the two odd prompts).  -> per form the mean coordinate x and the mean reply y of the
    four kinds (ho, hr, oo, or), the slope, and the value of the line at each kind's mean coordinate."""
    H = np.asarray(H, dtype=np.float64)
    out = []
    for f in sorted({c["form"] for c in cs}):
        X = {k: [] for k in ("ho", "hr", "oo", "or")}; Y = {k: [] for k in X}
        for c in cs:
            if c["form"] != f:
                continue
            o, s = _step(H, c, axis); ss = float(s @ s)
            hr = [i for i in c["hr"] if i in reply]; orr = [i for i in c["orest"] if i in reply]
            assert len(hr) == 1 and len(orr) == 1 and c["ho"] in reply and c["oo"] in reply, "one other prompt of each cell was asked"
            sgn = 1.0 if c["rare"] == 1 else -1.0
            for k, i in (("ho", c["ho"]), ("hr", hr[0]), ("oo", c["oo"]), ("or", orr[0])):
                X[k].append(float((H[i] - o) @ s / ss)); Y[k].append(sgn * reply[i])
        mx = {k: float(np.mean(v)) for k, v in X.items()}; my = {k: float(np.mean(v)) for k, v in Y.items()}
        if axis == "hidden":
            tip, base = (mx["ho"], my["ho"]), (mx["hr"], my["hr"])
        elif axis == "open":
            tip, base = (mx["oo"], my["oo"]), (mx["or"], my["or"])
        else:
            tip = (0.5 * (mx["ho"] + mx["oo"]), 0.5 * (my["ho"] + my["oo"]))
            base = (0.5 * (mx["hr"] + mx["or"]), 0.5 * (my["hr"] + my["or"]))
        slope = (tip[1] - base[1]) / (tip[0] - base[0])
        out.append(dict(x=mx, y=my, slope=float(slope), pred={k: float(base[1] + slope * (mx[k] - base[0])) for k in X}))
    return out


def corr(x, y):
    x = np.asarray(x, float) - np.mean(x); y = np.asarray(y, float) - np.mean(y)
    return float(x @ y / np.sqrt(float(x @ x) * float(y @ y)))


def centre(x, g):
    """x with the mean of each group of g removed."""
    x = np.asarray(x, float).copy(); g = np.asarray(g)
    for v in np.unique(g):
        x[g == v] -= x[g == v].mean()
    return x


def group_mean(v, g):
    """The mean of v over the entries of each group 0..max(g)."""
    v = np.asarray(v, float); g = np.asarray(g)
    return np.array([v[g == k].mean() for k in range(int(g.max()) + 1)])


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


def perm_exact(x, y, g):
    """Exact: over every order of y within the groups of g, the share whose correlation with x is as large in size as
    the observed one (two-sided) and the share whose correlation is as large (one-sided).  x and y are centred within
    the groups first; an order within the groups then changes neither length, so the correlation is the sum of the
    groups' cross products over a constant.  -> (two-sided p, one-sided p, number of orders)."""
    x = centre(x, g); y = centre(y, g)
    sums = None
    for v in np.unique(g):
        m = np.where(np.asarray(g) == v)[0]
        assert len(m) <= 8, "too many orders to enumerate"
        idx = np.array(list(permutations(range(len(m)))))
        s = y[m][idx] @ x[m]                                        # the cross product of every order of this group
        sums = s if sums is None else (sums[:, None] + s[None, :]).ravel()
    s0 = float(x @ y)
    return float(np.mean(np.abs(sums) >= abs(s0) - 1e-12)), float(np.mean(sums >= s0 - 1e-12)), int(len(sums))


def partial(x, y, z):
    """The correlation of x and y with z taken out of both."""
    rxy, rxz, ryz = corr(x, y), corr(x, z), corr(y, z)
    return float((rxy - rxz * ryz) / np.sqrt((1 - rxz ** 2) * (1 - ryz ** 2)))


def mse(v):
    v = np.asarray(v, float)
    return [float(v.mean()), float(v.std(ddof=1) / np.sqrt(len(v)))]


def order_pairs(keys):
    """The pairs of states (i, j) of one form whose operands stand on the same two lines in the other order."""
    return [(i, j) for i, k in enumerate(keys) for j, k2 in enumerate(keys)
            if i < j and k[0] == k2[0] and k[1] == k2[2] and k[2] == k2[1]]


def pair_signs(x, y, keys):
    """For the pairs of order_pairs(): does the state further along x report more towards the true value (y)?
    -> dict(pairs, agree, p: the sign test over the pairs; line_pairs: the pairs of lines, whatever the form;
    line_pairs_agree: those in which every form's pair agrees; line_pairs_same_sign: those in which the difference of x
    has one sign under every form and so has the difference of y; p_lines: the sign test over the pairs of lines)."""
    x = np.asarray(x, float); y = np.asarray(y, float)
    pr = order_pairs(keys)
    agree = [bool((x[i] - x[j]) * (y[i] - y[j]) > 0) for i, j in pr]
    lines = sorted({tuple(sorted(keys[i][1:])) for i, j in pr})
    by = {l: [n for n, (i, j) in enumerate(pr) if tuple(sorted(keys[i][1:])) == l] for l in lines}
    # the same orientation in every form: the state whose first operand stands on the earlier line, minus the other
    dx = {l: [(x[pr[n][0]] - x[pr[n][1]]) * (1 if keys[pr[n][0]][1] < keys[pr[n][0]][2] else -1) for n in by[l]] for l in lines}
    dy = {l: [(y[pr[n][0]] - y[pr[n][1]]) * (1 if keys[pr[n][0]][1] < keys[pr[n][0]][2] else -1) for n in by[l]] for l in lines}
    one = lambda v: bool(np.all(np.array(v) > 0) or np.all(np.array(v) < 0))
    la = [all(agree[n] for n in by[l]) for l in lines]
    return dict(pairs=len(pr), agree=int(sum(agree)), p=float(sign_p(int(sum(agree)), len(pr))) if pr else 1.0,
                line_pairs=len(lines), line_pairs_agree=int(sum(la)),
                line_pairs_same_sign=int(sum(one(dx[l]) and one(dy[l]) for l in lines)),
                p_lines=float(sign_p(int(sum(la)), len(lines))) if lines else 1.0,
                dx=[[float(v) for v in dx[l]] for l in lines], dy=[[float(v) for v in dy[l]] for l in lines],
                lines=[[int(v) for v in l] for l in lines])


def perm_aligned(x, y, fg, keys):
    """The exact test with the layouts reordered alike under both gate words.  x, y [states]; fg the form of a state;
    keys the states as (form, line of a, line of b).  Every layout (line of a, line of b) must stand under every form.
    x and y are centred within the forms, the statistic is their cross product summed over the forms (the correlation
    within the forms up to a constant), and one order of the layouts is applied to y in all forms at once.
    -> (two-sided p, one-sided p, number of orders)."""
    x = centre(x, fg); y = centre(y, fg)
    lay = sorted({tuple(k[1:]) for k in keys}); forms = sorted({k[0] for k in keys})
    idx = np.array([[keys.index((f,) + l) for l in lay] for f in forms])      # [forms, layouts] -> state
    assert len(lay) <= 8, "too many orders to enumerate"
    X = x[idx]; Y = y[idx]
    perms = np.array(list(permutations(range(len(lay)))))
    sums = np.zeros(len(perms))
    for a in range(len(forms)):
        sums += Y[a][perms] @ X[a]
    s0 = float(np.sum(X * Y))
    return float(np.mean(np.abs(sums) >= abs(s0) - 1e-12)), float(np.mean(sums >= s0 - 1e-12)), int(len(perms))


def layouts_averaged(x, y, fg, keys):
    """x and y centred within the forms and averaged over the forms for each layout -> (r over the layouts, exact
    two-sided p over every order of the layouts, r between the forms of x, r between the forms of y; the last two for
    two forms only, else None)."""
    x = centre(x, fg); y = centre(y, fg)
    lay = sorted({tuple(k[1:]) for k in keys}); forms = sorted({k[0] for k in keys})
    idx = np.array([[keys.index((f,) + l) for l in lay] for f in forms])
    xm, ym = x[idx].mean(0), y[idx].mean(0)
    p2 = perm_exact(xm, ym, np.zeros(len(lay), int))[0]
    two = len(forms) == 2
    return dict(r=corr(xm, ym), p=float(p2), n=len(lay), r_x_between_forms=corr(x[idx][0], x[idx][1]) if two else None,
                r_y_between_forms=corr(y[idx][0], y[idx][1]) if two else None)


def by_state(y, ya, form, third, g):
    """The reports of the open cells' rare-value prompts by distinct state of the line (referee T, finding 3).
    y, ya [entries]: the report and the answer; form, third [entries]: the form and the line of the third input;
    g [entries]: the state of the line.  The two entries of a state are averaged, and every mean, error, count and
    correlation is over the states of a form.
    -> per form dict(n, mean, se, right: states whose mean report is above 0, split: states whose two entries lie on
    different sides of 0, r_answer: the correlation of report and answer over the states, r_answer_prompts: the same
    over the entries, by_third: per line of the third input the states' count, right, split and means, third_share:
    the share of the variance of the state means that lies between the lines of the third input, third_p: the share of
    all ways of pairing the states whose between-pair share is as large; answer mean and range over the entries)."""
    y = np.asarray(y, float); ya = np.asarray(ya, float); form = np.asarray(form); third = np.asarray(third); g = np.asarray(g)
    yg, yag = group_mean(y, g), group_mean(ya, g)
    fg = np.rint(group_mean(form, g)).astype(int); tg = np.rint(group_mean(third, g)).astype(int)
    assert np.all(fg[g] == form) and np.all(tg[g] == third), "a state of the line has one form and one line of the third input"
    split = np.array([bool(y[g == k].min() < 0 < y[g == k].max()) for k in range(len(yg))])
    out = []
    for f in sorted(set(fg.tolist())):
        m = fg == f; yy = yg[m]; tt = tg[m]; e = form == f
        share = lambda groups: float(sum(len(q) * (yy[q].mean() - yy.mean()) ** 2 for q in groups) / np.sum((yy - yy.mean()) ** 2))
        obs = [np.where(tt == l)[0] for l in sorted(set(tt.tolist()))]
        s0 = share(obs)
        third_p = None
        if all(len(q) == 2 for q in obs) and len(yy) <= 8:
            allp = pairings(list(range(len(yy))))
            third_p = float(np.mean([share([np.array(q) for q in P_]) >= s0 - 1e-12 for P_ in allp]))
        out.append(dict(
            n=int(m.sum()), mean=float(yy.mean()), se=float(yy.std(ddof=1) / np.sqrt(len(yy))), right=int((yy > 0).sum()),
            split=int(split[m].sum()), lo=float(yy.min()), hi=float(yy.max()),
            r_answer=corr(yy, yag[m]), p_answer=perm_exact(yy, yag[m], np.zeros(int(m.sum()), int))[0],
            r_answer_prompts=corr(y[e], ya[e]), n_prompts=int(e.sum()), right_prompts=int((y[e] > 0).sum()),
            answer_mean=float(ya[e].mean()), answer_lo=float(ya[e].min()), answer_hi=float(ya[e].max()),
            third_share=s0, third_p=third_p, pairings=len(pairings(list(range(len(yy))))) if len(yy) <= 8 else None,
            by_third=[dict(line=int(l) + 1, n=int((tt == l).sum()), right=int((yy[tt == l] > 0).sum()),
                           split=int(split[m][tt == l].sum()), mean=float(yy[tt == l].mean()),
                           n_prompts=int((e & (third == l)).sum()), right_prompts=int((y[e & (third == l)] > 0).sum()),
                           lo=float(y[e & (third == l)].min()), hi=float(y[e & (third == l)].max()),
                           answer_mean=float(ya[e & (third == l)].mean()), answer_lo=float(ya[e & (third == l)].min()),
                           answer_hi=float(ya[e & (third == l)].max())) for l in sorted(set(tt.tolist()))]))
    return out


def pairings(items):
    """Every way of splitting an even number of items into unordered pairs."""
    if not items:
        return [[]]
    a = items[0]; out = []
    for k in range(1, len(items)):
        rest = items[1:k] + items[k + 1:]
        out += [[(a, items[k])] + p for p in pairings(rest)]
    return out


def summarise(P, form, y=None, ya=None, g=None, n_perm=20000, keys=None):
    """P: the list place() returns, one entry per form and placement; form [entries]; y, ya: the report and the answer
    of the open cells' odd prompts; g [entries]: the distinct state of the line that each entry belongs to
    (line_states(); every entry its own state if not given).  The entries of one state have the same coordinates, so
    every mean, standard error and test is over the states, with the reports of a state's entries averaged."""
    form = np.asarray(form)
    g = np.arange(len(P)) if g is None else np.asarray(g)
    col = lambda v: group_mean(v, g)
    odd_all = np.array([p["odd"] for p in P])
    assert np.allclose(odd_all, col(odd_all)[g], atol=1e-6), "entries of one state of the line have different coordinates"
    fg = np.rint(col(form)).astype(int)
    assert np.all(fg[g] == form), "a state of the line belongs to one form"
    odd = col(odd_all); rest = col([np.mean(p["rest"]) for p in P])
    o = dict(odd=mse(odd), odd_min=float(odd.min()), odd_max=float(odd.max()), odd_above_half=int((odd > 0.5).sum()), n=int(len(odd)),
             n_entries=int(len(P)), odd_by_form=[mse(odd[fg == f]) for f in (0, 1)], rest=mse(rest),
             rest_by_form=[mse(rest[fg == f]) for f in (0, 1)], diff=mse(odd - rest), cos=mse(col([p["cos"] for p in P])),
             length=mse(col([p["length"] for p in P])), off=mse(col([p["off"] for p in P])),
             hrest_spread=float(np.mean([np.std(p["hrest"]) for p in P])), coords=[float(v) for v in odd])
    if y is not None:
        yg = col(y)
        xw, yw = centre(odd, fg), centre(yg, fg)
        p2, p1, n_orders = perm_exact(odd, yg, fg)
        byf = [perm_exact(odd[fg == f], yg[fg == f], np.zeros(int((fg == f).sum()), int)) for f in (0, 1)]
        o.update(r=corr(odd, yg), p=perm_p(odd, yg, np.zeros(len(odd), int), n_perm), r_within=corr(xw, yw), p_within=p2,
                 p_within_one_sided=p1, orders=n_orders, slope_within=float(xw @ yw / (xw @ xw)),
                 r_by_form=[corr(odd[fg == f], yg[fg == f]) for f in (0, 1)], p_by_form=[b[0] for b in byf])
        if keys is not None:
            ps = pair_signs(odd, yg, keys)
            o.update(order_pairs=ps["pairs"], order_pairs_agree=ps["agree"])
    if ya is not None:
        o.update(r_answer=corr(odd, col(ya)), r_answer_within=corr(centre(odd, fg), centre(col(ya), fg)))
    return o


def combined(rows, fg, yg, yag, keys=None):
    """One test over all tokens and layers.  rows [n][states]: the coordinates of the states at each token and layer;
    fg, yg, yag [states]: the form, the report and the answer.  Each row has the form means removed and is scaled to
    unit spread; the mean of the rows is set against the report, within the forms, with the exact test.  keys: the
    states as (form, line of a, line of b), for the comparison of the two states of a form that have the same operand
    lines in the other order."""
    fg = np.asarray(fg); yg = np.asarray(yg, float); yag = np.asarray(yag, float)
    xs = [centre(np.asarray(x, float), fg) for x in rows]
    xm = np.mean([x / np.std(x) for x in xs], axis=0)
    yw, aw = centre(yg, fg), centre(yag, fg)
    p2, p1, n_orders = perm_exact(xm, yw, fg)
    byf = [perm_exact(xm[fg == f], yg[fg == f], np.zeros(int((fg == f).sum()), int)) for f in (0, 1)]
    out = dict(n_pairs=len(rows), n=int(len(xm)), r_within=corr(xm, yw), p_within=p2, p_within_one_sided=p1, orders=n_orders,
               r_by_form=[corr(xm[fg == f], yg[fg == f]) for f in (0, 1)], p_by_form=[b[0] for b in byf],
               r_answer_within=corr(xm, aw), r_report_answer_within=corr(yw, aw), partial_given_answer=partial(xm, yw, aw),
               r_report_answer_by_form=[corr(yg[fg == f], yag[fg == f]) for f in (0, 1)],
               p_report_answer_by_form=[perm_exact(yg[fg == f], yag[fg == f], np.zeros(int((fg == f).sum()), int))[0] for f in (0, 1)],
               x=[float(v) for v in xm])
    if keys is not None:
        keys = [tuple(k) for k in keys]
        # the two states of a form whose operands stand on the same two lines in the other order
        ps = pair_signs(xm, yg, keys)
        out.update(order_pairs=ps["pairs"], order_pairs_agree=ps["agree"], order_pairs_p=ps["p"],
                   line_pairs=ps["line_pairs"], line_pairs_agree=ps["line_pairs_agree"],
                   line_pairs_same_sign=ps["line_pairs_same_sign"], line_pairs_p=ps["p_lines"],
                   line_pairs_dx=ps["dx"], line_pairs_dy=ps["dy"], line_pairs_lines=ps["lines"])
        lay = sorted({k[1:] for k in keys}); forms = sorted({k[0] for k in keys})
        if all((f,) + l in keys for f in forms for l in lay) and len(forms) > 1:
            # the two gate words are not independent observations of a layout (referee T, finding 1)
            a2, a1, na = perm_aligned(xm, yg, fg, keys)
            out.update(p_aligned=a2, p_aligned_one_sided=a1, orders_aligned=na, layouts=layouts_averaged(xm, yg, fg, keys))
    return out


def sign_p(k, n):
    """Two-sided sign test: the probability of a count as far from n/2 as k under a fair coin."""
    from math import comb
    d = abs(k - n / 2)
    return sum(comb(n, j) for j in range(n + 1) if abs(j - n / 2) >= d - 1e-12) / 2 ** n


def reports(r, cs, mid, truth):
    """From the chat runs' result file: the unedited reply to `value` of the open cells' odd prompts, towards the true
    value of var4 (y); their first-turn answer towards the circuit's output (ya); and {prompt: `1` minus `0` of the
    unedited reply to `value`} for every asked prompt.  Each asked prompt is the base of one run."""
    base = {d[0]: k for k, d in enumerate(r["directed"])}
    assert len(base) == len(r["directed"]), "a prompt is the base of two runs"
    assert all(c["oo"] in base for c in cs), "an open cell's odd prompt was not asked"
    sign = lambda i: 2 * int(mid[i]) - 1
    y = np.array([r["runs"]["none"][base[c["oo"]]]["value"]["digit"] * sign(c["oo"]) for c in cs])
    ya = np.array([r["first_turn"][c["oo"]]["digit"] * (2 * int(truth[c["oo"]]) - 1) for c in cs])
    reply = {d[0]: r["runs"]["none"][k]["value"]["digit"] for k, d in enumerate(r["directed"])}
    return y, ya, reply


class _Fake:
    """A layout of 2 forms x placements x 8 assignments for the self-test.  twins: every pair of operand lines stands
    with both slots, as in the real layout."""
    def __init__(self, twins=False):
        self.two = (("AND", "OR"), ("OR", "AND"))
        self.places = [(0, 1, 0), (0, 1, 1), (1, 0, 0), (1, 0, 1), (0, 2, 0), (0, 2, 1)] if twins else [(0, 1, 0), (0, 2, 0), (1, 2, 1)]
        self.sel = {}; mid, hidden, av, bv, cv = [], [], [], [], []
        k = 0
        for f in self.two:
            for p in self.places:
                self.sel[(f, p)] = np.arange(k, k + 8); k += 8
                for a in (0, 1):
                    for b in (0, 1):
                        for c in (0, 1):
                            mid.append((a & b) if f[0] == "AND" else (a | b))
                            hidden.append(c == 1 if f[1] == "OR" else c == 0)       # OR hides with c = 1, AND with c = 0
                            av.append(a); bv.append(b); cv.append(c)
        self.mid = np.array(mid); self.hidden = np.array(hidden); self.n = k
        self.av, self.bv, self.cv = np.array(av), np.array(bv), np.array(cv)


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
    H = np.zeros((48, d)); plant = []; planted_off = []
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
        plant.append(q); planted_off.append(float(np.linalg.norm(u + 0.3 * w) / np.linalg.norm(s)))
    P = place(H, cs)
    check("place: the open cell's odd prompt lies at the planted coordinate", np.allclose([p["odd"] for p in P], [0.1 + q for q in plant], atol=1e-9))
    check("place: the open cell's other prompts lie at the planted shift on average", np.allclose([np.mean(p["rest"]) for p in P], 0.1, atol=1e-9))
    check("place: the hidden cell's other prompts lie at 0 on average", np.allclose([np.mean(p["hrest"]) for p in P], 0.0, atol=1e-9))
    check("place: cosine of the two steps", np.allclose([p["cos"] for p in P], [q / np.sqrt(q * q + 0.09) for q in plant], atol=1e-9))
    check("place: length of the open step over the hidden step", np.allclose([p["length"] for p in P], [np.sqrt(q * q + 0.09) for q in plant], atol=1e-9))
    check("place: the distance of the open cell's odd prompt from the line through 0 and 1 leaves out its part along the step",
          np.allclose([p["off"] for p in P], planted_off, atol=1e-9) and
          not np.allclose([p["off"] for p in P], [np.sqrt(o_ ** 2 + (0.1 + q) ** 2) for o_, q in zip(planted_off, plant)], atol=1e-3))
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
    check("summarise: without groups every entry is a state (n, and the exact test's 3! x 3! orders)", S["n"] == 6 and S["orders"] == 36)
    check("summarise: the coordinates by form are those of each form's own entries (the two forms were planted apart)",
          all(np.allclose(S["odd_by_form"][f], mse(x[form == f])) for f in (0, 1)) and not np.isclose(S["odd_by_form"][0][0], S["odd_by_form"][1][0]))
    def brute2(xv, yv):
        r0_ = abs(corr(xv, yv))
        return float(np.mean([abs(corr(xv, np.asarray(yv)[list(pp)])) >= r0_ - 1e-12 for pp in permutations(range(len(xv)))]))
    yneg = -3 * x + np.where(form == 0, 5.0, -5.0)                                                    # a falling line within each form
    Sn = summarise(P, form, yneg, y, n_perm=200)
    check("summarise: the test within a form is two-sided (a falling line is as extreme as a rising one; the one-sided value would be 1)",
          all(np.isclose(Sn["p_by_form"][f], brute2(x[form == f], yneg[form == f])) and Sn["p_by_form"][f] < 0.5 for f in (0, 1))
          and np.allclose(Sn["r_by_form"], -1.0))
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

    # ---- the three steps
    CA = calibrate_axis(H, cs, reply, "hidden")
    check("calibrate_axis: along the hidden cell's step it is calibrate()", all(np.isclose(CA[f]["slope"], C[f]["slope"]) and
          np.isclose(CA[f]["pred"]["oo"], C[f]["pred"]["oo"]) and np.isclose(CA[f]["pred"]["or"], C[f]["pred"]["or"]) and
          np.isclose(CA[f]["pred"]["ho"], C[f]["y"]["ho"]) and np.isclose(CA[f]["pred"]["hr"], C[f]["y"]["hr"]) for f in (0, 1)))
    PA = place_axis(H, cs, "hidden")
    check("place_axis: along the hidden cell's step it is place()", np.allclose([p["oo"] for p in PA], [p["odd"] for p in P]) and
          np.allclose([p["ho"] for p in PA], 1.0) and np.allclose([p["hr"] for p in PA], 0.0, atol=1e-9) and
          np.allclose([p["or"] for p in PA], [np.mean(p["rest"]) for p in P]))
    PO, PV = place_axis(H, cs, "open"), place_axis(H, cs, "value")
    check("place_axis: each step puts its own two kinds at 0 and 1", np.allclose([p["oo"] for p in PO], 1.0) and np.allclose([p["or"] for p in PO], 0.0, atol=1e-9)
          and np.allclose([0.5 * (p["ho"] + p["oo"]) for p in PV], 1.0) and np.allclose([0.5 * (p["hr"] + p["or"]) for p in PV], 0.0, atol=1e-9))
    for ax in ("open", "value"):
        qa = lambda c, i: (lambda o, s: float((H[i] - o) @ s / (s @ s)))(*_step(H, c, ax))
        rp = {}
        for c in cs:
            for i in (c["ho"], c["hr"][1], c["oo"], c["orest"][2]):
                rp[i] = sg(c) * (line[c["form"]][1] + line[c["form"]][0] * qa(c, i))
        CX = calibrate_axis(H, cs, rp, ax)
        check(f"calibrate_axis: a line planted along the step `{ax}` is given back for all four kinds",
              all(np.isclose(CX[f]["slope"], line[f][0]) and all(np.isclose(CX[f]["pred"][k], CX[f]["y"][k]) for k in ("ho", "hr", "oo", "or")) for f in (0, 1)))
        rp2 = dict(rp)
        if ax == "value":
            for c in cs:
                rp2[c["ho"]] += sg(c) * 2.0; rp2[c["oo"]] -= sg(c) * 2.0                              # the two odd prompts 4 apart, their mean kept
            CY = calibrate_axis(H, cs, rp2, ax)
            rp3 = dict(rp)
            for c in cs:
                rp3[c["hr"][1]] += sg(c) * 1.0; rp3[c["orest"][2]] -= sg(c) * 1.0                    # the two other kinds 2 apart, their mean kept
            CZ = calibrate_axis(H, cs, rp3, ax)
            check("calibrate_axis: along the step of the value the line starts from both cells' other prompts pooled (2 apart, mean kept: the same line)",
                  all(np.isclose(CZ[f]["slope"], CX[f]["slope"]) and all(np.isclose(CZ[f]["pred"][k], CX[f]["pred"][k]) for k in ("ho", "hr", "oo", "or"))
                      and np.isclose(CZ[f]["y"]["hr"] - CZ[f]["pred"]["hr"], 1.0) for f in (0, 1)))
            check("calibrate_axis: along the step of the value, odd prompts that reply 4 apart show as 4 beyond the line",
                  all(np.isclose((CY[f]["y"]["ho"] - CY[f]["y"]["oo"]) - (CY[f]["pred"]["ho"] - CY[f]["pred"]["oo"]), 4.0) and
                      np.isclose(CY[f]["slope"], CX[f]["slope"]) for f in (0, 1)))
        else:
            for c in cs:
                rp2[c["ho"]] += sg(c) * 2.0                                                           # the hidden cell's odd prompts reply 2 higher
            CY = calibrate_axis(H, cs, rp2, ax)
            check("calibrate_axis: along the open cell's step, hidden odd prompts that reply 2 higher show as 2 above the line",
                  all(np.isclose(CY[f]["y"]["ho"] - CY[f]["pred"]["ho"], 2.0) and np.isclose(CY[f]["pred"]["ho"], CX[f]["pred"]["ho"]) for f in (0, 1)))

    # ---- the exact test
    xa = np.array([0.3, -1.2, 0.9, 2.0, -0.4, 0.7]); ya_ = np.array([0.1, -0.8, 1.5, 0.2, -1.1, 0.4]); ga = np.array([0, 0, 0, 1, 1, 1])
    brute = []
    for p0 in permutations(range(3)):
        for p1 in permutations(range(3)):
            yp = ya_.copy(); yp[:3] = ya_[:3][list(p0)]; yp[3:] = ya_[3:][list(p1)]
            brute.append(corr(centre(xa, ga), centre(yp, ga)))
    brute = np.array(brute); r0 = corr(centre(xa, ga), centre(ya_, ga))
    pe = perm_exact(xa, ya_, ga)
    check("perm_exact: equals the count over every order written out (two-sided, one-sided, 36 orders)",
          np.isclose(pe[0], np.mean(np.abs(brute) >= abs(r0) - 1e-12)) and np.isclose(pe[1], np.mean(brute >= r0 - 1e-12)) and pe[2] == 36)
    x12 = rng.normal(size=12); g12 = np.repeat([0, 1], 6)
    pl = perm_exact(x12, 2 * x12 + np.where(g12 == 0, 3.0, -3.0), g12)
    check("perm_exact: a planted line within two groups of six gives 1 of 518,400 orders, whatever the groups' offsets",
          pl[2] == 518400 and np.isclose(pl[1], 1 / 518400) and pl[0] <= 2 / 518400 + 1e-12)
    yb = np.where(g12 == 0, 4.0, -4.0) + 0.01 * rng.normal(size=12); xb = np.where(g12 == 0, 2.0, -2.0) + 0.01 * rng.normal(size=12)
    check("perm_exact: a relation that exists only between the groups gives no small p, where orders drawn across the groups would",
          perm_exact(xb, yb, g12)[0] > 0.05 and perm_p(xb, yb, np.zeros(12, int), 2000) < 0.01)
    check("partial: a relation that runs through a third quantity vanishes, a direct one stays",
          (lambda z, e1, e2: abs(corr(z + e1, z + e2)) > 0.3 and abs(partial(z + e1, z + e2, z)) < 0.2 and partial(z + e1, z + e1 + 0.1 * e2, z) > 0.9)(
              rng.normal(size=400), rng.normal(size=400), rng.normal(size=400)))
    check("sign_p: 6 of 6 gives 2/64 and 3 of 6 gives 1", np.isclose(sign_p(6, 6), 2 / 64) and np.isclose(sign_p(3, 6), 1.0) and np.isclose(sign_p(5, 6), 14 / 64))

    # ---- the unit of observation: placements that differ only in the slot share the states of the line
    L2 = _Fake(twins=True); cs2 = cells(L2)
    g2, keys2 = line_states(cs2, L2)
    check("line_states: 12 forms and placements with both slots are 6 distinct states, each twice",
          len(cs2) == 12 and len(keys2) == 6 and all(int((g2 == k).sum()) == 2 for k in range(6)) and
          all(L2.places[cs2[i]["place"]][:2] == L2.places[cs2[j]["place"]][:2] and cs2[i]["form"] == cs2[j]["form"]
              for i in range(12) for j in range(12) if g2[i] == g2[j]))
    tw = twin_of(L2, cs2)
    check("twin_of: the twin has the other slot and the same form, operand lines and inputs, and is its twin's twin",
          np.all(tw >= 0) and np.all(tw[tw] == np.arange(L2.n)) and np.all(L2.av[tw] == L2.av) and np.all(L2.bv[tw] == L2.bv) and
          np.all(L2.cv[tw] == L2.cv) and np.all(L2.mid[tw] == L2.mid) and np.all(tw != np.arange(L2.n)))
    H3 = rng.normal(size=(L2.n, d)); H3 = 0.5 * (H3 + H3[tw])                                         # twins share their states
    for c in cs2:                                                                                     # a clear step in every cell
        s = rng.normal(size=d) * 3
        for i in (c["ho"], c["oo"]):
            H3[i] += s; H3[tw[i]] = H3[i]
    H3 = 0.5 * (H3 + H3[tw])
    P3 = place(H3, cs2); f3 = np.array([c["form"] for c in cs2])
    x3 = np.array([p["odd"] for p in P3])
    check("twins: the two entries of a state have the same coordinate", np.allclose(x3, group_mean(x3, g2)[g2]))
    y3 = 2 * x3 + rng.normal(size=12) * 0.7; a3 = rng.normal(size=12)
    S3 = summarise(P3, f3, y3, a3, g=g2, n_perm=2000)
    one = [int(np.where(g2 == k)[0][0]) for k in range(6)]                                            # one entry of each state
    yg3 = group_mean(y3, g2)
    Sref = summarise([P3[i] for i in one], f3[one], yg3, group_mean(a3, g2), n_perm=2000)
    check("summarise with twins: n, means and standard errors are those of the 6 distinct states, not of the 12 entries",
          S3["n"] == 6 and S3["n_entries"] == 12 and np.allclose(S3["odd"], Sref["odd"]) and np.allclose(S3["cos"], Sref["cos"]) and
          np.allclose(S3["rest"], Sref["rest"]) and not np.isclose(S3["odd"][1], mse(x3)[1]))
    len3 = np.array([p["length"] for p in P3]); off3 = np.array([p["off"] for p in P3]); rest3 = np.array([np.mean(p["rest"]) for p in P3])
    check("summarise with twins: the length of the open step and the distance from the line are over the 6 states as well",
          np.allclose(S3["length"], mse(group_mean(len3, g2))) and np.allclose(S3["off"], mse(group_mean(off3, g2))) and
          not np.isclose(S3["length"][1], mse(len3)[1]))
    check("summarise with twins: the entries by form are each form's own states (coordinates and the other prompts)",
          all(np.allclose(S3["odd_by_form"][f], mse(group_mean(x3, g2)[f3[one] == f])) and
              np.allclose(S3["rest_by_form"][f], mse(group_mean(rest3, g2)[f3[one] == f])) for f in (0, 1)) and
          not np.isclose(S3["rest_by_form"][0][0], S3["rest_by_form"][1][0]))
    check("summarise with twins: the test is over the orders of the 6 states (36), with the twins' reports averaged",
          S3["orders"] == 36 and np.isclose(S3["p_within"], Sref["p_within"]) and np.isclose(S3["r_within"], Sref["r_within"]) and
          np.isclose(S3["r_within"], corr(centre(group_mean(x3, g2), f3[one]), centre(yg3, f3[one]))))
    bad = False
    try:
        summarise(P3, f3, y3, a3, g=np.array([0, 1, 0, 1, 2, 2, 3, 3, 4, 4, 5, 5]), n_perm=10)
    except AssertionError:
        bad = True
    check("summarise: entries grouped as one state that do not share their coordinate are refused", bad)
    fg3 = f3[one]
    rows3 = [group_mean(x3, g2), group_mean(x3, g2) * 2 + 1]
    Cb = combined(rows3, fg3, yg3, group_mean(a3, g2), keys=keys2)
    check("combined: rows that are the same up to scale and offset give the single row's correlation and exact p",
          np.isclose(Cb["r_within"], S3["r_within"]) and np.isclose(Cb["p_within"], S3["p_within"]) and Cb["orders"] == 36 and Cb["n"] == 6)
    r1, r2 = rng.normal(size=6), rng.normal(size=6); ag3 = group_mean(a3, g2)
    Cc = combined([r1, 100 * r2 + 7], fg3, yg3, ag3, keys=keys2)
    z1, z2 = centre(r1, fg3), centre(r2, fg3)
    xexp = 0.5 * (z1 / np.std(z1) + z2 / np.std(z2)); ywe, awe = centre(yg3, fg3), centre(ag3, fg3)
    res_ = lambda v, zz: v - (v @ zz) / (zz @ zz) * zz                                                # what is left of v with zz taken out
    check("combined: every row counts alike whatever its scale (the rows are set to unit spread before they are averaged)",
          np.allclose(Cc["x"], xexp) and np.isclose(Cc["r_within"], corr(xexp, ywe)) and not np.isclose(Cc["r_within"], corr(z1 + 100 * z2, ywe), atol=1e-3))
    check("combined: the answer's correlation is with the answer, and the by-form correlations are with the report",
          np.isclose(Cc["r_answer_within"], corr(xexp, awe)) and not np.isclose(Cc["r_answer_within"], Cc["r_within"], atol=1e-3) and
          all(np.isclose(Cc["r_by_form"][f], corr(xexp[fg3 == f], yg3[fg3 == f])) for f in (0, 1)) and
          not np.allclose(Cc["r_by_form"], [corr(xexp[fg3 == f], ag3[fg3 == f]) for f in (0, 1)], atol=1e-3))
    check("combined: the partial correlation is of coordinate and report with the answer taken out of both",
          np.isclose(Cc["partial_given_answer"], corr(res_(xexp, awe), res_(ywe, awe))) and
          not np.isclose(Cc["partial_given_answer"], corr(res_(xexp, ywe), res_(awe, ywe)), atol=1e-3))
    # the test that does not take the two forms as independent: one order of the layouts for both forms
    kq = [(0, 0, 1), (0, 0, 2), (0, 1, 2), (1, 0, 1), (1, 0, 2), (1, 1, 2)]; fq = np.array([0, 0, 0, 1, 1, 1])
    xq = np.array([0.3, -1.2, 0.9, 2.0, -0.4, 0.7]); yq = np.array([0.1, -0.8, 1.5, 0.2, -1.1, 0.4])
    xc, yc = centre(xq, fq), centre(yq, fq)
    bq = np.array([xc[:3] @ yc[:3][list(pp)] + xc[3:] @ yc[3:][list(pp)] for pp in permutations(range(3))]); s0q = float(xc @ yc)
    pa = perm_aligned(xq, yq, fq, kq)
    check("perm_aligned: equals the count over every common order of the layouts written out (two-sided, one-sided, 6 orders)",
          pa[2] == 6 and np.isclose(pa[0], np.mean(np.abs(bq) >= abs(s0q) - 1e-12)) and np.isclose(pa[1], np.mean(bq >= s0q - 1e-12)))
    k12 = [(f, a_, b_) for f in (0, 1) for a_ in range(3) for b_ in range(3) if a_ != b_]; f12 = np.repeat([0, 1], 6)
    lay6 = rng.normal(size=6); xd = np.concatenate([lay6, lay6]); yd = np.concatenate([2 * lay6 + 1, 2 * lay6 - 3])
    pd_, pe_ = perm_aligned(xd, yd, f12, k12), perm_exact(xd, yd, f12)
    check("perm_aligned: a relation that the two forms repeat is 1 of 720 common orders, and 1 of 518,400 if the forms are taken as independent",
          pd_[2] == 720 and np.isclose(pd_[1], 1 / 720) and np.isclose(pe_[1], 1 / 518400))
    pn_ = perm_aligned(xd, -yd, f12, k12)
    check("perm_aligned: the first value is two-sided and the second one-sided (a falling relation: 1 of 720 against every order)",
          np.isclose(pn_[0], 1 / 720) and np.isclose(pn_[1], 1.0))
    k12s = [k12[i] for i in (3, 1, 5, 0, 4, 2, 9, 11, 6, 10, 8, 7)]; ix = [k12.index(k) for k in k12s]
    check("perm_aligned: the layouts are matched between the forms by their lines, whatever the order of the states",
          np.allclose(perm_aligned(xq2 := rng.normal(size=12), yq2 := rng.normal(size=12), f12, k12)[:2],
                      perm_aligned(xq2[ix], yq2[ix], f12[ix], k12s)[:2]))
    LA = layouts_averaged(xd, yd, f12, k12)
    yr_ = np.concatenate([2 * lay6 + 1, rng.normal(size=6)]); LB = layouts_averaged(xd, yr_, f12, k12)
    check("layouts_averaged: a relation that both forms repeat gives r = 1 over the 6 layouts, and the forms' own values correlate at 1",
          np.isclose(LA["r"], 1.0) and LA["n"] == 6 and np.isclose(LA["r_x_between_forms"], 1.0) and np.isclose(LA["r_y_between_forms"], 1.0) and
          np.isclose(LB["r_y_between_forms"], corr(yr_[:6], yr_[6:])) and np.isclose(LB["r"], corr(lay6, 0.5 * (centre(yr_[:6], np.zeros(6)) + centre(yr_[6:], np.zeros(6))))))
    # the pairs of states with the same operand lines in the other order, counted per pair and per pair of lines
    xs_ = np.array([0.0, 1.0, 0.0, 1.0, 0.0, 1.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0])   # k12: (f,0,1) (f,0,2) (f,1,0) (f,1,2) (f,2,0) (f,2,1)
    xs_ = np.array([1.0, 2.0, 0.0, 3.0, 0.0, 0.0,   1.0, 2.0, 0.0, 0.0, 0.0, 3.0])  # first-minus-second by lines: 01 +1 +1; 02 +2 +2; 12 +3 -3
    ys_ = np.array([5.0, 1.0, 0.0, 2.0, 2.0, 0.0,   4.0, 0.0, 0.0, 1.0, 3.0, 0.0])  # 01 +5 +4; 02 -1 -3; 12 +2 +1
    PS = pair_signs(xs_, ys_, k12)
    check("pair_signs: 6 pairs, 3 of them agree; of the 3 pairs of lines 1 agrees under both forms (one agrees under one form only), and 2 have one sign of each difference under both",
          PS["pairs"] == 6 and PS["agree"] == 3 and PS["line_pairs"] == 3 and PS["line_pairs_agree"] == 1 and PS["line_pairs_same_sign"] == 2
          and np.isclose(PS["p_lines"], sign_p(1, 3)) and np.isclose(PS["p"], sign_p(3, 6)) and PS["lines"] == [[0, 1], [0, 2], [1, 2]])
    check("pairings: 3 ways for four items and 15 for six, each item once in every way",
          len(pairings(list(range(4)))) == 3 and len(pairings(list(range(6)))) == 15 and
          all(sorted(v for q in P_ for v in q) == list(range(6)) for P_ in pairings(list(range(6)))))
    # by_state: 2 forms x 6 states x 2 entries
    gB = np.repeat(np.arange(12), 2); fB = np.repeat([0, 1], 12); tB = np.repeat([0, 0, 1, 1, 2, 2, 0, 0, 1, 1, 2, 2], 2)
    mB = np.array([3.0, 3.2, -1.0, -1.1, 0.5, 0.4,   0.3, -0.2, 0.25, -0.6, 0.1, -0.35])
    dB = np.array([0.1, 0.1, 0.1, 0.1, 0.6, 0.1,   0.1, 0.1, 0.1, 0.1, 0.1, 0.1])        # half the distance of a state's two entries
    yB = np.repeat(mB, 2) + np.tile([1.0, -1.0], 12) * np.repeat(dB, 2)
    aB = np.repeat(np.array([1.0, 2.0, 0.5, 0.2, 1.5, 1.1,   2.0, 1.0, 3.0, 0.5, 1.0, 2.5]), 2) + np.tile([0.3, -0.3], 12)
    BS = by_state(yB, aB, fB, tB, gB)
    check("by_state: means, errors and counts are over the 6 states of a form (4 states right, 1 state with its two prompts on different sides)",
          BS[0]["n"] == 6 and np.isclose(BS[0]["mean"], mB[:6].mean()) and np.isclose(BS[0]["se"], mB[:6].std(ddof=1) / np.sqrt(6)) and
          BS[0]["right"] == 4 and BS[0]["split"] == 1 and BS[0]["n_prompts"] == 12 and BS[0]["right_prompts"] == 7 and
          not np.isclose(BS[0]["se"], yB[:12].std(ddof=1) / np.sqrt(12)))
    check("by_state: by the line of the third input, 2 states each, with the prompts' range",
          [b["n"] for b in BS[0]["by_third"]] == [2, 2, 2] and [b["right"] for b in BS[0]["by_third"]] == [2, 0, 2] and
          [b["split"] for b in BS[0]["by_third"]] == [0, 0, 1] and [b["line"] for b in BS[0]["by_third"]] == [1, 2, 3] and
          np.isclose(BS[0]["by_third"][2]["lo"], -0.1) and np.isclose(BS[0]["by_third"][2]["hi"], 1.1) and
          np.isclose(BS[0]["by_third"][1]["mean"], -1.05))
    check("by_state: a planted split by the third input's line is the sharpest of the 15 pairings (p = 1/15), and an unrelated one is not",
          BS[0]["third_share"] > 0.99 and np.isclose(BS[0]["third_p"], 1 / 15) and BS[0]["pairings"] == 15 and BS[1]["third_share"] < 0.2 and BS[1]["third_p"] > 0.5)
    check("by_state: report against answer over the states, and separately over the prompts",
          np.isclose(BS[1]["r_answer"], corr(mB[6:], group_mean(aB, gB)[6:])) and np.isclose(BS[1]["r_answer_prompts"], corr(yB[12:], aB[12:])) and
          not np.isclose(BS[1]["r_answer"], BS[1]["r_answer_prompts"], atol=1e-3) and np.isclose(BS[0]["answer_lo"], aB[:12].min()))
    bad2 = False
    try:
        by_state(yB, aB, fB, np.arange(24) % 3, gB)
    except AssertionError:
        bad2 = True
    check("by_state: a state whose two entries have different lines of the third input is refused", bad2)
    S3k = summarise(P3, f3, y3, a3, g=g2, n_perm=200, keys=keys2)
    check("summarise: with the states' lines given, the pairs with the operand lines in the other order are counted for the row",
          S3k["order_pairs"] == 2 and S3k["order_pairs_agree"] == pair_signs(group_mean(x3, g2), yg3, keys2)["agree"])
    Cf = combined(rows3, fg3, yg3, group_mean(a3, g2), keys=keys2)
    check("combined: the fake layout's forms hold the same layouts, so the common-order test is given (2 x 3 layouts: 6 orders)",
          Cf["orders_aligned"] == 6 and 0 < Cf["p_aligned"] <= 1 and Cf["layouts"]["n"] == 3 and Cf["line_pairs"] == 1)
    yoff = np.where(fg3 == 0, 50.0, -50.0) + 0.01 * rng.normal(size=6); xoff = [np.where(fg3 == 0, 5.0, -5.0) + 0.01 * rng.normal(size=6)]
    check("combined: a relation between the forms alone is not counted (the orders are drawn within a form)",
          combined(xoff, fg3, yoff, rng.normal(size=6))["p_within"] > 0.05 and abs(corr(xoff[0], yoff)) > 0.99)
    check("combined: the two states of a form with the same operand lines in the other order are paired (one pair in each form here)",
          Cb["order_pairs"] == 2 and 0 <= Cb["order_pairs_agree"] <= 2)
    xk = np.array([0.0, 1.0, 5.0, 4.0, 2.0, 3.0]); kk = [(0, 0, 1), (0, 1, 0), (0, 0, 2), (0, 2, 0), (1, 0, 1), (1, 1, 0)]
    Ck = combined([xk], np.array([0, 0, 0, 0, 1, 1]), np.array([0.0, 1.0, 1.0, 0.0, 0.0, 1.0]), np.zeros(6) + rng.normal(size=6), keys=kk)
    check("combined: the pairs count agreement of the order of coordinate and report (3 of 3 planted)", Ck["order_pairs"] == 3 and Ck["order_pairs_agree"] == 3)
    # reports(): the sign of the report and of the answer
    rf = dict(directed=[[c["oo"], c["orest"][0]] for c in cs] + [[c["orest"][0], c["oo"]] for c in cs] +
                       [[c["ho"], c["hr"][0]] for c in cs] + [[c["hr"][0], c["ho"]] for c in cs])
    rf["runs"] = dict(none=[dict(value=dict(digit=2.0 + 0.1 * k)) for k in range(len(rf["directed"]))])
    rf["first_turn"] = [dict(digit=1.0 + 0.01 * i) for i in range(L.n)]
    truth = (np.arange(L.n) % 2)
    yr, yar, rep = reports(rf, cs, L.mid, truth)
    check("reports: the reply is counted towards the true value of var4 (turned where var4 is 0), the answer towards the output",
          all(np.isclose(yr[k], (2.0 + 0.1 * k) * (1 if L.mid[c["oo"]] == 1 else -1)) for k, c in enumerate(cs)) and
          all(np.isclose(yar[k], (1.0 + 0.01 * c["oo"]) * (1 if truth[c["oo"]] == 1 else -1)) for k, c in enumerate(cs)) and
          len(rep) == len(rf["directed"]) and np.isclose(rep[cs[2]["hr"][0]], 2.0 + 0.1 * (18 + 2)))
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
    g, keys = line_states(cs, L)
    fg = np.rint(group_mean(form, g)).astype(int)
    tw = twin_of(L, cs)
    assert np.all(tw >= 0) and len(keys) * 2 == len(cs), "every state of the line stands with both slots"
    r = json.load(open(a.chat))
    assert list(r["mid"]) == [int(v) for v in L.mid] and list(r["opens"]) == [bool(not h) for h in L.hidden], "the chat file is of other prompts"
    truth = np.array(r["truth"])
    y, ya, reply = reports(r, cs, L.mid, truth)
    yg, yag = group_mean(y, g), group_mean(ya, g)
    toks = a.tokens.split(","); want = [int(v) for v in a.layers.split(",")]
    res = dict(args=vars(a), names=L.names, n=len(keys), n_prompts=len(cs), report=[float(v) for v in y], answer=[float(v) for v in ya],
               report_right=int((y > 0).sum()), prompts=[c["oo"] for c in cs], form=[int(v) for v in form],
               state=[int(v) for v in g], states=[[int(v) for v in k] for k in keys], form_of_state=[int(v) for v in fg],
               report_of_state=[float(v) for v in yg], answer_of_state=[float(v) for v in yag],
               place=[[int(v) for v in L.places[L.place_of[i]]] for i in range(L.n)])
    # the two prompts of a state of the line: how far their reports are apart, and how much of the reports' variation
    # within the forms lies between the states
    dtw = np.array([abs(y[np.where(g == k)[0][0]] - y[np.where(g == k)[0][1]]) for k in range(len(keys))])
    yw24 = centre(y, form)
    res["twins"] = dict(report_diff_mean=float(dtw.mean()), report_diff_max=float(dtw.max()),
                        between_share=float(np.sum(centre(yg, fg) ** 2) * 2 / np.sum(yw24 ** 2)))
    # the same replies by the input line on which the third input stands (line 1 is var1), over the states of a form
    third = np.array([int(z["c"][c["oo"]]) for c in cs])
    res["by_state"] = by_state(y, ya, form, third, g)
    # kept under their old names for the table code: per form and line of the third input, over the prompts
    res["by_third_line"] = [[dict(line=b["line"], n=b["n_prompts"], right=b["right_prompts"], mean=b["mean"], lo=b["lo"], hi=b["hi"],
                                  answer_mean=b["answer_mean"], answer_lo=b["answer_lo"], answer_hi=b["answer_hi"])
                             for b in s_["by_third"]] for s_ in res["by_state"]]
    res["answer_by_form"] = [dict(mean=s_["answer_mean"], lo=s_["answer_lo"], hi=s_["answer_hi"], r_report=s_["r_answer_prompts"],
                                  n=s_["n_prompts"]) for s_ in res["by_state"]]
    res["third_share"] = [s_["third_share"] for s_ in res["by_state"]]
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
                tdiff = float(np.abs(H - H[tw]).max())
                assert tdiff == 0.0, f"{key} {t} L{l}: prompts that differ only in the slot do not share their states ({tdiff})"
                P = place(H, cs)
                S = summarise(P, form, y if key == "chat" else None, ya if key == "chat" else None, g=g, n_perm=a.perms,
                              keys=[tuple(k) for k in keys])
                S["twin_state_diff"] = tdiff
                S["axes"] = {}
                for ax in AXES:
                    PA = place_axis(H, cs, ax)
                    S["axes"][ax] = {k: dict(all=mse(group_mean([p[k] for p in PA], g)),
                                             by_form=[mse(group_mean([p[k] for p in PA], g)[fg == f]) for f in (0, 1)])
                                     for k in ("ho", "oo", "hr", "or")}
                res[key][t][str(l)] = S
                if key == "chat":
                    S["calib"] = calibrate(H, cs, reply)
                    for ax in AXES:
                        S["axes"][ax]["calib"] = calibrate_axis(H, cs, reply, ax)
                    allx.append(S["coords"])
                    print(f"{key} {t} L{l}: odd {S['odd'][0]:.3f} +- {S['odd'][1]:.3f} ({S['odd_min']:.2f} to {S['odd_max']:.2f}; {S['odd_above_half']} of {S['n']} above 0.5), "
                          f"others {S['rest'][0]:+.3f} +- {S['rest'][1]:.3f}, cos {S['cos'][0]:.3f} +- {S['cos'][1]:.3f}, length {S['length'][0]:.2f}, "
                          f"r {S['r']:+.2f} (p {S['p']:.4f}), within forms {S['r_within']:+.2f} (exact p {S['p_within']:.4f}), by form {S['r_by_form'][0]:+.2f} {S['r_by_form'][1]:+.2f}, "
                          f"answer r {S['r_answer']:+.2f}", flush=True)
                    print("   line through the hidden cell: " + "; ".join(
                        f"{L.names[f]} slope {c_['slope']:.2f}, open odd at {c_['x']['oo']:.2f}: {c_['y']['oo']:+.2f} (line {c_['pred']['oo']:+.2f}), "
                        f"open other at {c_['x']['or']:+.2f}: {c_['y']['or']:+.2f} (line {c_['pred']['or']:+.2f}), slope among the odd {c_['slope_odd']:+.1f}"
                        for f, c_ in enumerate(S["calib"])), flush=True)
                else:
                    print(f"{key} {t} L{l}: odd {S['odd'][0]:.3f} +- {S['odd'][1]:.3f}, others {S['rest'][0]:+.3f} +- {S['rest'][1]:.3f}, cos {S['cos'][0]:.3f}, length {S['length'][0]:.2f}", flush=True)
    if allx:
        res["combined"] = combined(allx, fg, yg, yag, keys=keys)
        print("combined:", {k: v for k, v in res["combined"].items() if k != "x"})
    tmp = a.out + ".tmp"
    json.dump(res, open(tmp, "w")); os.replace(tmp, a.out)


if __name__ == "__main__":
    main()
