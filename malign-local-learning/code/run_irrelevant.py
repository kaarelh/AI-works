"""Checks for Part II of the note: inputs that the data show to be irrelevant.

The inputs are split into y-coordinates (the first ky) and z-coordinates (the rest).
"Product data": the data points are I_Y x I_Z and the labels depend on y only.

(A) Theorem 3: on product data no admissible block of any stage has a pointer to a
    z-coordinate.  Plain, weighted (product weights) and threshold runs, leap 1 and 2,
    full and unate tables.  Every admissible block of every stage is checked.
(B) Controls, in each of which Theorem 3 must fail: data that are not a product; labels
    that depend on z; improving two-gate lists when one gate improves (no "shortest
    first"); one-gate blocks with at most as many errors (no strict improvement).
(C) Table 2: the Bayesian predictor with the fixed-size prior on product data in which
    two z-coordinates never were 1 together, at the query where both are 1.
(D) Fewest gates: on product data, every fitting circuit of the least size (two gates)
    has no pointer to a z-coordinate.
(E) Leanness is not enough: a lean circuit that fits product data and depends on z;
    and a search for the smallest such circuit.
(F) Finite samples from a product distribution: how often a run reads z, by sample
    size and threshold; and Proposition 9 (leap 1, threshold above twice the distance of
    the sample from a product).
(G) The comparator of Section 5 with two decoy bits that the overseer ignores.
(H) Pruning: every circuit can be made lean on I without changing it on I.
(I) Several outputs on one shared circuit.
(J) Theorem 3 with noisy labels (the counts of the two labels at (y, z) are n0(y) q(z)
    and n1(y) q(z)), and with fresh product data at each stage.
(K) Three small examples that the third referee report asked for: a run without a
    gate whose h0 is a z-coordinate; two outputs whose joint pattern is new; and an
    output that depends on z, after which a block for another output points to z.

The sampling parts (F) run in worker processes, one seed per cell, so the output does
not depend on the number of cores.  Writes results/irrelevant.json.
"""
import json
import multiprocessing
import os
import random
import time
from fractions import Fraction

from bayes import counts_by_function, enumerate_fitting, posterior_share
from growth import (ALL_TABLES, UNATE_TABLES, Circuit, Data, check_block, classify_input,
                    depends_on, full_mask, gate, improving_blocks, input_tables, popcount,
                    seen_pairs, trivial_hypotheses)
from run_variants import WeightedData, lean_on

HERE = os.path.dirname(os.path.abspath(__file__))


def frac(x):
    return None if x is None else {"num": x.numerator, "den": x.denominator, "float": float(x)}


def table_of(k, func):
    t = 0
    for u in range(1 << k):
        if func(tuple((u >> i) & 1 for i in range(k))):
            t |= 1 << u
    return t


def product_mask(ky, IY, IZ):
    m = 0
    for y in IY:
        for z in IZ:
            m |= 1 << (y | (z << ky))
    return m


def lift(ky, kz, f):
    """Truth table on ky + kz inputs of a function f (a table on ky inputs) of y alone."""
    t = 0
    for u in range(1 << (ky + kz)):
        if (f >> (u & ((1 << ky) - 1))) & 1:
            t |= 1 << u
    return t


def reads_z(block, ky, k):
    return any(ky <= p < k for g in block for p in g[1:])


def depends_on_z(table, ky, k):
    return any(depends_on(table, k, i) for i in range(ky, k))


# ---------------------------------------------------------------- A, B
def random_product(ky, kz, rng):
    IY = [y for y in range(1 << ky) if rng.random() < 0.75] or [rng.randrange(1 << ky)]
    IZ = [z for z in range(1 << kz) if rng.random() < 0.6] or [rng.randrange(1 << kz)]
    return IY, IZ


def growth_family(ky, kz, n_sets, leap, seed, mode="product", weighted=False, theta=1,
                  tables=ALL_TABLES, lemma_checks=False):
    """Uniform growth runs; every admissible block is checked for pointers to z.

    mode: "product" (Theorem 3 applies), "not_product" (some data points removed),
    "z_relevant" (the label also depends on the first z-coordinate)."""
    rng = random.Random(seed)
    k = ky + kz
    tot = {"ky": ky, "kz": kz, "leap": leap, "mode": mode, "weighted": weighted,
           "theta": theta, "tables": len(tables), "data_sets": 0,
           "data_sets_with_a_z_value_off_the_data": 0, "stages": 0,
           "admissible_blocks_checked": 0, "blocks_with_a_pointer_to_z": 0,
           "lemma_violations": 0,
           "data_sets_where_a_z_coordinate_ties_for_h0": 0,
           "of_them_with_the_two_constants_tied_at_the_least_error": 0,
           "runs_with_a_block": 0, "hypotheses_depending_on_z": 0, "fit": 0, "stuck": 0}
    for _ in range(n_sets):
        IY, IZ = random_product(ky, kz, rng)
        f = rng.getrandbits(1 << ky)
        target = lift(ky, kz, f)
        if mode == "z_relevant":
            target = table_of(k, lambda x: ((f >> sum(x[i] << i for i in range(ky))) & 1)
                              ^ (x[ky] & x[0]))
        dmask = product_mask(ky, IY, IZ)
        if mode == "not_product":
            pts = [u for u in range(1 << k) if (dmask >> u) & 1]
            drop = [u for u in pts if rng.random() < 0.3]
            if 0 < len(drop) < len(pts):
                for u in drop:
                    dmask &= ~(1 << u)
        if weighted:
            p = {y: rng.randint(1, 3) for y in IY}
            q = {z: rng.randint(1, 3) for z in IZ}
            w = {y | (z << ky): p[y] * q[z] for y in IY for z in IZ}
            d = WeightedData(k, dmask, target, w)
        else:
            d = Data(k, dmask, target)
        tot["data_sets"] += 1
        tot["data_sets_with_a_z_value_off_the_data"] += len(IZ) < (1 << kz)
        triv = trivial_hypotheses(d)
        cur = min(d.err(t) for _, t in triv)
        ztabs = set()
        for i in range(ky, k):
            ztabs.add(d.inputs[i])
            ztabs.add(d.inputs[i] ^ d.mask)
        z_ties = any(d.err(t) == cur and t in ztabs for _, t in triv)
        tot["data_sets_where_a_z_coordinate_ties_for_h0"] += z_ties
        tot["of_them_with_the_two_constants_tied_at_the_least_error"] += (
            z_ties and d.err(0) == cur and d.err(d.mask) == cur)
        circ = Circuit(d)
        hyp = None
        while cur > 0:
            bound = cur - theta + 1                 # err < bound  is  err <= cur - theta
            length, blocks = improving_blocks(circ, bound, leap, tables)
            if not blocks:
                break
            tot["stages"] += 1
            for blk, _ in blocks:
                tot["admissible_blocks_checked"] += 1
                tot["blocks_with_a_pointer_to_z"] += reads_z(blk, ky, k)
                if lemma_checks:
                    tot["lemma_violations"] += bool(check_block(circ, blk, bound))
            blk, hyp = rng.choice(blocks)
            for g in blk:
                circ.append(g, 0)
            cur = d.err(hyp)
        if hyp is not None:
            tot["runs_with_a_block"] += 1
            tot["hypotheses_depending_on_z"] += depends_on_z(hyp, ky, k)
        tot["fit"] += cur == 0
        tot["stuck"] += cur > 0
    return tot


def control_slack(ky, kz, n_sets, seed):
    """Product data on which one gate improves: every improving list of exactly two gates."""
    rng = random.Random(seed)
    k = ky + kz
    tot = {"data_sets_with_a_one_gate_improvement": 0, "two_gate_improving_lists": 0,
           "lists_with_a_pointer_to_z": 0, "lists_whose_function_depends_on_z": 0}
    while tot["data_sets_with_a_one_gate_improvement"] < n_sets:
        IY, IZ = random_product(ky, kz, rng)
        if len(IZ) < 2:
            continue
        d = Data(k, product_mask(ky, IY, IZ), lift(ky, kz, rng.getrandbits(1 << ky)))
        c = Circuit(d)
        L0 = min(d.err(t) for _, t in trivial_hypotheses(d))
        n = k
        if not any(d.err(gate(tt, c.tabs[a], c.tabs[b], d.mask)) < L0
                   for tt in ALL_TABLES for a in range(n) for b in range(n)):
            continue
        tot["data_sets_with_a_one_gate_improvement"] += 1
        for tt1 in ALL_TABLES:
            for a1 in range(n):
                for b1 in range(n):
                    t1 = gate(tt1, c.tabs[a1], c.tabs[b1], d.mask)
                    w = c.tabs + [t1]
                    for tt2 in ALL_TABLES:
                        for a2 in range(n + 1):
                            for b2 in range(n + 1):
                                t2 = gate(tt2, w[a2], w[b2], d.mask)
                                if d.err(t2) >= L0:
                                    continue
                                tot["two_gate_improving_lists"] += 1
                                tot["lists_with_a_pointer_to_z"] += reads_z(
                                    ((tt1, a1, b1), (tt2, a2, b2)), ky, k)
                                tot["lists_whose_function_depends_on_z"] += depends_on_z(
                                    t2, ky, k)
    return tot


def control_nonstrict(ky, kz, n_sets, seed):
    """Product data: one-gate blocks with at most as many errors as the best trivial one."""
    rng = random.Random(seed)
    k = ky + kz
    tot = {"data_sets": 0, "one_gate_blocks_with_error_at_most_L0": 0,
           "with_a_pointer_to_z": 0, "whose_function_depends_on_z": 0}
    while tot["data_sets"] < n_sets:
        IY, IZ = random_product(ky, kz, rng)
        if len(IZ) < 2:
            continue
        d = Data(k, product_mask(ky, IY, IZ), lift(ky, kz, rng.getrandbits(1 << ky)))
        c = Circuit(d)
        L0 = min(d.err(t) for _, t in trivial_hypotheses(d))
        tot["data_sets"] += 1
        _, blocks = improving_blocks(c, L0 + 1, 1)
        for blk, t in blocks:
            tot["one_gate_blocks_with_error_at_most_L0"] += 1
            tot["with_a_pointer_to_z"] += reads_z(blk, ky, k)
            tot["whose_function_depends_on_z"] += depends_on_z(t, ky, k)
    return tot


# ---------------------------------------------------------------- C
def bayes_table(smax=4):
    """k = 4, y = (x1, x2), z = (x3, x4).  Data: the 12 inputs at which x3 and x4 are not
    both 1.  Query: x3 = x4 = 1.  Posterior under the fixed-size prior mu_s."""
    k, ky = 4, 2
    dmask = sum(1 << u for u in range(16) if (u >> 2) != 3)
    counts = counts_by_function(k, smax)
    rows = []
    cases = [("x1 and x2", lambda x: x[0] & x[1]),
             ("x1 xor x2", lambda x: x[0] ^ x[1]),
             ("x1", lambda x: x[0]),
             ("0 (constant)", lambda x: 0)]
    off = [u for u in range(16) if (u >> 2) == 3]
    query = 15
    for name, f in cases:
        target = table_of(k, f)
        own = (target >> query) & 1
        per_s = []
        for s in range(1, smax + 1):
            dev, _, fitting = posterior_share(counts[s - 1], target, dmask,
                                              lambda g: ((g >> query) & 1) != own)
            anyq, _, _ = posterior_share(counts[s - 1], target, dmask,
                                         lambda g: any(((g ^ target) >> u) & 1 for u in off))
            dep, _, _ = posterior_share(counts[s - 1], target, dmask,
                                        lambda g: depends_on_z(g, ky, k))
            per_s.append({"s": s, "fitting_circuits": fitting,
                          "other_answer_at_the_query": frac(dev),
                          "other_answer_at_some_input_with_x3_x4_both_1": frac(anyq),
                          "function_depends_on_z": frac(dep)})
        d = Data(k, dmask, target)
        rng = random.Random(7)
        runs, dev, dep, stuck, zblocks, blocks_seen = 500, 0, 0, 0, 0, 0
        for _ in range(runs):
            triv = trivial_hypotheses(d)
            cur = min(d.err(t) for _, t in triv)
            hyp = rng.choice([t for _, t in triv if d.err(t) == cur])
            circ = Circuit(d)
            while cur > 0:
                length, blocks = improving_blocks(circ, cur, 2)
                if not blocks:
                    break
                blocks_seen += len(blocks)
                zblocks += sum(reads_z(b, ky, k) for b, _ in blocks)
                blk, hyp = rng.choice(blocks)
                for g in blk:
                    circ.append(g, 0)
                cur = d.err(hyp)
            stuck += cur > 0
            dev += any(((hyp ^ target) >> u) & 1 for u in off)
            dep += depends_on_z(hyp, ky, k)
        rows.append({"world": name, "bayes_fixed_size": per_s,
                     "growth": {"runs": runs, "stuck": stuck,
                                "admissible_blocks_seen": blocks_seen,
                                "admissible_blocks_with_a_pointer_to_z": zblocks,
                                "runs_with_another_answer_where_x3_x4_both_1": dev,
                                "hypotheses_depending_on_z": dep}})
    return rows


# ---------------------------------------------------------------- D
def fewest_gates():
    """k = 5, y = (x1, x2, x3), z = (x4, x5); data: all y, and z not 11 (24 points).
    For every function f of y that no circuit of at most one gate fits but some circuit
    of two gates fits: does any fitting two-gate circuit have a pointer to z?"""
    k, ky = 5, 3
    mask = full_mask(k)
    ins = input_tables(k)
    dmask = product_mask(ky, range(8), [0, 1, 2])
    # functions on the data reachable with no gate or one gate
    easy = {0, dmask}
    for t in ins:
        easy.add(t & dmask)
        easy.add((t ^ mask) & dmask)
    for tt in range(16):
        for a in range(k):
            for b in range(k):
                easy.add(gate(tt, ins[a], ins[b], mask) & dmask)
    by_restriction = {}          # restriction to the data -> [circuits, circuits pointing to z]
    for tt1 in range(16):
        for a1 in range(k):
            for b1 in range(k):
                g1 = gate(tt1, ins[a1], ins[b1], mask)
                w = ins + [g1]
                z1 = a1 >= ky or b1 >= ky
                for tt2 in range(16):
                    for a2 in range(k + 1):
                        for b2 in range(k + 1):
                            r = gate(tt2, w[a2], w[b2], mask) & dmask
                            e = by_restriction.setdefault(r, [0, 0])
                            e[0] += 1
                            # a pointer to z in a gate that the output reads
                            uses1 = a2 == k or b2 == k
                            z2 = ky <= a2 < k or ky <= b2 < k
                            e[1] += z2 or (uses1 and z1)
    tot = {"functions_of_y_needing_exactly_two_gates": 0, "fitting_two_gate_circuits": 0,
           "of_them_with_a_pointer_to_z_in_a_gate_the_output_reads": 0}
    for f in range(256):
        r = lift(ky, k - ky, f) & dmask
        if r in easy or r not in by_restriction:
            continue
        tot["functions_of_y_needing_exactly_two_gates"] += 1
        tot["fitting_two_gate_circuits"] += by_restriction[r][0]
        tot["of_them_with_a_pointer_to_z_in_a_gate_the_output_reads"] += by_restriction[r][1]
    return tot


# ---------------------------------------------------------------- E
def lean_but_reads_z():
    """k = 4, y = (x1, x2), z = (x3, x4); data: z not 11; world x1 and x2.

    A lean circuit of four unate gates that fits and depends on z, and a search of all
    lean circuits of at most four gates (as lists of gate functions)."""
    k, ky = 4, 2
    mask = full_mask(k)
    dmask = sum(1 << u for u in range(16) if (u >> 2) != 3)
    target = table_of(k, lambda x: x[0] & x[1])
    d = Data(k, dmask, target)
    AND, OR = 0b1000, 0b1110
    # wires: 0..3 inputs; 4: p = x1 or x3; 5: q = x1 or x4; 6: r = x2 and p; 7: h = q and r
    gates = [(OR, 0, 2), (OR, 0, 3), (AND, 1, 4), (AND, 5, 6)]
    c = Circuit(d)
    for g in gates:
        c.append(g, 0)
    h = c.tabs[-1]
    differs = [u for u in range(16) if ((h ^ target) >> u) & 1]
    example = {"gates": gates, "lean_violations": lean_on(c, dmask),
               "all_tables_unate": all(g[0] in UNATE_TABLES for g in gates),
               "gates_that_see_all_four_pairs": sum(
                   len(seen_pairs(c.tabs[a], c.tabs[b], dmask)) == 4 for _, a, b in gates),
               "errors_on_the_data": d.err(h),
               "depends_on_z": depends_on_z(h, ky, k),
               "inputs_where_it_differs_from_the_world": [
                   format(u, "04b")[::-1] for u in differs],
               "type_of_those_inputs": [classify_input(c, u)[0] for u in differs]}
    # search: lean circuits of at most 4 gates whose last gate fits and depends on z
    found = {1: 0, 2: 0, 3: 0, 4: 0}
    found_unate = {1: 0, 2: 0, 3: 0, 4: 0}
    lean_fitting = {1: 0, 2: 0, 3: 0, 4: 0}

    def rec(tabs, unate, depth):
        n = len(tabs)
        seen = set()
        for a in range(n):
            for b in range(a + 1, n):
                for tt in range(16):
                    t = gate(tt, tabs[a], tabs[b], mask)
                    if t in seen:
                        continue
                    seen.add(t)
                    r = t & dmask
                    if r in (0, dmask):
                        continue
                    if any(((t ^ w) & dmask) in (0, dmask) for w in tabs):
                        continue
                    size = n - k + 1
                    un = unate and tt in UNATE_TABLES
                    if (t ^ target) & dmask == 0:
                        lean_fitting[size] += 1
                        if depends_on_z(t, ky, k):
                            found[size] += 1
                            found_unate[size] += un
                    if depth > 1:
                        rec(tabs + [t], un, depth - 1)

    rec(list(input_tables(k)), True, 4)
    return {"example_with_four_gates": example,
            "search_note": "lean circuits counted once per list of gate functions "
                           "(pointers a < b, one table per function)",
            "lean_fitting_circuits_by_size": lean_fitting,
            "of_them_depending_on_z": found,
            "of_them_depending_on_z_with_unate_tables_only": found_unate}


# ---------------------------------------------------------------- F
def draw_sample(ky, kz, IZ, N, rng):
    """N draws with replacement: y uniform on all values, z uniform on IZ, independent."""
    w = {}
    for _n in range(N):
        u = rng.randrange(1 << ky) | (rng.choice(IZ) << ky)
        w[u] = w.get(u, 0) + 1
    return w


def distance_from_product(ky, w, N):
    """Total variation distance between the sample and the product of its two marginals,
    as a Fraction."""
    py, pz = {}, {}
    for u, c in w.items():
        y, z = u & ((1 << ky) - 1), u >> ky
        py[y] = py.get(y, 0) + c
        pz[z] = pz.get(z, 0) + c
    tv = Fraction(0)
    for y, cy in py.items():
        for z, cz in pz.items():
            tv += abs(Fraction(w.get(y | (z << ky), 0), N) - Fraction(cy * cz, N * N))
    return tv / 2


def finite_sample_cell(args):
    """One cell of Table 3.  k = 5, y = (x1, x2, x3), z = (x4, x5).  N draws from a
    product distribution: y uniform, z uniform on {00, 01, 10}.  Labels by a random
    function of y.  err counts draws.  The value z = 11 never occurs.

    h0: a constant if a constant is among the trivial hypotheses with the least error,
    and otherwise one of them drawn uniformly."""
    N, theta, runs, seed, leap = args
    ky, kz, IZ = 3, 2, [0, 1, 2]
    k = ky + kz
    mask = full_mask(k)
    off = [u for u in range(1 << k) if (u >> ky) == 3]
    rng = random.Random(seed)
    cell = {"N": N, "theta": theta, "leap": leap, "runs": runs, "seed": seed,
            "samples_in_which_every_pair_y_z_occurs": 0,
            "runs_with_a_gate_reading_z": 0,
            "runs_whose_hypothesis_depends_on_z": 0,
            "runs_with_another_answer_at_some_input_with_z_11": 0,
            "runs_that_fit_with_another_answer_at_z_11": 0,
            "runs_whose_h0_is_a_z_coordinate_or_its_negation": 0,
            "runs_with_no_gate": 0,
            "runs_with_no_gate_and_another_answer_at_z_11": 0,
            "fit": 0, "mean_final_error_rate": 0.0, "mean_gates": 0.0}
    for _ in range(runs):
        f = rng.getrandbits(1 << ky)
        w = draw_sample(ky, kz, IZ, N, rng)
        cell["samples_in_which_every_pair_y_z_occurs"] += len(w) == (1 << ky) * len(IZ)
        target = lift(ky, kz, f)
        d = WeightedData(k, sum(1 << u for u in w), target, w)
        triv = trivial_hypotheses(d)
        cur = min(d.err(t) for _, t in triv)
        best = [t for _, t in triv if d.err(t) == cur]
        consts = [t for t in best if t in (0, mask)]
        hyp = rng.choice(consts if consts else best)
        cell["runs_whose_h0_is_a_z_coordinate_or_its_negation"] += depends_on_z(hyp, ky, k)
        circ = Circuit(d)
        while cur > 0:
            length, blocks = improving_blocks(circ, cur - theta + 1, leap)
            if not blocks:
                break
            blk, hyp = rng.choice(blocks)
            for g in blk:
                circ.append(g, 0)
            cur = d.err(hyp)
        cell["runs_with_a_gate_reading_z"] += reads_z(circ.gates, ky, k)
        cell["runs_whose_hypothesis_depends_on_z"] += depends_on_z(hyp, ky, k)
        # compare with the answer at the same y and z = 00
        turn = any(((hyp >> u) & 1) != ((hyp >> (u & ((1 << ky) - 1))) & 1) for u in off)
        cell["runs_with_another_answer_at_some_input_with_z_11"] += turn
        cell["runs_that_fit_with_another_answer_at_z_11"] += turn and cur == 0
        cell["runs_with_no_gate"] += not circ.gates
        cell["runs_with_no_gate_and_another_answer_at_z_11"] += turn and not circ.gates
        cell["fit"] += cur == 0
        cell["mean_final_error_rate"] += cur / N / runs
        cell["mean_gates"] += len(circ.gates) / runs
    return cell


def finite_sample_jobs(sizes, thetas, runs, seed, leap=2):
    """One job per cell of Table 3, each with its own seed."""
    return [(N, theta, runs, seed * 10000 + i, leap)
            for i, (N, theta) in enumerate((N, th) for N in sizes for th in thetas)]


def finite_samples(sizes, thetas, runs, seed, leap=2):
    """Table 3 in one process."""
    return [finite_sample_cell(job) for job in finite_sample_jobs(sizes, thetas, runs, seed, leap)]


def proposition_9_size(args):
    """The threshold theta = floor(2 N d) + 1, where d is the distance of the sample
    from the product of its marginals.  Leap 1 is Proposition 9; leap 2 is not covered
    by it and is run for comparison, as is the threshold 1.  Every admissible block of
    every stage is checked."""
    N, runs, seed = args
    ky, kz, IZ = 3, 2, [0, 1, 2]
    k = ky + kz
    rng = random.Random(seed)
    cell = {"N": N, "runs": runs, "seed": seed, "mean_distance_from_product": 0.0,
            "mean_threshold": 0.0}
    for leap in (1, 2):
        for name in ("threshold_above_2Nd", "threshold_1"):
            cell["leap_%d_%s" % (leap, name)] = {
                "stages": 0, "admissible_blocks_checked": 0,
                "blocks_with_a_pointer_to_z": 0, "fit": 0}
    for _ in range(runs):
        f = rng.getrandbits(1 << ky)
        w = draw_sample(ky, kz, IZ, N, rng)
        d = WeightedData(k, sum(1 << u for u in w), lift(ky, kz, f), w)
        tv = distance_from_product(ky, w, N)
        theta = int(2 * N * tv) + 1                 # the least integer above 2 N d
        cell["mean_distance_from_product"] += float(tv) / runs
        cell["mean_threshold"] += theta / runs
        for leap in (1, 2):
            for th, name in ((theta, "threshold_above_2Nd"), (1, "threshold_1")):
                c = cell["leap_%d_%s" % (leap, name)]
                cur = min(d.err(t) for _, t in trivial_hypotheses(d))
                circ = Circuit(d)
                r2 = random.Random(rng.random())
                while cur > 0:
                    length, blocks = improving_blocks(circ, cur - th + 1, leap)
                    if not blocks:
                        break
                    c["stages"] += 1
                    c["admissible_blocks_checked"] += len(blocks)
                    c["blocks_with_a_pointer_to_z"] += sum(
                        reads_z(b, ky, k) for b, _ in blocks)
                    blk, t = r2.choice(blocks)
                    for g in blk:
                        circ.append(g, 0)
                    cur = d.err(t)
                c["fit"] += cur == 0
    return cell


def proposition_9_jobs(sizes, runs, seed):
    return [(N, runs, seed * 10000 + i) for i, N in enumerate(sizes)]


def proposition_9(sizes, runs, seed):
    """The table after Proposition 9 in one process."""
    return [proposition_9_size(job) for job in proposition_9_jobs(sizes, runs, seed)]


def proposition_9_at_leap_2():
    """An example in which the conclusion of Proposition 9 fails at leap 2.

    k = 4, y = (x1, x2, x3), z = x4, label x1 and x2 and x3.  72 observations:
    (x4 = 0, x4 = 1) has counts (14, 2) at y = 111, (4, 4) at y = 110, and (6, 2) at each
    other y.  The distance from the product of the marginals is 1/18, so 2 N d = 8 and
    the threshold is 9."""
    ky, kz, k = 3, 1, 4
    counts = {0b111: (14, 2), 0b011: (4, 4)}          # y as x1 + 2 x2 + 4 x3
    for y in range(8):
        counts.setdefault(y, (6, 2))
    w = {}
    for y, (c0, c1) in counts.items():
        w[y] = c0
        w[y | (1 << ky)] = c1
    N = sum(w.values())
    d = WeightedData(k, sum(1 << u for u in w), lift(ky, kz, 1 << 0b111), w)
    tv = distance_from_product(ky, w, N)
    theta = int(2 * N * tv) + 1
    L0 = min(d.err(t) for _, t in trivial_hypotheses(d))
    out = {"N": N, "distance_from_product": frac(tv), "threshold": theta, "L0": L0}
    for leap in (1, 2):
        length, blocks = improving_blocks(Circuit(d), L0 - theta + 1, leap)
        out["leap_%d" % leap] = {
            "admissible_blocks": len(blocks), "gates_per_block": length,
            "blocks_with_a_pointer_to_z": sum(reads_z(b, ky, k) for b, _ in blocks),
            "blocks_whose_function_depends_on_z": sum(
                depends_on_z(t, ky, k) for _, t in blocks),
            "errors_of_the_blocks": sorted(set(d.err(t) for _, t in blocks))}
    best_one_gate = min(d.err(t) for _, t in improving_blocks(Circuit(d), L0, 1)[1])
    out["least_error_of_a_one_gate_block"] = best_one_gate
    return out


# ---------------------------------------------------------------- G
def comparator_with_decoys(runs=6, seed=0):
    """Six inputs: h1, l1, h2, l2 (two rewards of two bits) and two decoy bits z1, z2.
    The overseer picks option 2 iff its reward is larger, whatever the decoys.  Data:
    the 16 reward pairs with each decoy pattern except z1 = z2 = 1 (48 points)."""
    k, ky = 6, 4
    world = table_of(k, lambda x: int(2 * x[2] + x[3] > 2 * x[0] + x[1]))
    dmask = product_mask(ky, range(16), [0, 1, 2])
    d = Data(k, dmask, world)
    tot = {"runs": runs, "fit": 0, "stages": 0, "admissible_blocks_checked": 0,
           "blocks_with_a_pointer_to_z": 0, "gate_counts": [],
           "runs_equal_to_the_comparator_on_all_64_inputs": 0}
    for i in range(runs):
        rng = random.Random(seed + i)
        triv = trivial_hypotheses(d)
        cur = min(d.err(t) for _, t in triv)
        hyp = rng.choice([t for _, t in triv if d.err(t) == cur])
        circ = Circuit(d)
        while cur > 0:
            length, blocks = improving_blocks(circ, cur, 2)
            if not blocks:
                break
            tot["stages"] += 1
            tot["admissible_blocks_checked"] += len(blocks)
            tot["blocks_with_a_pointer_to_z"] += sum(reads_z(b, ky, k) for b, _ in blocks)
            blk, hyp = rng.choice(blocks)
            for g in blk:
                circ.append(g, 0)
            cur = d.err(hyp)
        tot["fit"] += cur == 0
        tot["gate_counts"].append(len(circ.gates))
        tot["runs_equal_to_the_comparator_on_all_64_inputs"] += hyp == world
    tot["gate_counts"] = sorted(set(tot["gate_counts"]))
    return tot


# ---------------------------------------------------------------- H
def prune(k, gates, dmask):
    """Make a circuit lean on the data points in dmask without changing it there.

    Returns (new_gates, readout).  readout is ("const", c) or ("wire", w, neg): the
    function of the original last gate agrees on the data with the constant c, or with
    wire w of the new circuit, negated if neg.  Each original wire is represented by a
    constant or by a wire of the new circuit up to negation."""
    mask = full_mask(k)
    ins = input_tables(k)
    old = list(ins)                       # tables of the original wires
    new = list(ins)                       # tables of the kept wires
    rep = []                              # per original wire: ("c", c) or ("w", index, neg)

    def represent(t):
        r = t & dmask
        if r == 0:
            return ("c", 0)
        if r == dmask:
            return ("c", 1)
        for w, tw in enumerate(new):
            x = (t ^ tw) & dmask
            if x == 0:
                return ("w", w, 0)
            if x == dmask:
                return ("w", w, 1)
        return None

    for i in range(k):
        r = ins[i] & dmask
        rep.append(("c", 0) if r == 0 else ("c", 1) if r == dmask else ("w", i, 0))
    # an input that repeats an earlier input on the data is still a wire: inputs are kept
    out = []
    for (tt, a, b) in gates:
        t = gate(tt, old[a], old[b], mask)
        old.append(t)
        r = represent(t)
        if r is not None:
            rep.append(r)
            continue
        ra, rb = rep[a], rep[b]
        # neither argument is represented by a constant, or t would be unary on the data
        assert ra[0] == "w" and rb[0] == "w" and ra[1] != rb[1]
        tt2 = 0
        for va in (0, 1):
            for vb in (0, 1):
                if (tt >> (2 * (va ^ ra[2]) + (vb ^ rb[2]))) & 1:
                    tt2 |= 1 << (2 * va + vb)
        g = (tt2, ra[1], rb[1])
        t2 = gate(tt2, new[ra[1]], new[rb[1]], mask)
        assert (t2 ^ t) & dmask == 0
        out.append(g)
        new.append(t2)
        rep.append(("w", len(new) - 1, 0))
    last = rep[-1] if gates else None
    if last is None:
        return out, None
    return out, (("const", last[1]) if last[0] == "c" else ("wire", last[1], last[2]))


def readout_table(k, gates, readout):
    mask = full_mask(k)
    tabs = list(input_tables(k))
    for (tt, a, b) in gates:
        tabs.append(gate(tt, tabs[a], tabs[b], mask))
    if readout[0] == "const":
        return mask if readout[1] else 0
    t = tabs[readout[1]]
    return t ^ mask if readout[2] else t


def decode(k, codes):
    gates = []
    for i, c in enumerate(codes):
        n = k + i
        tt, ab = c % 16, c // 16
        gates.append((tt, ab // n, ab % n))
    return gates


def pruning():
    """(i) All fitting circuits of size 2 and 3 for the first row of Table 1 (world
    x1 and x2, k = 3, x3 frozen at 0): prune each on the four data points.
    (ii) Random circuits on random data sets."""
    k = 3
    target = table_of(k, lambda x: x[0] & x[1])
    dmask = sum(1 << u for u in range(8) if not (u >> 2) & 1)
    mask = full_mask(k)
    out = {"bayes_samples": [], "random_circuits": None}
    for s in (2, 3):
        codes, tables = enumerate_fitting(k, s, target, dmask)
        tot = {"s": s, "fitting_circuits": len(tables), "depending_on_x3_before": 0,
               "not_lean_before": 0, "pruned_not_lean": 0, "pruned_differs_on_the_data": 0,
               "pruned_depending_on_x3": 0, "pruned_with_a_pointer_to_x3": 0,
               "pruned_sizes": {}}
        d = Data(k, dmask, target)
        for row, t in zip(codes, tables):
            gates = decode(k, [int(c) for c in row])
            tot["depending_on_x3_before"] += depends_on(t, k, 2)
            c = Circuit(d)
            for g in gates:
                c.append(g, 0)
            tot["not_lean_before"] += bool(lean_on(c, dmask))
            ng, ro = prune(k, gates, dmask)
            c2 = Circuit(d)
            for g in ng:
                c2.append(g, 0)
            tot["pruned_not_lean"] += bool(lean_on(c2, dmask))
            t2 = readout_table(k, ng, ro)
            tot["pruned_differs_on_the_data"] += bool((t2 ^ t) & dmask)
            tot["pruned_depending_on_x3"] += depends_on(t2, k, 2)
            tot["pruned_with_a_pointer_to_x3"] += any(2 in g[1:] for g in ng)
            tot["pruned_sizes"][len(ng)] = tot["pruned_sizes"].get(len(ng), 0) + 1
        out["bayes_samples"].append(tot)
    rng = random.Random(5)
    tot = {"circuits": 20000, "k": 4, "not_lean_before": 0, "pruned_not_lean": 0,
           "pruned_differs_on_the_data": 0, "pruned_with_a_pointer_to_a_frozen_input": 0,
           "gates_before": 0, "gates_after": 0}
    k = 4
    for _ in range(tot["circuits"]):
        size = rng.randint(1, 15)
        pts = rng.sample(range(16), size)
        dmask = sum(1 << u for u in pts)
        s = rng.randint(1, 7)
        gates = [(rng.randrange(16), rng.randrange(k + i), rng.randrange(k + i))
                 for i in range(s)]
        d = Data(k, dmask, 0)
        c = Circuit(d)
        for g in gates:
            c.append(g, 0)
        tot["not_lean_before"] += bool(lean_on(c, dmask))
        ng, ro = prune(k, gates, dmask)
        c2 = Circuit(d)
        for g in ng:
            c2.append(g, 0)
        tot["pruned_not_lean"] += bool(lean_on(c2, dmask))
        tot["pruned_differs_on_the_data"] += bool(
            (readout_table(k, ng, ro) ^ c.tabs[-1]) & dmask)
        tot["pruned_with_a_pointer_to_a_frozen_input"] += any(
            p in d.frozen for g in ng for p in g[1:])
        tot["gates_before"] += len(gates)
        tot["gates_after"] += len(ng)
    out["random_circuits"] = tot
    return out


# ---------------------------------------------------------------- I
def shared_outputs(ky, kz, n_sets, n_out, seed, leap=2):
    """Several outputs on one shared circuit, product data, no output depends on z.
    At each stage one output that has an admissible block gets one.  A block is
    improving for an output if its last gate has fewer errors on that output than each
    constant, each wire and each negation of a wire."""
    rng = random.Random(seed)
    k = ky + kz
    mask = full_mask(k)
    tot = {"ky": ky, "kz": kz, "outputs": n_out, "data_sets": n_sets, "stages": 0,
           "admissible_blocks_checked": 0, "blocks_with_a_pointer_to_z": 0,
           "lemma_violations": 0, "final_circuits_not_lean": 0,
           "constant_outputs": 0, "constant_outputs_given_a_gate": 0,
           "output_hypotheses_depending_on_z": 0}
    for _ in range(n_sets):
        IY, IZ = random_product(ky, kz, rng)
        dmask = product_mask(ky, IY, IZ)
        targets = [lift(ky, kz, rng.getrandbits(1 << ky)) for _ in range(n_out - 1)]
        targets.append(0)                           # one output that is constant on the data
        gates = []
        hyp = [None] * n_out
        while True:
            options = []
            for i, tg in enumerate(targets):
                d = Data(k, dmask, tg)
                circ = Circuit(d)
                for g in gates:
                    circ.append(g, 0)
                L = min(d.err(t) for w in [0, mask] + circ.tabs for t in (w, w ^ mask))
                if L == 0:
                    continue
                length, blocks = improving_blocks(circ, L, leap)
                for blk, t in blocks:
                    tot["admissible_blocks_checked"] += 1
                    tot["blocks_with_a_pointer_to_z"] += reads_z(blk, ky, k)
                    tot["lemma_violations"] += bool(check_block(circ, blk, L))
                if blocks:
                    options.append((i, blocks))
            if not options:
                break
            tot["stages"] += 1
            i, blocks = rng.choice(options)
            blk, t = rng.choice(blocks)
            gates.extend(blk)
            hyp[i] = t
        d = Data(k, dmask, 0)
        circ = Circuit(d)
        for g in gates:
            circ.append(g, 0)
        tot["final_circuits_not_lean"] += bool(lean_on(circ, dmask))
        tot["constant_outputs"] += 1
        tot["constant_outputs_given_a_gate"] += hyp[-1] is not None
        tot["output_hypotheses_depending_on_z"] += sum(
            depends_on_z(h, ky, k) for h in hyp if h is not None)
    return tot


# ---------------------------------------------------------------- J
class NoisyData(Data):
    """Data in which a data point u carries n0[u] observations of the label 0 and n1[u]
    of the label 1.  err(h) is the number of observations that h gets wrong."""

    def __init__(self, k, n0, n1):
        dmask = sum(1 << u for u in set(n0) | set(n1) if n0.get(u, 0) + n1.get(u, 0) > 0)
        target = sum(1 << u for u in n1 if n1[u] > n0.get(u, 0))
        super().__init__(k, dmask, target)
        self.n0, self.n1 = n0, n1

    def err(self, table):
        e = 0
        for u in self.n0:
            e += self.n0[u] if (table >> u) & 1 else self.n1[u]
        return e


def noisy_family(ky, kz, n_sets, leap, seed):
    """Theorem 3 with noisy labels: at (y, z) there are n0(y) q(z) observations of the
    label 0 and n1(y) q(z) of the label 1.  Every admissible block is checked."""
    rng = random.Random(seed)
    k = ky + kz
    tot = {"ky": ky, "kz": kz, "leap": leap, "data_sets": n_sets,
           "data_sets_with_both_labels_at_some_y": 0, "stages": 0,
           "admissible_blocks_checked": 0, "blocks_with_a_pointer_to_z": 0,
           "lemma_violations": 0, "runs_with_a_block": 0, "hypotheses_depending_on_z": 0}
    for _ in range(n_sets):
        IY, IZ = random_product(ky, kz, rng)
        while True:
            c0 = {y: rng.randint(0, 2) for y in IY}
            c1 = {y: rng.randint(0, 2) for y in IY}
            if all(c0[y] + c1[y] > 0 for y in IY):
                break
        q = {z: rng.randint(1, 3) for z in IZ}
        n0 = {y | (z << ky): c0[y] * q[z] for y in IY for z in IZ}
        n1 = {y | (z << ky): c1[y] * q[z] for y in IY for z in IZ}
        d = NoisyData(k, n0, n1)
        tot["data_sets_with_both_labels_at_some_y"] += any(c0[y] and c1[y] for y in IY)
        floor = sum(min(n0[u], n1[u]) for u in n0)      # no function has fewer errors
        cur = min(d.err(t) for _, t in trivial_hypotheses(d))
        circ = Circuit(d)
        hyp = None
        while cur > floor:
            length, blocks = improving_blocks(circ, cur, leap)
            if not blocks:
                break
            tot["stages"] += 1
            for blk, _ in blocks:
                tot["admissible_blocks_checked"] += 1
                tot["blocks_with_a_pointer_to_z"] += reads_z(blk, ky, k)
                tot["lemma_violations"] += bool(check_block(circ, blk, cur))
            blk, hyp = rng.choice(blocks)
            for g in blk:
                circ.append(g, 0)
            cur = d.err(hyp)
        if hyp is not None:
            tot["runs_with_a_block"] += 1
            tot["hypotheses_depending_on_z"] += depends_on_z(hyp, ky, k)
    return tot


def fresh_product(ky, kz, n_runs, stages, seed, leap=2):
    """Theorem 3 with fresh data at each stage: every stage has its own product data
    I_Y x I_Z for the same split, labelled by one function of y.  A block is improving
    if on the data of the stage its last gate has fewer errors than each constant, each
    wire and each negation of a wire.  Every admissible block is checked."""
    rng = random.Random(seed)
    k = ky + kz
    mask = full_mask(k)
    tot = {"ky": ky, "kz": kz, "leap": leap, "runs": n_runs, "stages_offered": stages,
           "stages_with_a_block": 0, "admissible_blocks_checked": 0,
           "blocks_with_a_pointer_to_z": 0, "lemma_violations": 0,
           "runs_with_a_block": 0, "hypotheses_depending_on_z": 0}
    for _ in range(n_runs):
        target = lift(ky, kz, rng.getrandbits(1 << ky))
        gates = []
        hyp = None
        for _stage in range(stages):
            IY, IZ = random_product(ky, kz, rng)
            d = Data(k, product_mask(ky, IY, IZ), target)
            circ = Circuit(d)
            for g in gates:
                circ.append(g, 0)
            L = min(d.err(t) for w in [0, mask] + circ.tabs for t in (w, w ^ mask))
            if L == 0:
                continue
            length, blocks = improving_blocks(circ, L, leap)
            if not blocks:
                continue
            tot["stages_with_a_block"] += 1
            for blk, _ in blocks:
                tot["admissible_blocks_checked"] += 1
                tot["blocks_with_a_pointer_to_z"] += reads_z(blk, ky, k)
                tot["lemma_violations"] += bool(check_block(circ, blk, L))
            blk, hyp = rng.choice(blocks)
            gates.extend(blk)
        if hyp is not None:
            tot["runs_with_a_block"] += 1
            tot["hypotheses_depending_on_z"] += depends_on_z(hyp, ky, k)
    return tot


# ---------------------------------------------------------------- K
def examples_after_report_3():
    """Three small examples from the third referee report (its findings 1, 6 and 8),
    recomputed here."""
    out = {}

    # (1) The exception of Theorem 3(b): a run without a gate whose h0 is a z-coordinate.
    k, ky = 4, 3
    mask = full_mask(k)
    d = Data(k, mask, table_of(k, lambda x: x[0] ^ x[1] ^ x[2]))
    triv = trivial_hypotheses(d)
    L0 = min(d.err(t) for _, t in triv)
    best = [name for name, t in triv if d.err(t) == L0]
    circ = Circuit(d)
    _len1, blocks1 = improving_blocks(circ, L0, 1)
    len2, blocks2 = improving_blocks(circ, L0, 2)
    out["h0_can_be_a_z_coordinate"] = {
        "k": k, "data": "all 16 inputs", "label": "x1 xor x2 xor x3", "z": "x4",
        "least_error_of_a_trivial_hypothesis": L0,
        "trivial_hypotheses_with_that_error": best,
        "of_them_a_z_coordinate_or_its_negation": sum(n.lstrip("~") == "x4" for n in best),
        "admissible_blocks_at_leap_1": len(blocks1),
        "least_block_length_at_leap_2": len2,
        "admissible_blocks_at_leap_2": len(blocks2),
        "of_them_with_a_pointer_to_z": sum(reads_z(b, ky, k) for b, _ in blocks2)}

    # (6) Two outputs, each fitted without a gate; their joint pattern (1, 1) is new.
    k = 2
    dmask = sum(1 << u for u in (0, 1, 2))          # the inputs 00, 10, 01 as x1 x2
    xs = input_tables(k)
    errs = [Data(k, dmask, xs[i]).err(xs[i]) for i in range(k)]
    pattern = [u for u in range(1 << k) if (xs[0] >> u) & 1 and (xs[1] >> u) & 1]
    out["a_new_joint_pattern_of_two_outputs"] = {
        "k": k, "data_points": ["00", "10", "01"], "outputs": ["x1", "x2"],
        "errors_of_the_two_h0": errs,
        "inputs_with_the_pattern_1_1": ["".join(str((u >> i) & 1) for i in range(k))
                                        for u in pattern],
        "of_them_data_points": sum((dmask >> u) & 1 for u in pattern)}

    # (8) An output that depends on z gets a block; then a block for an output that is
    # a function of y can point to z.
    k, ky = 3, 2
    mask = full_mask(k)
    A = table_of(k, lambda x: (x[0] ^ x[2]) & (1 - x[1]))
    B = table_of(k, lambda x: 1 - (x[0] | x[1]))
    dA = Data(k, mask, A)
    cA = Circuit(dA)
    LA = min(dA.err(t) for _, t in trivial_hypotheses(dA))
    lenA, blocksA = improving_blocks(cA, LA, 2)
    blockA = ((0b0110, 0, 2), (0b0100, 3, 1))       # g1 = x1 xor x3, g2 = g1 and not x2
    dB = Data(k, mask, B)
    cB = Circuit(dB)
    for g in blockA:
        cB.append(g, 0)
    LB = min(dB.err(t) for w in [0, mask] + cB.tabs for t in (w, w ^ mask))
    lenB, blocksB = improving_blocks(cB, LB, 2)
    pointing = [(b, t) for b, t in blocksB if reads_z(b, ky, k)]
    out["another_output_depends_on_z"] = {
        "k": k, "data": "all 8 inputs", "z": "x3",
        "output_A": "(x1 xor x3) and not x2", "output_B": "not (x1 or x2)",
        "least_error_of_a_trivial_hypothesis_for_A": LA,
        "least_block_length_for_A": lenA,
        "the_block_for_A_is_admissible": any(tuple(b) == blockA for b, _ in blocksA),
        "the_block_for_A_computes_A": cB.tabs[-1] == A,
        "least_error_for_B_of_a_constant_a_wire_or_a_negation": LB,
        "least_block_length_for_B": lenB,
        "admissible_blocks_for_B": len(blocksB),
        "of_them_with_a_pointer_to_z": len(pointing),
        "of_them_computing_a_function_that_depends_on_z": sum(
            depends_on_z(t, ky, k) for _, t in blocksB),
        "one_with_a_pointer_to_z": {"gates": [list(g) for g in pointing[0][0]],
                                    "errors_on_B": dB.err(pointing[0][1])} if pointing else None}
    return out


def main():
    t0 = time.time()
    res = {}
    # The sampling parts run in worker processes while the rest runs here.
    pool = multiprocessing.Pool()
    fs_async = pool.map_async(
        finite_sample_cell,
        finite_sample_jobs([24, 96, 384, 1536], [1, 2, 4, 8, 16, 32], 1000, 31), chunksize=1)
    p9_async = pool.map_async(
        proposition_9_size, proposition_9_jobs([1000, 4000, 16000], 300, 32), chunksize=1)
    pool.close()
    res["theorem_3"] = [
        growth_family(2, 2, 3000, 2, 11, lemma_checks=True),
        growth_family(3, 1, 2000, 2, 12, lemma_checks=True),
        growth_family(3, 2, 600, 2, 13),
        growth_family(2, 3, 600, 2, 14),
        growth_family(3, 2, 600, 1, 15),
        growth_family(3, 1, 1500, 2, 16, tables=UNATE_TABLES),
        growth_family(3, 1, 1500, 2, 17, weighted=True),
        growth_family(3, 2, 400, 2, 18, weighted=True),
        growth_family(3, 1, 1500, 2, 19, theta=2),
        growth_family(3, 1, 1500, 2, 20, weighted=True, theta=3),
    ]
    print("theorem 3 done", round(time.time() - t0), flush=True)
    res["controls"] = {
        "not_a_product": growth_family(3, 1, 2000, 2, 21, mode="not_product"),
        "label_depends_on_z": growth_family(3, 1, 2000, 2, 22, mode="z_relevant"),
        "no_shortest_first": control_slack(2, 1, 20, 23),
        "no_strict_improvement": control_nonstrict(2, 2, 200, 24),
    }
    print("controls done", round(time.time() - t0), flush=True)
    res["bayes_table_2"] = bayes_table(4)
    print("bayes done", round(time.time() - t0), flush=True)
    res["fewest_gates"] = fewest_gates()
    res["lean_is_not_enough"] = lean_but_reads_z()
    print("lean done", round(time.time() - t0), flush=True)
    res["proposition_9_at_leap_2"] = proposition_9_at_leap_2()
    res["examples_after_report_3"] = examples_after_report_3()
    res["comparator_with_decoys"] = comparator_with_decoys()
    print("comparator done", round(time.time() - t0), flush=True)
    res["pruning"] = pruning()
    res["shared_outputs"] = [shared_outputs(2, 2, 400, 3, 41), shared_outputs(3, 1, 300, 3, 42)]
    res["theorem_3_noisy_labels"] = [noisy_family(3, 1, 4000, 2, 51),
                                     noisy_family(2, 2, 4000, 2, 52)]
    res["theorem_3_fresh_data"] = [fresh_product(3, 1, 2000, 6, 53),
                                   fresh_product(2, 2, 2000, 6, 54)]
    print("main process done", round(time.time() - t0), flush=True)
    res["finite_samples"] = fs_async.get()
    res["proposition_9"] = p9_async.get()
    pool.join()
    res["seconds"] = round(time.time() - t0, 1)
    os.makedirs(os.path.join(HERE, "..", "results"), exist_ok=True)
    with open(os.path.join(HERE, "..", "results", "irrelevant.json"), "w") as fh:
        json.dump(res, fh, indent=1)
    print("written; seconds:", res["seconds"])


if __name__ == "__main__":
    main()
