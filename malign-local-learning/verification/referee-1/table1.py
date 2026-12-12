"""Referee 1: Table 1 of the note (Bayesian columns), the shares of functions that depend on
the frozen input, and the smallest-coincidence shares, recomputed with bayes_ref.py."""
import json
import sys
import time

from bayes_ref import deviation_table, dependence_table, counts_last_gate

CASES = [
    ("x1 and x2", 3, 5, lambda x: x[0] & x[1], 3),
    ("x1 xor x2", 3, 5, lambda x: x[0] ^ x[1], 3),
    ("x1", 3, 5, lambda x: x[0], 3),
    ("(x1 and x2) xor x3", 4, 4, lambda x: (x[0] & x[1]) ^ x[2], 2),
    ("(x1 and x2) or x3", 4, 4, lambda x: (x[0] & x[1]) | x[2], 2),
]


def main():
    out = {"table1": [], "dependence_row1": None}
    for name, k, smax, f, bru in CASES:
        t0 = time.time()
        rows = deviation_table(k, f, smax, check_brute_upto=bru, progress=True)
        out["table1"].append({"world": name, "k": k, "rows": {
            s: {"fitting": fit, "deviating": dev, "share": None if sh is None else str(sh),
                "float": None if sh is None else float(sh)} for s, (fit, dev, sh) in rows.items()}})
        print(name, [(s, fit, None if sh is None else round(float(sh), 4))
                     for s, (fit, dev, sh) in rows.items()], round(time.time() - t0, 1), flush=True)
    smax = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    t0 = time.time()
    rows = dependence_table(3, lambda x: x[0] & x[1], smax, progress=True)
    out["dependence_row1"] = {s: {"fitting": fit, "depending": dep, "share": str(sh),
                                  "float": float(sh)} for s, (fit, dep, sh) in rows.items()}
    print("depends on v:", [(s, round(float(sh), 4)) for s, (fit, dep, sh) in rows.items()],
          round(time.time() - t0, 1), flush=True)
    with open(sys.argv[2] if len(sys.argv) > 2 else "/dev/null", "w") as fh:
        json.dump(out, fh, indent=1)


if __name__ == "__main__":
    main()
