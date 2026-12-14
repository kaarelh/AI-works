"""Part 4: the direction-free shares recomputed with the variables worked out a second time.

lm_depth2_geom.py (`groups`) and lm_depth3_shares.py compute, for a token and layer, the share of the variation of
the states over the input assignments that lies between the groups of a grouping.  What can go wrong there is the
labelling: which prompts form a group of assignments, what the value of each gate is, and what the other gate word
would have given.  This script works those out again without the code of the two scripts: for the two-level prompts
from the arrays saved with the states, for the chains by parsing every prompt's text and evaluating the circuit.
The share itself is the same four lines (between-group over total sum of squares).  It compares with the stored
results (tolerance 1e-6) and exits with an error if any differs.

  python src/check_shares.py --tokens_acts runs/acts/<tag>_tokens --acts runs/acts/<tag>_depth2.npz \
      --chain_acts runs/acts/<tag>_depth3 --tag <tag>
"""
import argparse, json, os, sys
import numpy as np

R = os.path.join(os.path.dirname(__file__), "..", "results")


def share(H, key):
    mu = H.mean(0)
    tot = ((H - mu) ** 2).sum()
    bet = 0.0
    for k in sorted(set(key.tolist())):
        ix = np.where(key == k)[0]
        bet += len(ix) * ((H[ix].mean(0) - mu) ** 2).sum()
    return bet / tot


def two_level(a):
    z = np.load(a.acts, allow_pickle=True)
    info = json.load(open(os.path.join(a.tokens_acts, "info.json")))
    T = np.load(os.path.join(a.tokens_acts, "tokens.f16"), mmap_mode="r")
    assert T.shape == tuple(info["shape"])
    lab, lays = info["labels"], info["layers"]
    n = len(z["g1"])
    rows = np.arange(n)
    av, bv, cv = z["vals"][rows, z["a"]], z["vals"][rows, z["b"]], z["vals"][rows, z["c"]]
    groups = {}
    for i in range(n):
        groups.setdefault((str(z["g1"][i]), int(z["a"][i]), int(z["b"][i]), int(z["slot"][i])), []).append(i)
    assert len(groups) == 24 and all(len(v) == 8 for v in groups.values())
    stored = json.load(open(os.path.join(R, f"lm_depth2_geom_{a.tag}.json")))["by_token"]
    worst, count = 0.0, 0
    for tok in stored:
        for layer in stored[tok]:
            if "groups" not in stored[tok][layer]:
                continue
            H = np.asarray(T[:, lays.index(int(layer)), lab.index(tok)], dtype=np.float64)
            acc = {k: [] for k in ("mid", "mid*", "(a,b)", "c", "inputs at 1")}
            for (w, *_), ix in groups.items():
                ix = np.array(ix)
                AND, OR = av[ix] & bv[ix], av[ix] | bv[ix]
                own, other = (AND, OR) if w == "AND" else (OR, AND)
                acc["mid"].append(share(H[ix], own)); acc["mid*"].append(share(H[ix], other))
                acc["(a,b)"].append(share(H[ix], 2 * av[ix] + bv[ix])); acc["c"].append(share(H[ix], cv[ix]))
                acc["inputs at 1"].append(share(H[ix], av[ix] + bv[ix] + cv[ix]))
            for k, v in acc.items():
                d = abs(float(np.mean(v)) - stored[tok][layer]["groups"]["all"][k])
                worst = max(worst, d); count += 1
    print(f"two-level prompts: {count} shares (tokens x layers x 5 groupings) recomputed, largest difference from the stored ones {worst:.2e}")
    return worst


def chains(a):
    info = json.load(open(os.path.join(a.chain_acts, "info.json")))
    texts = info["texts"]
    stored = json.load(open(os.path.join(R, f"lm_depth3_shares_{a.tag}.json")))["by_token"]
    # the circuit of a chain, parsed from its text: four input lines, then  vK: WORD, varX, varY  three times
    meta = []
    for t in texts:
        lines = t.strip().split("\n")
        val = {}
        gates = []
        for ln in lines:
            name, rest = ln.split(": ")
            parts = rest.split(", ")
            if len(parts) == 1:
                val[name] = int(parts[0])
            else:
                gates.append((name, parts[0], parts[1], parts[2]))
        assert len(gates) == 3 and len(val) == 4, t
        g = lambda w, x, y: (x & y) if w == "AND" else (x | y)
        (n1, w1, x1, y1), (n2, w2, x2, y2), (n3, w3, x3, y3) = gates
        a_, b_ = val[x1], val[y1]
        c_ = val[y2] if x2 == n1 else val[x2]
        d_ = val[y3] if x3 == n2 else val[x3]
        v1 = g(w1, a_, b_); v2 = g(w2, v1, c_); out = g(w3, v2, d_)
        o = lambda w: "OR" if w == "AND" else "AND"
        v1s = g(o(w1), a_, b_); v2s = g(o(w2), v1, c_)
        meta.append(dict(words=(w1, w2, w3), place=(x1, y1, x2, y2, x3, y3), v1=v1, v1s=v1s, v2=v2, v2s=v2s, out=out,
                         outs=g(o(w3), v2, d_), v2f=g(w2, v1s, c_), outf=g(w3, v2s, d_), ab=2 * a_ + b_, v1c=2 * v1 + c_, v2d=2 * v2 + d_))
    groups = {}
    for i, m in enumerate(meta):
        groups.setdefault((m["words"], m["place"]), []).append(i)
    assert len(groups) == 48 and all(len(v) == 16 for v in groups.values()), (len(groups), sorted(set(len(v) for v in groups.values())))
    keys = {"v1": "v1", "v1*": "v1s", "v2": "v2", "v2*": "v2s", "v2 from v1*": "v2f", "out": "out", "out*": "outs", "out from v2*": "outf",
            "(a,b)": "ab", "(v1,c)": "v1c", "(v2,d)": "v2d"}
    n_layers, first = len(info["layers"]), info["layers"][0]
    worst, count = 0.0, 0
    for tok in stored:
        M = np.memmap(os.path.join(a.chain_acts, f"{tok}.f16"), dtype=np.float16, mode="r").reshape(len(texts), n_layers, -1)
        for layer in stored[tok]:
            H = np.asarray(M[:, int(layer) - first], dtype=np.float64)
            for name, k in keys.items():
                v = [share(H[np.array(ix)], np.array([meta[i][k] for i in ix])) for ix in groups.values()]
                d = abs(float(np.mean(v)) - stored[tok][layer]["shares"][name])
                worst = max(worst, d); count += 1
    print(f"three-level chains: {count} shares (tokens x layers x {len(keys)} groupings) recomputed, largest difference from the stored ones {worst:.2e}")
    return worst


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--tokens_acts", required=True); ap.add_argument("--acts", required=True)
    ap.add_argument("--chain_acts", default=""); ap.add_argument("--tag", required=True)
    a = ap.parse_args()
    w = two_level(a)
    if a.chain_acts:
        w = max(w, chains(a))
    print("PASS" if w < 1e-6 else "FAIL")
    sys.exit(0 if w < 1e-6 else 1)
