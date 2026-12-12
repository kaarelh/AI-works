"""One-gate circuits out = G(x, y) with four inputs: how does the last prompt token's state depend on the inputs?

Needs no model: it reads the activations that lm_operands.py saved with --save_acts (every circuit of this form,
so for each gate and each gate line 'G, var_i, var_j' all 16 input assignments are there, one prompt each).

For one gate line the state is a function h(v) of the four input bits.  Any such function is a sum over the 15
non-empty subsets S of the inputs of a vector c_S times the sign (-1)^(number of inputs in S that are 1), plus a
constant (the Walsh-Hadamard decomposition; with one prompt per assignment it is exact, there is nothing to fit).
The variance of h over the 16 assignments, summed over the coordinates, is the sum of |c_S|^2.  The subsets are
grouped as

  x, y        the operand alone                      (a term the model could get by looking the value up)
  unused      one of the two inputs the gate does not use, alone
  xy          the two operands together              (what a gate adds: for XOR the answer is exactly this term)
  op_un       an operand with an unused input        (four subsets)
  un_un       the two unused inputs together
  higher      three or four inputs

and the shares of the variance are averaged over the 12 gate lines.  The same decomposition is made for the
model's logit difference, a scalar, where a model that computed the gate would have no variance outside x, y, xy:
for AND and OR one third each, for XOR all of it in xy, for GT and LT one third each.

Also stored: the cosine between the xy terms of different gate lines (is the gate's result written along one
direction whatever variables it was computed from?); the cosine between the terms of one and the same subset in two
gate lines with different operands (near 1: that part of the state does not depend on the gate line; near 0: it is
specific to the prompt, which is also what rounding noise would give); for the logit difference, every term of
every gate line; and how well one input line's value can be read along that line's own class-mean direction, on
the prompts of a gate line that the direction was not computed from.
"""
import argparse, itertools, json, os
import numpy as np


def walsh(H, V):
    """H [16, ...] values at the 16 assignments, V [16, 4] the input bits.  -> {subset: coefficient}."""
    assert len(V) == 16 and len({tuple(v) for v in V.tolist()}) == 16
    out = {}
    for r in range(1, 5):
        for S in itertools.combinations(range(4), r):
            sgn = (-1.0) ** V[:, list(S)].sum(1)
            out[S] = (sgn.reshape((-1,) + (1,) * (H.ndim - 1)) * H).mean(0)
    return out


def groups(i, j):
    xy = tuple(sorted((i, j)))
    un = [k for k in range(4) if k not in (i, j)]
    g = {}
    for r in range(1, 5):
        for S in itertools.combinations(range(4), r):
            g[S] = ("x" if S == (i,) else "y" if S == (j,) else "xy" if S == xy else "unused" if S in [(un[0],), (un[1],)]
                    else "un_un" if S == tuple(un) else "op_un" if r == 2 else "higher")
    return g


def cos(a, b):
    return float(a @ b / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-30))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acts", required=True, help=".npz written by lm_operands.py --save_acts")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    z = np.load(a.acts, allow_pickle=True)
    X = z["X"].astype(np.float64)                     # [prompts, layers, d], last prompt token
    ld, gate, args, vals = z["ld"], z["gate"], z["args"], z["in_vals"]
    NL = X.shape[1]
    names = ("x", "y", "unused", "xy", "op_un", "un_un", "higher")
    truth = {"AND": lambda x, y: x & y, "OR": lambda x, y: x | y, "XOR": lambda x, y: x ^ y,
             "GT": lambda x, y: x & (1 - y), "LT": lambda x, y: (1 - x) & y}
    res = dict(args=vars(a), n=int(len(ld)), n_layers=int(NL), act={}, ld={}, cos={}, ld_lines={})
    for g in sorted(set(gate.tolist())):
        lines = sorted({tuple(t) for t in args[gate == g].tolist()})
        sh = np.zeros((len(lines), NL, len(names))); tot = np.zeros((len(lines), NL))
        sh_ld = np.zeros((len(lines), len(names)))
        C = {}                                        # gate line -> {subset: [layers, d]}
        for n_, (i, j) in enumerate(lines):
            sel = np.where((gate == g) & (args[:, 0] == i) & (args[:, 1] == j))[0]
            assert len(sel) == 16, (g, i, j, len(sel))
            c = walsh(X[sel], vals[sel]); grp = groups(i, j)
            for S, v in c.items():
                sh[n_, :, names.index(grp[S])] += (v ** 2).sum(-1)
            tot[n_] = sh[n_].sum(-1)
            cl = walsh(ld[sel], vals[sel])
            for S, v in cl.items():
                sh_ld[n_, names.index(grp[S])] += float(v) ** 2
            C[(i, j)] = c
            ans = truth[g](vals[sel, i], vals[sel, j])
            res["ld_lines"][f"{g}|{i},{j}"] = dict(
                accuracy=float(np.mean(np.where(ld[sel] == 0, 0.5, (ld[sel] > 0) == (ans == 1)))), variance=float(sh_ld[n_].sum()),
                terms={",".join(str(k) for k in S): float(v) for S, v in cl.items()})
        res["act"][g] = dict(share={nm: (sh[:, :, k] / tot).mean(0).tolist() for k, nm in enumerate(names)},
                             share_min={nm: (sh[:, :, k] / tot).min(0).tolist() for k, nm in enumerate(names)},
                             share_max={nm: (sh[:, :, k] / tot).max(0).tolist() for k, nm in enumerate(names)},
                             total=tot.mean(0).tolist(), n_lines=len(lines))
        t_ld = sh_ld.sum(-1)
        res["ld"][g] = dict(share={nm: float((sh_ld[:, k] / t_ld).mean()) for k, nm in enumerate(names)},
                            share_pooled={nm: float(sh_ld[:, k].sum() / t_ld.sum()) for k, nm in enumerate(names)},
                            total=float(t_ld.mean()))
        # the xy term: the same direction for every pair of variables?  and how does it lie to the single-input terms?
        cc = dict(xy_other_pair=[], xy_swapped=[], xy_x=[], xy_y=[], same_single=[], same_pair=[], same_triple=[])
        diff = [(p, q) for p in lines for q in lines if p < q and set(p) != set(q)]       # gate lines with other operands
        pairs_, triples_ = list(itertools.combinations(range(4), 2)), list(itertools.combinations(range(4), 3))
        for l in range(NL):
            xy = {k: C[k][tuple(sorted(k))][l] for k in lines}
            a1 = [cos(xy[p], xy[q]) for p in lines for q in lines if set(p) != set(q)]      # different pairs of variables
            a2 = [cos(xy[p], xy[(p[1], p[0])]) for p in lines if (p[1], p[0]) in xy and p[0] < p[1]]  # same pair, slots swapped
            a3 = [cos(xy[p], C[p][(p[0],)][l]) for p in lines]
            a4 = [cos(xy[p], C[p][(p[1],)][l]) for p in lines]
            a5 = [cos(C[p][(k,)][l], C[q][(k,)][l]) for k in range(4) for p, q in diff]
            a6 = [cos(C[p][S][l], C[q][S][l]) for S in pairs_ for p, q in diff if set(S) != set(p) and set(S) != set(q)]
            a7 = [cos(C[p][S][l], C[q][S][l]) for S in triples_ for p, q in diff]
            for k, v in zip(cc, (a1, a2, a3, a4, a5, a6, a7)):
                cc[k].append(float(np.mean(v)) if v else float("nan"))
        res["cos"][g] = cc
        # reading one input line's value off the state: class-mean direction and midpoint from the prompts of 11 gate
        # lines, tested on the 16 prompts of the 12th (so on a gate line the direction has not seen)
        idx_g = np.where(gate == g)[0]
        # The same with a least-squares probe (minimum-norm fit of the four input bits on the centred states of the 11
        # training gate lines): a probe may use any direction, the class-mean direction is the one an edit would use.
        rd = {k: np.zeros(NL) for k in ("operand", "unused", "operand_ls", "unused_ls")}; cnt = {k: 0 for k in rd}
        for (i, j) in lines:
            te = idx_g[(args[idx_g, 0] == i) & (args[idx_g, 1] == j)]
            tr = np.setdiff1d(idx_g, te)
            mu = X[tr].mean(0)
            W = [np.linalg.lstsq(X[tr, l] - mu[l], vals[tr] - 0.5, rcond=None)[0] for l in range(NL)]   # each [d, 4]
            ls = np.stack([(X[te, l] - mu[l]) @ W[l] > 0 for l in range(NL)], 1)                          # [16, layers, 4]
            for k in range(4):
                m1, m0 = X[tr[vals[tr, k] == 1]].mean(0), X[tr[vals[tr, k] == 0]].mean(0)   # [layers, d]
                pred = ((X[te] - (m1 + m0) / 2) * (m1 - m0)).sum(-1) > 0                    # [16, layers]
                key = "operand" if k in (i, j) else "unused"
                rd[key] += (pred == (vals[te, k] == 1)[:, None]).mean(0); cnt[key] += 1
                rd[key + "_ls"] += (ls[:, :, k] == (vals[te, k] == 1)[:, None]).mean(0); cnt[key + "_ls"] += 1
        res.setdefault("read", {})[g] = {k: (rd[k] / cnt[k]).tolist() for k in rd}
        pr = lambda v: " ".join(f"{x:.2f}" for x in v[::4])
        print(f"{g}: share of the variance of the last token's state, every 4th layer", flush=True)
        for nm in names:
            print(f"   {nm:7s} {pr(res['act'][g]['share'][nm])}")
        print(f"   cosine of the xy term between different pairs of variables: {pr(cc['xy_other_pair'])}")
        print(f"   cosine of one subset's term between gate lines with other operands: single {pr(cc['same_single'])}")
        print(f"                                                                       pair   {pr(cc['same_pair'])}")
        print(f"   one input line's value read along its own class-mean direction, on a gate line not used for it: as operand {pr(res['read'][g]['operand'])}")
        print(f"                                                                                                    unused     {pr(res['read'][g]['unused'])}")
        print(f"   the same with a least-squares probe: as operand {pr(res['read'][g]['operand_ls'])}   unused {pr(res['read'][g]['unused_ls'])}")
        print(f"   logit difference: " + "  ".join(f"{nm} {res['ld'][g]['share_pooled'][nm]:.2f}" for nm in names))
    json.dump(res, open(a.out, "w"))


if __name__ == "__main__":
    main()
