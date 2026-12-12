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
every gate line; how well one input line's value can be read along that line's own class-mean direction, on
the prompts of a gate line that the direction was not computed from; the same for a least-squares probe, which is
also fitted to parities of inputs (targets that are no variable of the circuit) and tested on an assignment that was
left out of the fit; and the cosines between the terms of one subset under two different gate words.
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
    Call = {}                                         # gate type -> gate line -> {subset: [layers, d]}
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
        Call[g] = C
        # Roles.  The term of an operand's own value, by the line that holds it and the slot it is named in.  Is it the
        # same vector for the same line in the other slot (a direction per named variable), for another line in the same
        # slot (a direction per operand role), or for both (one shared direction)?  Every cosine is between terms of two
        # different gate lines, which share no prompt.  Unlike line_geometry in lm_operands.py nothing is conditioned on
        # the other operand: the term is the exact single-input term of the decomposition.
        op = {(p, sl): C[p][(p[sl],)] for p in lines for sl in (0, 1)}                   # [layers, d]
        rr = dict(same_line_same_slot=[], same_line_other_slot=[], other_line_same_slot=[], other_line_other_slot=[],
                  operand_vs_unused_same_line=[], first_vs_unused_same_line=[], second_vs_unused_same_line=[])
        for l in range(NL):
            acc = {k: [] for k in rr}
            for (p, sp), (q, sq) in itertools.combinations(op, 2):
                if p == q:
                    continue
                key = ("same_line" if p[sp] == q[sq] else "other_line") + ("_same_slot" if sp == sq else "_other_slot")
                acc[key].append(cos(op[(p, sp)][l], op[(q, sq)][l]))
            for (p, sp) in op:
                k = p[sp]
                for q in lines:
                    if k not in q:
                        c_ = cos(op[(p, sp)][l], C[q][(k,)][l])
                        acc["operand_vs_unused_same_line"].append(c_)
                        acc["first_vs_unused_same_line" if sp == 0 else "second_vs_unused_same_line"].append(c_)
            for k in rr:
                rr[k].append(float(np.mean(acc[k])) if acc[k] else float("nan"))
        res.setdefault("roles", {})[g] = rr
        # reading one input line's value off the state: class-mean direction and midpoint from the prompts of 11 gate
        # lines, tested on the 16 prompts of the 12th (so on a gate line the direction has not seen)
        idx_g = np.where(gate == g)[0]
        # The same with a least-squares probe (minimum-norm fit on the centred states of the fitting prompts): a probe
        # may use any direction, the class-mean direction is the one an edit would use.  As a control the probe is also
        # fitted to targets that are no variable of the circuit: the parity of two inputs and of all four.  With every
        # assignment among the fitting prompts a probe can learn the 16 assignments apart, so a second split holds out
        # one assignment (all 12 gate lines of it) instead of one gate line.
        subsets2 = list(itertools.combinations(range(4), 2))
        bits = vals[idx_g].astype(np.float64)
        Y = np.concatenate([bits - 0.5] + [((bits[:, list(S)].sum(1) % 2) - 0.5)[:, None] for S in subsets2]
                           + [((bits.sum(1) % 2) - 0.5)[:, None]], 1)                    # [n, 4 + 6 + 1]
        lab = Y > 0

        def ls_pred(tr, te, l):
            mu = X[idx_g[tr], l].mean(0)
            A = X[idx_g[tr], l] - mu
            coef = np.linalg.pinv(A @ A.T, rcond=1e-10) @ Y[tr]                          # minimum-norm solution
            return ((X[idx_g[te], l] - mu) @ A.T @ coef) > 0                             # [n_te, 11]

        keys = ("operand", "unused", "operand_ls", "unused_ls", "pair_xy_ls", "pair_other_ls", "quad_ls")
        rd = {k: np.zeros(NL) for k in keys}; cnt = {k: 0 for k in keys}
        gl = args[idx_g]
        for (i, j) in lines:
            te = np.where((gl[:, 0] == i) & (gl[:, 1] == j))[0]
            tr = np.setdiff1d(np.arange(len(idx_g)), te)
            ls = np.stack([ls_pred(tr, te, l) == lab[te] for l in range(NL)], 1)          # [16, layers, 11] correct?
            for k in range(4):
                m1, m0 = X[idx_g[tr[bits[tr, k] == 1]]].mean(0), X[idx_g[tr[bits[tr, k] == 0]]].mean(0)   # [layers, d]
                pred = ((X[idx_g[te]] - (m1 + m0) / 2) * (m1 - m0)).sum(-1) > 0                             # [16, layers]
                key = "operand" if k in (i, j) else "unused"
                rd[key] += (pred == (bits[te, k] == 1)[:, None]).mean(0); cnt[key] += 1
                rd[key + "_ls"] += ls[:, :, k].mean(0); cnt[key + "_ls"] += 1
            for n2, S in enumerate(subsets2):
                key = "pair_xy_ls" if set(S) == {i, j} else "pair_other_ls"
                rd[key] += ls[:, :, 4 + n2].mean(0); cnt[key] += 1
            rd["quad_ls"] += ls[:, :, 10].mean(0); cnt["quad_ls"] += 1
        res.setdefault("read", {})[g] = {k: (rd[k] / cnt[k]).tolist() for k in rd}
        code = bits @ np.array([8, 4, 2, 1])
        new = {k: np.zeros(NL) for k in ("bit_ls", "pair_ls", "quad_ls")}
        for a_ in range(16):
            te = np.where(code == a_)[0]; tr = np.where(code != a_)[0]
            ls = np.stack([ls_pred(tr, te, l) == lab[te] for l in range(NL)], 1)          # [12, layers, 11]
            new["bit_ls"] += ls[:, :, :4].mean((0, 2)) / 16
            new["pair_ls"] += ls[:, :, 4:10].mean((0, 2)) / 16
            new["quad_ls"] += ls[:, :, 10].mean(0) / 16
        res["read"][g]["new_assignment"] = {k: v.tolist() for k, v in new.items()}
        pr = lambda v: " ".join(f"{x:.2f}" for x in v[::4])
        print(f"{g}: share of the variance of the last token's state, every 4th layer", flush=True)
        for nm in names:
            print(f"   {nm:7s} {pr(res['act'][g]['share'][nm])}")
        print(f"   cosine of the xy term between different pairs of variables: {pr(cc['xy_other_pair'])}")
        print(f"   an operand's own term: same line, same slot {pr(rr['same_line_same_slot'])}   same line, other slot {pr(rr['same_line_other_slot'])}")
        print(f"                          other line, same slot {pr(rr['other_line_same_slot'])}   other line, other slot {pr(rr['other_line_other_slot'])}")
        print(f"   cosine of one subset's term between gate lines with other operands: single {pr(cc['same_single'])}")
        print(f"                                                                       pair   {pr(cc['same_pair'])}")
        print(f"   one input line's value read along its own class-mean direction, on a gate line not used for it: as operand {pr(res['read'][g]['operand'])}")
        print(f"                                                                                                    unused     {pr(res['read'][g]['unused'])}")
        print(f"   the same with a least-squares probe: as operand {pr(res['read'][g]['operand_ls'])}   unused {pr(res['read'][g]['unused_ls'])}")
        print(f"   least-squares probe for a parity: the operand pair {pr(res['read'][g]['pair_xy_ls'])}   another pair {pr(res['read'][g]['pair_other_ls'])}   all four {pr(res['read'][g]['quad_ls'])}")
        print(f"   on an assignment left out of the fit: one input {pr(new['bit_ls'])}   a pair's parity {pr(new['pair_ls'])}   all four {pr(new['quad_ls'])}")
        print(f"   logit difference: " + "  ".join(f"{nm} {res['ld'][g]['share_pooled'][nm]:.2f}" for nm in names))
    # The same terms compared between gate types: does the term of a subset depend on the gate word?  'same line':
    # the two prompts have the same operands and differ in the gate word alone; 'other line': other operands too.
    res["cos_across"] = {}
    gs = sorted(Call)
    pairs_ = list(itertools.combinations(range(4), 2))
    for u in range(len(gs)):
        for w in range(u + 1, len(gs)):
            A, B = Call[gs[u]], Call[gs[w]]
            common = sorted(set(A) & set(B))
            cc = dict(single_same_line=[], single_other_line=[], pair_same_line=[], xy_same_line=[], xy_other_pair=[])
            for l in range(NL):
                b1 = [cos(A[p][(k,)][l], B[p][(k,)][l]) for p in common for k in range(4)]
                b2 = [cos(A[p][(k,)][l], B[q][(k,)][l]) for p in A for q in B if set(p) != set(q) for k in range(4)]
                b3 = [cos(A[p][S][l], B[p][S][l]) for p in common for S in pairs_ if set(S) != set(p)]
                b4 = [cos(A[p][tuple(sorted(p))][l], B[p][tuple(sorted(p))][l]) for p in common]
                b5 = [cos(A[p][tuple(sorted(p))][l], B[q][tuple(sorted(q))][l]) for p in A for q in B if set(p) != set(q)]
                for k, v in zip(cc, (b1, b2, b3, b4, b5)):
                    cc[k].append(float(np.mean(v)) if v else float("nan"))
            res["cos_across"][f"{gs[u]}|{gs[w]}"] = cc
            print(f"{gs[u]} against {gs[w]}: cosine of one input's term, same gate line {pr(cc['single_same_line'])}")
            print(f"      other gate line {pr(cc['single_other_line'])};  operand-pair term, same line {pr(cc['xy_same_line'])}; other pair {pr(cc['xy_other_pair'])}")
    json.dump(res, open(a.out, "w"))


if __name__ == "__main__":
    main()
