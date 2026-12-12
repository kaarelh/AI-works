"""Causal tracing in a pretrained LM: where does the information about one input's value travel?

For a circuit and an input whose flip changes the answer, run the prompt with the input flipped (source)
and patch the source's residual stream into the base run at one (token group, layer) at a time.  The
effect is (ld_patched - ld_base) / (ld_source - ld_base): 0 means the patch did nothing, 1 means the
answer moved all the way to the source's.  Token groups are parts of lines; lines are labelled by their
place in the circuit relative to the flipped input:
    flipped   the flipped input's line          other_in  other input lines
    path<d>   a gate at depth d computed from the flipped input (its value changes in the source run)
    pathsame<d>  a gate computed from the flipped input whose value does not change
    off<d>    a gate not computed from the flipped input
    out       the last gate (the answer)        ans  the "answer: " tokens
"""
import argparse, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix
from lm import LM
from lm_tools import default_shots, run_circuits

GROUPS_IN = {"name": ["name", "colon"], "val": ["val"], "nl": ["nl"]}
GROUPS_GATE = {"name": ["name", "colon"], "gate": ["gate"], "arg1": ["arg1"], "arg2": ["arg2"], "nl": ["nl"]}


def line_label(c, i, flipped, base_vals, src_vals):
    if i == flipped:
        return "flipped"
    if c.kinds[i] == "IN":
        return "other_in"
    if i == len(c) - 1:
        return "out"
    d = c.depths()[i]
    if flipped in c.ancestors(i):
        return f"path{d}" if base_vals[i] != src_vals[i] else f"pathsame{d}"
    return f"off{d}"


def token_groups(c, pos, flipped, base_vals, src_vals):
    """[(label, [token indices])]"""
    out = []
    for i in range(len(c)):
        lab = line_label(c, i, flipped, base_vals, src_vals)
        for g, roles in (GROUPS_IN if c.kinds[i] == "IN" else GROUPS_GATE).items():
            toks = [t for r in roles for t in pos[(i, r)]]
            out.append((f"{lab}|{g}", toks))
    ans = pos[("ans", "ans")]
    out.append(("ans|ans", ans))
    for n, t in enumerate(ans):  # each token of the answer line separately, counted from the last one
        out.append((f"ans|tok-{len(ans) - 1 - n}", [t]))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--pairs", type=int, default=24)
    ap.add_argument("--n_in", type=int, default=3); ap.add_argument("--n_gates", type=int, default=2)
    ap.add_argument("--depth", type=int, default=2); ap.add_argument("--naming", default="seq")
    ap.add_argument("--layer_step", type=int, default=2); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--seed", type=int, default=1); ap.add_argument("--out", required=True)
    ap.add_argument("--all_used", type=int, default=1); ap.add_argument("--require_correct", type=int, default=1)
    ap.add_argument("--prefer_path", type=int, default=0)
    ap.add_argument("--gates", default="AND,OR,XOR"); ap.add_argument("--fmt", default="spec")
    ap.add_argument("--threads", type=int, default=None)
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    lm.set_format(a.fmt)
    lm.set_prefix(make_prefix(default_shots(a.shots, naming=a.naming), fmt=a.fmt))
    rng = random.Random(a.seed)
    layers = list(range(0, lm.n_layers, a.layer_step))
    all_layers = list(range(lm.n_layers))
    # candidate pairs
    cand = []
    while len(cand) < 6 * a.pairs:
        c = sample_circuit(rng, a.n_in, a.n_gates, out_depth=a.depth, all_used=bool(a.all_used), naming=a.naming,
                           name_pool=range(1, 10), recency=0.3, gates=tuple(a.gates.split(",")))
        ins = [i for i in range(len(c)) if c.kinds[i] == "IN" and c.flip_input(i).evaluate()[-1] != c.evaluate()[-1]]
        if a.prefer_path:  # prefer an input that reaches the answer only through another gate
            deep = [i for i in ins if i not in c.args[-1]]
            ins = deep if a.prefer_path == 2 else (deep or ins)
        if ins:
            cand.append((c, rng.choice(ins)))
    base = [c for c, _ in cand]; src = [c.flip_input(i) for c, i in cand]
    ob, os_ = run_circuits(lm, base), run_circuits(lm, src)
    ok = [(ob["ld"][n] > 0) == bool(base[n].evaluate()[-1]) and (os_["ld"][n] > 0) == bool(src[n].evaluate()[-1])
          for n in range(len(cand))]
    print(f"model right on both members of {sum(ok)}/{len(cand)} pairs", flush=True)
    use = [n for n in range(len(cand)) if ok[n] or not a.require_correct][:a.pairs]
    records = []
    t0 = time.time()
    for n in use:
        c, fl = cand[n]
        sv, bv = src[n].evaluate(), c.evaluate()
        # full caches for this pair
        sb = lm.run([run_block(src[n], a.fmt)], cache=all_layers)
        groups = token_groups(c, ob["pos"][n], fl, bv, sv)
        texts, edits, tags = [], [], []
        for l in layers:
            li = all_layers.index(l)
            for lab, toks in groups:
                texts.append(run_block(c, a.fmt))
                edits.append([(l, t, "set", sb["resid"][0][li, t]) for t in toks])
                tags.append((l, lab))
        out = lm.run(texts, edits=edits, batch_size=32)
        lb, ls = ob["ld"][n], os_["ld"][n]
        eff = {}
        for (l, lab), ld in zip(tags, out["ld"]):
            eff.setdefault(lab, {})[l] = (ld - lb) / (ls - lb)
        records.append(dict(circuit=c.text(), flipped=fl, ld_base=lb, ld_src=ls, eff=eff, depth_flipped_path=None))
        print(f"pair {len(records)}/{len(use)} ({time.time() - t0:.0f}s)", flush=True)
        json.dump(dict(args=vars(a), layers=layers, records=records, n_ok=sum(ok), n_cand=len(cand)), open(a.out, "w"))


def run_block(c, fmt="spec"):
    from prompts import circuit_block
    return circuit_block(c, fmt=fmt)[0]


if __name__ == "__main__":
    main()
