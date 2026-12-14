"""Part 4: are the eight states of a token, one per assignment of the three inputs, in general position?

For one form and one placement a token has eight states.  If the eight points are affinely independent (their matrix,
centred, has rank 7), every split of the eight assignments into two groups is made by a threshold along some
direction: every function of the inputs has a perfect linear read-off inside the placement, and a read-off with more
parameters cannot do better there.  This script computes, for each token and layer asked for, the seven singular
values of the centred eight-by-d matrix in every (form, placement) and prints the smallest over the largest.  It
loads no model.

  python src/check_general_position.py --acts runs/acts/<tag>_depth2.npz --tokens_acts runs/acts/<tag>_tokens
"""
import argparse, json, os
import numpy as np


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", required=True); ap.add_argument("--tokens_acts", required=True)
    ap.add_argument("--tokens", default="m_b,m_nl,use"); ap.add_argument("--layers", default="")
    a = ap.parse_args()
    z = np.load(a.acts, allow_pickle=True)
    info = json.load(open(os.path.join(a.tokens_acts, "info.json")))
    X = np.memmap(os.path.join(a.tokens_acts, "tokens.f16"), dtype=np.float16, mode="r", shape=tuple(info["shape"]))
    layers = [int(v) for v in a.layers.split(",")] if a.layers else info["layers"][::4]
    groups = {}
    for i in range(len(z["g1"])):
        groups.setdefault((str(z["g1"][i]), str(z["g2"][i]), int(z["a"][i]), int(z["b"][i]), int(z["c"][i]), int(z["slot"][i])), []).append(i)
    assert all(len(v) == 8 for v in groups.values()), "eight assignments per form and placement expected"
    for i_ in groups.values():                                   # the eight prompts of a group are the eight assignments
        assert len({tuple(np.asarray(z["vals"][i]).tolist()) for i in i_}) == 8
    print(f"{a.tokens_acts}: {len(groups)} groups (form, placement) of 8 assignments; state dimension {info['shape'][3]}")
    print("token  layer  rank 7 in  smallest of the seven singular values over the largest: min  median")
    worst = 1.0
    for tok in a.tokens.split(","):
        t = info["labels"].index(tok)
        for layer in layers:
            l = info["layers"].index(layer)
            r = []
            for idx in groups.values():
                A = np.asarray(X[idx, l, t, :], dtype=np.float64)
                s = np.linalg.svd(A - A.mean(0), compute_uv=False)
                r.append(s[6] / s[0])
            worst = min(worst, min(r))
            print(f"{tok:6s} {layer:5d}  {sum(v > 1e-3 for v in r):2d} of {len(r)}   {min(r):.3f}  {np.median(r):.3f}")
    print(f"smallest ratio over all rows: {worst:.3f}  ->  {'PASS' if worst > 0.01 else 'FAIL'}: the eight states are affinely independent")


if __name__ == "__main__":
    main()
