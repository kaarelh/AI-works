"""How much the answer of a model moves when one state is changed by a negligible amount.

The larger models are run from quantized files through llama.cpp.  There a product with quantized weights first packs
its input activations into 8 bits (ggml-cpu.c, ggml_compute_forward_mul_mat: the input is converted to the weight
type's vec_dot_type, Q8_0 for 8-bit weights and Q8_K for the 4- to 6-bit "K" types), so the answer is a step function
of every state: a change in the last bits of one state can change the rounding of activations further on.  Every edit
of a state therefore comes with a change of the answer that has nothing to do with what was written.  This script
measures its size.

For each of --n two-level prompts (every --stride-th of the 192 of lm_depth2.py) the state of one token (the newline
of the middle gate's line) at one layer (13/24 of the depth) is replaced by itself plus a random vector of relative
length eps, for eps = 0 (the state itself: must change nothing), 1e-6, 1e-4 and 1e-2, and the change of the logit
difference is recorded.  A smooth function would give changes in proportion to eps.

  python src/lm_noise_floor.py --model <gguf or HF name> --out results/lm_noise_floor_<tag>.json
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

EPS = (0.0, 1e-6, 1e-4, 1e-2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--n", type=int, default=24); ap.add_argument("--stride", type=int, default=7)
    ap.add_argument("--shots", type=int, default=4); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--naming", default="seq"); ap.add_argument("--threads", type=int, default=None)
    ap.add_argument("--seed", type=int, default=0)
    a = ap.parse_args()
    import torch
    from prompts import make_prefix, circuit_block
    from lm import LM
    from lm_tools import default_shots, circuit_positions
    from lm_depth2 import all_circuits
    t0 = time.time()
    lm = LM(a.model, threads=a.threads) if a.threads else LM(a.model)
    lm.cache_dtype = torch.float32
    lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    cs, meta = all_circuits()
    idx = list(range(len(cs)))[::a.stride][:a.n]
    texts = [circuit_block(cs[i], fmt=lm.fmt)[0] for i in idx]
    pos = circuit_positions(lm, [cs[i] for i in idx])
    layer = lm.n_layers * 13 // 24
    rng = np.random.default_rng(a.seed)
    ch = {e: [] for e in EPS}; base = []
    for k, tx in enumerate(texts):
        t = pos[k][(3, "nl")][-1]
        o = lm.run([tx], cache=[layer], keep=[[t]])
        h = o["resid"][0][0, 0].float()
        base.append(float(o["ld"][0]))
        for e in EPS:
            r = torch.from_numpy(rng.standard_normal(h.shape[0]).astype(np.float32))
            new = h + e * float(h.norm()) * r / r.norm() if e else h.clone()
            ch[e].append(float(lm.run([tx], edits=[[(layer, t, "set", new)]])["ld"][0]) - base[-1])
        if (k + 1) % 8 == 0:
            print(f"{k + 1} of {len(texts)} prompts ({time.time() - t0:.0f}s)", flush=True)
    res = dict(args=vars(a), layer=layer, n=len(texts), used=idx, mean_abs_ld=float(np.mean(np.abs(base))), ld=base,
               levels={f"{e:g}": dict(mean_abs=float(np.mean(np.abs(ch[e]))), rms=float(np.sqrt(np.mean(np.square(ch[e])))),
                                      max_abs=float(np.max(np.abs(ch[e]))), mean=float(np.mean(ch[e])), change=ch[e]) for e in EPS})
    json.dump(res, open(a.out, "w"))
    print(f"layer {layer}, the newline of the middle gate's line, {len(texts)} prompts; mean absolute logit difference {res['mean_abs_ld']:.2f}")
    for e in EPS:
        v = res["levels"][f"{e:g}"]
        print(f"  relative size {e:g}: change of the logit difference: mean absolute {v['mean_abs']:.4f}, root mean square {v['rms']:.4f}, "
              f"largest {v['max_abs']:.4f}, mean {v['mean']:+.4f}")
    assert res["levels"]["0"]["max_abs"] == 0.0, "the state set to itself changed the answer"
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
