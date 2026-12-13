"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  the middle gate's line moved along the part of its pair term
that depends on the gate word, to see whether anything reads a stored value of the middle gate there.

The reasoning.  Suppose the last token of the middle gate's line held the gate's value v on a direction d.  Over the 8
assignments of a group the state is then an exact sum of terms (lm_depth2.py), and the term of the pair {a, b} is
+d/4 when the gate is AND and -d/4 when it is OR.  For two groups on the same lines that differ in the gate word alone,
    D = pair term (AND) - pair term (OR) = (d(AND) + d(OR)) / 4,
which is d/2 if the value has one direction whatever the gate word.  Whatever else the token holds about the pair that
does not depend on the gate word cancels in D.  So moving the token by +2D writes "the gate's value is 1" and -2D writes
"it is 0", if such a value is there at all.  If a later token reads it as the circuit says, the answer follows where the
last gate lets the middle gate through (an OR whose other operand is 0, an AND whose other operand is 1) and stays where
the last gate hides it.  A model that adds the inputs up either does not move, or moves the same way in both cases.

The edit is held: at every layer the token's state is set to its unedited state plus the shift of that layer, so the
token itself cannot recompute anything.  Conditions (the sign is + where the prompt's middle gate is 0, - where it is 1):
    zero      no shift (the edit's own error: any change of a logit difference is noise of the batch and the hooks)
    D1, D2    2D and 4D (4D contains d(gate word) entirely if the two gate words use orthogonal directions)
    rand      a random direction, one per layer, with the length of 2D (the same direction at each token it is added to)
    Dac       2 (ac term with AND - ac term with OR): the gate word's effect on a pair term the gate does not compute
    cm        the class-mean difference of the gate's value over the 8 prompts of the prompt's own group (what the
              token really does when the gate's value changes; mostly the operands' own values)
    cmflip    the state of the prompt with `a` flipped where that changes the middle gate, at the same token (the real
              counterfactual of the token; only prompts where flipping `a` changes the gate)
Tokens: the newline of the middle gate's line (nl); that and the second operand before it (line); the token that names
the middle gate in the last gate's line (use).

  python src/lm_depth2_edit.py --model Qwen/Qwen2.5-Coder-3B-Instruct --ref_acts runs/acts/coder3b_depth2.npz \
      --threads 3 --out results/lm_depth2_edit_coder3b.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from lm_depth2 import all_circuits, walsh3

TOKENS = dict(nl=("mid_nl",), line=("mid_arg2", "mid_nl"), use=("mid_use",))
DEFAULT_CONDS = "zero@nl,D1@nl,D2@nl,rand@nl,Dac@nl,cm@nl,cmflip@nl,D1@line,cm@line,D1@use,rand@line,rand@use"


def group_key(m):
    return (m["g1"], m["g2"], m["a"], m["b"], m["slot"])


def _two_forms(meta):
    forms = sorted({(m["g1"], m["g2"]) for m in meta})
    fA = [f for f in forms if f[0] == "AND"]; fO = [f for f in forms if f[0] == "OR"]
    assert len(forms) == 2 and len(fA) == 1 and len(fO) == 1, f"need one form with AND and one with OR in the middle: {forms}"
    return fA[0], fO[0]


def shifts(X, meta, kind, seed=0):
    """X [prompts, layers, d]: one token's unedited states.  -> (shift [prompts, layers, d], used [prompts] bool).
    The shift is what the condition `kind` adds to the token of each prompt (see the module text)."""
    n, NL, d = X.shape
    keys = sorted({group_key(m) for m in meta})
    sel = {k: np.array([i for i in range(n) if group_key(meta[i]) == k]) for k in keys}
    vals = np.array([m["vals"] for m in meta])
    C = {k: walsh3(X[sel[k]], vals[sel[k]], (k[2], k[3], 3 - k[2] - k[3])) for k in keys}
    mid = np.array([(m["vals"][m["a"]] & m["vals"][m["b"]]) if m["g1"] == "AND" else (m["vals"][m["a"]] | m["vals"][m["b"]])
                    for m in meta])
    sign = 1.0 - 2.0 * mid                                   # +1: the edit writes the value 1
    out = np.zeros_like(X, dtype=np.float64)
    used = np.ones(n, dtype=bool)
    rng = np.random.default_rng(seed)
    R = rng.standard_normal((NL, d)); R /= np.linalg.norm(R, axis=1, keepdims=True)
    where = {(group_key(m), tuple(m["vals"])): i for i, m in enumerate(meta)}
    # the two forms: one with AND and one with OR as the middle gate (by default AND>OR and OR>AND, which differ in the
    # last gate's word as well; with --forms AND>XOR,OR>XOR and the like they differ in the middle gate's word alone)
    fA, fO = _two_forms(meta)
    for i, m in enumerate(meta):
        k = group_key(m)
        kA, kO = fA + k[2:], fO + k[2:]
        assert k in (kA, kO)
        if kind == "zero":
            continue
        if kind in ("D1", "D2", "rand"):
            D = C[kA]["ab"] - C[kO]["ab"]                    # [layers, d]
            if kind == "rand":
                out[i] = sign[i] * 2.0 * np.linalg.norm(D, axis=1, keepdims=True) * R
            else:
                out[i] = sign[i] * (2.0 if kind == "D1" else 4.0) * D
        elif kind == "Dac":
            out[i] = sign[i] * 2.0 * (C[kA]["ac"] - C[kO]["ac"])
        elif kind == "cm":
            g = sel[k]
            out[i] = sign[i] * (X[g[mid[g] == 1]].mean(0) - X[g[mid[g] == 0]].mean(0))
        elif kind == "cmflip":
            v2 = list(m["vals"]); v2[m["a"]] = 1 - v2[m["a"]]
            j = where[(k, tuple(v2))]
            if mid[j] == mid[i]:
                used[i] = False
            else:
                out[i] = X[j] - X[i]
        else:
            raise ValueError(kind)
    return out, used


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--shot_seed", type=int, default=7); ap.add_argument("--naming", default="seq")
    ap.add_argument("--conds", default=DEFAULT_CONDS); ap.add_argument("--ref_acts", default="")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--out", required=True)
    ap.add_argument("--forms", default="AND>OR,OR>AND", help="two forms, one with AND and one with OR as the middle gate")
    a = ap.parse_args()
    import torch
    from prompts import make_prefix
    from lm import LM
    from lm_tools import default_shots, run_circuits
    from circuits import GATE_FN
    t0 = time.time()
    lm = LM(a.model, threads=a.threads)
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    from lm_depth2_forms import all_circuits as forms_circuits
    cs, meta = forms_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    if a.forms == "AND>OR,OR>AND":
        assert [c.text() for c in cs] == [c.text() for c in all_circuits()[0]]
    n = len(cs)
    NL = lm.n_layers
    where = dict(mid_arg2=lambda m: (3, "arg2"), mid_nl=lambda m: (3, "nl"),
                 mid_use=lambda m: (4, "arg1" if m["slot"] == 0 else "arg2"))
    # The unedited run, in pieces of 16 prompts (the batch size, so the batches are those of one call): the states of all
    # layers at every kept token of all prompts at once do not fit in memory next to a large model.  The states are
    # stored in 16 bits by the wrappers, so keeping them in 32 bits here and widening at use loses nothing.
    ld, X, tok = [], {p: [] for p in where}, {p: [] for p in where}
    for s0 in range(0, n, 16):
        base = run_circuits(lm, cs[s0:s0 + 16], cache=list(range(NL)), roles={"arg1", "arg2", "nl", "ans"})
        n_ = len(cs[s0:s0 + 16])
        ld += [float(v) for v in base["ld"]]
        for p in where:
            X[p].append(torch.stack([base["resid"][i][where[p](meta[s0 + i])] for i in range(n_)]).numpy().astype(np.float32))
            tok[p] += [base["pos"][i][where[p](meta[s0 + i])][-1] for i in range(n_)]
        del base
    ld = np.array(ld)
    X = {p: np.concatenate(v) for p, v in X.items()}
    res = dict(args=vars(a), n=n, n_layers=NL, ld=[float(v) for v in ld], meta=meta, conds={}, ld_edit={})
    if a.ref_acts:
        ref = np.load(a.ref_acts, allow_pickle=True)["ld"].astype(np.float64)
        res["ref_differs"] = int((ref != ld).sum()); res["ref_max_diff"] = float(np.abs(ref - ld).max())
        print(f"unedited logit differences against {a.ref_acts}: {res['ref_differs']} of {n} differ, largest difference "
              f"{res['ref_max_diff']:.3f}", flush=True)

    vals = np.array([m["vals"] for m in meta])
    mid = np.array([GATE_FN[m["g1"]](m["vals"][m["a"]], m["vals"][m["b"]]) for m in meta])
    cval = np.array([m["vals"][m["c"]] for m in meta])
    ans = np.array([GATE_FN[m["g2"]](mid[i], cval[i]) for i, m in enumerate(meta)])
    # the last gate lets the middle gate through: OR with c = 0, AND with c = 1, XOR always
    opens = np.array([True if m["g2"] == "XOR" else (cval[i] == 0) if m["g2"] == "OR" else (cval[i] == 1)
                      for i, m in enumerate(meta)])
    sign = 1.0 - 2.0 * mid
    pts = np.where(ld == 0, 0.5, (ld > 0) == (ans == 1))
    res.update(mid=mid.tolist(), c=cval.tolist(), answer=ans.tolist(), opens=opens.tolist(), accuracy=float(pts.mean()))
    print(f"{n} prompts, accuracy {pts.mean():.3f}; the last gate lets the middle gate through in {int(opens.sum())}", flush=True)

    # lengths, for scale: 2D and the class-mean difference at the newline of the middle gate's line
    wide = lambda p: X[p].astype(np.float64)
    sD, _ = shifts(wide("mid_nl"), meta, "D1"); sC, _ = shifts(wide("mid_nl"), meta, "cm")
    res["len_2D"] = np.linalg.norm(sD, axis=-1).mean(0).tolist(); res["len_cm"] = np.linalg.norm(sC, axis=-1).mean(0).tolist()
    res["cos_2D_cm"] = (np.sum(sD * sC, -1) / (np.linalg.norm(sD, axis=-1) * np.linalg.norm(sC, axis=-1) + 1e-30)).mean(0).tolist()
    del sD, sC
    form_names = [f"{x}>{y}" for x, y in _two_forms(meta)]

    def summary(o, used):
        o = np.array(o); out = {}
        for name, m_ in (("open", opens), ("hidden", ~opens)):
            for form in form_names + ["all"]:
                s = np.array([i for i in range(n) if m_[i] and used[i] and (form == "all" or form == f"{meta[i]['g1']}>{meta[i]['g2']}")])
                if not len(s):
                    continue
                sh = (o[s] - ld[s]) * sign[s]
                ok = s[(pts[s] == 1)]                       # answered correctly unedited (no tie)
                fl = np.where(o[ok] == 0, 0.5, (o[ok] > 0) != (ld[ok] > 0)) if len(ok) else np.array([])
                out[f"{name}|{form}"] = dict(n=int(len(s)), shift=float(sh.mean()), se=float(sh.std(ddof=1) / np.sqrt(len(s))) if len(s) > 1 else float("nan"),
                                             n_right=int(len(ok)), flip=float(fl.mean()) if len(ok) else float("nan"))
        return out

    for item in [c for c in a.conds.split(",") if c]:
        kind, where_ = item.split("@")
        used = np.ones(n, dtype=bool)
        new_state = {}                                     # token -> [prompts, layers, d] in 32 bits: the state to write
        for p in TOKENS[where_]:
            sh, used_p = shifts(wide(p), meta, kind)
            used &= used_p
            new_state[p] = (wide(p) + sh).astype(np.float32)
            del sh
        idx = [i for i in range(n) if used[i]]
        full = np.full(n, np.nan)
        for s0 in range(0, len(idx), 16):                  # pieces of 16, as above: the edits of all prompts are large
            part = idx[s0:s0 + 16]
            edits = [[(l, tok[p][i], "set", torch.from_numpy(new_state[p][i, l])) for p in TOKENS[where_] for l in range(NL)]
                     for i in part]
            out = run_circuits(lm, [cs[i] for i in part], edits=edits)
            full[part] = out["ld"]
        del new_state
        res["ld_edit"][item] = [None if np.isnan(v) else float(v) for v in full]
        filled = np.where(np.isnan(full), ld, full)
        res["conds"][item] = summary(filled, used)
        if kind == "zero":
            res["zero_max_change"] = float(np.abs(filled - ld).max()); res["zero_n_changed"] = int((filled != ld).sum())
            print(f"zero shift: largest change of a logit difference {res['zero_max_change']:.3f}, {res['zero_n_changed']} prompts changed", flush=True)
        s = res["conds"][item]
        print(f"{item:10s} " + "  ".join(f"{k}: {v['shift']:+.2f}±{v['se']:.2f} (n={v['n']}), flips {v['flip']:.2f} of {v['n_right']}"
                                         for k, v in s.items() if k.endswith("|all")) + f"   ({time.time() - t0:.0f}s)", flush=True)
        json.dump(res, open(a.out, "w"))
    # The real effect of flipping `a`, for scale.  Every pair of prompts (a = 0 and a = 1, everything else equal) is counted
    # once, and the change is counted towards a = 1, which is the gate's new value where the gate changes.  (Referee E,
    # finding 10: an earlier version entered every pair from both sides, which left the means right and made the standard
    # error too small by the factor 1.43.)  Most of that change is what `a` adds whether or not the gate changes, so the
    # scale for a stored gate value is the difference between the two cases within the four prompts that share the group
    # and c ("gate_part"; referee E, finding 1).
    from report_tables import depth2_real_flip
    rf = depth2_real_flip(dict(meta=meta, ld=ld.tolist(), mid=mid.tolist(), opens=opens.tolist()))
    lookup = {(group_key(m), tuple(m["vals"])): i for i, m in enumerate(meta)}
    ms = lambda v: (float(np.mean(v)), float(np.std(v, ddof=1) / np.sqrt(len(v))))
    real = {}
    for name, op, m_ in (("open", True, opens), ("hidden", False, ~opens)):
        if not m_.any():
            continue                                       # with an XOR as the last gate nothing is hidden
        fl = []
        for i, m in enumerate(meta):
            v2 = list(m["vals"]); v2[m["a"]] = 1 - v2[m["a"]]
            j = lookup[(group_key(m), tuple(v2))]
            if mid[j] != mid[i] and m_[i] and pts[i] == 1:   # per prompt: does its answer change when a is flipped
                fl.append(0.5 if ld[j] == 0 else float((ld[j] > 0) != (ld[i] > 0)))
        ch, same, part = rf["pairs"][(True, op)], rf["pairs"][(False, op)], rf["sets"][op]
        real[name] = dict(n_pairs=len(ch), shift=ms(ch)[0], se=ms(ch)[1], shift_gate_same=ms(same)[0], se_gate_same=ms(same)[1],
                          n_sets=len(part), gate_part=ms(part)[0], se_gate_part=ms(part)[1], n_right=len(fl), flip=float(np.mean(fl)))
    res["real_flip_a"] = real
    print("the prompt with a flipped: " + "  ".join(
        f"{k}: gate changes {v['shift']:+.2f}±{v['se']:.2f}, gate stays {v['shift_gate_same']:+.2f}±{v['se_gate_same']:.2f}, "
        f"the gate's part {v['gate_part']:+.2f}±{v['se_gate_part']:.2f} ({v['n_pairs']} pairs each), flips {v['flip']:.2f} of {v['n_right']}"
        for k, v in real.items()), flush=True)
    json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
