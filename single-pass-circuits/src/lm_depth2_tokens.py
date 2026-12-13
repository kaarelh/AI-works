"""Two-level circuits  out = G2(mid, c),  mid = G1(a, b):  at which tokens of the prompt, and from which layer, the
middle gate's value can be read on a held-out direction.

lm_depth2.py saves six tokens.  This script saves 31: the value token and the newline of each input line (by role: the
lines of a, b and c), all eleven tokens of the middle gate's line, all eleven of the last gate's line (its two operands
by role: the one naming the middle gate, the one naming c), and the three tokens of `answer: `.  The analysis is the
one of lm_depth2_classes.py (direction): per token and layer, a direction found on the placements whose middle gate reads
another pair of input lines, and what lies along it in the left-out placement.

Why the input lines are there: a token cannot hold the value of a gate whose word comes later in the text, so the value
tokens of the input lines are a control for the method (they must show nothing).  Why the answer tokens: part of the
effect of the operands reaches the answer without the gate lines (lm_depth2_swap.py), and the question is whether the
middle gate's value shows on that route.

  python src/lm_depth2_tokens.py --do states --model <gguf> --ref runs/acts/<tag>_depth2.npz --acts runs/acts/<tag>_tokens --out results/lm_depth2_tokens_<tag>.json
  python src/lm_depth2_tokens.py --do analyse --ref ... --acts ... --out ...
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

LABELS = (["a_val", "a_nl", "b_val", "b_nl", "c_val", "c_nl"]
          + ["m_var", "m_name", "m_colon", "m_gate", "m_comma1", "m_a_var", "m_a", "m_comma2", "m_b_var", "m_b", "m_nl"]
          + ["o_var", "o_name", "o_colon", "o_gate", "o_comma1", "use_var", "use", "c_var", "cuse", "o_comma2", "o_nl"]
          + ["ans_word", "ans_colon", "ans_last"])
SAME = dict(m_b="mid_arg2", m_nl="mid_nl", use="mid_use", cuse="c_use", o_nl="out_nl", ans_last="ans")   # tokens lm_depth2.py also saves
TEXT = dict(a_val="value of a (its input line)", a_nl="newline after a", b_val="value of b (its input line)", b_nl="newline after b",
            c_val="value of c (its input line)", c_nl="newline after c",
            m_var="middle line: `var`", m_name="middle line: its number", m_colon="middle line: `:`", m_gate="middle line: gate word",
            m_comma1="middle line: `,`", m_a_var="middle line: ` var` of a", m_a="middle line: number of a", m_comma2="middle line: `,`",
            m_b_var="middle line: ` var` of b", m_b="middle line: number of b", m_nl="middle line: newline",
            o_var="last line: `var`", o_name="last line: its number", o_colon="last line: `:`", o_gate="last line: gate word",
            o_comma1="last line: `,`", use_var="last line: ` var` of the middle gate", use="last line: number of the middle gate",
            c_var="last line: ` var` of c", cuse="last line: number of c", o_comma2="last line: `,` between the operands",
            o_nl="last line: newline", ans_word="`answer`", ans_colon="`:` of answer", ans_last="last token (the answer is read here)")


def tokens_of(pos, m):
    """The 31 token positions of one prompt, in the order of LABELS."""
    t3, t4, ta = pos[(3, "name")][0], pos[(4, "name")][0], pos[("ans", "ans")][0]
    mid, out, ans = list(range(t3, t4)), list(range(t4, ta)), list(pos[("ans", "ans")])
    assert len(mid) == 11 and len(out) == 11 and len(ans) == 3, (len(mid), len(out), len(ans))
    op1, op2 = out[5:7], out[8:10]
    assert op1[-1] == pos[(4, "arg1")][-1] and op2[-1] == pos[(4, "arg2")][-1] and mid[9] == pos[(3, "arg2")][-1] and mid[10] == pos[(3, "nl")][-1]
    use, cu = (op1, op2) if m["slot"] == 0 else (op2, op1)
    inp = [t for k in ("a", "b", "c") for t in (pos[(m[k], "val")][-1], pos[(m[k], "nl")][-1])]
    return inp + mid + out[:5] + use + cu + [out[7], out[10]] + ans


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--do", default="states"); ap.add_argument("--model", default="")
    ap.add_argument("--ref", required=True, help="the file lm_depth2.py saved for the same prompts")
    ap.add_argument("--acts", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--forms", default="AND>OR,OR>AND")
    ap.add_argument("--first_layer", type=int, default=22); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--limit", type=int, default=0, help="only the first prompts (a test of the states run)")
    a = ap.parse_args()
    from lm_depth2_forms import all_circuits
    z = np.load(a.ref, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]], "the reference file is not of these prompts"
    n = len(cs); NL = z["X_mid_nl"].shape[1]; d = z["X_mid_nl"].shape[2]
    layers = list(range(a.first_layer, NL - 1))
    shape = (n, len(layers), len(LABELS), d)
    os.makedirs(a.acts, exist_ok=True)
    info_path, mm_path = os.path.join(a.acts, "info.json"), os.path.join(a.acts, "tokens.f16")
    t0 = time.time()

    if "states" in a.do:
        import torch
        from prompts import make_prefix, circuit_block
        from lm import LM
        from lm_tools import default_shots, circuit_positions
        lm = LM(a.model, threads=a.threads)
        assert lm.n_layers == NL and lm.d_model == d
        lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
        texts = [circuit_block(c, fmt=lm.fmt)[0] for c in cs]
        pos = circuit_positions(lm, cs)
        toks = [tokens_of(pos[i], meta[i]) for i in range(n)]
        info = dict(labels=list(LABELS), layers=layers, shape=list(shape), ref=a.ref, model=a.model, done=0, ld=[], max_ld_diff=0.0)
        if os.path.exists(info_path) and json.load(open(info_path))["shape"] == list(shape):
            info = json.load(open(info_path)); M = np.lib.format.open_memmap(mm_path, mode="r+")
        else:
            M = np.lib.format.open_memmap(mm_path, mode="w+", dtype=np.float16, shape=shape)
        stop = min(n, a.limit) if a.limit else n
        for i in range(info["done"], stop):
            o = lm.run([texts[i]], cache=layers, keep=[toks[i]])
            M[i] = o["resid"][0].numpy()
            info["ld"].append(float(o["ld"][0])); info["done"] = i + 1
            info["max_ld_diff"] = max(info["max_ld_diff"], abs(float(o["ld"][0]) - float(z["ld"][i])))
            if (i + 1) % 16 == 0 or i + 1 == stop:
                M.flush(); json.dump(info, open(info_path, "w"))
                print(f"states {i + 1}/{n} ({time.time() - t0:.0f}s); largest difference from the saved logit differences {info['max_ld_diff']:.4f}", flush=True)
        del M
        if stop < n:
            return

    info = json.load(open(info_path))
    assert info["done"] == n, "the states run is not complete"
    M = np.load(mm_path, mmap_mode="r")
    import lm_depth2_classes as C
    # the tokens that lm_depth2.py saved too must agree with its file
    same = {}
    for lab, key in SAME.items():
        k = LABELS.index(lab)
        same[lab] = float(np.max(np.abs(M[:, :, k].astype(np.float32) - z["X_" + key][:, layers].astype(np.float32))))
    print("largest difference from the states lm_depth2.py saved, by token:", {k: round(v, 4) for k, v in same.items()}, flush=True)
    base = {k: z[k] for k in ("g1", "g2", "a", "b", "c", "slot", "vals")}
    kinds = ("D", "Dh", "VA", "VO")
    res = dict(args=vars(a), labels=list(LABELS), text=TEXT, layers=layers, n=n, kinds=list(kinds), same_as_saved=same,
               max_ld_diff=info["max_ld_diff"], tokens={})
    for k, lab in enumerate(LABELS):
        X = np.zeros((n, NL, d), dtype=np.float16)
        X[:, layers] = M[:, :, k]
        r = C.direction({**base, "X_tok": X}, kinds=kinds, positions=["tok"])
        forms = r["forms"]
        out = {}
        for kind in kinds:
            o = r["pos"]["tok"][kind]
            e = dict(auc=[o["auc"][l] for l in layers], cos_own=[o["cos_own"][l] for l in layers])
            for f in forms:
                g = f.split(">")[0]
                m_ = {ab: np.array([o["means"][f][ab][l] for l in layers]) for ab in ("00", "01", "10", "11")}
                with np.errstate(divide="ignore", invalid="ignore"):
                    t = (0.5 * (m_["01"] + m_["10"]) - m_["00"]) / (m_["11"] - m_["00"])
                e[f] = dict(own=[o["share"][f][g][l] for l in layers], other=[o["share"][f]["OR" if g == "AND" else "AND"][l] for l in layers],
                            hidden=[o["share_hidden"][f][l] for l in layers], open=[o["share_open"][f][l] for l in layers],
                            hidden_over_open=[o["hidden_over_open"][f][l] for l in layers], var=[o["frac_var"][f][l] for l in layers],
                            t=[None if not np.isfinite(x) else float(x) for x in t], sep=(m_["11"] - m_["00"]).tolist())
            out[kind] = e
        res["tokens"][lab] = out
        res["forms"] = forms
        best = int(np.argmax(out["D"]["auc"]))
        print(f"{lab:10s} D: best AUC {out['D']['auc'][best]:.2f} at layer {layers[best]}; own share there "
              + " ".join(f"{f} {out['D'][f]['own'][best]:.2f} (hidden cells {out['D'][f]['hidden'][best]:.2f})" for f in forms)
              + f"   ({time.time() - t0:.0f}s)", flush=True)
        json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
