"""Referee 3: a DIAGNOSTIC, not part of the independent verification.

Written after my own numbers for Table 3 were in results/table3.json.  The cell N = 24,
theta = 1 of the note's Table 3 (27 / 9 / 100) is the one cell that my runs (39.1 / 17.0 / 95.8
on 2000 samples) do not match well.  To see whether this is the seed or the implementation,
this script calls the note's own function finite_samples() from code/run_irrelevant.py for
that cell (and for N = 24, theta = 2 and N = 1536, theta = 8) with other seeds.  Nothing is
written to code/ or results/.

Usage: python3 note_code_other_seeds.py [out.json]
"""
import json
import os
import sys
import time
from multiprocessing import Pool

sys.dont_write_bytecode = True                     # write nothing into ../../code
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "code"))


def work(job):
    import run_irrelevant as ri
    N, theta, seed, runs = job
    cell = ri.finite_samples([N], [theta], runs, seed)[0]
    return job, cell


def main():
    t0 = time.time()
    jobs = []
    for N, theta, runs, nseeds in ((24, 1, 250, 8), (24, 2, 250, 4), (1536, 8, 100, 8)):
        for s in range(nseeds):
            jobs.append((N, theta, 9000 + 100 * theta + N + s, runs))
    out = {}
    with Pool(4) as p:
        for job, cell in p.imap_unordered(work, jobs, chunksize=1):
            name = "N=%d theta=%d" % (job[0], job[1])
            t = out.setdefault(name, {"runs": 0, "reads_z": 0, "z11_differs": 0, "fit": 0,
                                      "no_gate": 0, "h0_is_z": 0, "gates": 0.0})
            t["runs"] += cell["runs"]
            t["reads_z"] += cell["runs_with_a_gate_reading_z"]
            t["z11_differs"] += cell["runs_with_another_answer_at_some_input_with_z_11"]
            t["fit"] += cell["fit"]
            t["no_gate"] += cell["runs_with_no_gate"]
            t["h0_is_z"] += cell["runs_whose_h0_is_a_z_coordinate_or_its_negation"]
            t["gates"] += cell["mean_gates"] * cell["runs"]
    for name, t in out.items():
        n = t["runs"]
        t["per_cent (reads z / z11 differs / fits)"] = "%.1f / %.1f / %.1f" % (
            100 * t["reads_z"] / n, 100 * t["z11_differs"] / n, 100 * t["fit"] / n)
        t["mean_gates"] = round(t.pop("gates") / n, 2)
    out["seconds"] = round(time.time() - t0, 1)
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 1:
        json.dump(out, open(sys.argv[1], "w"), indent=1)


if __name__ == "__main__":
    main()
