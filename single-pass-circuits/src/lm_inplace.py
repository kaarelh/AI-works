"""Is the value that can be read off at a gate's own line a variable the pretrained LM uses?

Depth-2 circuits out = G2(mid, c), mid = G1(a, b).  The route split (lm_paths.py) shows that part of an input
flip's effect on the answer runs through the gate lines.  Here the gate line is not replaced wholesale.
Instead, at the two tokens where a gate's value can be read off on its own line (the last token of its second
operand, and its newline), one coordinate per layer is changed: the coordinate along the difference of class
means of the gate's value.

For a pair (base prompt, prompt with one input flipped, so that the gate's value and the answer change):
    full_line   all tokens of the gate's line, all layers, from the flipped run       (the route's full size)
    full_sites  the two readoff tokens, all layers, from the flipped run
    dir_sites   at the two tokens, layers >= L0: only the coordinate along the readoff direction is set to the
                flipped run's coordinate
    perp_sites  the complement: everything from the flipped run except that coordinate
    mean_sites  the same coordinate is set to the mean coordinate of the other value (no flipped run needed)
    rand_sites  control: a random direction, moved by the same amount as in dir_sites
Effects are (ld - ld_base) / (ld_flipped - ld_base).  'same' cases flip the gate's value without changing the
answer (the other operand of the last gate absorbs it); there the raw change of the logit difference is reported.

The same interventions are run on an input variable as a positive control (target 'in'): the site is the
input's value token, the direction is the difference of class means over all input lines, and the layers are
all layers.  There full_sites reproduces the flipped run exactly, because the value token is the only token
that differs between the two prompts.
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from prompts import make_prefix, circuit_block
from lm import LM
from lm_tools import default_shots, run_circuits
from lm_ans import annotate
from lm_paths import sample_distinct, line_tokens


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=160)
    ap.add_argument("--pairs", type=int, default=80); ap.add_argument("--gates", default="AND,OR")
    ap.add_argument("--naming", default="seq"); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--seed", type=int, default=41); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--from_layer", type=int, default=8); ap.add_argument("--out", required=True)
    ap.add_argument("--pairs_in", type=int, default=30)
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    lm.set_prefix(make_prefix(default_shots(a.shots, naming=a.naming)))
    rng = random.Random(a.seed)
    cs = sample_distinct(rng, a.n, tuple(a.gates.split(",")), a.naming)
    n = len(cs)
    anns = [annotate(c) for c in cs]
    texts = [circuit_block(c)[0] for c in cs]
    index = {c.text(): i for i, c in enumerate(cs)}
    L = lm.n_layers
    layers = list(range(L))
    t0 = time.time()
    base = run_circuits(lm, cs)
    ld = np.array(base["ld"])
    right = np.array([(ld[i] > 0) == bool(anns[i]["val"]["out"]) for i in range(n)])
    # the two readoff tokens of each gate line, for every prompt
    SITES = [("mid", "arg2"), ("mid", "nl"), ("out", "arg2"), ("out", "nl")]
    keep = [[base["pos"][i][(anns[i]["line"][g], r)][-1] for g, r in SITES] for i in range(n)]
    cache = lm.run(texts, cache=layers, keep=keep)
    X = torch.stack(cache["resid"]).float()  # [n, L, 4, d]
    print(f"{n} distinct prompts, accuracy {right.mean():.3f}; cached in {time.time() - t0:.0f}s", flush=True)
    yv = {"mid": torch.tensor([x["val"]["mid"] for x in anns]), "out": torch.tensor([x["val"]["out"] for x in anns])}
    # value tokens of the three input lines (roles a, b, c)
    ROLES = ("a", "b", "c")
    keep_in = [[base["pos"][i][(anns[i]["line"][r], "val")][-1] for r in ROLES] for i in range(n)]
    XI = torch.stack(lm.run(texts, cache=layers, keep=keep_in)["resid"]).float()  # [n, L, 3, d]
    yin = torch.tensor([[x["val"][r] for r in ROLES] for x in anns])  # [n, 3]

    def class_stats(gate, leave):
        """Unit direction u [L, K, d] and class means of the coordinate m[v] [L, K] for the K sites of `gate`,
        from all prompts except those in `leave`.  K = 2 for a gate (second operand, newline), 1 for an input
        (its value token; the classes pool the three input lines)."""
        m = torch.ones(n, dtype=torch.bool); m[list(leave)] = False
        if gate == "in":
            xs = XI[m].permute(0, 2, 1, 3).reshape(-1, L, 1, XI.shape[-1]); ys = yin[m].reshape(-1)
            mu1 = xs[ys == 1].mean(0); mu0 = xs[ys == 0].mean(0)
        else:
            k0 = 0 if gate == "mid" else 2
            y = yv[gate]
            mu1 = X[m & (y == 1)][:, :, k0:k0 + 2].mean(0); mu0 = X[m & (y == 0)][:, :, k0:k0 + 2].mean(0)
        u = mu1 - mu0
        u = u / u.norm(dim=-1, keepdim=True).clamp_min(1e-9)
        return u, {1: (mu1 * u).sum(-1), 0: (mu0 * u).sum(-1)}

    # pairs: flip an input so that the target gate's value changes
    cand = []
    for i, c in enumerate(cs):
        for role in ("a", "b", "c"):
            src = c.flip_input(anns[i]["line"][role])
            if src.text() not in index:
                continue
            j = index[src.text()]
            gate = "mid" if role in ("a", "b") else "out"
            case = "flip" if anns[j]["val"]["out"] != anns[i]["val"]["out"] else "same"
            if not (right[i] and right[j]):
                continue
            cand.append((i, j, role, "in", case))
            if anns[j]["val"][gate] != anns[i]["val"][gate]:
                cand.append((i, j, role, gate, case))
    rng.shuffle(cand)
    chosen = []
    CASES = (("mid", "flip"), ("out", "flip"), ("mid", "same"), ("in", "flip"), ("in", "same"))
    for key in CASES:
        chosen += [x for x in cand if (x[3], x[4]) == key][:a.pairs // 3 if key[0] != "in" else a.pairs_in]
    print(f"{len(cand)} candidate pairs; using {len(chosen)}", flush=True)
    g = torch.Generator().manual_seed(a.seed)
    recs = []
    for (i, j, role, gate, case) in chosen:
        c, an, pos = cs[i], anns[i], base["pos"][i]
        rb = lm.run([texts[i]], cache=layers); rs = lm.run([texts[j]], cache=layers)
        line = an["line"][gate] if gate != "in" else an["line"][role]
        toks_line = line_tokens(pos, None, c, line)
        sites = [pos[(line, "arg2")][-1], pos[(line, "nl")][-1]] if gate != "in" else [pos[(line, "val")][-1]]
        u, cm = class_stats(gate, {i, j})
        v = an["val"][gate] if gate != "in" else an["val"][role]
        l0 = a.from_layer if gate != "in" else 0
        runs = {"full_line": [(l, t, "set", rs["resid"][0][l, t]) for l in layers for t in toks_line],
                "full_sites": [(l, t, "set", rs["resid"][0][l, t]) for l in layers for t in sites]}
        e_dir, e_perp, e_mean, e_rand = [], [], [], []
        for l in layers:
            if l < l0:
                continue
            for k, t in enumerate(sites):
                hb, hs = rb["resid"][0][l, t].float(), rs["resid"][0][l, t].float()
                uu = u[l, k]
                e_dir.append((l, t, "proj", (uu[None], (hs @ uu)[None])))
                e_perp.append((l, t, "set", (hs - ((hs - hb) @ uu) * uu).to(rs["resid"][0].dtype)))
                e_mean.append((l, t, "proj", (uu[None], cm[1 - v][l, k][None])))
                r = torch.randn(uu.shape, generator=g); r = r / r.norm()
                e_rand.append((l, t, "proj", (r[None], (hb @ r + (hs - hb) @ uu)[None])))
        runs.update(dir_sites=e_dir, perp_sites=e_perp, mean_sites=e_mean, rand_sites=e_rand)
        o = lm.run([texts[i]] * len(runs), edits=list(runs.values()), batch_size=8)
        lb, ls = rb["ld"][0], rs["ld"][0]
        rec = dict(i=i, j=j, role=role, gate=gate, case=case, form=an["form"], ld_base=lb, ld_src=ls,
                   val_base=an["val"], val_src=anns[j]["val"],  # values of a, b, c, mid, out in the two prompts
                   dld={k: o["ld"][m] - lb for m, k in enumerate(runs)})
        if case == "flip":
            rec["eff"] = {k: v_ / ((ls - lb) or 1e-9) for k, v_ in rec["dld"].items()}
        recs.append(rec)
        if len(recs) % 10 == 0:
            print(f"{len(recs)} pairs ({time.time() - t0:.0f}s)", flush=True)
    res = dict(args=vars(a), n=n, accuracy=float(right.mean()), records=recs)
    for gate, case in CASES:
        sel = [r for r in recs if r["gate"] == gate and r["case"] == case]
        if not sel:
            continue
        key = "eff" if case == "flip" else "dld"
        if case == "flip":  # a share needs a denominator well above the bf16 resolution of the logit difference
            sel = [r for r in sel if abs(r["ld_src"] - r["ld_base"]) >= 0.5]
            if not sel:
                continue
        summ = {k: [float(np.mean([r[key][k] for r in sel])), float(np.std([r[key][k] for r in sel]) / np.sqrt(len(sel)))]
                for k in sel[0][key]}
        res[f"summary|{gate}|{case}"] = dict(n=len(sel), **summ)
        if case == "flip":  # ratio of sums: total shift produced / total shift between the two prompts
            den = sum(r["ld_src"] - r["ld_base"] for r in sel if (r["ld_src"] > r["ld_base"])) - \
                sum(r["ld_src"] - r["ld_base"] for r in sel if (r["ld_src"] <= r["ld_base"]))
            res[f"pooled|{gate}|{case}"] = {k: float(sum(r["dld"][k] * np.sign(r["ld_src"] - r["ld_base"]) for r in sel) / den)
                                           for k in sel[0]["dld"]}
        print(gate, case, len(sel), "share of the answer shift" if case == "flip" else "raw change of the logit difference",
              {k: f"{v[0]:+.2f}±{v[1]:.2f}" for k, v in summ.items()}, flush=True)
    json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
