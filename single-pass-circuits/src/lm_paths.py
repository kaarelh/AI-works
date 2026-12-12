"""Two tests of whether a pretrained LM uses values computed at the gate lines.  Depth-2 circuits
out = G2(mid, c), mid = G1(a, b), three inputs.

paths      Flip one input whose flip changes the answer, and split the effect on the answer by route.
             direct     the flipped value may travel any route that avoids the gate lines: run the flipped
                        prompt with all tokens of both gate lines frozen, at every layer, to the base run
             via_gates  only routes through the gate lines: run the base prompt with all tokens of both
                        gate lines set, at every layer, to the flipped run
             via_mid, via_out   the same for one gate line
           Effects are (ld - ld_base) / (ld_flipped - ld_base).  Cases are split by whether the flipped
           input is an operand of the middle gate ('inner') or of the last gate ('outer').
backpatch  Copy the residual stream of the middle gate's line from a late layer (where its value can be read
           off) into the same tokens at an earlier layer of the same prompt, and see whether the answer
           gets better.  This asks whether the value computed at the gate line arrives too late to be used.
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix, circuit_block
from lm import LM
from lm_tools import default_shots, run_circuits
from lm_ans import annotate


def line_tokens(pos, offsets_len, c, line):
    """All tokens of a line, including separators: from its first token up to the next line's first token."""
    start = pos[(line, "name")][0]
    nxt = pos[(line + 1, "name")][0] if line + 1 < len(c) else pos[("ans", "ans")][0]
    return list(range(start, nxt))


def sample_distinct(rng, n, gates, naming):
    cs, seen, tries = [], set(), 0
    while len(cs) < n and tries < 60 * n:
        tries += 1
        c = sample_circuit(rng, 3, 2, out_depth=2, all_used=True, naming=naming, name_pool=range(1, 10), recency=0.3,
                           gates=gates)
        if c.text() not in seen:
            seen.add(c.text()); cs.append(c)
    return cs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=240)
    ap.add_argument("--pairs", type=int, default=60); ap.add_argument("--gates", default="AND,OR,XOR")
    ap.add_argument("--naming", default="random"); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--seed", type=int, default=31); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--do", default="paths,backpatch"); ap.add_argument("--out", required=True)
    ap.add_argument("--require_correct", type=int, default=1); ap.add_argument("--fine", type=int, default=0)
    ap.add_argument("--windows", default="12,18,21,24,27,30")
    ap.add_argument("--src_layers", default="18,22,26,30"); ap.add_argument("--dst_layers", default="2,6,10,14")
    a = ap.parse_args()
    a.windows = [int(x) for x in a.windows.split(",")]
    lm = LM(a.model, threads=a.threads)
    lm.set_prefix(make_prefix(default_shots(a.shots, naming=a.naming)))
    rng = random.Random(a.seed)
    gates = tuple(a.gates.split(","))
    cs = sample_distinct(rng, a.n, gates, a.naming)
    a.n = len(cs)
    anns = [annotate(c) for c in cs]
    texts = [circuit_block(c)[0] for c in cs]
    all_layers = list(range(lm.n_layers))
    t0 = time.time()
    base = run_circuits(lm, cs)
    ld = np.array(base["ld"])
    right = np.array([(ld[i] > 0) == bool(anns[i]["val"]["out"]) for i in range(a.n)])
    forms = sorted({x["form"] for x in anns})
    res = dict(args=vars(a), accuracy=float(right.mean()),
               acc_by_form={f: [float(right[[i for i in range(a.n) if anns[i]["form"] == f]].mean()),
                                sum(x["form"] == f for x in anns)] for f in forms})
    print(f"accuracy {right.mean():.3f}; by form {res['acc_by_form']}", flush=True)

    if "paths" in a.do:
        recs = []
        cand = []
        for i, c in enumerate(cs):
            for role in ("a", "b", "c"):
                if anns[i]["flips"][role]:
                    cand.append((i, role))
        rng.shuffle(cand)
        # the model must be right on the base prompt and on the flipped prompt
        flipped = [cs[i].flip_input(anns[i]["line"][role]) for i, role in cand]
        fl = run_circuits(lm, flipped)
        ok = [n for n, (i, role) in enumerate(cand)
              if not a.require_correct or (right[i] and (fl["ld"][n] > 0) == bool(flipped[n].evaluate()[-1]))]
        print(f"model right on both members of {len(ok)}/{len(cand)} pairs", flush=True)
        # balance inner and outer cases
        inner = [n for n in ok if cand[n][1] in ("a", "b")][:a.pairs // 2]
        outer = [n for n in ok if cand[n][1] == "c"][:a.pairs // 2]
        for n in inner + outer:
            i, role = cand[n]
            c, an = cs[i], anns[i]
            pos = base["pos"][i]
            tb = texts[i]; ts = circuit_block(flipped[n])[0]
            rb = lm.run([tb], cache=all_layers); rs = lm.run([ts], cache=all_layers)
            T = len(rb["ids"][0])
            assert len(rs["ids"][0]) == T
            mid_t = line_tokens(pos, T, c, an["line"]["mid"]); out_t = line_tokens(pos, T, c, an["line"]["out"])

            def freeze(toks, src):
                return [(l, t, "set", src["resid"][0][l, t]) for l in all_layers for t in toks]

            runs = dict(direct=(ts, freeze(mid_t + out_t, rb)), via_gates=(tb, freeze(mid_t + out_t, rs)),
                        via_mid=(tb, freeze(mid_t, rs)), via_out=(tb, freeze(out_t, rs)))
            if a.fine:
                # where on the carrying gate line, and in which layers, does the gate-line route run?
                line = an["line"]["mid"] if role in ("a", "b") else an["line"]["out"]
                toks = mid_t if role in ("a", "b") else out_t
                parts = {"name": pos[(line, "name")] + pos[(line, "colon")], "gate": pos[(line, "gate")],
                         "arg1": pos[(line, "arg1")], "arg2": pos[(line, "arg2")], "nl": pos[(line, "nl")]}
                for part, pt in parts.items():
                    runs[f"line_tok:{part}"] = (tb, freeze(pt, rs))
                for L0 in a.windows:
                    runs[f"line_upto:{L0}"] = (tb, [(l, t, "set", rs["resid"][0][l, t]) for l in all_layers if l < L0 for t in toks])
                    runs[f"line_from:{L0}"] = (tb, [(l, t, "set", rs["resid"][0][l, t]) for l in all_layers if l >= L0 for t in toks])
            o = lm.run([v[0] for v in runs.values()], edits=[v[1] for v in runs.values()], batch_size=8)
            lb, ls = rb["ld"][0], rs["ld"][0]
            eff = {k: (o["ld"][j] - lb) / ((ls - lb) or 1e-9) for j, k in enumerate(runs)}
            recs.append(dict(circuit=c.text(), role=role, kind="inner" if role in ("a", "b") else "outer", form=an["form"],
                             mid_changes=bool(flipped[n].evaluate()[an["line"]["mid"]] != an["val"]["mid"]),
                             ld_base=lb, ld_src=ls, eff=eff))
            if len(recs) % 10 == 0:
                print(f"paths {len(recs)} pairs ({time.time() - t0:.0f}s)", flush=True)
        res["paths"] = recs
        for kind in ("inner", "outer"):
            sel = [r for r in recs if r["kind"] == kind]
            if sel:
                print(kind, len(sel), {k: round(float(np.mean([r["eff"][k] for r in sel])), 2) for k in sel[0]["eff"]},
                      flush=True)
        json.dump(res, open(a.out, "w"))

    if "backpatch" in a.do:
        srcs = [int(x) for x in a.src_layers.split(",")]; dsts = [int(x) for x in a.dst_layers.split(",")]
        need = sorted(set(srcs))
        mid_toks = [line_tokens(base["pos"][i], None, cs[i], anns[i]["line"]["mid"]) for i in range(a.n)]
        cache = lm.run(texts, cache=need, keep=mid_toks)
        bp = {}
        want = np.array([1.0 if anns[i]["val"]["out"] else -1.0 for i in range(a.n)])

        def summarise(lds):
            lds = np.array(lds)
            ok = (lds > 0) == (want > 0)
            return dict(acc=float(ok.mean()), signed_ld=float((lds * want).mean()),
                        by_form={f: float(ok[[i for i in range(a.n) if anns[i]["form"] == f]].mean()) for f in forms},
                        with_xor=float(ok[[i for i in range(a.n) if "XOR" in anns[i]["form"]]].mean())
                        if any("XOR" in x["form"] for x in anns) else None)

        bp["none"] = summarise(ld)
        for s in srcs:
            for d in dsts:
                if d >= s:
                    continue
                edits = [[(d, t, "set", cache["resid"][i][need.index(s), k]) for k, t in enumerate(mid_toks[i])]
                         for i in range(a.n)]
                o = lm.run(texts, edits=edits, batch_size=32)
                bp[f"{s}->{d}"] = summarise(o["ld"])
                print(f"backpatch {s}->{d}: acc {bp[f'{s}->{d}']['acc']:.3f} (none {bp['none']['acc']:.3f}); with XOR "
                      f"{bp[f'{s}->{d}']['with_xor']} (none {bp['none']['with_xor']})  ({time.time() - t0:.0f}s)", flush=True)
                res["backpatch"] = bp
                json.dump(res, open(a.out, "w"))
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
