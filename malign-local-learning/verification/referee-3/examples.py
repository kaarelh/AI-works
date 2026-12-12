"""Referee 3: small exact examples used in the report.

  h0_exception    product data on which a run returns h0 and h0 may be a z-coordinate: the
                  hypothesis returned then depends on z (the exception of Theorem 3(b)).
  other_output    a shared circuit with one output that depends on z: an admissible block for an
                  output that does not depend on z has a pointer to z (Section 13, "Not shown").
  joint_act       two outputs: a joint output pattern that occurs at no data point occurs off
                  the data.
  table2_spare    Table 2 by number of spare gates.

Usage: python3 examples.py [out.json]
"""
import json
import sys

from engine import ALL16, Data, stage, explore, extend
from thm3 import build


def name_fn(D, t):
    for nm, f in D.trivial():
        if f == t:
            return nm
    return hex(t)


def main():
    out = {}
    # ---- h0 exception: k = 4, y = (x1, x2, x3), z = x4, all 16 inputs, label = parity of y
    k = 4
    X = [sum(1 << u for u in range(16) if (u >> i) & 1) for i in range(k)]
    par = X[0] ^ X[1] ^ X[2]
    D = Data.from_target(4, range(16), par)
    L0, best = D.best_trivial()
    r1 = explore(D, 1, ALL16, 1, {3})
    r2 = explore(D, 2, ALL16, 1, {3})
    out["h0_exception"] = {
        "data": "k = 4, all 16 inputs, label x1 xor x2 xor x3, y = (x1, x2, x3), z = x4 (product data)",
        "L0": L0, "least_error_trivial_hypotheses": [nm for nm, _ in best],
        "of_them_depending_on_z": r1["h0_dep_z"],
        "leap1: stages": r1["stages"], "leap1: stuck_states": r1["stuck_states"],
        "leap1: every run returns h0; under the uniform rule h0 depends on z with probability":
            "%d/%d" % (len(r1["h0_dep_z"]), len(best)),
        "leap2: stages": r2["stages"], "leap2: fit_states": r2["fit_states"],
        "leap2: z_blocks": r2["z_blocks"]}
    # the same with a threshold on a noiseless product: k = 3, y = (x1, x2), z = x3, label x1 xor x2
    X3 = [sum(1 << u for u in range(8) if (u >> i) & 1) for i in range(3)]
    D = Data.from_target(3, range(8), X3[0] ^ X3[1])
    L0, best = D.best_trivial()
    r = explore(D, 3, ALL16, 5, {2})
    out["h0_exception_threshold"] = {
        "data": "k = 3, all 8 inputs, label x1 xor x2, z = x3, threshold 5 (L0 = 4)",
        "L0": L0, "least_error_trivial_hypotheses": [nm for nm, _ in best],
        "stages": r["stages"], "of_them_depending_on_z": r["h0_dep_z"]}

    # ---- another output that depends on z
    # k = 3, y = (x1, x2), z = x3, all 8 inputs, one shared circuit.
    # Output A = (x1 xor x3) and not x2 depends on z.  Output B = nor(x1, x2) does not.
    # Stage 1 serves A (a two-gate block), stage 2 serves B.  Improving is the fresh-data rule:
    # fewer errors on the output's labels than each constant, each wire and each negation.
    k = 3
    X = X3
    FULL = 255
    fA = (X[0] ^ X[2]) & (FULL ^ X[1])
    fB = FULL ^ (X[0] | X[1])
    DA = Data.from_target(3, range(8), fA)
    DB = Data.from_target(3, range(8), fB)
    W = list(DA.X)
    stA = stage(DA, W, DA.fresh_bound(W), 2, ALL16, {2}, want_blocks=True)
    blkA = ((6, 0, 2), (2, 3, 1))                  # g1 = x1 xor x3, g2 = g1 and not x2
    assert blkA in [tuple(b) for b in stA["blocks"]]
    W1 = extend(DA, W, blkA)
    assert W1[-1] == fA
    stB = stage(DB, W1, DB.fresh_bound(W1), 2, ALL16, {2}, want_blocks=True)
    zb = [b for b in stB["blocks"] if any(p == 2 for g in b for p in g[1:])]
    # the same stage for B by plain enumeration, without the engine
    def bits(f):
        return [(f >> u) & 1 for u in range(8)]
    wires = [bits(w) for w in W1]
    lab = bits(fB)
    least = min(min(sum(a != b for a, b in zip(w, lab)), sum(a == b for a, b in zip(w, lab)))
                for w in wires + [[0] * 8])
    plain = []
    for tt in range(16):
        for a in range(len(wires)):
            for b in range(len(wires)):
                g = [(tt >> (wires[a][u] + 2 * wires[b][u])) & 1 for u in range(8)]
                e = sum(x != y for x, y in zip(g, lab))
                if e < least:
                    plain.append(((tt, a, b), e, any(g[u] != g[u ^ 4] for u in range(8))))
    out["other_output"] = {
        "outputs": "A = (x1 xor x3) and not x2 (depends on z = x3), B = nor(x1, x2) (does not); "
                   "all 8 inputs; one shared circuit",
        "stage 1 (for A): bound, block length, admissible blocks":
            [DA.fresh_bound(W), stA["m"], stA["nblocks"]],
        "block chosen for A (table, pointer, pointer)": repr(blkA),
        "stage 2 (for B): least error among constants, wires and negations": least,
        "stage 2 (for B): block length": stB["m"],
        "stage 2 (for B): admissible blocks": stB["nblocks"],
        "stage 2 (for B): with a pointer to x3": stB["nz"],
        "such blocks": [repr(b) for b in zb],
        "their last gates": [hex(extend(DB, W1, b)[-1]) for b in zb],
        "not x1 and not x2 and x3 is": hex((FULL ^ X[0]) & (FULL ^ X[1]) & X[2]),
        "stage 2: blocks whose last gate depends on x3":
            sum(1 for b in stB["blocks"] if DB.depends(extend(DB, W1, b)[-1], 2)),
        "plain enumeration: improving one-gate blocks (pointers ordered), with a pointer to x3, "
        "whose function depends on x3":
            [len(plain), sum(1 for g, e, d in plain if 2 in g[1:]), sum(1 for g, e, d in plain if d)],
        "plain enumeration: errors of the blocks with a pointer to x3":
            sorted(e for g, e, d in plain if 2 in g[1:])}

    # ---- joint act
    # k = 2, outputs o1 = x1, o2 = x2 (both trivial hypotheses, no gate), data 00, 01, 10
    D1 = Data.from_target(2, [0, 1, 2], 0b1010)       # x1
    D2 = Data.from_target(2, [0, 1, 2], 0b1100)       # x2
    b1 = D1.best_trivial()
    b2 = D2.best_trivial()
    out["joint_act"] = {
        "data": "k = 2, data points 00, 10, 01; output 1 = x1, output 2 = x2",
        "output 1: L0, h0": [b1[0], [nm for nm, _ in b1[1]]],
        "output 2: L0, h0": [b2[0], [nm for nm, _ in b2[1]]],
        "joint pattern (1, 1) on the data": any(((0b1010 >> u) & 1) and ((0b1100 >> u) & 1) for u in (0, 1, 2)),
        "joint pattern (1, 1) at the input 11": bool(((0b1010 >> 3) & 1) and ((0b1100 >> 3) & 1))}

    # ---- Table 2 by spare gates
    try:
        t2 = json.load(open("results/table2.json"))["table2"]
        sD = {"x1&x2": 1, "x1^x2": 1, "x1": 1, "const0": 1}
        out["table2_by_spare_gates (main entry at s = s_D, s_D + 1, ...)"] = {
            w: [t2[w]["s=%d" % s]["main"] for s in range(1, 5)] for w in t2}
    except FileNotFoundError:
        pass
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 1:
        json.dump(out, open(sys.argv[1], "w"), indent=1)


if __name__ == "__main__":
    main()
