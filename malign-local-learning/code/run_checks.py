"""Check Lemma 1, Lemma 2 and Theorem 1 of the note on growth runs over many data sets.

For every data set visited, one growth run is made (uniform selection, fixed seed).
At every stage of the run EVERY admissible block is checked, not only the selected
one.  For the final circuit every input is classified (precedented / coincidence),
and the hypothesis is checked to ignore the inputs that are frozen on the data.

Writes results/checks.json.

    python3 run_checks.py            # k = 3 exhaustive over data sets, k = 4 sampled
"""
import json
import os
import random
import sys
import time

from growth import (ALL_TABLES, UNATE_TABLES, Circuit, Data, check_block,
                    classify_input, depends_on, full_mask, gate, grow,
                    trivial_hypotheses)

HERE = os.path.dirname(os.path.abspath(__file__))


def run_family(k, datasets, leap, tables, seed):
    rng = random.Random(seed)
    tot = {"data_sets": 0, "stages": 0, "admissible_blocks_checked": 0, "violations": 0,
           "fitted": 0, "stuck": 0, "gates_in_final_circuits": 0,
           "off_data_inputs": 0, "off_data_precedented": 0, "off_data_coincidence": 0,
           "frozen_dependence": 0, "leap2_stages": 0, "examples_of_violation": []}
    for dmask, target in datasets:
        d = Data(k, dmask, target)
        r = grow(d, leap=leap, rng=rng, rule="uniform", tables=tables, check=True)
        st = r["stats"]
        tot["data_sets"] += 1
        tot["stages"] += len(st["block_lengths"])
        tot["leap2_stages"] += sum(1 for x in st["block_lengths"] if x == 2)
        tot["admissible_blocks_checked"] += st["blocks_checked"]
        tot["violations"] += len(st["violations"])
        if st["violations"] and len(tot["examples_of_violation"]) < 5:
            tot["examples_of_violation"].append(repr(st["violations"][0]))
        tot["stuck" if r["stuck"] else "fitted"] += 1
        c = r["circuit"]
        tot["gates_in_final_circuits"] += len(c.gates)
        for i in d.frozen:
            if depends_on(r["hypothesis"], k, i):
                tot["frozen_dependence"] += 1
        for u in range(1 << k):
            if (d.dmask >> u) & 1:
                continue
            kind, _ = classify_input(c, u, only_active=False)   # asserts Theorem 1
            tot["off_data_inputs"] += 1
            tot["off_data_precedented" if kind == "P" else "off_data_coincidence"] += 1
    return tot


def control_slack(k, datasets):
    """Negative control: drop "shortest first".  For data sets on which some single gate
    improves on the best trivial hypothesis, take instead every improving list of exactly
    two gates and run the same checks.  Lemma 1 must fail for some of them."""
    tot = {"data_sets_with_a_one_gate_improvement": 0, "two_gate_improving_lists": 0,
           "lists_violating_lemma_1_or_2": 0, "lists_with_a_gate_constant_on_data": 0,
           "lists_with_a_pointer_to_a_frozen_input": 0,
           "lists_whose_function_depends_on_a_frozen_input": 0}
    for dmask, target in datasets:
        d = Data(k, dmask, target)
        c = Circuit(d)
        L0 = min(d.err(t) for _, t in trivial_hypotheses(d))
        n = k
        one_improves = any(d.err(gate(tt, c.tabs[a], c.tabs[b], d.mask)) < L0
                           for tt in ALL_TABLES for a in range(n) for b in range(n))
        if not one_improves:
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
                                blk = ((tt1, a1, b1), (tt2, a2, b2))
                                v = check_block(c, blk)
                                tot["two_gate_improving_lists"] += 1
                                tot["lists_violating_lemma_1_or_2"] += bool(v)
                                tot["lists_with_a_gate_constant_on_data"] += any(
                                    x.startswith("constant") for x in v)
                                tot["lists_with_a_pointer_to_a_frozen_input"] += any(
                                    x.startswith("reads frozen") for x in v)
                                tot["lists_whose_function_depends_on_a_frozen_input"] += any(
                                    depends_on(t2, k, i) for i in d.frozen)
    return tot


def main():
    out = {}
    t0 = time.time()
    # k = 3: every target, every nonempty proper data set  (256 * 254 data sets)
    k = 3
    full = full_mask(k)
    all3 = [(dm, tg) for dm in range(1, full) for tg in range(full + 1)]
    rng = random.Random(1)
    quick = "--quick" in sys.argv
    sets3 = rng.sample(all3, 3000) if quick else all3
    out["k3_full_basis_leap2"] = run_family(3, sets3, 2, ALL_TABLES, seed=11)
    print("k=3 full basis done", time.time() - t0, flush=True)
    out["k3_unate_basis_leap2"] = run_family(3, rng.sample(all3, 6000), 2, UNATE_TABLES, seed=12)
    print("k=3 unate basis done", time.time() - t0, flush=True)
    # k = 4: random targets and random data sets of 6..12 of the 16 inputs
    k = 4
    full = full_mask(k)
    sets4 = []
    for _ in range(300 if quick else 2500):
        size = rng.randint(6, 12)
        pts = rng.sample(range(16), size)
        dm = sum(1 << u for u in pts)
        sets4.append((dm, rng.getrandbits(16)))
    out["k4_full_basis_leap2"] = run_family(4, sets4, 2, ALL_TABLES, seed=13)
    print("k=4 full basis done", time.time() - t0, flush=True)
    # k = 4 with one frozen input: data = all inputs with x4 = 0, random targets
    sets4f = [(0x00FF, rng.getrandbits(16)) for _ in range(200 if quick else 1500)]
    out["k4_frozen_input_leap2"] = run_family(4, sets4f, 2, ALL_TABLES, seed=14)
    print("k=4 frozen done", time.time() - t0, flush=True)
    # negative control on k = 3 data sets with one frozen input
    ctl = [(0x0F, rng.getrandbits(8)) for _ in range(10 if quick else 60)]
    out["control_without_shortest_first"] = control_slack(3, ctl)
    print("control done", time.time() - t0, flush=True)
    out["seconds"] = round(time.time() - t0, 1)
    out["quick"] = quick
    os.makedirs(os.path.join(HERE, "..", "results"), exist_ok=True)
    with open(os.path.join(HERE, "..", "results", "checks.json"), "w") as f:
        json.dump(out, f, indent=1)
    for name, v in out.items():
        if isinstance(v, dict):
            print(name, {x: y for x, y in v.items() if x != "examples_of_violation"})
            if v.get("examples_of_violation"):
                print("  VIOLATIONS:", v["examples_of_violation"])


if __name__ == "__main__":
    main()
