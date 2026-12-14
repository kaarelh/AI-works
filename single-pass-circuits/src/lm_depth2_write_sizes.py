"""Two-level circuits: the vectors that lm_depth2_write.py writes, described from the saved states (no model).

For every move of the open cells that changes the middle gate (base prompt with operands x, target y in the same
cell), every kind of write-in and every token and layer asked for, this script works out the vector v that the kind
adds to the base's state and compares it with the real difference  own = state(target) - state(base):

    rel    |v| / |own|                      how long the written vector is
    cos    cosine of v with own             how close it is to the real difference
    share  (v . own) / |own|^2              the part of the real difference that it covers

and with the gate word's own vector  dd  and the other word's  xdd  of the same move:

    cos_dd, rel_dd    cosine with dd, length over dd's
    along_dd          (v . dd) / |dd|^2     the coordinate of v along dd, in units of dd's length: what v would count
                                            for if only its part along the word's own vector were read
    along_xdd         the same along the other word's vector

It does the same for the vectors that the coordinate swaps of Part 3 add (lm_depth2_swap.py): the projection of the
real difference on the held-out unit direction D, on the direction of the prompt's own gate word (V: VA or VO), and on
the plane of VA and VO (G).

At the token that names the middle gate in the last line it also describes two codes of a GIVEN input's value (the
vectors of the kinds `inp` and `inpa` of lm_depth2_write.py: the effect of c at the token that names c in the last
line, and the effect of a at the token that names a as the first operand of the middle gate), and gives every
vector's coordinate along each code's direction in units of the length of dd (`on_inp`, `on_inpa`).

Nothing here touches the model: it says what was written, and lm_depth2_write.py says what the answer did with it.

  python src/lm_depth2_write_sizes.py --acts runs/acts/<tag>_depth2.npz --tokens_acts runs/acts/<tag>_tokens \
      --layers 26,28,30,34,40,46 --out results/lm_depth2_write_sizes_<tag>.json
"""
import argparse, json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))

KINDS = ["cell", "xcell", "cellc", "xcellc", "cnt", "val", "xval", "dd", "xdd"]
PART3 = ["D", "V", "G"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", required=True); ap.add_argument("--tokens_acts", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--tokens", default="m_b,m_nl,use"); ap.add_argument("--layers", default="26,28,30,34,40,46")
    ap.add_argument("--forms", default="AND>OR,OR>AND")
    a = ap.parse_args()
    from lm_depth2_forms import all_circuits
    from lm_depth2_classes import layout, lets_through, place_vectors, held_out
    from lm_depth2_tokens import LABELS
    from lm_depth2_write import index_of, moves_of, weights, gate_value
    z = np.load(a.acts, allow_pickle=True)
    cs, meta = all_circuits([tuple(f.split(">")) for f in a.forms.split(",")])
    assert [c.text() for c in cs] == [str(t) for t in z["texts"]], "the saved states are not those of these prompts"
    L = layout(z); idx = index_of(L)
    opens = np.array([lets_through(m["g2"], int(L.cv[i])) for i, m in enumerate(meta)])
    tinfo = json.load(open(os.path.join(a.tokens_acts, "info.json")))
    assert tinfo["labels"] == list(LABELS)
    TM = np.load(os.path.join(a.tokens_acts, "tokens.f16"), mmap_mode="r")
    tl = tinfo["layers"]
    moves = [m for m in moves_of(L, idx, opens, "open") if gate_value(m[2][0], m[5]) != gate_value(m[2][0], m[6])]
    B = np.array([m[0] for m in moves]); S = np.array([m[1] for m in moves])
    form = np.array([f"{m[2][0]}>{m[2][1]}" for m in moves])
    from lm_depth2_write import SOURCE
    W = {k: [weights(k, L.n, idx, L.two, L.other, m[2], m[3], m[4], m[5], m[6]) for m in moves] for k in KINDS + list(SOURCE)}
    cos = lambda u, v: float(u @ v / (np.linalg.norm(u) * np.linalg.norm(v) + 1e-30))
    res = dict(args=vars(a), n_moves=len(moves), kinds=KINDS + PART3 + ["own"] + list(SOURCE), by_token={})
    for lab in a.tokens.split(","):
        k_ = LABELS.index(lab)
        res["by_token"][lab] = {}
        for l in [int(v) for v in a.layers.split(",")]:
            H = TM[:, l - tl[0], k_].astype(np.float64)
            own = H[S] - H[B]
            vecs = {k: [None if w is None else w @ H for w in W[k]] for k in KINDS}
            # the vectors of Part 3's coordinate swaps: projections of the real difference on held-out unit directions
            pv = {kind: place_vectors(H, L, kind) for kind in ("D", "VA", "VO")}
            for k in PART3:
                vecs[k] = []
            for n_, m in enumerate(moves):
                p = m[3]
                uD, uA, uO = held_out(pv["D"], L, p), held_out(pv["VA"], L, p), held_out(pv["VO"], L, p)
                d = own[n_]
                vecs["D"].append((d @ uD) * uD)
                uV = uA if m[2][0] == "AND" else uO
                vecs["V"].append((d @ uV) * uV)
                q, _r = np.linalg.qr(np.stack([uA, uO]).T)          # an orthonormal basis of the plane of VA and VO
                vecs["G"].append(q @ (q.T @ d))
            vecs["own"] = list(own)                              # the real difference itself (for its coordinate along dd)
            extra = ["own"]
            for ks, src in SOURCE.items():                       # the codes of a given input's value, made of another token's states
                if lab in src:
                    Hs = TM[:, l - tl[0], LABELS.index(src[lab])].astype(np.float64)
                    vecs[ks] = [w @ Hs for w in W[ks]]
                    extra.append(ks)
            out = {}
            for k in KINDS + PART3 + extra:
                rows = [(n_, v) for n_, v in enumerate(vecs[k]) if v is not None]
                st = {}
                for nm, sel in (("all", None), ("AND>OR", "AND>OR"), ("OR>AND", "OR>AND")):
                    use = [(n_, v) for n_, v in rows if sel is None or form[n_] == sel]
                    if not use:
                        continue
                    no = np.array([np.linalg.norm(own[n_]) for n_, _v in use])
                    st[nm] = dict(n=len(use), rel=float(np.mean([np.linalg.norm(v) for _n, v in use] / no)),
                                  cos=float(np.mean([cos(v, own[n_]) for n_, v in use])),
                                  share=float(np.mean([v @ own[n_] for n_, v in use] / no ** 2)),
                                  cos_dd=float(np.mean([cos(v, vecs["dd"][n_]) for n_, v in use])),
                                  rel_dd=float(np.mean([np.linalg.norm(v) / (np.linalg.norm(vecs["dd"][n_]) + 1e-30) for n_, v in use])),
                                  along_dd=float(np.mean([v @ vecs["dd"][n_] / (vecs["dd"][n_] @ vecs["dd"][n_] + 1e-30) for n_, v in use])),
                                  along_xdd=float(np.mean([v @ vecs["xdd"][n_] / (vecs["xdd"][n_] @ vecs["xdd"][n_] + 1e-30) for n_, v in use])))
                    for ks in extra[1:]:
                        st[nm]["on_" + ks] = float(np.mean([v @ vecs[ks][n_] / (np.linalg.norm(vecs[ks][n_]) * np.linalg.norm(vecs["dd"][n_]) + 1e-30) for n_, v in use]))
                out[k] = st
            res["by_token"][lab][str(l)] = out
            print(f"{lab} layer {l}: " + "; ".join(f"{k} rel {out[k]['all']['rel']:.2f} cos {out[k]['all']['cos']:+.2f}" for k in KINDS + PART3), flush=True)
    json.dump(res, open(a.out, "w"))


if __name__ == "__main__":
    main()
