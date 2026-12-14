"""Three-level chains  out = G3(v2, d),  v2 = G2(v1, c),  v1 = G1(a, b):  what a token's state is a function of,
with no read-off direction (no model is run; the states are those saved by lm_depth3_chain.py --do states).

For one choice of the three gate words and one placement, a token has 16 states, one per assignment of the four
inputs.  Their variation (the sum of squared distances from their mean, in the full state space) splits exactly into
a part between the groups of any grouping of the 16 assignments and a part within the groups.  share(grouping) is the
part between over the total: 1 if the state is a function of the grouping variable(s) alone, 0 if the group means
coincide.  Nothing is fitted, and nothing is assumed about how a variable is coded (a value along a line and a table
of unrelated vectors both give 1).

The groupings:
  own values      v1, v2, out
  other word      the value a gate would have with the OTHER gate word on the same operands (v1*, v2*, out*).  The AND
                  and the OR of two operands are both functions of the number of operands at 1, so a state that holds
                  the operands or their count, and not the gate's value, gives the two shares alike (a count on a line
                  with equal steps gives 2/3 for both); a state that holds the gate's value and nothing else gives 1
                  for its own word and 1/9 for the other.
  nesting         v2 computed with its own word from v1* (`v2 from v1*`), and the output computed with its own word
                  from v2* (`out from v2*`): if the second line's state follows the VALUE of the first gate, the share
                  by v2 is larger than the share by this.
  operand pairs   (a, b), (v1, c), (v2, d), and with the first operand replaced by its other-word value: (v1*, c), (v2*, d)
  inputs          (a, b, c); the number of inputs at 1; c; d; (c, d)

Each share is a mean over the 48 groups (8 choices of the gate words, 6 placements).

  python src/lm_depth3_shares.py --acts runs/acts/<tag>_depth3 --out results/lm_depth3_shares_<tag>.json
  python src/lm_depth3_shares.py --selftest 1
"""
import argparse, json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

GROUPINGS = ("v1", "v1*", "v2", "v2*", "v2 from v1*", "out", "out*", "out from v2*", "(a,b)", "(v1,c)", "(v1*,c)", "(v2,d)", "(v2*,d)",
             "(a,b,c)", "inputs at 1", "c", "d", "(c,d)")
GATE = dict(AND=lambda x, y: x & y, OR=lambda x, y: x | y)
OTHER = dict(AND="OR", OR="AND")


def keys_of(meta):
    """{grouping: [n] integer labels} for prompts given by their meta (g1, g2, g3, a, b, c, d, vals)."""
    n = len(meta)
    val = lambda k: np.array([m["vals"][m[k]] for m in meta])
    a, b, c, d = val("a"), val("b"), val("c"), val("d")
    w = lambda k: [m[k] for m in meta]
    gate = lambda words, x, y: np.array([GATE[words[i]](int(x[i]), int(y[i])) for i in range(n)])
    oth = lambda words: [OTHER[x] for x in words]
    v1 = gate(w("g1"), a, b); v1x = gate(oth(w("g1")), a, b)
    v2 = gate(w("g2"), v1, c); v2x = gate(oth(w("g2")), v1, c); v2n = gate(w("g2"), v1x, c)
    out = gate(w("g3"), v2, d); outx = gate(oth(w("g3")), v2, d); outn = gate(w("g3"), v2x, d)
    return {"v1": v1, "v1*": v1x, "v2": v2, "v2*": v2x, "v2 from v1*": v2n, "out": out, "out*": outx, "out from v2*": outn,
            "(a,b)": a * 2 + b, "(v1,c)": v1 * 2 + c, "(v1*,c)": v1x * 2 + c, "(v2,d)": v2 * 2 + d, "(v2*,d)": v2x * 2 + d,
            "(a,b,c)": a * 4 + b * 2 + c, "inputs at 1": a + b + c + d, "c": c, "d": d, "(c,d)": c * 2 + d}


def share(H, key):
    """H [m, d], key [m]: the sum of squares between the groups of `key` over the total sum of squares."""
    mu = H.mean(0)
    tot = ((H - mu) ** 2).sum()
    bet = sum(len(ix) * ((H[ix].mean(0) - mu) ** 2).sum() for ix in (np.where(key == k)[0] for k in np.unique(key)))
    return float(bet / tot) if tot > 0 else float("nan")


def groups_of(meta):
    g = {}
    for i, m in enumerate(meta):
        g.setdefault((m["g1"], m["g2"], m["g3"], m["a"], m["b"]), []).append(i)
    assert all(len(v) == 16 for v in g.values())
    return {k: np.array(v) for k, v in g.items()}


def shares(H, meta, keys=None, groups=None):
    """-> {grouping: mean share over the groups}, and for the own values the means by that gate's word."""
    keys = keys or keys_of(meta); groups = groups or groups_of(meta)
    per = {k: {g: share(H[ix], key[ix]) for g, ix in groups.items()} for k, key in keys.items()}
    out = {k: float(np.mean(list(v.values()))) for k, v in per.items()}
    by_word = {}
    for var, pos in (("v1", 0), ("v2", 1), ("out", 2)):
        for k in (var, var + "*"):
            by_word[k] = {wd: float(np.mean([s for g, s in per[k].items() if g[pos] == wd])) for wd in ("AND", "OR")}
    return out, by_word


def selftest(d=128, seed=0):
    from lm_depth3_chain import all_circuits
    rng = np.random.default_rng(seed)
    unit = lambda: (lambda v: v / np.linalg.norm(v))(rng.standard_normal(d))
    cs, meta = all_circuits()
    K = keys_of(meta)
    ctx = {g: rng.standard_normal(d) for g in groups_of(meta)}
    gk = [(m["g1"], m["g2"], m["g3"], m["a"], m["b"]) for m in meta]
    val = lambda k: np.array([m["vals"][m[k]] for m in meta])
    a, b = val("a"), val("b")
    ok = True

    def check(name, cond, text):
        nonlocal ok
        ok &= bool(cond)
        print(("PASS  " if cond else "FAIL  ") + name + ": " + text)

    assert all(np.array_equal(K[k], np.array([m[k] for m in meta])) for k in ("v1", "v2", "out")), "the values are not those of the prompts"
    g1 = unit()
    H = np.stack([ctx[gk[i]] + K["v1"][i] * g1 for i in range(len(meta))])
    s, bw = shares(H, meta)
    check("a stored value of the first gate", abs(s["v1"] - 1) < 1e-9 and abs(s["v1*"] - 1 / 9) < 1e-9 and abs(s["(a,b)"] - 1) < 1e-9 and s["c"] < 1e-9
          and abs(bw["v1"]["AND"] - 1) < 1e-9, f"share by v1 {s['v1']:.3f}, by the other word's value {s['v1*']:.3f} (1/9), by c {s['c']:.3f}")
    cnt = unit()
    H = np.stack([ctx[gk[i]] + (a[i] + b[i]) * cnt for i in range(len(meta))])
    s, _ = shares(H, meta)
    check("a count of the operands on a line", abs(s["v1"] - 2 / 3) < 1e-9 and abs(s["v1*"] - 2 / 3) < 1e-9 and abs(s["(a,b)"] - 1) < 1e-9,
          f"share by v1 {s['v1']:.3f} and by the other word's value {s['v1*']:.3f} (2/3 both)")
    tab = {k: unit() for k in range(4)}
    H = np.stack([ctx[gk[i]] + tab[a[i] * 2 + b[i]] for i in range(len(meta))])
    s, _ = shares(H, meta)
    check("a table of the four assignments of (a, b)", abs(s["(a,b)"] - 1) < 1e-9 and abs(s["v1"] - s["v1*"]) < 0.1 and 0.2 < s["v1"] < 0.5,
          f"share by (a, b) {s['(a,b)']:.3f}, by v1 {s['v1']:.3f}, by the other word's value {s['v1*']:.3f}")
    # exact expectations for a value stored on one vector, worked out without keys_of() and shares(): the 16 assignments
    # of the four inputs under each of the 8 choices of the gate words, with plain integers (the placement does not
    # enter a code that is a function of the values)
    from fractions import Fraction as Fr
    from itertools import product

    def exact(code, grouping):
        tot = Fr(0)
        for w1, w2, w3 in product(("AND", "OR"), repeat=3):
            xs, ks = [], []
            for a_, b_, c1, d1 in product((0, 1), repeat=4):
                v1 = GATE[w1](a_, b_); v1x = GATE[OTHER[w1]](a_, b_)
                v2 = GATE[w2](v1, c1); v2x = GATE[OTHER[w2]](v1, c1)
                out = GATE[w3](v2, d1)
                env = {"v1": v1, "v1*": v1x, "v2": v2, "v2*": v2x, "v2 from v1*": GATE[w2](v1x, c1), "out": out, "out*": GATE[OTHER[w3]](v2, d1),
                       "out from v2*": GATE[w3](v2x, d1), "(v1,c)": (v1, c1), "(v1*,c)": (v1x, c1), "(v2,d)": (v2, d1), "(v2*,d)": (v2x, d1),
                       "c": c1, "d": d1, "(a,b)": (a_, b_), "(a,b,c)": (a_, b_, c1)}
                xs.append(Fr(env[code])); ks.append(env[grouping])
            mu = sum(xs) / 16
            bet = Fr(0)
            for k in set(ks):
                g = [x for x, kk in zip(xs, ks) if kk == k]
                bet += len(g) * (sum(g) / len(g) - mu) ** 2
            tot += bet / sum((x - mu) ** 2 for x in xs)
        return float(tot / 8)

    g2 = unit()
    H = np.stack([ctx[gk[i]] + K["v2"][i] * g2 for i in range(len(meta))])
    s, _ = shares(H, meta)
    want = {k: exact("v2", k) for k in ("v2", "v2*", "v2 from v1*", "(v1,c)", "(v1*,c)", "c", "v1", "v1*", "(a,b,c)")}
    check("a stored value of the second gate follows the first gate's value",
          all(abs(s[k] - want[k]) < 1e-9 for k in want) and want["v2"] == 1 and want["(v1,c)"] == 1 and want["v2 from v1*"] < want["v2"]
          and want["(v1*,c)"] < 1,
          "shares against their exact values: " + ", ".join(f"{k} {s[k]:.3f} ({want[k]:.3f})" for k in want))
    c_ = val("c")
    H = np.stack([ctx[gk[i]] + (a[i] + b[i] + c_[i]) * cnt for i in range(len(meta))])
    s, _ = shares(H, meta)
    check("a count of a, b and c: the second gate's value explains as much with either word of the first gate",
          abs(s["v2"] - s["v2 from v1*"]) < 1e-9 and abs(s["(a,b,c)"] - 1) < 1e-9 and s["(v1,c)"] < 0.95,
          f"share by v2 {s['v2']:.3f}, by v2 computed from the other-word v1 {s['v2 from v1*']:.3f}, by (v1, c) {s['(v1,c)']:.3f}")
    g3 = unit()
    H = np.stack([ctx[gk[i]] + K["out"][i] * g3 for i in range(len(meta))])
    s, _ = shares(H, meta)
    want = {k: exact("out", k) for k in ("out", "out*", "out from v2*", "(v2,d)", "(v2*,d)", "d", "v2", "v2*")}
    check("a stored value of the last gate follows the second gate's value",
          all(abs(s[k] - want[k]) < 1e-9 for k in want) and want["out"] == 1 and want["(v2,d)"] == 1 and want["out from v2*"] < 1
          and want["(v2*,d)"] < 1,
          "shares against their exact values: " + ", ".join(f"{k} {s[k]:.3f} ({want[k]:.3f})" for k in want))
    d_ = val("d")
    tabd = {k: unit() for k in range(4)}
    H = np.stack([ctx[gk[i]] + tabd[K["v2*"][i] * 2 + d_[i]] for i in range(len(meta))])
    s, _ = shares(H, meta)
    check("a table of (v2*, d): the starred pair is told from the unstarred one",
          abs(s["(v2*,d)"] - 1) < 1e-9 and s["(v2,d)"] < 0.9 and s["out"] < 0.6,
          f"share by (v2*, d) {s['(v2*,d)']:.3f}, by (v2, d) {s['(v2,d)']:.3f}, by the output {s['out']:.3f}")
    H = np.stack([ctx[gk[i]] + c_[i] * g2 for i in range(len(meta))])
    s, _ = shares(H, meta)
    wc = {k: exact("c", k) for k in ("c", "(v1,c)", "(v1*,c)", "v2", "v2*", "v2 from v1*")}
    check("the second line's fresh input alone", all(abs(s[k] - wc[k]) < 1e-9 for k in wc) and wc["(v1,c)"] == 1 and wc["(v1*,c)"] == 1,
          "shares against their exact values: " + ", ".join(f"{k} {s[k]:.3f} ({wc[k]:.3f})" for k in wc))
    print("ALL PASS" if ok else "SOME FAILED")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", default=""); ap.add_argument("--out", default="")
    ap.add_argument("--tokens", default="g1_arg2,g1_nl,v1_use,g2_arg2,g2_nl,v2_use,g3_arg2,g3_nl,ans_word,ans_colon")
    ap.add_argument("--layers", default="24,26,28,30,34,40,46"); ap.add_argument("--selftest", type=int, default=0)
    a = ap.parse_args()
    if a.selftest:
        sys.exit(0 if selftest() else 1)
    from lm_depth3_chain import all_circuits, open_acts
    info, X = open_acts(a.acts)
    cs, meta = all_circuits()
    assert info["shape"][0] == len(meta) and info["texts"] == [c.text() for c in cs], "the saved states are not those of these prompts"
    keys, groups = keys_of(meta), groups_of(meta)
    layers = [int(x) for x in a.layers.split(",") if int(x) in info["layers"]]
    res = dict(args=vars(a), groupings=list(GROUPINGS), layers=layers, n_groups=len(groups), by_token={})
    for tok in a.tokens.split(","):
        res["by_token"][tok] = {}
        for l in layers:
            H = np.asarray(X[tok][:, info["layers"].index(l)], dtype=np.float64)
            assert np.isfinite(H).all()
            s, bw = shares(H, meta, keys, groups)
            res["by_token"][tok][str(l)] = dict(shares=s, by_word=bw)
            print(f"{tok:9s} L{l}: " + "  ".join(f"{k} {s[k]:.2f}" for k in GROUPINGS), flush=True)
    json.dump(res, open(a.out, "w"))


if __name__ == "__main__":
    main()
