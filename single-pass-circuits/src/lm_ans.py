"""What a pretrained LM assembles at the answer tokens, for depth-2 circuits  out = G2(mid, c), mid = G1(a, b).

Causal tracing (lm_trace.py) shows that an input's value travels from its value token straight to the
tokens of the answer line.  This script asks what is put together there.

readoff  Linear readoffs of a, b, c, mid and out at each answer token and layer.  mid is also read off
         inside the stratum where c absorbs it (AND with c = 0, OR with c = 1): there the answer is fixed, so
         that readoff cannot ride on the answer.
steer    Add the difference of the class means of one variable to the residual stream at the answer tokens
         at one layer, in the direction that flips the variable.  The class means come from the stratum in
         which the variable does not change the answer (all other prompts, leave-one-out).  The change of
         the model's answer is compared with the circuit's counterfactual: 'flip' cases (the circuit says
         the answer changes) and 'same' cases (it says the answer stays).
held     The same test with the edit held over layers: at every layer >= L0 and every answer token, the
         coordinate along that layer's direction is set to the prompt's own coordinate moved by the gap
         between the class means, towards the other value.  A value that is written into the answer tokens
         over several layers is covered by this edit, while a one-layer edit can miss it.
attn     Attention from the answer tokens to the parts of the circuit, by layer.
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
from sklearn.linear_model import LogisticRegression
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix, circuit_block
from lm import LM
from lm_tools import default_shots, run_circuits

ABSORB = {"AND": 0, "OR": 1}
VARS = ["a", "b", "c", "mid", "out"]


def annotate(c):
    """Roles of the lines of a depth-2 circuit with three inputs, and what each flip does to the answer."""
    last = len(c) - 1
    ops = c.args[last]
    mids = [j for j in ops if c.kinds[j] != "IN"]
    ins = [j for j in ops if c.kinds[j] == "IN"]
    assert len(mids) == 1 and len(ins) == 1, c.text()
    m, cc = mids[0], ins[0]
    a_, b_ = c.args[m]
    assert c.kinds[a_] == "IN" and c.kinds[b_] == "IN" and cc not in (a_, b_), c.text()
    v = c.evaluate()
    g1, g2 = c.kinds[m], c.kinds[last]
    r = dict(line=dict(a=a_, b=b_, c=cc, mid=m, out=last), g1=g1, g2=g2,
             val=dict(a=v[a_], b=v[b_], c=v[cc], mid=v[m], out=v[last]))
    c_abs = g2 in ABSORB and v[cc] == ABSORB[g2]
    mid_abs = g2 in ABSORB and v[m] == ABSORB[g2]
    a_dead = g1 in ABSORB and v[b_] == ABSORB[g1]   # b absorbs a inside mid
    b_dead = g1 in ABSORB and v[a_] == ABSORB[g1]
    # does the answer change when the variable is flipped (do-intervention)?
    r["flips"] = dict(mid=not c_abs, c=not mid_abs, a=(not a_dead) and (not c_abs), b=(not b_dead) and (not c_abs),
                      out=True)
    for k in ("mid", "c", "a", "b"):  # check against the circuit itself
        do = c.evaluate(do={r["line"][k]: 1 - r["val"][k]})[-1] != v[last]
        assert do == r["flips"][k], (c.text(), k)
    r["form"] = f"{g1}>{g2}"
    return r


def md_readoff(Xtr, ytr, Xte, yte):
    m1, m0 = Xtr[ytr == 1].mean(0), Xtr[ytr == 0].mean(0)
    u = m1 - m0
    thr = ((m1 + m0) / 2) @ u
    return float((((Xte @ u) > thr) == (yte == 1)).mean())


def lr_readoff(Xtr, ytr, Xte, yte):
    mu, sd = Xtr.mean(0), Xtr.std(0) + 1e-6
    clf = LogisticRegression(C=0.1, max_iter=300)
    clf.fit((Xtr - mu) / sd, ytr)
    return float((clf.predict((Xte - mu) / sd) == yte).mean())


def stratum(ann, var):
    """Is the circuit in the stratum where `var` does not change the answer?"""
    return True if var == "out" else not ann["flips"][var]


def class_diff(X, anns, idx, var, by_form=True, strat=True, leave_out=None):
    """Difference of class means of `var` (value 1 minus value 0) over circuits idx (without circuit
    `leave_out`), averaged over circuit forms.  X: [n, d]."""
    diffs = []
    forms = sorted({anns[i]["form"] for i in idx}) if by_form else [None]
    for f in forms:
        sel = [i for i in idx if i != leave_out and (f is None or anns[i]["form"] == f)
               and (not strat or stratum(anns[i], var))]
        y = np.array([anns[i]["val"][var] for i in sel])
        if (y == 1).sum() < 3 or (y == 0).sum() < 3:
            continue
        Xs = X[sel]
        diffs.append(Xs[y == 1].mean(0) - Xs[y == 0].mean(0))
    return np.mean(diffs, 0) if diffs else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=400)
    ap.add_argument("--n_test", type=int, default=80); ap.add_argument("--gates", default="AND,OR")
    ap.add_argument("--layer_step", type=int, default=2); ap.add_argument("--steer_from", type=int, default=12)
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--seed", type=int, default=21)
    ap.add_argument("--scales", default="1,2"); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--do", default="readoff,steer,held,attn"); ap.add_argument("--n_attn", type=int, default=48)
    ap.add_argument("--naming", default="random"); ap.add_argument("--out", required=True)
    ap.add_argument("--steer_layers", default=""); ap.add_argument("--dirs", default="mid,c,a,out,mid_all,rand")
    ap.add_argument("--held_from", default="0,20,24"); ap.add_argument("--held_dirs", default="mid,c,a,out,rand")
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    lm.set_prefix(make_prefix(default_shots(a.shots, naming=a.naming)))
    rng = random.Random(a.seed)
    cs, seen, tries = [], set(), 0
    while len(cs) < a.n and tries < 60 * a.n:  # distinct prompts only (with sequential names there are few)
        tries += 1
        c = sample_circuit(rng, 3, 2, out_depth=2, all_used=True, naming=a.naming, name_pool=range(1, 10), recency=0.3,
                           gates=tuple(a.gates.split(",")))
        if c.text() not in seen:
            seen.add(c.text()); cs.append(c)
    a.n = len(cs)
    anns = [annotate(c) for c in cs]
    layers = list(range(0, lm.n_layers, a.layer_step))
    t0 = time.time()
    # residual stream at every token of the answer line
    texts = [circuit_block(c)[0] for c in cs]
    base = run_circuits(lm, cs)
    ans_pos = [p[("ans", "ans")] for p in base["pos"]]
    n_ans = len(ans_pos[0])
    assert all(len(p) == n_ans for p in ans_pos)
    out = lm.run(texts, cache=list(range(lm.n_layers)), keep=ans_pos)
    XA = torch.stack(out["resid"]).float().numpy()  # [n, all layers, n_ans, d]
    X = XA[:, layers]                                # [n, layers, n_ans, d]
    ld = np.array(out["ld"])
    # right: the logit difference has the sign of the answer.  A tie (exactly zero on the 16-bit grid) is not
    # right, counts one half in the accuracy, and is never a test prompt.
    side = lambda v: int(v > 0) - int(v < 0)
    flip = lambda new, old: 1.0 if side(new) == -side(old) else 0.5 if new == 0 else 0.0
    right = np.array([side(ld[i]) == (1 if anns[i]["val"]["out"] else -1) for i in range(a.n)])
    pts = right + 0.5 * (ld == 0)
    print(f"ran {a.n} prompts in {time.time() - t0:.0f}s; accuracy {pts.mean():.3f}; ties {int((ld == 0).sum())}; answer tokens {n_ans}", flush=True)
    res = dict(args=vars(a), layers=layers, n_ans=n_ans, accuracy=float(pts.mean()), n_ties=int((ld == 0).sum()),
               last_layer_before_final_norm=True,  # lm.py caches block outputs; older files had the last layer after the norm
               acc_by_form={f: float(pts[[i for i in range(a.n) if anns[i]["form"] == f]].mean())
                            for f in sorted({x["form"] for x in anns})})
    folds = [list(range(k, a.n, 4)) for k in range(4)]  # 4-fold cross-validation over distinct prompts

    if "readoff" in a.do:
        ro = {}
        for var in VARS:
            for cond in ("all", "stratum"):
                if cond == "stratum" and var == "out":
                    continue
                keep = [i for i in range(a.n) if cond == "all" or stratum(anns[i], var)]
                y_all = np.array([anns[i]["val"][var] for i in keep])
                if min((y_all == 0).sum(), (y_all == 1).sum()) < 8:
                    continue
                maj = float(max(y_all.mean(), 1 - y_all.mean()))
                for k in range(n_ans):
                    md, lr = np.zeros(len(layers)), np.zeros(len(layers))
                    for fold in folds:
                        ite = [i for i in keep if i in set(fold)]; itr = [i for i in keep if i not in set(fold)]
                        ytr = np.array([anns[i]["val"][var] for i in itr]); yte = np.array([anns[i]["val"][var] for i in ite])
                        for li in range(len(layers)):
                            md[li] += md_readoff(X[itr, li, k], ytr, X[ite, li, k], yte) * len(ite) / len(keep)
                            lr[li] += lr_readoff(X[itr, li, k], ytr, X[ite, li, k], yte) * len(ite) / len(keep)
                    ro[f"{var}|{cond}|tok{k - n_ans + 1}"] = dict(meandiff=md.tolist(), logreg=lr.tolist(), n=len(keep), majority=maj)
                    print(f"readoff {var:4s} {cond:8s} tok{k - n_ans + 1} (n={len(keep)}, maj {maj:.2f}) logreg:",
                          " ".join(f"{x:.2f}" for x in lr), flush=True)
        res["readoff"] = ro
        json.dump(res, open(a.out, "w"))

    if "steer" in a.do:
        scales = [float(s) for s in a.scales.split(",")]
        everyone = list(range(a.n))
        test = [i for i in everyone if right[i]]
        random.Random(a.seed).shuffle(test)
        test = sorted(test[:a.n_test])
        g = np.random.default_rng(a.seed)
        st = {}
        steer_layers = [int(x) for x in a.steer_layers.split(",")] if a.steer_layers else [l for l in layers if l >= a.steer_from]
        for l in steer_layers:
            li = layers.index(l)

            def direction(name, i):
                """Steering vector [n_ans, d] for test prompt i, from all other prompts."""
                var = {"mid_all": "mid"}.get(name, name)
                d = [class_diff(X[:, li, k], anns, everyone, var, strat=name != "mid_all", leave_out=i) for k in range(n_ans)]
                return np.stack(d)

            names = a.dirs.split(",")
            for name in names:
                var = {"mid_all": "mid", "rand": "mid"}.get(name, name)
                for s in scales:
                    edits, texts_ = [], []
                    for i in test:
                        if name == "rand":  # random direction with the length of the mid direction
                            D = direction("mid", i)
                            rnd = g.standard_normal(D.shape[-1]).astype(np.float32)        # one direction for the three tokens
                            D = (rnd / np.linalg.norm(rnd))[None] * np.linalg.norm(D, axis=1, keepdims=True)
                        else:
                            D = direction(name, i)
                        sign = 1.0 - 2.0 * anns[i]["val"][var]  # push the variable to its other value
                        edits.append([(l, ans_pos[i][k], "add", torch.tensor(s * sign * D[k])) for k in range(n_ans)])
                        texts_.append(texts[i])
                    o = lm.run(texts_, edits=edits, batch_size=32)
                    rec = {}
                    for case in ("flip", "same"):
                        sel = [n for n, i in enumerate(test) if anns[i]["flips"][var] == (case == "flip")]
                        if not sel:
                            continue
                        flipped = [flip(o["ld"][n], ld[test[n]]) for n in sel]
                        # change of the logit difference in the direction of the push
                        dld = [float((o["ld"][n] - ld[test[n]]) * (1.0 - 2.0 * anns[test[n]]["val"][var])) for n in sel]
                        rec[case] = dict(flip_rate=float(np.mean(flipped)), dld=float(np.mean(dld)), n=len(sel),
                                         per=[(test[n], flipped[k], dld[k]) for k, n in enumerate(sel)])
                    st[f"{name}|{l}|{s}"] = rec
                    print(f"steer L{l:2d} {name:8s} x{s}: " + "  ".join(
                        f"{case}: {rec[case]['flip_rate']:.2f} (dld {rec[case]['dld']:+.1f}, n={rec[case]['n']})"
                        for case in rec) + f"  ({time.time() - t0:.0f}s)", flush=True)
            res["steer"] = st
            res["steer_test"] = [dict(i=i, form=anns[i]["form"], val=anns[i]["val"], flips=anns[i]["flips"], ld=float(ld[i]))
                                 for i in test]
            json.dump(res, open(a.out, "w"))

    if "held" in a.do:
        everyone = list(range(a.n))
        test = [i for i in everyone if right[i]]
        random.Random(a.seed).shuffle(test)
        test = sorted(test[:a.n_test])
        g = np.random.default_rng(a.seed + 1)
        NL = lm.n_layers
        hd = {}
        for name in a.held_dirs.split(","):
            var = {"mid_all": "mid", "rand": "mid", "zero": "mid"}.get(name, name)
            # directions [test prompt][layer][token] -> (unit vector, gap between the class means along it)
            #   rand: one random direction per prompt, the same at every layer and token, moved as far as mid
            #   zero: the direction of mid with a step of zero, which must change nothing
            U = {}
            for i in test:
                r = g.standard_normal(XA.shape[-1]).astype(np.float32); r = r / np.linalg.norm(r)
                for l in range(NL):
                    for k in range(n_ans):
                        d = class_diff(XA[:, l, k], anns, everyone, var, strat=name != "mid_all", leave_out=i)
                        gap = float(np.linalg.norm(d))
                        u = d / max(gap, 1e-9)
                        if name == "rand":
                            u = r
                        U[(i, l, k)] = (u, 0.0 if name == "zero" else gap)
            for l0 in [int(x) for x in a.held_from.split(",")]:
                edits = []
                for i in test:
                    sign = 1.0 - 2.0 * anns[i]["val"][var]
                    e = []
                    for l in range(l0, NL):
                        for k in range(n_ans):
                            u, gap = U[(i, l, k)]
                            tgt = float(XA[i, l, k] @ u) + sign * gap
                            e.append((l, ans_pos[i][k], "proj", (torch.tensor(u)[None], torch.tensor([tgt]))))
                    edits.append(e)
                o = lm.run([texts[i] for i in test], edits=edits, batch_size=16)
                if name == "zero":
                    res["zero_max_change"] = max(res.get("zero_max_change", 0.0), float(np.max(np.abs(np.array(o["ld"]) - ld[test]))))
                    print(f"step-zero held edit from L{l0}: largest change of a logit difference {res['zero_max_change']:.3f}", flush=True)
                rec = {}
                for case in ("flip", "same"):
                    sel = [n for n, i in enumerate(test) if anns[i]["flips"][var] == (case == "flip")]
                    if not sel:
                        continue
                    flipped = [flip(o["ld"][n], ld[test[n]]) for n in sel]
                    dld = [float((o["ld"][n] - ld[test[n]]) * (1.0 - 2.0 * anns[test[n]]["val"][var])) for n in sel]
                    rec[case] = dict(flip_rate=float(np.mean(flipped)), dld=float(np.mean(dld)), n=len(sel),
                                     per=[(test[n], flipped[k], dld[k], float(o["ld"][n])) for k, n in enumerate(sel)])
                hd[f"{name}|{l0}"] = rec
                print(f"held from L{l0:2d} {name:8s}: " + "  ".join(
                    f"{case}: {rec[case]['flip_rate']:.2f} (dld {rec[case]['dld']:+.1f}, n={rec[case]['n']})"
                    for case in rec) + f"  ({time.time() - t0:.0f}s)", flush=True)
                res["held"] = hd
                res["held_test"] = [dict(i=i, form=anns[i]["form"], val=anns[i]["val"], flips=anns[i]["flips"], ld=float(ld[i]))
                                    for i in test]
                json.dump(res, open(a.out, "w"))

    if "geom" in a.do:
        # cosines between the directions at the last prompt token, by layer (all prompts)
        D = {name: np.stack([class_diff(XA[:, l, n_ans - 1], anns, list(range(a.n)), name) for l in range(lm.n_layers)])
             for name in ("mid", "c", "a", "out")}
        unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
        ge = {f"cos|{p}|{q}": (unit(D[p]) * unit(D[q])).sum(-1).tolist()
              for p, q in (("mid", "c"), ("mid", "out"), ("c", "out"), ("mid", "a"), ("a", "c"))}
        ge.update({f"norm|{name}": np.linalg.norm(D[name], axis=-1).tolist() for name in D})
        # the logit difference by cell: is the answer logit additive in mid and c?
        ge["ld_by_cell"] = {}
        for g2 in sorted({x["g2"] for x in anns}):
            for m in (0, 1):
                for cv in (0, 1):
                    sel = [i for i in range(a.n) if anns[i]["g2"] == g2 and anns[i]["val"]["mid"] == m and anns[i]["val"]["c"] == cv]
                    if sel:
                        ge["ld_by_cell"][f"{g2}|mid={m}|c={cv}"] = [float(ld[sel].mean()), float(ld[sel].std()), len(sel)]
        res["geom"] = ge
        for k in ("cos|mid|c", "cos|mid|out", "cos|c|out"):
            print(k, " ".join(f"{x:+.2f}" for x in ge[k][::2]), flush=True)
        print("ld by cell", {k: f"{v[0]:+.1f}" for k, v in ge["ld_by_cell"].items()}, flush=True)
        json.dump(res, open(a.out, "w"))

    if "attn" in a.do:
        res["attn"] = attention(lm, cs[:a.n_attn], anns[:a.n_attn], base["pos"][:a.n_attn])
        json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


@torch.inference_mode()
def attention(lm, cs, anns, pos):
    """Mean attention (over heads and circuits) from each answer token to groups of tokens, by layer, and the
    heads that attend most to input values."""
    import copy
    try:
        lm.model.set_attn_implementation("eager")
    except Exception:
        lm.model.config._attn_implementation = "eager"
    groups = ["val_c", "val_ab", "in_other", "mid_line", "out_line", "ans", "prefix"]
    tot, heads, n = None, None, 0
    for c, an, p in zip(cs, anns, pos):
        text = circuit_block(c)[0]
        ids, mask, _ = lm.encode([text])
        pkv = copy.deepcopy(lm.prefix_cache)
        full = torch.cat([torch.ones(1, lm.prefix_len, dtype=mask.dtype), mask], 1)
        r = lm.model(input_ids=ids, attention_mask=full, past_key_values=pkv, output_attentions=True, use_cache=True)
        T = ids.shape[1]
        P = lm.prefix_len
        g_of = np.full(P + T, groups.index("prefix"))
        L = an["line"]
        for (line, role), toks in p.items():
            for t in toks:
                if line == "ans":
                    gi = "ans"
                elif line == L["c"] and role == "val":
                    gi = "val_c"
                elif line in (L["a"], L["b"]) and role == "val":
                    gi = "val_ab"
                elif line == L["mid"]:
                    gi = "mid_line"
                elif line == L["out"]:
                    gi = "out_line"
                else:
                    gi = "in_other"
                g_of[P + t] = groups.index(gi)
        # tokens of the block that belong to no span (spaces, commas) count with their line's nearest group
        for t in range(T):
            if not any(t in toks for toks in p.values()):
                g_of[P + t] = g_of[P + t - 1] if t > 0 else groups.index("in_other")
                if groups[g_of[P + t]] in ("val_c", "val_ab"):
                    g_of[P + t] = groups.index("in_other")
        ans = p[("ans", "ans")]
        A = torch.stack([x[0][:, ans].float() for x in r.attentions])  # [layers, heads, n_ans, P+T]
        onehot = torch.zeros(len(groups), P + T)
        onehot[torch.tensor(g_of), torch.arange(P + T)] = 1.0
        G = A @ onehot.T  # [layers, heads, n_ans, groups]
        tot = G if tot is None else tot + G
        n += 1
    tot = tot / n
    mean = tot.mean(1)  # [layers, n_ans, groups]
    val = tot[..., groups.index("val_c")] + tot[..., groups.index("val_ab")]  # [layers, heads, n_ans]
    top = []
    flat = val.max(-1).values  # best answer token per head
    for idx in torch.argsort(flat.flatten(), descending=True)[:30].tolist():
        l, h = divmod(idx, flat.shape[1])
        top.append(dict(layer=l, head=h, to_values=float(flat[l, h]),
                        by_group={g: float(tot[l, h, :, gi].max()) for gi, g in enumerate(groups)},
                        by_token=[float(x) for x in val[l, h]]))
    for k in range(mean.shape[1]):
        for gi, gname in enumerate(groups):
            print(f"attn tok{k - mean.shape[1] + 1} -> {gname:9s}", " ".join(f"{x:.2f}" for x in mean[::2, k, gi].tolist()), flush=True)
    return dict(groups=groups, mean=mean.tolist(), top_heads=top)


if __name__ == "__main__":
    main()
