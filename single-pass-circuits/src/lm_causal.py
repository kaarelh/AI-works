"""Do-interventions on one variable of a circuit inside a pretrained LM.

A case is (circuit, gate line i, source inputs): the same circuit run on other input values under which
line i's variable takes the other value.  We overwrite activations on line i in the base run and compare
the model's answer (for the last variable) with the circuit's counterfactual c.evaluate(do={i: flipped}).

Modes (see causal_tiny.intervene): full, dir, mean, add, rand.  Directions and class means come from a
separate set of prompts: mean residual at a token role over gate lines whose variable is 1, minus the same
for 0.
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix
from lm import LM
from lm_tools import default_shots, run_circuits, truncate


def unit(v):
    return v / v.norm(dim=-1, keepdim=True).clamp_min(1e-9)


def sample_family(rng, n, a):
    return [sample_circuit(rng, a.n_in, a.n_gates, out_depth=a.depth, all_used=bool(a.all_used), naming=a.naming,
                           name_pool=range(1, 10), recency=0.3, gates=tuple(a.gates.split(","))) for _ in range(n)]


def class_means(lm, circuits, layers, roles=("nl", "arg2")):
    out = run_circuits(lm, circuits, cache=layers, roles=list(roles) + ["val"])
    acc = {}
    for ci, c in enumerate(circuits):
        vals, deps = c.evaluate(), c.depths()
        for (i, role), h in out["resid"][ci].items():
            if i == "ans":
                continue
            kind = "in" if c.kinds[i] == "IN" else "gate"
            acc.setdefault((kind, role, vals[i]), []).append(h)
            acc.setdefault((kind, role, deps[i], vals[i]), []).append(h)
    return {k: torch.stack(v).mean(0) for k, v in acc.items() if len(v) >= 8}, out


def make_cases(rng, circuits, target="first_gate"):
    cases = []
    for ci, c in enumerate(circuits):
        vals = c.evaluate()
        gates = [i for i in range(len(c) - 1) if c.kinds[i] != "IN" and c.children(i)]
        if not gates:
            continue
        i = gates[0] if target == "first_gate" else rng.choice(gates)
        for _ in range(60):
            x2 = [rng.randint(0, 1) if k == "IN" else None for k in c.kinds]
            if c.evaluate(in_vals=x2)[i] != vals[i]:
                cases.append((ci, i, x2))
                break
    return cases


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=120)
    ap.add_argument("--n_dir", type=int, default=200)
    ap.add_argument("--n_in", type=int, default=3); ap.add_argument("--n_gates", type=int, default=2)
    ap.add_argument("--depth", type=int, default=2); ap.add_argument("--naming", default="seq")
    ap.add_argument("--layer_step", type=int, default=2); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--seed", type=int, default=3); ap.add_argument("--out", required=True)
    ap.add_argument("--all_used", type=int, default=1); ap.add_argument("--gates", default="AND,OR,XOR"); ap.add_argument("--fmt", default="spec")
    ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--target", default="first_gate")
    ap.add_argument("--modes", default="nl:full,arg2:full,line:full,nl:dir,nl:mean,nl:rand,arg2:dir,arg2:mean")
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    lm.set_format(a.fmt)
    lm.set_prefix(make_prefix(default_shots(a.shots, naming=a.naming), fmt=a.fmt))
    rng = random.Random(a.seed)
    layers = list(range(0, lm.n_layers, a.layer_step))
    li = {l: n for n, l in enumerate(layers)}

    # directions from a separate sample
    dir_cs = sample_family(random.Random(a.seed + 1000), a.n_dir, a)
    mu, _ = class_means(lm, dir_cs, layers)
    dirs = {role: unit(mu[("gate", role, 1)] - mu[("gate", role, 0)]) for role in ("nl", "arg2")}

    cs = sample_family(rng, a.n, a)
    cases = make_cases(rng, cs, a.target)
    roles_all = ["name", "colon", "gate", "arg1", "arg2", "nl", "val"]
    base = run_circuits(lm, cs, cache=layers, roles=roles_all)
    src = run_circuits(lm, [cs[ci].with_inputs(x2) for ci, _, x2 in cases], cache=layers, roles=roles_all)
    y = [c.evaluate()[-1] for c in cs]
    base_ok = [(base["ld"][ci] > 0) == bool(y[ci]) for ci in range(len(cs))]
    print(f"base accuracy {np.mean(base_ok):.3f} on {len(cs)} circuits; {len(cases)} cases", flush=True)

    meta = []
    for n, (ci, i, x2) in enumerate(cases):
        c = cs[ci]; bv = c.evaluate(); cf = c.evaluate(do={i: 1 - bv[i]}); sv = c.evaluate(in_vals=x2)
        meta.append(dict(ci=ci, line=i, base_out=bv[-1], cf_out=cf[-1], src_out=sv[-1], base_ld=base["ld"][ci],
                         src_ld=src["ld"][n], base_ok=bool(base_ok[ci]), kind_i=c.kinds[i], kind_out=c.kinds[-1],
                         src_ok=bool((src["ld"][n] > 0) == bool(sv[-1]))))
    res = dict(args=vars(a), layers=layers, meta=meta, runs={})
    g = torch.Generator().manual_seed(0)
    for spec in a.modes.split(","):
        site, mode = spec.split(":")
        roles = {"nl": ["nl"], "arg2": ["arg2"], "line": ["name", "colon", "gate", "arg1", "arg2", "nl"]}[site]
        t0 = time.time()
        lds = {}
        for l in layers:
            edits = []
            for n, (ci, i, x2) in enumerate(cases):
                c = cs[ci]; v = c.evaluate()[i]
                e = []
                for role in roles:
                    toks = base["pos"][ci][(i, role)]
                    if mode == "full" and site == "line":
                        pass
                    p = toks[-1]
                    hb, hs = base["resid"][ci][(i, role)][li[l]], src["resid"][n][(i, role)][li[l]]
                    if mode == "full":
                        e.append((l, p, "set", hs))
                    elif mode in ("dir", "rand"):
                        u = dirs[role][li[l]]
                        delta = (hs - hb) @ u
                        if mode == "rand":
                            r = unit(torch.randn(u.shape, generator=g))
                            e.append((l, p, "add", delta * r))
                        else:
                            e.append((l, p, "add", delta * u))
                    elif mode == "mean":
                        u = dirs[role][li[l]]
                        t = mu[("gate", role, 1 - v)][li[l]] @ u
                        e.append((l, p, "add", (t - hb @ u) * u))
                edits.append(e)
            out = run_circuits(lm, [cs[ci] for ci, _, _ in cases], edits=edits, batch_size=32)
            lds[l] = out["ld"]
        res["runs"][spec] = {str(l): v for l, v in lds.items()}
        # summary: among cases where the base run is right and the do-output differs from the base output
        def iia(l, want_flip):
            sel = [n for n, m in enumerate(meta) if m["base_ok"] and (m["cf_out"] != m["base_out"]) == want_flip]
            return np.mean([(lds[l][n] > 0) == bool(meta[n]["cf_out"]) for n in sel]) if sel else float("nan")
        print(spec, f"({time.time() - t0:.0f}s) flip:", " ".join(f"{iia(l, True):.2f}" for l in layers), flush=True)
        print(spec, "       same:", " ".join(f"{iia(l, False):.2f}" for l in layers), flush=True)
        json.dump(res, open(a.out, "w"))


if __name__ == "__main__":
    main()
