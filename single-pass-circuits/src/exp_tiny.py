"""Experiments on the trained small model.  Each sub-command writes one JSON file under results/.

    behavior    accuracy by depth (full depth and eager depth), by gate type
    sweep       do-interventions on one variable: full-vector, 1-D direction, mean-shift, random-direction
                control; per layer, per token role, scored against the circuit's counterfactual
    geometry    cosine similarity of value directions across layers, depths and gate types
    readoff     after a 1-D intervention on variable i, do the *linear readoffs* of the other variables
                (projection on the value direction at their own line) move to the counterfactual values?
    attention   which heads move values from the line that defines a variable to the line that uses it
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from train_tiny import sample_train_circuit
from tiny_runner import load_tiny, run
from probe_tiny import GATE_ROLES, IN_ROLES
from causal_tiny import (class_means, unit, make_cases, score, intervene, categories, ref_means, make_edge_cases,
                         score_edge, intervene_edge, das_direction)


def test_circuits(n, seed=123, **kw):
    rng = random.Random(seed)
    return [sample_train_circuit(rng, **kw) for _ in range(n)]


def jkey(k):
    return "|".join(str(x) for x in k) if isinstance(k, tuple) else str(k)


def behavior(model, a):
    cs = test_circuits(a.n, max_gates=a.max_gates)
    out = run(model, cs)
    tab = {}
    for ci, c in enumerate(cs):
        v, d, e = c.evaluate(), c.depths(), c.eager_depths()
        for j, ld in out["ld"][ci].items():
            ok = (ld > 0) == bool(v[j])
            for key in (("depth", d[j]), ("eager", e[j]), ("kind", c.kinds[j]), ("depth_eager", d[j], e[j]),
                        ("depth_kind", d[j], c.kinds[j]), ("all",)):
                t = tab.setdefault(key, [0, 0]); t[0] += ok; t[1] += 1
    return {jkey(k): [v[0] / v[1], v[1]] for k, v in sorted(tab.items(), key=lambda kv: jkey(kv[0]))}


def directions(model, a):
    cs = test_circuits(a.n_dir, seed=777, max_gates=a.max_gates)
    mu, mud = class_means(model, cs)
    dirs = {role: unit(mu[(role, 1)] - mu[(role, 0)]) for role in ("nl", "arg2", "val")}
    return mu, mud, dirs


def sweep(model, a):
    mu, mud, dirs = directions(model, a)
    cs = test_circuits(a.n, max_gates=a.max_gates)
    rng = random.Random(a.seed)
    res = {}
    L = model.cfg["n_layers"]
    for which, role_sets in (("gate", [("nl",), ("arg2",), ("arg1",), ("gate",), ("name",), ("arg1", "arg2"), ("arg2", "nl"),
                                       ("arg1", "arg2", "nl"), ("name", "gate", "arg1", "arg2", "nl")]),
                             ("input", [("nl",), ("val",), ("val", "nl")])):
        cases = make_cases(rng, cs, per_circuit=2, which=which)
        base_out = run(model, cs, cache=True)
        src_out = run(model, [cs[ci].with_inputs(x2) for ci, _, x2 in cases], cache=True)
        base_ld = base_out["ld"]
        # reference: no intervention (how often the unedited readout already equals the counterfactual value)
        res[f"{which}|none"] = {jkey(k): v for k, v in score(cs, cases, base_ld, [base_ld[ci] for ci, _, _ in cases]).items()}
        for roles in role_sets:
            modes = ["full"]
            if len(roles) == 1 and roles[0] in dirs:
                modes += ["dir", "perp", "mean", "add", "rand"]
            for mode in modes:
                for layer in range(-1, L):
                    new_ld = intervene(model, cs, cases, layer, roles, mode, base_out, src_out, dirs=dirs, means=mu,
                                       rand_seed=layer + 5)
                    sc = score(cs, cases, base_ld, new_ld)
                    res[f"{which}|{'+'.join(roles)}|{mode}|{layer}"] = {jkey(k): v for k, v in sc.items()}
                r = [res[f"{which}|{'+'.join(roles)}|{mode}|{l}"].get("flip", (float('nan'), 0))[0] for l in range(-1, L)]
                print(which, "+".join(roles), mode, "flip:", " ".join(f"{x:.2f}" for x in r), flush=True)
    return res


def dev(model, a):
    """A compact summary for one checkpoint, used to follow training: accuracy by depth, and how much the
    descendants of a gate follow a whole-vector patch at parts of that gate's line (best layer), plus the
    edge-level one-coordinate intervention at the reader's operand token."""
    res = {"behavior": behavior(model, a)}
    cs = test_circuits(a.n, max_gates=a.max_gates)
    rng = random.Random(a.seed)
    L = model.cfg["n_layers"]
    cases = make_cases(rng, cs, per_circuit=2, which="gate")
    base_out = run(model, cs, cache=True)
    src_out = run(model, [cs[ci].with_inputs(x2) for ci, _, x2 in cases], cache=True)
    for roles in (("nl",), ("arg1", "arg2"), ("name", "gate", "arg1", "arg2", "nl")):
        for layer in range(-1, L):
            new_ld = intervene(model, cs, cases, layer, roles, "full", base_out, src_out)
            res[f"gate|{'+'.join(roles)}|full|{layer}"] = {jkey(k): v for k, v in score(cs, cases, base_out["ld"], new_ld).items()
                                                            if not isinstance(k, tuple)}
    rm = ref_means(model, test_circuits(a.n_dir, seed=777, max_gates=a.max_gates))
    dirs = {role: unit(rm[(role, 1)] - rm[(role, 0)]) for role in ("arg1", "arg2")}
    ecases = make_edge_cases(rng, cs)
    esrc = run(model, [cs[ci].with_inputs(x2) for ci, _, _, x2 in ecases], cache=True)
    for layer in range(-1, L):
        new_ld = intervene_edge(model, cs, ecases, layer, "mean", base_out, esrc, dirs=dirs, means=rm)
        res[f"edge|mean|{layer}"] = {jkey(k): v for k, v in score_edge(cs, ecases, base_out["ld"], new_ld).items()}
    return res


def geometry(model, a):
    mu, mud, dirs = directions(model, a)
    L = model.cfg["n_layers"]
    res = {"layer_cos": {}, "depth_cos": {}, "norms": {}}
    for role in ("nl", "arg2"):
        D = dirs[role]  # [L+1, d]
        res["layer_cos"][role] = (D @ D.T).tolist()
        res["norms"][role] = (mu[(role, 1)] - mu[(role, 0)]).norm(dim=-1).tolist()
        depths = sorted({k[1] for k in mud if k[0] == role and (role, k[1], 1 - k[2]) in mud})
        Dd = {d: unit(mud[(role, d, 1)] - mud[(role, d, 0)]) for d in depths}
        res["depth_cos"][role] = {"depths": depths,
                                  "cos_with_pooled": {str(d): (Dd[d] * D).sum(-1).tolist() for d in depths},
                                  "norm": {str(d): (mud[(role, d, 1)] - mud[(role, d, 0)]).norm(dim=-1).tolist() for d in depths}}
    # accuracy of the mean-difference readoff on fresh circuits: sign((h - midpoint) . u) at the line's token,
    # by layer and by depth of the variable; also split by gate type
    cs = test_circuits(a.n, max_gates=a.max_gates)
    out = run(model, cs, cache=True)
    res["readoff_acc"] = {}
    for role in ("nl", "arg2"):
        u = dirs[role]
        mid = ((mu[(role, 0)] + mu[(role, 1)]) / 2 * u).sum(-1)
        tab = {}
        for ci, c in enumerate(cs):
            v, dep, eag = c.evaluate(), c.depths(), c.eager_depths()
            for i in range(len(c)):
                if (i, role) not in out["pos"][ci]:
                    continue
                h = out["resid"][ci][:, out["pos"][ci][(i, role)]]
                ok = ((h * u).sum(-1) > mid) == bool(v[i])
                for key in (("depth", dep[i]), ("kind", c.kinds[i]), ("eager", dep[i], eag[i])):
                    t = tab.setdefault(key, [torch.zeros(L + 1), 0]); t[0] += ok.float(); t[1] += 1
        res["readoff_acc"][role] = {jkey(k): [(v[0] / v[1]).tolist(), v[1]] for k, v in tab.items()}
    # input value token vs gate line end
    res["val_vs_nl"] = (dirs["val"] * dirs["nl"]).sum(-1).tolist()
    res["arg2_vs_nl"] = (dirs["arg2"] * dirs["nl"]).sum(-1).tolist()
    return res


def readoff(model, a):
    """Linear readoffs of all variables after a 1-D intervention on one variable.

    The readoff of line j at layer l is the sign of (h - midpoint) . u at line j's newline token, with u and the
    midpoint from class means at that layer.  We intervene on line i at layer li (mean-shift along u) and read
    every later line at layer lr."""
    mu, mud, dirs = directions(model, a)
    cs = test_circuits(a.n, max_gates=a.max_gates)
    rng = random.Random(a.seed)
    L = model.cfg["n_layers"]
    cases = make_cases(rng, cs, per_circuit=2, which="gate")
    base_out = run(model, cs, cache=True)
    u = dirs["nl"]
    mid = ((mu[("nl", 0)] + mu[("nl", 1)]) / 2 * u).sum(-1)  # [L+1]
    res = {}
    for li in range(L):
        edits = []
        for ci, i, _ in cases:
            c = cs[ci]; v = c.evaluate()[i]; p = base_out["pos"][ci][(i, "nl")]
            hb = base_out["resid"][ci][li + 1, p]
            t = mu[("nl", 1 - v)][li + 1] @ u[li + 1]
            edits.append([(li, p, "add", (t - hb @ u[li + 1]) * u[li + 1])])
        out = run(model, [cs[ci] for ci, _, _ in cases], edits=edits, cache=True)
        tot = {}
        for n, (ci, i, _) in enumerate(cases):
            c = cs[ci]; base = c.evaluate(); cf = c.evaluate(do={i: 1 - base[i]})
            cat = categories(c, i, base, cf)
            for j, k in cat.items():
                p = base_out["pos"][ci][(j, "nl")]
                for lr in range(L):
                    rb = bool(base_out["resid"][ci][lr + 1, p] @ u[lr + 1] > mid[lr + 1])
                    rn = bool(out["resid"][n][lr + 1, p] @ u[lr + 1] > mid[lr + 1])
                    if lr == L - 1:
                        pass
                    t = tot.setdefault((k, lr), [0, 0, 0]); t[0] += rn == bool(cf[j]); t[1] += rb == bool(base[j]); t[2] += 1
        for (k, lr), t in tot.items():
            res[f"{li}|{k}|{lr}"] = [t[0] / t[2], t[1] / t[2], t[2]]
        print("intervene at layer", li, "flip-set readoff = counterfactual, by read layer:",
              " ".join(f"{res[f'{li}|flip|{lr}'][0]:.2f}" for lr in range(L)), flush=True)
    return res


def attention(model, a):
    """Mean attention from each token role of a gate line to each token role of the lines that define its operands."""
    cs = test_circuits(min(a.n, 300), max_gates=a.max_gates)
    out = run(model, cs, want=("pattern",), batch_size=64)
    L, H = model.cfg["n_layers"], model.cfg["n_heads"]
    q_roles = ["gate", "arg1", "arg2", "nl"]
    k_roles = ["name", "val", "gate", "arg1", "arg2", "nl"]
    acc = {}
    for ci, c in enumerate(cs):
        P, pos = out["pattern"][ci], out["pos"][ci]
        for i in range(len(c)):
            if c.kinds[i] == "IN":
                continue
            for which, j in zip(("op1", "op2"), c.args[i]):
                for qr in q_roles:
                    q = pos[(i, qr)]
                    for kr in k_roles:
                        if (j, kr) in pos:
                            key = (qr, which, kr)
                            s = acc.setdefault(key, [torch.zeros(L, H), 0])
                            s[0] += P[:, :, q, pos[(j, kr)]]; s[1] += 1
    return {jkey(k): (v[0] / v[1]).tolist() for k, v in acc.items()}


def edge(model, a):
    """Edge-level interventions at the operand tokens of the consuming gate line."""
    cs_dir = test_circuits(a.n_dir, seed=777, max_gates=a.max_gates)
    rm = ref_means(model, cs_dir)
    dirs = {role: unit(rm[(role, 1)] - rm[(role, 0)]) for role in ("arg1", "arg2")}
    cs = test_circuits(a.n, max_gates=a.max_gates)
    rng = random.Random(a.seed)
    cases = make_edge_cases(rng, cs)
    base_out = run(model, cs, cache=True)
    src_out = run(model, [cs[ci].with_inputs(x2) for ci, _, _, x2 in cases], cache=True)
    L = model.cfg["n_layers"]
    res = {"none": {jkey(k): v for k, v in score_edge(cs, cases, base_out["ld"], [base_out["ld"][ci] for ci, *_ in cases]).items()}}
    for mode in ("full", "dir", "mean"):
        for layer in range(-1, L):
            new_ld = intervene_edge(model, cs, cases, layer, mode, base_out, src_out, dirs=dirs, means=rm)
            res[f"{mode}|{layer}"] = {jkey(k): v for k, v in score_edge(cs, cases, base_out["ld"], new_ld).items()}
        for cat in ("self_flip", "flip", "edge_vs_node", "unrelated"):
            print("edge", mode, cat, " ".join(f"{res[f'{mode}|{l}'].get(cat, (float('nan'), 0))[0]:.2f}" for l in range(-1, L)), flush=True)
    return res


def das(model, a):
    """Learned 1-D interchange direction per layer at the gate line's newline, compared with the mean-difference
    direction: cosine, and held-out interchange accuracy of each."""
    mu, mud, dirs = directions(model, a)
    cs = test_circuits(a.n, max_gates=a.max_gates)
    rng = random.Random(a.seed)
    cases = make_cases(rng, cs, per_circuit=2, which="gate")
    half = len(cases) // 2
    base_out = run(model, cs, cache=True)
    src_out = run(model, [cs[ci].with_inputs(x2) for ci, _, x2 in cases], cache=True)
    L = model.cfg["n_layers"]
    res = {}
    for layer in range(L):
        tr = cases[:half]; te = cases[half:]
        src_tr = {"resid": src_out["resid"][:half]}; src_te = {"resid": src_out["resid"][half:]}
        u, loss = das_direction(model, cs, tr, layer, "nl", base_out, src_tr, steps=a.das_steps)
        out = {}
        for name, direction in (("das", u), ("meandiff", dirs["nl"][layer + 1])):
            D = {"nl": torch.stack([direction] * (L + 1))}
            new_ld = intervene(model, cs, te, layer, ("nl",), "dir", base_out, src_te, dirs=D)
            out[name] = {jkey(k): v for k, v in score(cs, te, base_out["ld"], new_ld).items() if not isinstance(k, tuple)}
        out["cos"] = float(u @ dirs["nl"][layer + 1]); out["loss"] = loss
        res[str(layer)] = out
        print("das layer", layer, "cos with mean-diff", round(out["cos"], 3), "flip das/meandiff",
              round(out["das"].get("flip", (float("nan"),))[0], 3), round(out["meandiff"].get("flip", (float("nan"),))[0], 3), flush=True)
    return res


def trace(model, a):
    """Causal tracing.  Flip one input so that the last variable flips; patch the flipped run's residual into
    the base run at one (line, token role, layer) at a time; effect = (ld_patched - ld_base) / (ld_src - ld_base)
    on the final answer.  Lines are labelled by how they relate to the flipped input:
      flipped / other_in / path<d> (gate at depth d whose value changes) / pathsame<d> / off<d> / out<d>."""
    rng = random.Random(a.seed)
    L = model.cfg["n_layers"]
    acc = {}
    n_pairs = 0
    cs_all = test_circuits(4 * a.n, max_gates=a.max_gates)
    for c in cs_all:
        if n_pairs >= a.n:
            break
        base = c.evaluate()
        ins = [i for i in range(len(c)) if c.kinds[i] == "IN" and c.flip_input(i).evaluate()[-1] != base[-1]]
        if not ins or c.kinds[-1] == "IN":
            continue
        fl = rng.choice(ins)
        src = c.flip_input(fl)
        sv, deps, last = src.evaluate(), c.depths(), len(c) - 1
        ob = run(model, [c], cache=True); osrc = run(model, [src], cache=True)
        lb, ls = ob["ld"][0][last], osrc["ld"][0][last]
        if (lb > 0) != bool(base[-1]) or (ls > 0) != bool(sv[-1]):
            continue
        n_pairs += 1
        anc = c.ancestors(last) | {last}
        sites, labels = [], []
        for i in range(len(c)):
            if i == fl: lab = "flipped"
            elif c.kinds[i] == "IN": lab = "other_in"
            elif i == last: lab = f"out{deps[i]}"
            elif fl in c.ancestors(i) and i in anc: lab = (f"path{deps[i]}" if base[i] != sv[i] else f"pathsame{deps[i]}")
            else: lab = f"off{deps[i]}"
            for role in (IN_ROLES if c.kinds[i] == "IN" else GATE_ROLES):
                for layer in range(-1, L):
                    p = ob["pos"][0][(i, role)]
                    sites.append([(layer, p, "set", osrc["resid"][0][layer + 1, p])]); labels.append((lab, role, layer, deps[-1]))
        out = run(model, [c] * len(sites), edits=sites, batch_size=256)
        for (lab, role, layer, dout), ld in zip(labels, out["ld"]):
            eff = (ld[last] - lb) / (ls - lb)
            for key in ((lab, role, layer), (f"D{dout}", lab, role, layer)):
                t = acc.setdefault(key, [0.0, 0]); t[0] += eff; t[1] += 1
    print("pairs", n_pairs)
    return {jkey(k): [v[0] / v[1], v[1]] for k, v in acc.items()}


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd"); ap.add_argument("--ckpt", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--n", type=int, default=400); ap.add_argument("--n_dir", type=int, default=600)
    ap.add_argument("--max_gates", type=int, default=12); ap.add_argument("--seed", type=int, default=5)
    ap.add_argument("--threads", type=int, default=2); ap.add_argument("--das_steps", type=int, default=200)
    a = ap.parse_args()
    model = load_tiny(a.ckpt, a.threads)
    t = time.time()
    res = {"dev": dev, "behavior": behavior, "sweep": sweep, "geometry": geometry, "readoff": readoff, "attention": attention, "edge": edge, "das": das, "trace": trace}[a.cmd](model, a)
    json.dump(res, open(a.out, "w"))
    print("done", a.cmd, f"{time.time() - t:.0f}s")
