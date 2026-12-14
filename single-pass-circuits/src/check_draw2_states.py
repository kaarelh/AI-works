"""The depth-2 file of a model (runs/acts/<tag>_depth2.npz) holds the states of six tokens at every layer; the
per-token file (runs/acts/<tag>_tokens) holds 31 tokens at some layers.  lm_depth2_geom.py reads the first kind for
a draw of the solved examples that has no per-token file.  This check says which layer of the per-token file a
column of the .npz is, and that the two files hold the same states for the tokens they share.

  python src/check_draw2_states.py --tag coder14b_q5
"""
import argparse, json, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
NAMES = {"m_b": "X_mid_arg2", "m_nl": "X_mid_nl", "use": "X_mid_use", "cuse": "X_c_use", "o_nl": "X_out_nl", "ans_last": "X_ans"}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tag", default="coder14b_q5")
    a = ap.parse_args()
    acts = os.path.join(HERE, "..", "runs", "acts")
    z = np.load(os.path.join(acts, f"{a.tag}_depth2.npz"), allow_pickle=True)
    info = json.load(open(os.path.join(acts, f"{a.tag}_tokens", "info.json")))
    TM = np.load(os.path.join(acts, f"{a.tag}_tokens", "tokens.f16"), mmap_mode="r")
    assert TM.shape == tuple(info["shape"])
    print(f"{a.tag}: per-token file {TM.shape} at layers {info['layers'][0]} to {info['layers'][-1]}; .npz columns {z['X_mid_nl'].shape[1]}")
    worst = 0.0
    for tok, name in NAMES.items():
        X = z[name]
        k = info["labels"].index(tok)
        l0 = info["layers"][0]
        ref = np.asarray(TM[:, 0, k]).astype(np.float32)
        # which column of the .npz equals the per-token file's first layer
        d = [float(np.abs(X[:, j].astype(np.float32) - ref).max()) for j in range(X.shape[1])]
        j0 = int(np.argmin(d))
        diffs = [float(np.abs(X[:, j0 + i].astype(np.float32) - np.asarray(TM[:, i, k]).astype(np.float32)).max())
                 for i in range(len(info["layers"])) if j0 + i < X.shape[1]]
        worst = max(worst, max(diffs))
        print(f"  {tok:8s} ({name}): column {j0} is layer {l0}, so column j is layer j + {l0 - j0}; "
              f"largest difference over the {len(diffs)} shared layers {max(diffs):.3g}")
    print("the two files hold the same states" if worst == 0 else f"largest difference {worst:.3g}")


if __name__ == "__main__":
    main()
