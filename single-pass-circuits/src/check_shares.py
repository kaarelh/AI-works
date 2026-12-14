"""Part 4: the direction-free shares recomputed with the variables worked out a second time.

lm_depth2_geom.py (`groups`) and lm_depth3_shares.py compute, for a token and layer, the share of the variation of
the states over the input assignments that lies between the groups of a grouping.  What can go wrong there is the
labelling: which prompts form a group of assignments, what the value of each gate is, and what the other gate word
would have given.  This script works those out again without the code of the two scripts: for the two-level prompts
from the arrays saved with the states, for the chains by parsing every prompt's text and evaluating the circuit.
The share itself is the same four lines (between-group over total sum of squares).  It compares with the stored
results (tolerance 1e-6) and exits with an error if any differs.  For the two-level prompts it covers every grouping
of table nl_shares over both forms and in each form, and the share that differs between the gate words; for the
chains every stored grouping.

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
    g = lambda w, x, y: (x & y) if w == "AND" else (x | y)
    names = ("mid", "mid*", "(a,b)", "c", "(mid,c)", "(mid*,c)", "out", "inputs at 1")
    # the two forms of one placement, for the share that differs between the gate words
    place = {}
    for (w, la, lb, sl), ix in groups.items():
        place.setdefault((la, lb, sl), {})[w] = ix
    assert len(place) == 12 and all(sorted(v) == ["AND", "OR"] for v in place.values())
    ss = lambda X: float(((X - X.mean(0)) ** 2).sum())
    worst, count, n_word = 0.0, 0, 0
    for tok in stored:
        for layer in stored[tok]:
            e = stored[tok][layer]
            if "groups" not in e:
                continue
            H = np.asarray(T[:, lays.index(int(layer)), lab.index(tok)], dtype=np.float64)
            acc = {k: [] for k in names}
            form_of = []
            for (w, *_), ix in groups.items():
                ix = np.array(ix)
                assert len(set(z["g2"][ix].tolist())) == 1
                w2 = str(z["g2"][ix[0]])
                form_of.append(f"{w}>{w2}")
                AND, OR = av[ix] & bv[ix], av[ix] | bv[ix]
                own, other = (AND, OR) if w == "AND" else (OR, AND)
                out = np.array([g(w2, int(m), int(c)) for m, c in zip(own, cv[ix])])
                acc["mid"].append(share(H[ix], own)); acc["mid*"].append(share(H[ix], other))
                acc["(a,b)"].append(share(H[ix], 2 * av[ix] + bv[ix])); acc["c"].append(share(H[ix], cv[ix]))
                acc["(mid,c)"].append(share(H[ix], 2 * own + cv[ix])); acc["(mid*,c)"].append(share(H[ix], 2 * other + cv[ix]))
                acc["out"].append(share(H[ix], out))
                acc["inputs at 1"].append(share(H[ix], av[ix] + bv[ix] + cv[ix]))
            form_of = np.array(form_of)
            for k, v in acc.items():
                v = np.array(v)
                d = abs(float(v.mean()) - e["groups"]["all"][k])
                worst = max(worst, d); count += 1
                for form in sorted(set(form_of.tolist())):
                    d = abs(float(v[form_of == form].mean()) - e["groups"]["by_form"][form][k])
                    worst = max(worst, d); count += 1
            if "word_share" in e:
                ws = []
                for pl, two in place.items():
                    st = {w: {tuple(int(x) for x in z["vals"][i]): H[i] for i in two[w]} for w in ("AND", "OR")}
                    keys = sorted(st["AND"])
                    assert keys == sorted(st["OR"]) and len(keys) == 8
                    A = np.stack([st["AND"][k] for k in keys]); O = np.stack([st["OR"][k] for k in keys])
                    ws.append(0.5 * ss(A - O) / (ss(A) + ss(O)))
                d = abs(float(np.mean(ws)) - e["word_share"])
                worst = max(worst, d); n_word += 1
    print(f"two-level prompts: {count} shares (tokens x layers x {len(names)} groupings, over both forms and in each form) and {n_word} "
          f"shares that differ between the gate words recomputed, largest difference from the stored ones {worst:.2e}")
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
                         outs=g(o(w3), v2, d_), v2f=g(w2, v1s, c_), outf=g(w3, v2s, d_), ab=2 * a_ + b_, v1c=2 * v1 + c_, v2d=2 * v2 + d_,
                         v1sc=2 * v1s + c_, v2sd=2 * v2s + d_, c=c_, d=d_, abc=4 * a_ + 2 * b_ + c_, n1=a_ + b_ + c_ + d_, cd=2 * c_ + d_))
    groups = {}
    for i, m in enumerate(meta):
        groups.setdefault((m["words"], m["place"]), []).append(i)
    assert len(groups) == 48 and all(len(v) == 16 for v in groups.values()), (len(groups), sorted(set(len(v) for v in groups.values())))
    keys = {"v1": "v1", "v1*": "v1s", "v2": "v2", "v2*": "v2s", "v2 from v1*": "v2f", "out": "out", "out*": "outs", "out from v2*": "outf",
            "(a,b)": "ab", "(v1,c)": "v1c", "(v2,d)": "v2d", "(v1*,c)": "v1sc", "(v2*,d)": "v2sd", "c": "c", "d": "d", "(a,b,c)": "abc",
            "inputs at 1": "n1", "(c,d)": "cd"}
    assert set(keys) == set(next(iter(next(iter(stored.values())).values()))["shares"]), "a stored grouping is not recomputed"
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
