"""Behaviour of a pretrained LM on the circuit task with a fixed prompt prefix.

Reports, per output depth: accuracy, AUROC of the logit difference, and paired accuracy on minimal pairs
(two prompts that differ in one input value and have different answers; a pair counts only if both are right).
A logit difference of exactly zero (16-bit logits sit on a grid) counts one half in the accuracy and in the
AUROC, and is not a right answer for a pair.
"""
import argparse, json, os, random, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit, balanced_set
from prompts import make_prefix
from lm import LM
from lm_tools import default_shots, run_circuits, auc, points

SHAPES = {1: (2, 1), 2: (3, 2), 3: (4, 3), 4: (4, 5)}


def flip_pair(rng, c):
    """An input whose flip changes the answer, or None."""
    base = c.evaluate()[-1]
    cand = [i for i in range(len(c)) if c.kinds[i] == "IN" and c.flip_input(i).evaluate()[-1] != base]
    return rng.choice(cand) if cand else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=100)
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--naming", default="seq")
    ap.add_argument("--seed", type=int, default=0); ap.add_argument("--out", default=None)
    ap.add_argument("--gates", default="AND,OR,XOR"); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--fmt", default="spec"); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--depths", default="1,2,3,4")
    ap.add_argument("--shots_naming", default="", help="naming of the solved examples (default: as --naming); "
                    "random_same: the default examples' circuits with shuffled names")
    a = ap.parse_args()
    lm = LM(a.model, threads=a.threads)
    lm.set_format(a.fmt)
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.shots_naming or a.naming), fmt=a.fmt))
    rng = random.Random(a.seed)
    gates = tuple(a.gates.split(","))
    res = {}
    for depth in [int(x) for x in a.depths.split(",")]:
        ni, ng = SHAPES[depth]
        make = lambda r: sample_circuit(r, ni, ng, out_depth=depth, all_used=True, naming=a.naming,
                                        name_pool=range(1, 10), recency=0.3, gates=gates)
        cs = []
        while len(cs) < a.n:
            c = make(rng)
            i = flip_pair(rng, c)
            if i is not None:
                cs += [c, c.flip_input(i)]
        t = time.time()
        out = run_circuits(lm, cs)
        y = np.array([c.evaluate()[-1] for c in cs]); ld = np.array(out["ld"])
        pts = points(ld, y)                    # a tie (logit difference exactly zero) counts one half
        ok = pts == 1                          # and is not a right answer where a pair has to be right on both sides
        kinds = np.array([c.kinds[-1] for c in cs])
        sig = np.array([">".join(k for k in c.kinds if k != "IN") for c in cs])
        by_sig = {s_: [float(pts[sig == s_].mean()), float((ok[0::2] & ok[1::2])[sig[0::2] == s_].mean()), int((sig == s_).sum())]
                  for s_ in sorted(set(sig))}
        # bias-free measure: within a minimal pair, is the logit difference larger for the member whose answer is 1?
        order = ((ld[0::2] - ld[1::2]) * (2 * y[0::2] - 1)) > 0
        res[depth] = dict(by_signature=by_sig, acc=float(pts.mean()), n_ties=int((ld == 0).sum()), auc=auc(ld, y),
                          pair_acc=float((ok[0::2] & ok[1::2]).mean()),
                          pair_order=float(order.mean()),
                          order_by_signature={s_: float(order[sig[0::2] == s_].mean()) for s_ in sorted(set(sig))},
                          raw=[[float(l), int(v), str(s_)] for l, v, s_ in zip(ld, y, sig)],
                          mean_ld=float(ld.mean()), n=len(cs),
                          pair_ld_shift=float(np.mean((ld[0::2] - ld[1::2]) * (2 * y[0::2] - 1))),
                          by_out_gate={k: float(pts[kinds == k].mean()) for k in sorted(set(kinds))})
        print(a.model, a.naming, f"depth={depth}", {k: (round(v, 2) if isinstance(v, float) else v) for k, v in res[depth].items()
                                                       if k not in ("by_signature", "raw", "order_by_signature")},
              f"({time.time() - t:.0f}s)", flush=True)
    for depth in res:
        if depth <= 2:
            print("depth", depth, "by gate signature (inner>outer): acc, pair acc, pair order, n:",
                  {k: [round(v[0], 2), round(v[1], 2), round(res[depth]["order_by_signature"][k], 2), v[2]]
                   for k, v in res[depth]["by_signature"].items()}, flush=True)
    if a.out:
        json.dump(dict(args=vars(a), res=res), open(a.out, "w"), indent=1)


if __name__ == "__main__":
    main()
