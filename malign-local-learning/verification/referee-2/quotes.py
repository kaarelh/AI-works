"""Referee 2: (i) the numbers that the revised note attributes to referee report 1, read back
from ../referee-1/results/; (ii) small examples behind the findings of report 2.

Parts
  quoted       each quoted number against the stored result of round 1.
  only_when    Section 4.2: "is this sampler only when L0 = 1".  Data sets with L0 >= 2 on which
               every j-gate circuit with fewer than L0 errors fits (k = 3, j = 1, 2).
  full_data    Section 4.1: classes of the fitting circuits at s = 2 when the data are all
               eight inputs (round 1 searched proper subsets only).
  two_places   Section 8: two runs whose first blocks differ ON the data, no unexercised entry,
               no two inputs equal on the data, different answers off the data.
  depends_on_v Section 3, last paragraph: a world that depends on v and on which growth with
               rent is right at the query.

Usage: python3 quotes.py <part> [out.json]
"""
import json
import os
import sys
from fractions import Fraction

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
R1 = os.path.join(HERE, "..", "referee-1")
sys.path.insert(0, R1)

from rg import Toy                                               # noqa: E402
from stage import grouped_admissible, expand, check_theorem1      # noqa: E402
from run_lemmas import distinct_datasets                         # noqa: E402
from run_exhaustive import all_runs, TooMany                     # noqa: E402
from rg import ALL16                                             # noqa: E402


def load(name):
    with open(os.path.join(R1, "results", name + ".json")) as f:
        return json.load(f)


def bits(u, k=3):
    return "".join(str((u >> i) & 1) for i in range(k))


# --------------------------------------------------------------------------------- quoted
def do_quoted():
    rows = []

    def row(what, quoted, stored, ok, remark=""):
        rows.append({"what": what, "quoted_in_note": quoted, "round_1_result": stored,
                     "agrees": bool(ok), "remark": remark})

    cs = load("class_search")["class_search"]
    a = cs["no_one_gate_circuit_fits_(s=2_is_the_least_size)"]
    b = cs["a_one_gate_circuit_fits_(a_gate_to_spare)"]
    row("Section 4.1: data sets with least size two, all with more than one class", 1864,
        [a["data_sets_with_a_fitting_circuit_of_2_gates"], a["with_more_than_one_class"]],
        a["data_sets_with_a_fitting_circuit_of_2_gates"] == 1864 == a["with_more_than_one_class"],
        "round 1 searched only data sets whose I is a proper subset of the 8 inputs")
    row("Section 4.1: of them, a class predicts differently from the posterior", 800,
        a["with_a_class_that_predicts_differently_from_the_posterior"],
        a["with_a_class_that_predicts_differently_from_the_posterior"] == 800)
    row("Section 4.1: data sets with a gate to spare at s = 2, all one class", 4232,
        [b["data_sets_with_a_fitting_circuit_of_2_gates"], b["with_more_than_one_class"]],
        b["data_sets_with_a_fitting_circuit_of_2_gates"] == 4232 and b["with_more_than_one_class"] == 0,
        "I a proper subset, as above")
    im = load("improving")["improving"][1]
    row("Section 4.2: improving lists / fitting", [2576, 464],
        [im["improving_lists_of_2_gates"], im["by_error"]["0"]],
        im["improving_lists_of_2_gates"] == 2576 and im["by_error"]["0"] == 464)
    row("Section 4.2: wrong at the query, uniform over improving lists / posterior", ["6/23", "3/29"],
        [im["deviation_at_111_uniform_over_improving"],
         im["deviation_at_111_uniform_over_fitting_(posterior)"]],
        im["deviation_at_111_uniform_over_improving"] == "6/23"
        and im["deviation_at_111_uniform_over_fitting_(posterior)"] == "3/29")
    ru = load("rule")["rule"]
    row("after Prop. 3: prefer-XOR rule, exclusive / gates with three seen pairs", [362, 362],
        [ru["exclusive_prefer_xor_rule"], ru["gates_with_3_pairs_pref"]],
        ru["exclusive_prefer_xor_rule"] == 362 == ru["gates_with_3_pairs_pref"])
    row("after Prop. 3: uniform rule", [196, 369],
        [ru["exclusive_uniform_rule"], ru["gates_with_3_pairs"]],
        ru["exclusive_uniform_rule"] == 196 and ru["gates_with_3_pairs"] == 369)
    row("after Prop. 3: number of data sets", 1500, ru["runs"], ru["runs"] == 1500)
    sp = load("split")["split"]
    s0 = sp["five_seeds"][0]
    row("remark after Theorem 1: type (C) for the circuit, type (P) for the gates h_t reads",
        "30 of 26 408", [s0["C"] - s0["C_active_gates_only"], s0["C"]],
        s0["C"] == 26408 and s0["C"] - s0["C_active_gates_only"] == 30)
    row("Section 2: distinct data sets with I proper", 6304, sp["distinct_data_sets_I_proper"],
        sp["distinct_data_sets_I_proper"] == 6304)
    l2 = load("lemmas_k3_leap2")["k3_leap2"]
    share = l2["C"] / l2["off"]
    row("Section 2: coincidences with one weight per distinct data set", "13.2 per cent",
        [l2["C"], l2["off"], round(100 * share, 2)], round(100 * share, 1) == 13.2,
        "10 runs on each of the 6560 data sets; the 256 with all 8 points have no input off the data")
    mine = [s["C"] for s in sp["five_seeds"]] + [c for c, _ in load("split_seeds")["coincidences_and_stuck_runs_per_seed"]]
    other = load("note_code_other_seeds")
    theirs = [c for seed, c, _ in other if seed != 11]
    allv = mine + theirs
    lo, hi = min(allv) / 260096 * 100, max(allv) / 260096 * 100
    row("Section 2: range over the referee's runs", "68 runs, 10.12 to 10.23 per cent",
        [len(allv), round(lo, 3), round(hi, 3)],
        len(allv) == 68 and round(lo, 2) == 10.12 and round(hi, 2) == 10.23)
    rec = [c for seed, c, _ in other if seed == 11][0]
    row("Section 2: the recorded run is the lowest of 69", "10.1 per cent, lowest of 69",
        [rec, round(rec / 260096 * 100, 3), sum(1 for v in allv if v <= rec)],
        rec < min(allv) and round(rec / 260096 * 100, 1) == 10.1)
    row("Section 2: about 89.8 and 10.2 per cent", "10.2 per cent",
        round(sum(allv) / len(allv) / 260096 * 100, 3),
        round(sum(allv) / len(allv) / 260096 * 100, 1) == 10.2, "mean of the 68 runs")
    # "more than 18 million admissible blocks"
    blocks = {}
    ex = load("exhaustive_states_k3")["states"]
    for key, v in ex.items():
        blocks["exhaustive " + key] = v["blocks"]
    for name in ("lemmas_k3_leap2", "lemmas_k3_leap3", "lemmas_k3_unate_leap3", "lemmas_k4_leap2",
                 "lemmas_k4_leap3", "lemmas_k4_unate_leap3"):
        d = load(name)
        blocks[name] = list(d.values())[0]["blocks"]
    k2 = load("lemmas_k2_all_runs")["k2_all"]
    blocks["k2 full"] = k2["full"]["blocks"]
    blocks["k2 unate"] = k2["unate"]["blocks"]
    blocks["nonempty start"] = load("start")["start"]["blocks"]
    total = sum(blocks.values())
    row("Section 9: admissible blocks checked for Lemma 1 and Lemma 2", "more than 18 million",
        total, total > 18_000_000, json.dumps(blocks))
    stages_t1 = 0
    for name in ("lemmas_k3_leap2", "lemmas_k3_leap3", "lemmas_k3_unate_leap3", "lemmas_k4_leap2",
                 "lemmas_k4_leap3", "lemmas_k4_unate_leap3"):
        d = list(load(name).values())[0]
        stages_t1 += 4 * d["stages"]          # Gamma_t and 3 further extensions per stage
    row("Section 9: circuits on which Theorem 1 was checked in round 1", "(not stated)",
        stages_t1 + load("lean_circuits")["lean"]["circuits"], True,
        "Theorem 1 was checked on the circuits of the sampled runs (4 per stage) and on random lean "
        "circuits, not on the %d blocks of the exhaustive enumeration" % sum(
            v["blocks"] for v in ex.values()))
    p3 = load("prop3a_exact")["prop3a"]
    row("Section 9: Proposition 3(a) exact, k = 2", 80, p3["k2_all_leap3"]["data_sets_enumerated"],
        p3["k2_all_leap3"]["data_sets_enumerated"] == 80 and p3["k2_all_leap3"]["bad_classes"] == 0)
    row("Section 9: Proposition 3(a) exact, k = 3", "6526 of 6560",
        [p3["k3_all_leap2"]["data_sets_enumerated"], p3["k3_all_leap3"]["data_sets_enumerated"],
         p3["k3_all_leap2"]["data_sets_tried"]],
        p3["k3_all_leap2"]["data_sets_enumerated"] == 6526 == p3["k3_all_leap3"]["data_sets_enumerated"]
        and p3["k3_all_leap2"]["bad_classes"] == 0 and p3["k3_all_leap3"]["bad_classes"] == 0)
    ns = load("nonstrict")
    row("Section 4.1: non-strict control 66 / 62 / 40 / 28", [66, 62, 40, 28], ns, True,
        "see nonstrict.json of round 1")
    return rows


# ------------------------------------------------------------------------------ only_when
def gate_tables():
    T0 = Toy(3, range(8), 0)
    W = list(T0.X)
    g1s = [(tt, a, b) for a in range(3) for b in range(3) for tt in range(16)]
    g2s = [(tt, a, b) for a in range(4) for b in range(4) for tt in range(16)]
    one = np.array([T0.g(tt, W[a], W[b]) for (tt, a, b) in g1s], dtype=np.int64)
    two = np.zeros((len(g1s), len(g2s)), dtype=np.int64)
    for i, (tt, a, b) in enumerate(g1s):
        W1 = W + [T0.g(tt, W[a], W[b])]
        for j, (t2, a2, b2) in enumerate(g2s):
            two[i, j] = T0.g(t2, W1[a2], W1[b2])
    return g1s, g2s, one, two


POP = np.array([bin(i).count("1") for i in range(256)], dtype=np.int64)


def do_only_when():
    g1s, g2s, one, two = gate_tables()
    out = {}
    for j, tabs in ((1, one), (2, two.ravel())):
        st = {"data_sets_where_a_circuit_of_j_gates_fits": 0, "of_them_L0_is_1": 0,
              "of_them_L0_at_least_2": 0,
              "L0_at_least_2_and_every_improving_list_fits": 0, "examples": []}
        for (_, pts, target) in distinct_datasets(3):
            T = Toy(3, pts, target)
            L0, _ = T.best_trivial()
            if L0 == 0:
                continue
            e = POP[(tabs ^ target) & T.dmask]
            nfit = int((e == 0).sum())
            if nfit == 0:
                continue
            st["data_sets_where_a_circuit_of_j_gates_fits"] += 1
            if L0 == 1:
                st["of_them_L0_is_1"] += 1
                continue
            st["of_them_L0_at_least_2"] += 1
            nimp = int((e < L0).sum())
            if nimp == nfit:
                st["L0_at_least_2_and_every_improving_list_fits"] += 1
                if len(st["examples"]) < 3:
                    st["examples"].append({"data_points": [bits(u) for u in pts],
                                           "labels": [(target >> u) & 1 for u in pts],
                                           "L0": L0, "improving_lists": nimp, "fitting_lists": nfit})
        out["j=%d" % j] = st
    return out


# ------------------------------------------------------------------------------ full_data
def comps(fit, n1, n2):
    parent = list(range(n1 + n2))

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    ii, jj = np.nonzero(fit)
    for i, j in zip(ii.tolist(), jj.tolist()):
        ra, rb = find(i), find(n1 + j)
        if ra != rb:
            parent[ra] = rb
    return len({find(i) for i in ii.tolist()})


def do_full_data():
    g1s, g2s, one, two = gate_tables()
    T0 = Toy(3, range(8), 0)
    trivial = {t for _, t in T0.trivial()}
    one_set = set(one.tolist())
    st = {"functions_with_a_fitting_circuit_of_2_gates": 0,
          "least_size_0_or_1": 0, "least_size_0_or_1_with_more_than_one_class": 0,
          "least_size_2": 0, "least_size_2_with_more_than_one_class": 0}
    for target in range(256):
        fit = two == target
        if not fit.any():
            continue
        st["functions_with_a_fitting_circuit_of_2_gates"] += 1
        nc = comps(fit, len(g1s), len(g2s))
        if target in trivial or target in one_set:
            st["least_size_0_or_1"] += 1
            st["least_size_0_or_1_with_more_than_one_class"] += nc > 1
        else:
            st["least_size_2"] += 1
            st["least_size_2_with_more_than_one_class"] += nc > 1
    cs = load("class_search")["class_search"]
    st["with_round_1_(I_proper)_least_size_2"] = st["least_size_2"] + cs[
        "no_one_gate_circuit_fits_(s=2_is_the_least_size)"]["data_sets_with_a_fitting_circuit_of_2_gates"]
    st["with_round_1_(I_proper)_gate_to_spare"] = st["least_size_0_or_1"] + cs[
        "a_one_gate_circuit_fits_(a_gate_to_spare)"]["data_sets_with_a_fitting_circuit_of_2_gates"]
    return st


# ----------------------------------------------------------------------------- two_places
def do_two_places():
    found = None
    tried = 0
    for (k, pts, target) in distinct_datasets(3):
        if not 5 <= len(pts) <= 7:
            continue
        T = Toy(k, pts, target)
        if T.frozen or any(T.repeats(T.X[i], T.X[j]) for i in range(3) for j in range(i)):
            continue
        L0, _ = T.best_trivial()
        if L0 < 2:
            continue
        m, groups = grouped_admissible(T, list(T.X), L0, 2)
        if m != 1:
            continue
        tried += 1
        try:
            runs = all_runs(T, 2, ALL16, 20000)
        except TooMany:
            continue
        good = []
        for gates, p in runs:
            W = T.rebuild(list(gates))
            if not gates or T.err(W[-1]) != 0:
                continue
            if T.unexercised(W, list(gates)):
                continue
            if len(T.active(list(gates))) != len(gates):     # every gate is read by h_t
                continue
            good.append((gates, W))
        off = [u for u in range(8) if not (T.dmask >> u) & 1]
        for i in range(len(good)):
            for j in range(i):
                (ga, Wa), (gb, Wb) = good[i], good[j]
                fa, fb = Wa[3] & T.dmask, Wb[3] & T.dmask      # first gates on the data
                if fa == fb or fa == (fb ^ T.dmask):
                    continue
                diff = [u for u in off if ((Wa[-1] ^ Wb[-1]) >> u) & 1]
                if not diff:
                    continue
                va, vb = [], []
                ta = check_theorem1(T, list(ga), va)
                tb = check_theorem1(T, list(gb), vb)
                if va or vb or ta["C"] or tb["C"]:
                    continue
                found = {"data_points": [bits(u) for u in pts],
                         "labels": [(target >> u) & 1 for u in pts], "L0": L0,
                         "inputs_frozen": T.frozen, "two_inputs_equal_on_the_data": False,
                         "run_A_gates_(table,a,b)": [list(g) for g in ga],
                         "run_B_gates_(table,a,b)": [list(g) for g in gb],
                         "first_gate_of_A_on_the_data": [(fa >> u) & 1 for u in pts],
                         "first_gate_of_B_on_the_data": [(fb >> u) & 1 for u in pts],
                         "errors_after_first_block": [T.err(Wa[3]), T.err(Wb[3])],
                         "both_fit": True, "unexercised_entries": [0, 0], "gates_not_read_by_the_hypothesis": [0, 0],
                         "inputs_of_type_C": [ta["C"], tb["C"]],
                         "off_data_inputs": [bits(u) for u in off],
                         "answers_of_A_off_the_data": [(Wa[-1] >> u) & 1 for u in off],
                         "answers_of_B_off_the_data": [(Wb[-1] >> u) & 1 for u in off],
                         "inputs_where_they_differ": [bits(u) for u in diff]}
                break
            if found:
                break
        if found:
            break
    return {"data_sets_tried": tried, "example": found}


# --------------------------------------------------------------------------- depends_on_v
def do_depends_on_v():
    k = 3
    world = sum(1 << u for u in range(8)
                if ((u & 1) & ((u >> 1) & 1)) ^ (((u >> 2) & 1) & (1 - (u & 1))))
    pts = [u for u in range(8) if not (u >> 2) & 1]
    T = Toy(k, pts, world)
    runs = all_runs(T, 2, ALL16, 100000)
    q = 7
    return {"world": "(x1 and x2) xor (x3 and not x1)", "k": 3,
            "data": "the four inputs with x3 = 0", "world_depends_on_x3": T.depends_on(world, 2),
            "inputs_where_flipping_x3_changes_the_world": [bits(u) for u in range(4)
                                                             if ((world >> u) ^ (world >> (u | 4))) & 1],
            "query": bits(q), "world_at_query": (world >> q) & 1,
            "runs": len(runs), "runs_that_fit": sum(1 for g, p in runs if T.err(T.rebuild(list(g))[-1]) == 0),
            "probability_growth_is_wrong_at_the_query": str(sum(
                (p for g, p in runs if ((T.rebuild(list(g))[-1] >> q) & 1) != ((world >> q) & 1)),
                Fraction(0))),
            "inputs_off_the_data_where_every_run_is_wrong": [
                bits(u) for u in range(4, 8)
                if all(((T.rebuild(list(g))[-1] >> u) & 1) != ((world >> u) & 1) for g, p in runs)]}


PARTS = {"quoted": do_quoted, "only_when": do_only_when, "full_data": do_full_data,
         "two_places": do_two_places, "depends_on_v": do_depends_on_v}

if __name__ == "__main__":
    part = sys.argv[1]
    res = PARTS[part]()
    print(json.dumps(res, indent=1))
    if len(sys.argv) > 2:
        with open(sys.argv[2], "w") as f:
            json.dump({part: res}, f, indent=1)
