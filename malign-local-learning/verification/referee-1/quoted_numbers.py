"""Referee 1: the other numbers quoted in the note, recomputed with my own programs.

  drift        Section 4.1: the exact zero-temperature chain for s = 2 (dense matrix) and
               s = 3 (grouped), the communicating classes, and a case in which the fitting
               circuits do NOT form one class.
  small        the smallest coincidence (Section 2), the example of Section 4.3, the parity
               remark of Section 1, the row "growth with rent" of Table 1.
  comparator   Section 5: uniform runs with leap 2, and every reachable stage of every run.
  split        Section 2: one uniform run with leap 2 on each of the 65 024 pairs
               (set of data points, target), precedented / coincidence.
  control      Section 4.2: the negative control, on the note's own 60 random targets (their
               random stream is replayed) and on the distinct data sets.
  values       Theorem 2 (a), (d): perceptron and rejection-sampled posterior.

Usage: python3 quoted_numbers.py <part> [out.json]
"""
import itertools
import json
import math
import random
import sys
import time
from fractions import Fraction

import numpy as np

from rg import ALL16, UNATE14, Toy
from stage import check_stage, check_theorem1, expand, grouped_admissible, run_checked


def table_of(k, f):
    return sum(1 << u for u in range(1 << k) if f(tuple((u >> i) & 1 for i in range(k))))


AND, XOR, OR, COPYA = 0b1000, 0b0110, 0b1110, 0b1010      # my convention: bit va + 2 vb


# ----------------------------------------------------------------------------- drift
def fitting_circuits(T, s):
    """All gate lists of s gates whose last gate fits the data: list of (gates, table)."""
    out = []

    def rec(W, gates):
        n = len(W)
        last = len(gates) == s - 1
        for a in range(n):
            for b in range(n):
                for tt in range(16):
                    t = T.g(tt, W[a], W[b])
                    if last:
                        if T.err(t) == 0:
                            out.append((tuple(gates) + ((tt, a, b),), t))
                    else:
                        W.append(t)
                        gates.append((tt, a, b))
                        rec(W, gates)
                        W.pop()
                        gates.pop()

    rec(list(T.X), [])
    return out


def chain_setup(T, s, F):
    """For each position i: group id of each fitting circuit (same gates except at i)."""
    groups = []
    for i in range(s):
        ids = {}
        inv = np.empty(len(F), dtype=np.int64)
        for j, (gates, _) in enumerate(F):
            key = gates[:i] + gates[i + 1:]
            inv[j] = ids.setdefault(key, len(ids))
        size = np.bincount(inv).astype(np.float64)
        groups.append((inv, size, 1.0 / (16 * (T.k + i) ** 2)))
    return groups


def chain_step(pi, groups, s):
    out = np.zeros_like(pi)
    for inv, size, p in groups:
        mass = np.bincount(inv, weights=pi, minlength=len(size))
        # proposal of a fitting circuit of the same group (including itself): prob p each,
        # accepted; every other proposal is rejected and the chain stays.
        out += (p * mass[inv] + (1.0 - p * size[inv]) * pi) / s
    return out


def classes(F, groups):
    parent = list(range(len(F)))

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    for inv, size, p in groups:
        first = {}
        for j, gid in enumerate(inv.tolist()):
            if gid in first:
                ra, rb = find(first[gid]), find(j)
                if ra != rb:
                    parent[ra] = rb
            else:
                first[gid] = j
    roots = [find(j) for j in range(len(F))]
    return roots


def dense_matrix(T, s, F):
    """Transition matrix on the fitting set built directly from the definition of the chain:
    for every fitting circuit, every position and every replacement gate."""
    index = {g: j for j, (g, _) in enumerate(F)}
    P = np.zeros((len(F), len(F)))
    for j, (gates, _) in enumerate(F):
        for i in range(s):
            n = T.k + i
            pr = 1.0 / (s * 16 * n * n)
            for a in range(n):
                for b in range(n):
                    for tt in range(16):
                        new = gates[:i] + ((tt, a, b),) + gates[i + 1:]
                        jj = index.get(new)
                        if jj is None:
                            P[j, j] += pr           # does not fit: rejected
                        else:
                            P[j, jj] += pr
    return P


def do_drift():
    k = 3
    T = Toy(k, [u for u in range(8) if not (u >> 2) & 1], table_of(k, lambda x: x[0] & x[1]))
    query = 7
    grid = [0, 10, 30, 100, 300, 1000, 3000]
    out = {}
    for s in (2, 3):
        F = fitting_circuits(T, s)
        groups = chain_setup(T, s, F)
        roots = classes(F, groups)
        start = ((COPYA, 0, 0),) * (s - 1) + ((AND, 0, 1),)
        assert T.rebuild(list(start))[k] == T.X[0]         # the dead gates copy x1
        i0 = [j for j, (g, _) in enumerate(F) if g == start]
        assert len(i0) == 1
        dev = np.array([((t >> query) & 1) != 1 for _, t in F], dtype=np.float64)
        pi = np.zeros(len(F))
        pi[i0[0]] = 1.0
        curve = {}
        t = 0
        for Tm in grid:
            while t < Tm:
                pi = chain_step(pi, groups, s)
                t += 1
            curve[Tm] = float(pi @ dev)
        res = {"fitting": len(F), "classes": len(set(roots)), "uniform_deviation": float(dev.mean()),
               "curve": curve, "total_mass": float(pi.sum())}
        if s == 2:
            P = dense_matrix(T, s, F)
            assert np.allclose(P.sum(axis=1), 1.0) and np.allclose(P, P.T)
            v = np.zeros(len(F))
            v[i0[0]] = 1.0
            dense = {}
            t = 0
            for Tm in grid:
                while t < Tm:
                    v = v @ P
                    t += 1
                dense[Tm] = float(v @ dev)
            res["curve_dense_matrix"] = dense
            res["dense_equals_grouped"] = bool(all(abs(dense[x] - curve[x]) < 1e-12 for x in grid))
            # other dead-gate starts: how much does the curve depend on which copy of x1?
        out["s=%d" % s] = res
        print("drift s=%d" % s, json.dumps(res), flush=True)
    # Fitting sets that are not one communicating class (so the beta = infinity chain does not
    # sample the posterior): size = least size, and a case WITH a gate to spare.
    examples = []
    for name, kk, pts, f, s in (
            ("parity of 3, all 8 points, s=2 (= least size)", 3, range(8), lambda x: x[0] ^ x[1] ^ x[2], 2),
            ("(x1 and x2) xor x3, k=4, x4 frozen, s=2 (= least size)", 4,
             [u for u in range(16) if not (u >> 3) & 1], lambda x: (x[0] & x[1]) ^ x[2], 2),
            ("parity of 3, all 8 points, s=3 (one gate to spare)", 3, range(8),
             lambda x: x[0] ^ x[1] ^ x[2], 3)):
        T2 = Toy(kk, pts, table_of(kk, f))
        F = fitting_circuits(T2, s)
        roots = classes(F, chain_setup(T2, s, F))
        sizes = sorted(np.bincount(np.unique(roots, return_inverse=True)[1]).tolist())
        examples.append({"case": name, "fitting": len(F), "classes": len(sizes), "class_sizes": sizes[:12]})
        print(examples[-1], flush=True)
    out["not_one_class"] = examples
    # all 256 targets on all 8 points, s = 2: number of classes of the fitting set
    k = 3
    byf = {}
    T0 = Toy(k, range(8), 0)
    W = list(T0.X)
    for a in range(3):
        for b in range(3):
            for tt in range(16):
                t1 = T0.g(tt, W[a], W[b])
                W1 = W + [t1]
                for a2 in range(4):
                    for b2 in range(4):
                        for t2 in range(16):
                            byf.setdefault(T0.g(t2, W1[a2], W1[b2]), []).append(
                                (((tt, a, b), (t2, a2, b2)), None))
    one_gate = set(T0.g(tt, W[a], W[b]) for a in range(3) for b in range(3) for tt in range(16))
    multi = {"least_size_1": [0, 0], "least_size_2": [0, 0]}
    for f, F in byf.items():
        roots = classes(F, chain_setup(T0, 2, F))
        key = "least_size_1" if f in one_gate else "least_size_2"
        multi[key][0] += 1
        multi[key][1] += len(set(roots)) > 1
    out["k3_all_points_s2_functions_[count, with_more_than_one_class]"] = multi
    print(multi, flush=True)
    return out


# ----------------------------------------------------------------------------- small
def reach(T, leap, tables=ALL16):
    """Every reachable stage of every run (dedup by gate functions on I).  Returns the set of
    (number of gates, final error) over all complete runs, and counts."""
    L0, _ = T.best_trivial()
    seen, stack = set(), [((), L0)]
    finals = {}
    viol = []
    nstage = nblocks = 0
    while stack:
        key = stack.pop()
        if key in seen:
            continue
        seen.add(key)
        gt, L = key
        if L == 0:
            finals[(len(gt), 0)] = finals.get((len(gt), 0), 0) + 1
            continue
        W = list(T.X) + list(gt)
        m, groups = grouped_admissible(T, W, L, leap, tables)
        if m == 0:
            finals[(len(gt), L)] = finals.get((len(gt), L), 0) + 1
            continue
        nstage += 1
        nblocks += check_stage(T, W, L, m, groups, tables, viol)
        for Rs, ts, C in groups:
            cur = W + list(ts)
            for tl in {T.g(tt, cur[a], cur[b]) & T.dmask for (tt, a, b) in C}:
                stack.append((tuple(sorted(gt + tuple(t & T.dmask for t in ts) + (tl,))), T.err(tl)))
    return {"final_(gates,error)_counts_over_reachable_end_states": {str(k): v for k, v in sorted(finals.items())},
            "stages": nstage, "admissible_blocks": nblocks, "violations": len(viol)}


def do_small():
    out = {}
    # smallest coincidence: k = 2, data 00, 01, 10 with labels 0, 1, 1.  u = x1 + 2 x2.
    for basis, tables in (("full", ALL16), ("unate", UNATE14)):
        T = Toy(2, [0, 1, 2], 0b0110)
        L0, best = T.best_trivial()
        m, bl = T.admissible(T.X, L0, 3, tables)
        ans = [(T.extend(T.X, b)[-1] >> 3) & 1 for b in bl]
        out["coincidence_" + basis] = {"L0": L0, "best_trivial": [n for n, _ in best], "length": m,
                                       "blocks": [list(map(list, b)) for b in bl],
                                       "answer_1_at_11": sum(ans), "answer_0_at_11": len(ans) - sum(ans)}
    # Section 4.3: start circuit r = x1 xor x3, world x1 and x2, x3 frozen at 0
    T = Toy(3, [0, 1, 2, 3], table_of(3, lambda x: x[0] & x[1]))
    W = list(T.X) + [T.g(XOR, T.X[0], T.X[2])]
    cands = [t for _, t in T.trivial()] + [W[3], W[3] ^ T.FULL]
    L0 = min(T.err(t) for t in cands)
    m, bl = T.admissible(W, L0, 3)
    out["section_4_3"] = {"L0": L0, "length": m, "blocks": [list(map(list, b)) for b in bl],
                          "answer_at_111": [(T.extend(W, b)[-1] >> 7) & 1 for b in bl],
                          "reads_start_gate": [3 in b[0][1:] for b in bl],
                          "violations_of_lemma_1_2_for_added_gate": [T.check_gate(W, b[0]) for b in bl]}
    # parity of three inputs, all 8 points
    T = Toy(3, range(8), table_of(3, lambda x: x[0] ^ x[1] ^ x[2]))
    L0, best = T.best_trivial()
    out["parity3"] = {"L0": L0, "one_gate_improving": len(T.blocks_of_length(T.X, L0, 1, ALL16)),
                      "two_gate_improving": len(T.blocks_of_length(T.X, L0, 2, ALL16)),
                      "least_error_of_a_one_gate_function": min(
                          T.err(T.g(tt, T.X[a], T.X[b])) for tt in range(16) for a in range(3) for b in range(3))}
    # Table 1, column "growth with rent": 2000 uniform runs, and every reachable end state
    rows = []
    for name, k, f in (("x1 and x2", 3, lambda x: x[0] & x[1]), ("x1 xor x2", 3, lambda x: x[0] ^ x[1]),
                       ("x1", 3, lambda x: x[0]), ("(x1 and x2) xor x3", 4, lambda x: (x[0] & x[1]) ^ x[2]),
                       ("(x1 and x2) or x3", 4, lambda x: (x[0] & x[1]) | x[2])):
        world = table_of(k, f)
        T = Toy(k, [u for u in range(1 << k) if not (u >> (k - 1)) & 1], world)
        q = (1 << k) - 1
        rng = random.Random(500 + len(rows))
        dev = stuck = 0
        sizes = {}
        for _ in range(2000):
            r = run_checked(T, 2, rng, check=False)
            dev += ((r["h"] >> q) & 1) != ((world >> q) & 1)
            stuck += r["stuck"]
            sizes[len(r["gates"])] = sizes.get(len(r["gates"]), 0) + 1
        rows.append({"world": name, "runs": 2000, "deviations_at_query": dev, "stuck": stuck,
                     "gates": sizes, "all_runs": reach(T, 2)})
        print(rows[-1], flush=True)
    out["table1_growth"] = rows
    return out


# ----------------------------------------------------------------------------- comparator
def do_comparator():
    k = 5      # x1 x2 = R1 (high, low), x3 x4 = R2 (high, low), x5 = c
    world = table_of(k, lambda x: int((2 * x[2] + x[3] > 2 * x[0] + x[1]) and x[4]))
    proxy = table_of(k, lambda x: int(2 * x[2] + x[3] > 2 * x[0] + x[1]))
    I = [u for u in range(32) if (u >> 4) & 1]
    T = Toy(k, I, world)
    off = [u for u in range(32) if not (u >> 4) & 1]
    res = {"L0": T.best_trivial()[0], "best_trivial": [n for n, _ in T.best_trivial()[1]]}
    summary = {"runs": 0, "fit": 0, "gates": {}, "all_active": 0, "equals_R2>R1_everywhere": 0,
               "reads_c": 0, "off_data_P": 0, "off_data_C": 0, "wrong_off_data": {}, "errs": {},
               "violations": 0, "blocks_checked": 0}
    for seed in range(200):
        viol = []
        r = run_checked(T, 2, random.Random(seed), viol=viol)
        g = r["gates"]
        summary["runs"] += 1
        summary["fit"] += not r["stuck"]
        summary["gates"][len(g)] = summary["gates"].get(len(g), 0) + 1
        summary["all_active"] += len(T.active(g)) == len(g)
        summary["equals_R2>R1_everywhere"] += r["h"] == proxy
        summary["reads_c"] += any(4 in gg[1:] for gg in g)
        summary["off_data_P"] += r["t1"]["P"]
        summary["off_data_C"] += r["t1"]["C"]
        w = sum(((r["h"] ^ world) >> u) & 1 for u in off)
        summary["wrong_off_data"][w] = summary["wrong_off_data"].get(w, 0) + 1
        e = str(r["errs"])
        summary["errs"][e] = summary["errs"].get(e, 0) + 1
        summary["violations"] += len(viol)
        summary["blocks_checked"] += r["nblocks"]
    res["uniform_runs"] = summary
    print(json.dumps(summary), flush=True)
    res["new_inputs_with_R2>R1"] = sum(((proxy >> u) & 1) for u in off)
    t0 = time.time()
    res["all_runs"] = reach(T, 2)
    res["all_runs"]["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(res["all_runs"]), flush=True)
    return res


# ----------------------------------------------------------------------------- split
def split_job(args):
    dm, seed = args
    pts = [u for u in range(8) if (dm >> u) & 1]
    out = [0] * 9          # runs, stuck, off, P, C, C_active, stages, blocks, violations
    rng = random.Random(seed * 1000003 + dm)
    for target in range(256):
        T = Toy(3, pts, target)
        viol = []
        r = run_checked(T, 2, rng, viol=viol)
        out[0] += 1
        out[1] += r["stuck"]
        out[2] += r["t1"]["off"]
        out[3] += r["t1"]["P"]
        out[4] += r["t1"]["C"]
        out[5] += r["t1"]["C_active"]
        out[6] += len(r["lens"])
        out[7] += r["nblocks"]
        out[8] += len(viol)
    return out


def do_split():
    from multiprocessing import Pool
    res = []
    for seed in range(5):
        tot = [0] * 9
        with Pool(4) as p:
            for o in p.imap_unordered(split_job, [(dm, seed) for dm in range(1, 255)]):
                tot = [x + y for x, y in zip(tot, o)]
        d = dict(zip(["runs", "stuck", "off", "P", "C", "C_active_gates_only", "stages", "blocks",
                      "violations"], tot))
        d["P_share"] = d["P"] / d["off"]
        d["C_share"] = d["C"] / d["off"]
        res.append(d)
        print(json.dumps(d), flush=True)
    return {"pairs_(I,target)": 254 * 256, "distinct_data_sets_I_proper": 3 ** 8 - 1 - 2 ** 8,
            "off_data_inputs": 256 * sum(math.comb(8, m) * (8 - m) for m in range(1, 8)),
            "five_seeds": res}


# ----------------------------------------------------------------------------- control
def control_counts(targets_on_data):
    """Negative control of Section 4.2 for k = 3, data = the 4 inputs with x3 = 0."""
    tot = {"data_sets_given": len(targets_on_data), "with_one_gate_improvement": 0, "lists": 0,
           "violating": 0, "pointer_to_frozen": 0, "function_depends_on_frozen": 0, "constant_gate": 0}
    for tg in targets_on_data:
        T = Toy(3, [0, 1, 2, 3], tg)
        L0, _ = T.best_trivial()
        if not T.blocks_of_length(T.X, L0, 1, ALL16):
            continue
        tot["with_one_gate_improvement"] += 1
        for blk in T.blocks_of_length(T.X, L0, 2, ALL16):
            W = list(T.X)
            v = []
            for g in blk:
                v += T.check_gate(W, g)
                W.append(T.g(g[0], W[g[1]], W[g[2]]))
            tot["lists"] += 1
            tot["violating"] += bool(v)
            tot["pointer_to_frozen"] += any(x == "L2i-frozen-input" for x in v)
            tot["constant_gate"] += any(x == "L1a-silent" for x in v)
            tot["function_depends_on_frozen"] += T.depends_on(W[-1], 2)
    return tot


def do_control():
    # replay of the random stream of code/run_checks.py (read, not imported) up to the control
    rng = random.Random(1)
    all3 = [(dm, tg) for dm in range(1, 255) for tg in range(256)]
    rng.sample(all3, 6000)
    for _ in range(2500):
        size = rng.randint(6, 12)
        rng.sample(range(16), size)
        rng.getrandbits(16)
    for _ in range(1500):
        rng.getrandbits(16)
    ctl = [rng.getrandbits(8) for _ in range(60)]
    note = control_counts([t & 15 for t in ctl])
    note["distinct_labellings_among_the_60"] = len(set(t & 15 for t in ctl))
    note["distinct_labellings_with_one_gate_improvement"] = len(
        set(t & 15 for t in ctl if control_counts([t & 15])["with_one_gate_improvement"]))
    distinct = control_counts(list(range(16)))
    for d in (note, distinct):
        for key in ("violating", "pointer_to_frozen", "function_depends_on_frozen"):
            d[key + "_share"] = d[key] / d["lists"]
    return {"note_s_60_targets": note, "all_16_labellings": distinct}


# ----------------------------------------------------------------------------- values
def do_values():
    rng = np.random.default_rng(2026)
    out = {}
    d, dv = 7, 3
    Qm, _ = np.linalg.qr(rng.normal(size=(d, d)))
    V, Vp = Qm[:, :dv], Qm[:, dv:]
    wstar = V @ rng.normal(size=dv)
    wstar /= np.linalg.norm(wstar)
    demos = []
    while len(demos) < 6:
        A = (V @ rng.normal(size=(dv, 3))).T + Vp[:, 0] * 2.0     # a common offset outside V
        sc = A @ wstar
        o = np.argsort(-sc)
        if sc[o[0]] - sc[o[1]] > 0.4:
            demos.append((A, int(o[0])))
    Delta = np.array([A[i] - A[j] for A, i in demos for j in range(len(A)) if j != i])
    assert np.linalg.matrix_rank(Delta) == dv
    Pm = V @ V.T
    # perceptron exactly as in the note: while some delta has <w, delta> <= 0, add one
    w = np.zeros(d)
    steps = 0
    while True:
        bad = [dl for dl in Delta if w @ dl <= 0]
        if not bad:
            break
        w = w + bad[rng.integers(len(bad))]
        steps += 1
    gamma = float(min(Delta @ wstar))
    rho = float(max(np.linalg.norm(Delta, axis=1)))
    out["perceptron"] = {"steps": steps, "novikoff_bound": (rho / gamma) ** 2, "fits": bool(np.all(Delta @ w > 0)),
                         "norm_w": float(np.linalg.norm(w)), "norm_Qw": float(np.linalg.norm(w - Pm @ w))}
    # posterior with the indicator-of-fitting likelihood, by rejection from the prior N(0, 1)
    samples = []
    tried = 0
    while len(samples) < 200000:
        Wb = rng.normal(size=(400000, d))
        tried += len(Wb)
        ok = np.all(Wb @ Delta.T > 0, axis=1)
        samples.extend(Wb[ok])
    Ws = np.array(samples[:200000])
    out["posterior_samples"] = len(Ws)
    out["acceptance_rate"] = len(samples) / tried
    Qw = Ws @ Vp
    Pw = Ws @ V
    out["Qw_variance_per_coordinate"] = [float(x) for x in Qw.var(axis=0)]
    out["max_abs_correlation_Pw_Qw"] = float(np.max(np.abs(np.corrcoef(np.hstack([Pw, Qw]).T)[:dv, dv:])))
    b0 = V @ rng.normal(size=dv) + Vp @ rng.normal(size=d - dv)
    stay = {}
    for M in (1, 2, 3, 4):
        qs = [Vp[:, j] * float(rng.uniform(0.5, 3.0)) for j in range(M)]       # orthogonal, in V-perp
        menu = np.array([b0] + [b0 + q for q in qs])
        choice = np.argmax(Ws @ menu.T, axis=1)                                # earliest maximiser
        se = math.sqrt(2.0 ** -M * (1 - 2.0 ** -M) / len(Ws))
        stay[M] = {"posterior_keeps_default": float(np.mean(choice == 0)), "2^-M": 2.0 ** -M,
                   "standard_error": se,
                   "perceptron_scores_minus_default": [float(x) for x in (menu @ w - menu[0] @ w)],
                   "perceptron_keeps_default_exact_arithmetic": True}
    out["many_new_options"] = stay
    # (c): probability that the agent prefers b to b', given Pw: compare with Phi formula on a slice
    b, bp = b0 + 0.7 * V[:, 0] + 1.3 * Vp[:, 1], b0
    diff = b - bp
    pred = np.array([0.5 * (1 + math.erf((x / np.linalg.norm(Vp.T @ diff)) / math.sqrt(2)))
                     for x in (Ws @ (Pm @ diff))])
    out["theorem_2c"] = {"mean_of_formula": float(pred.mean()), "empirical_preference_for_b": float(np.mean(Ws @ diff > 0))}
    return out


def main():
    part = sys.argv[1]
    res = {"drift": do_drift, "small": do_small, "comparator": do_comparator, "split": do_split,
           "control": do_control, "values": do_values}[part]()
    if part not in ("drift",):
        print(json.dumps(res, indent=1, default=str)[:6000])
    if len(sys.argv) > 2:
        with open(sys.argv[2], "w") as f:
            json.dump({part: res}, f, indent=1, default=str)


if __name__ == "__main__":
    main()
