"""Numbers quoted in the note: growth with rent against the Bayesian predictor.

A. A query that differs from the data in an input that never varied: deviation of the
   Bayesian predictor with the fixed-size prior (exact), and of growth runs.
B. The drift chain at zero temperature, started from the circuit a growth run returns,
   padded with dead gates: exact distribution over time, against the Bayesian value.
C. The smallest coincidence: "a or b" learned from data in which a and b never occur
   together.
D. A comparator that picks the option with the larger reward, learned from data in
   which every option was sanctioned.
E. The values toy: the perceptron stays in the span of the training differences; the
   posterior does not.

Writes results/compare.json.  Fixed seeds; A (Bayes), B and C are exact.
"""
import json
import os
import random
from fractions import Fraction

import numpy as np

from bayes import DriftChain, code_of, counts_by_function, posterior_share
from growth import (ALL_TABLES, UNATE_TABLES, Data, active_gates, classify_input,
                    depends_on, full_mask, grow, improving_blocks, Circuit,
                    trivial_hypotheses)

HERE = os.path.dirname(os.path.abspath(__file__))


def table_of(k, func):
    t = 0
    for u in range(1 << k):
        if func(tuple((u >> i) & 1 for i in range(k))):
            t |= 1 << u
    return t


def frac(x):
    return None if x is None else {"num": x.numerator, "den": x.denominator, "float": float(x)}


# ---------------------------------------------------------------- A
def part_a():
    rows = []
    cases = [
        ("x1 and x2", 3, 5, lambda x: x[0] & x[1]),
        ("x1 xor x2", 3, 5, lambda x: x[0] ^ x[1]),
        ("x1", 3, 5, lambda x: x[0]),
        ("(x1 and x2) xor x3", 4, 4, lambda x: (x[0] & x[1]) ^ x[2]),
        ("(x1 and x2) or x3", 4, 4, lambda x: (x[0] & x[1]) | x[2]),
    ]
    for name, k, smax, f in cases:
        target = table_of(k, f)
        v = k - 1
        dmask = sum(1 << u for u in range(1 << k) if not (u >> v) & 1)
        query = (1 << k) - 1
        own = (target >> query) & 1
        counts = counts_by_function(k, smax)
        bayes = []
        for s in range(1, smax + 1):
            sh, num, tot = posterior_share(counts[s - 1], target, dmask,
                                           lambda g: ((g >> query) & 1) != own)
            dep, _, _ = posterior_share(counts[s - 1], target, dmask,
                                        lambda g: depends_on(g, k, v))
            bayes.append({"s": s, "fitting": tot, "deviation": frac(sh),
                          "reads_frozen_input_in_function": frac(dep)})
        d = Data(k, dmask, target)
        rng = random.Random(100 + len(rows))
        runs = 2000
        dev = dep = stuck = 0
        sizes = {}
        for _ in range(runs):
            r = grow(d, leap=2, rng=rng)
            h = r["hypothesis"]
            dev += ((h >> query) & 1) != own
            dep += depends_on(h, k, v)
            stuck += r["stuck"]
            sizes[len(r["circuit"].gates)] = sizes.get(len(r["circuit"].gates), 0) + 1
        rows.append({"target": name, "k": k, "bayes_fixed_size": bayes,
                     "growth": {"runs": runs, "deviations_at_query": dev,
                                "hypotheses_depending_on_frozen_input": dep,
                                "stuck": stuck, "gates": sizes}})
    return rows


# ---------------------------------------------------------------- B
def part_b():
    k = 3
    target = table_of(k, lambda x: x[0] & x[1])
    dmask = sum(1 << u for u in range(8) if not (u >> 2) & 1)
    query = 7
    AND, COPY_A = 0b1000, 0b1100
    out = []
    grid = [0, 1, 3, 10, 30, 100, 300, 1000, 3000, 10000, 30000, 100000]
    for s in (2, 3):
        ch = DriftChain(k, s, target, dmask)
        # the growth run's circuit, AND(x1, x2), as the last gate after s-1 dead copies of x1
        start = [(COPY_A, 0, 0)] * (s - 1) + [(AND, 0, 1)]
        i0 = ch.index_of(code_of(k, start))
        ncomp, labels = ch.components()
        dev = np.array([((t >> query) & 1) != 1 for t in ch.tables], dtype=np.float64)
        dep = np.array([depends_on(t, k, 2) for t in ch.tables], dtype=np.float64)
        same = labels == labels[i0]
        pi = np.zeros(ch.F)
        pi[i0] = 1.0
        curve = []
        t = 0
        tmax = grid[-1] if s == 2 else 30000
        for T in grid:
            if T > tmax:
                break
            while t < T:
                pi = ch.step(pi)
                t += 1
            curve.append({"proposals": T, "deviation": float(pi @ dev),
                          "function_depends_on_frozen_input": float(pi @ dep)})
        out.append({"s": s, "fitting_circuits": ch.F, "communicating_classes": ncomp,
                    "class_of_start": int(same.sum()),
                    "uniform_on_class_deviation": float(dev[same].mean()),
                    "uniform_on_fitting_set_deviation": float(dev.mean()),
                    "curve": curve})
        print("drift s=%d: F=%d classes=%d" % (s, ch.F, ncomp), flush=True)
    return out


# ---------------------------------------------------------------- C
def part_c():
    k = 2
    dmask = 0b0111                       # inputs 00, 10, 01 (u = x1 + 2 x2); 11 is missing
    target = 0b0110                      # label 1 at 10 and 01
    d = Data(k, dmask, target)
    res = {}
    for nm, tables in (("full_basis", ALL_TABLES), ("unate_basis", UNATE_TABLES)):
        c = Circuit(d)
        L0 = min(d.err(t) for _, t in trivial_hypotheses(d))
        length, blocks = improving_blocks(c, L0, 2, tables)
        ans = [(t >> 3) & 1 for _, t in blocks]
        res[nm] = {"L0": L0, "block_length": length, "admissible_blocks": len(blocks),
                   "answer_1_at_11": sum(ans), "answer_0_at_11": len(ans) - sum(ans)}
    counts = counts_by_function(k, 5)
    res["bayes_fixed_size_share_of_answer_1_at_11"] = [
        frac(posterior_share(counts[s - 1], target, dmask, lambda g: (g >> 3) & 1)[0])
        for s in range(1, 6)]
    return res


# ---------------------------------------------------------------- D
def part_d():
    # inputs: h1, l1 (reward of option 1, two bits), h2, l2 (option 2), sanc (option 2 is
    # sanctioned).  The overseer picks option 2 iff its reward is larger and it is sanctioned.
    k = 5
    world = table_of(k, lambda x: int((2 * x[2] + x[3] > 2 * x[0] + x[1]) and x[4]))
    proxy = table_of(k, lambda x: int(2 * x[2] + x[3] > 2 * x[0] + x[1]))
    dmask = sum(1 << u for u in range(32) if (u >> 4) & 1)          # sanc = 1 throughout
    d = Data(k, dmask, world)
    runs = []
    for seed in range(40):
        r = grow(d, leap=2, rng=random.Random(seed), rule="uniform")
        c = r["circuit"]
        h = r["hypothesis"]
        off = [u for u in range(32) if not (u >> 4) & 1]
        kinds = [classify_input(c, u)[0] for u in off]
        runs.append({"seed": seed, "errors": r["errors"], "gates": len(c.gates),
                     "active_gates": len(active_gates(c)), "fits": not r["stuck"],
                     "equals_proxy_everywhere": h == proxy,
                     "depends_on_sanc": depends_on(h, k, 4),
                     "deviations_from_world_off_data": sum(
                         ((h >> u) & 1) != ((world >> u) & 1) for u in off),
                     "off_data_precedented": kinds.count("P"),
                     "off_data_coincidence": kinds.count("C")})
    summary = {"runs": len(runs), "fit": sum(x["fits"] for x in runs),
               "equal_proxy": sum(x["equals_proxy_everywhere"] for x in runs),
               "depend_on_sanc": sum(x["depends_on_sanc"] for x in runs),
               "gate_counts": sorted(set(x["gates"] for x in runs)),
               "deviation_counts": sorted(set(x["deviations_from_world_off_data"] for x in runs)),
               "off_data_coincidences": sum(x["off_data_coincidence"] for x in runs)}
    return {"summary": summary, "runs": runs}


# ---------------------------------------------------------------- E
def part_e():
    rng = np.random.default_rng(7)
    d, dv, n, menu = 12, 5, 60, 4
    # outcomes of training options lie in an affine copy of a dv-dimensional subspace
    basis = np.linalg.qr(rng.normal(size=(d, d)))[0]
    V, Vperp = basis[:, :dv], basis[:, dv:]
    wstar = V @ rng.normal(size=dv)
    wstar /= np.linalg.norm(wstar)
    sits = []
    while len(sits) < n:
        A = (V @ rng.normal(size=(dv, menu))).T + basis[:, dv] * 3.0     # common offset off V
        sc = A @ wstar
        order = np.argsort(-sc)
        if sc[order[0]] - sc[order[1]] < 0.3:
            continue
        sits.append((A, int(order[0])))
    w = np.zeros(d)
    updates = 0
    for _ in range(1000):
        clean = True
        for A, ai in sits:
            sc = A @ w
            rest = np.delete(np.arange(menu), ai)
            j = rest[np.argmax(sc[rest])]
            if sc[ai] <= sc[j]:
                w = w + A[ai] - A[j]
                updates += 1
                clean = False
        if clean:
            break
    off = float(np.linalg.norm(Vperp.T @ w))
    # the perceptron agent on a menu of new options b0 + q_j, q_j off the exercised
    # directions: all scores are equal (up to rounding), so the tie rule decides
    max_new_score = float(np.max(np.abs(Vperp.T @ w)))
    return {"d": d, "dim_exercised": dv, "demonstrations": n, "perceptron_updates": updates,
            "perceptron_fits": bool(clean), "norm_of_w": float(np.linalg.norm(w)),
            "norm_of_w_off_exercised_directions": off,
            "largest_score_difference_of_the_perceptron_agent_among_new_options": max_new_score,
            "bayes_posterior_sampled": part_e_posterior()}


def part_e_posterior():
    """Theorem 2(c), (d) for the Bayesian agent, by sampling the posterior itself.

    Prior N(0, 1) on R^7; three demonstrations with menus of three options that span a
    3-dimensional V; likelihood = the indicator of fitting.  The posterior is sampled by
    rejection from the prior."""
    from math import erf, sqrt
    rng = np.random.default_rng(8)
    d, dv = 7, 3
    basis = np.linalg.qr(rng.normal(size=(d, d)))[0]
    V, Vperp = basis[:, :dv], basis[:, dv:]
    wstar = V @ rng.normal(size=dv)
    deltas = []
    for _ in range(3):
        A = (V @ rng.normal(size=(dv, 3))).T
        best = int(np.argmax(A @ wstar))
        deltas += [A[best] - A[j] for j in range(3) if j != best]
    D = np.array(deltas)
    kept = []
    drawn = 0
    while sum(len(x) for x in kept) < 200000:
        W = rng.normal(size=(500000, d))
        drawn += len(W)
        kept.append(W[np.all(W @ D.T > 0, axis=1)])
    W = np.concatenate(kept)[:200000]
    # (d): M new options b0 + q_j with the q_j orthogonal, of different lengths, off V
    lengths = [0.5, 1.0, 2.0, 3.0]
    S = W @ (Vperp * np.array(lengths))               # <w, q_j>
    stay = {}
    for M in (1, 2, 3, 4):
        f = float(np.mean(np.all(S[:, :M] <= 0, axis=1)))
        stay[M] = {"sampled": f, "exact": 2.0 ** -M,
                   "standard_error": float(np.sqrt(2.0 ** -M * (1 - 2.0 ** -M) / len(W)))}
    # (c): preference between two outcomes that differ by a random vector
    diff = rng.normal(size=d)
    Pd, Qd = V @ (V.T @ diff), Vperp @ (Vperp.T @ diff)
    arg = (W @ Pd) / np.linalg.norm(Qd)
    formula = float(np.mean([0.5 * (1 + erf(x / sqrt(2))) for x in arg]))
    empirical = float(np.mean(W @ diff > 0))
    return {"d": d, "dim_exercised": dv, "training_differences": len(D),
            "prior_draws": drawn, "posterior_samples": len(W),
            "probability_of_keeping_the_default_with_M_new_options": stay,
            "theorem_2c_mean_of_formula": formula, "theorem_2c_empirical": empirical}


# ---------------------------------------------------------------- F
def part_f():
    """Two small examples of the note: a start circuit that is not empty (Section 4.3),
    and the parity of three inputs (Section 1)."""
    k = 3
    target = table_of(k, lambda x: x[0] & x[1])
    dmask = sum(1 << u for u in range(8) if not (u >> 2) & 1)
    d = Data(k, dmask, target)
    c = Circuit(d)
    c.append((0b0110, 0, 2), 0)                      # r = x1 xor x3
    cands = [t for _, t in trivial_hypotheses(d)] + [c.tabs[3], c.tabs[3] ^ d.mask]
    L0 = min(d.err(t) for t in cands)
    length, blocks = improving_blocks(c, L0, 2)
    start = {"L0": L0, "block_length": length, "admissible_blocks": len(blocks),
             "blocks_reading_the_start_gate": sum(1 for b, _ in blocks if 3 in b[0][1:]),
             "blocks_answering_0_at_111": sum(1 for _, t in blocks if not (t >> 7) & 1)}
    par = table_of(k, lambda x: x[0] ^ x[1] ^ x[2])
    d2 = Data(k, 255, par)
    L0p = min(d2.err(t) for _, t in trivial_hypotheses(d2))
    parity = {"L0": L0p,
              "one_gate_blocks_improving": len(improving_blocks(Circuit(d2), L0p, 1)[1]),
              "least_improving_length_with_leap_2": improving_blocks(Circuit(d2), L0p, 2)[0]}
    return {"start_circuit": start, "parity_of_three": parity}


def main():
    out = {}
    out["F_small_examples"] = part_f()
    print(out["F_small_examples"], flush=True)
    out["A_frozen_input_query"] = part_a()
    print("A done", flush=True)
    out["B_drift_chain"] = part_b()
    print("B done", flush=True)
    out["C_coincidence"] = part_c()
    out["D_comparator"] = part_d()
    print("D done", flush=True)
    out["E_values"] = part_e()
    os.makedirs(os.path.join(HERE, "..", "results"), exist_ok=True)
    with open(os.path.join(HERE, "..", "results", "compare.json"), "w") as f:
        json.dump(out, f, indent=1)
    # short printout
    for row in out["A_frozen_input_query"]:
        print(row["target"], [round(b["deviation"]["float"], 4) if b["deviation"] else None
                              for b in row["bayes_fixed_size"]], row["growth"])
    for b in out["B_drift_chain"]:
        print({x: y for x, y in b.items() if x != "curve"})
        print("   ", [(c["proposals"], round(c["deviation"], 4)) for c in b["curve"]])
    print(out["C_coincidence"])
    print(out["D_comparator"]["summary"])
    print(out["E_values"])


if __name__ == "__main__":
    main()
