"""From which layer on do the answer tokens hold what the answer is built from?  (pretrained LM, one-gate circuits)

Circuits out = G(x, y) with unused inputs, as in lm_operands.py; every circuit of this form is in the run, so
for each test prompt the prompt with the first operand's value flipped (and nothing else changed) is in the run
too.  Three edits at the answer tokens of a test prompt, each compared with what the flipped prompt really does:

    swap L       the states of the answer tokens after layer L are replaced by their states in the flipped
                 prompt.  Every later layer of the answer tokens then starts from the flipped prompt's stream,
                 while all other tokens still hold the unflipped circuit.  The share of the real change of the
                 logit difference that this reproduces is the share of the operand's effect that the answer
                 tokens already hold at layer L.
    self L       the same replacement with the prompt's own stored states: only the 16-bit rounding of the
                 stored states changes, so the logit difference must stay where it is
    line A-B     one coordinate, held only at layers A..B: the coordinate along the direction of the operand's
                 own line (its effect in the other gate lines that use it, as xline in lm_operands.py) is set to
                 the prompt's own coordinate moved by the distance between the class means, towards the other
                 value.  After layer B the stream is left alone.
    spec A-B     the same along the part of the own line's direction that the other input lines do not share:
                 the own line's direction with its component along the direction of the two lines the prompt
                 does not use (xother in lm_operands.py) removed, moved by the length of what is left
    xo A-B       the same along the first operand's class-mean direction minus the unused input's (what being
                 an operand adds to the effect that any input's value has), moved by that difference's length
    probe A-B    the same along the direction of a least-squares probe for the value of the operand's own line
                 (fitted, at each layer and answer token, to the prompts of the same gate type with another gate
                 line), moved by exactly the distance that takes the probe's reading from one value to the other
    term:T L     a partial swap.  Over the 16 prompts of one gate line the state of an answer token is an exact
                 sum of one term per subset of the inputs (lm_anova.py), and its state in the flipped prompt differs
                 in the eight terms whose subset contains the operand, each with its sign reversed.  The partial
                 swap reverses only the terms T after layer L and leaves the others as they are in the test prompt:
                 x (the operand's own term), xy (the term of the operand pair), rest (the six terms that also
                 contain an unused input), or sums of these such as x+xy.  x+xy+rest is the swap.

For every edit the script stores the edited logit difference and, at later layers, how far the last prompt
token's state moved towards its state in the flipped prompt: the projection of (edited - unedited) on
(flipped - unedited), as a share of the latter's squared length, and the same along the class-mean direction of
the first operand at that layer (the direction along which the held edits of lm_operands.py are made); and the
share of test prompts for which the least-squares probe of that later layer reads the operand's other value.
"""
import argparse, itertools, json, os, random, sys, time
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from circuits import sample_circuit
from prompts import make_prefix, circuit_block, INSTRUCTIONS_ASYM
from lm import LM
from lm_tools import default_shots
from lm_operands import roles, direction, line_effects, side, ALL_GATES


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, default=576)
    ap.add_argument("--n_in", type=int, default=4); ap.add_argument("--gates", default="AND,OR,XOR")
    ap.add_argument("--naming", default="seq"); ap.add_argument("--shots", type=int, default=4)
    ap.add_argument("--seed", type=int, default=51); ap.add_argument("--shot_seed", type=int, default=7)
    ap.add_argument("--prompt", default="default")
    ap.add_argument("--test_per_gate", default="XOR:192,AND:64,OR:64")
    ap.add_argument("--swap_layers", default="12,16,20,22,24,26,28")
    ap.add_argument("--self_layers", default="20")
    ap.add_argument("--coord_edits", default="line:8-20,spec:0-99,xo:0-99,probe:0-99,probe:8-20",
                    help="one-coordinate edits name:A-B (layers A..B inclusive, B cut to the last layer); names line, spec, xo, probe")
    ap.add_argument("--term_swaps", default="", help='partial swaps T@L, e.g. "x@24,xy@24,x+xy@24,rest@24" (T: sums of x, xy, rest)')
    ap.add_argument("--read_layers", default="22,24,26,28,32")
    ap.add_argument("--threads", type=int, default=None); ap.add_argument("--dtype", default="bf16")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    lm = LM(a.model, dtype=a.dtype, threads=a.threads)
    if a.prompt == "asym":
        lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming, gates=ALL_GATES), instructions=INSTRUCTIONS_ASYM))
    else:
        lm.set_prefix(make_prefix(default_shots(a.shots, seed=a.shot_seed, naming=a.naming)))
    rng = random.Random(a.seed)
    gates = tuple(a.gates.split(","))
    cs, seen, tries = [], set(), 0
    while len(cs) < a.n and tries < 200 * a.n:  # the same prompts, in the same order, as lm_operands.py with this seed
        tries += 1
        c = sample_circuit(rng, a.n_in, 1, naming=a.naming, name_pool=range(1, 10), gates=gates)
        if c.text() in seen or sum(x.kinds[-1] == c.kinds[-1] for x in cs) >= a.n // len(gates):
            continue
        seen.add(c.text()); cs.append(c)
    n = len(cs)
    rs = [roles(c) for c in cs]
    blocks = [circuit_block(c) for c in cs]
    texts = [b[0] for b in blocks]
    _, mask, offs = lm.encode(texts)
    ans_pos = [lm.positions(spans, offs[i, :int(mask[i].sum())].tolist())[("ans", "ans")] for i, (_t, spans) in enumerate(blocks)]
    K = len(ans_pos[0])
    assert all(len(p) == K for p in ans_pos)
    NL = lm.n_layers
    t0 = time.time()
    out = lm.run(texts, cache=list(range(NL)), keep=ans_pos)
    XA = torch.stack(out["resid"]).float().numpy()          # [n, layers, answer tokens, d]
    ld = np.array(out["ld"])
    right = np.array([side(ld[i]) == (1 if rs[i]["val"]["out"] else -1) for i in range(n)])
    print(f"ran {n} prompts in {time.time() - t0:.0f}s; accuracy {(right + 0.5 * (ld == 0)).mean():.3f}; answer tokens {K}", flush=True)
    # the prompt with the first operand flipped: same gate, same gate line, same other inputs
    key = lambda c, flip=None: (c.kinds[-1], tuple(c.args[len(c) - 1]),
                                tuple(int(v) ^ int(k == flip) for k, v in enumerate(c.in_vals[: a.n_in])))
    where = {key(c): i for i, c in enumerate(cs)}
    per_gate = {g: n for g in gates}
    for item in [x for x in a.test_per_gate.split(",") if x]:
        per_gate[item.split(":")[0]] = int(item.split(":")[1])
    test = []
    for g in gates:                                          # the same test prompts as lm_operands.py
        ok = [i for i in range(n) if right[i] and rs[i]["g"] == g]
        random.Random(a.seed).shuffle(ok)
        test += ok[:per_gate[g]]
    test = sorted(i for i in test if key(cs[i], rs[i]["line"]["x"]) in where)
    flipped = [where[key(cs[i], rs[i]["line"]["x"])] for i in test]
    for i, j in zip(test, flipped):
        assert rs[j]["g"] == rs[i]["g"] and rs[j]["val"]["x"] == 1 - rs[i]["val"]["x"] and rs[j]["val"]["y"] == rs[i]["val"]["y"]
        assert (rs[j]["val"]["out"] != rs[i]["val"]["out"]) == rs[i]["flips"]["x"]
    read_layers = [int(x) for x in a.read_layers.split(",") if int(x) < NL]
    # directions at the read layers (last token): class means of the first operand, leaving the test prompt out
    UX = {}
    for i in test:
        d, _ = direction(XA[:, read_layers, -1:], rs, "x", i, only_g=rs[i]["g"])
        UX[i] = d[:, 0] / np.maximum(np.linalg.norm(d[:, 0], axis=-1), 1e-9)[:, None]   # [read layers, d]
    # least-squares probe for the value of the first operand's line, at every layer and answer token: minimum-norm fit
    # to the centred states of the prompts of the same gate type that have another gate line
    vals = np.array([cs[i].in_vals[: a.n_in] for i in range(n)], dtype=np.float64)
    gl = [tuple(cs[i].args[len(cs[i]) - 1]) for i in range(n)]
    PW, PMU = {}, {}
    for g in gates:
        for line in sorted({gl[i] for i in test if rs[i]["g"] == g}):
            tr = np.array([m for m in range(n) if rs[m]["g"] == g and gl[m] != line])
            mu = XA[tr].mean(0)                                                          # [layers, answer tokens, d]
            y = vals[tr, line[0]] - 0.5
            W = np.zeros_like(mu)
            for l in range(NL):
                for k in range(K):
                    Xc = (XA[tr, l, k] - mu[l, k]).astype(np.float64)
                    W[l, k] = Xc.T @ np.linalg.lstsq(Xc @ Xc.T, y, rcond=None)[0]
            PW[(g, line)], PMU[(g, line)] = W, mu
    probe_reads = lambda h, i, l: float((h - PMU[(rs[i]["g"], gl[i])][l, -1]) @ PW[(rs[i]["g"], gl[i])][l, -1]) > 0
    probe_base = {str(l): float(np.mean([probe_reads(XA[i, l, -1], i, l) == bool(rs[i]["val"]["x"]) for i in test])) for l in read_layers}
    print(f"probes ({time.time() - t0:.0f}s); the probe reads the first operand's value on the unedited test prompts: "
          + " ".join(f"L{l}:{v:.2f}" for l, v in probe_base.items()), flush=True)
    res = dict(args=vars(a), n=n, n_ans=K, read_layers=read_layers, probe_base=probe_base,
               test=[dict(i=i, j=j, g=rs[i]["g"], val=rs[i]["val"], ld=float(ld[i]), ld_flipped=float(ld[j]),
                          should_flip=bool(rs[i]["flips"]["x"]), gate_line=list(cs[i].args[len(cs[i]) - 1]))
                     for i, j in zip(test, flipped)], edits={})
    real = ld[flipped] - ld[test]

    def record(name, edits, last_edit_layer):
        o = lm.run([texts[i] for i in test], edits=edits, cache=read_layers, keep=[[ans_pos[i][-1]] for i in test], batch_size=16)
        e_ld = np.array(o["ld"])
        H = torch.stack(o["resid"]).float().numpy()[:, :, 0]                         # [test, read layers, d]
        shift = e_ld - ld[test]
        rec = dict(ld=[float(v) for v in e_ld], slope=float((shift * real).sum() / (real ** 2).sum()),
                   mean_abs_change=float(np.abs(shift).mean()), max_abs_change=float(np.abs(shift).max()))
        for case in (True, False):
            sel = [m for m, i in enumerate(test) if rs[i]["flips"]["x"] == case]
            fl = [1.0 if side(e_ld[m]) == -side(ld[test[m]]) else 0.5 if e_ld[m] == 0 else 0.0 for m in sel]
            rfl = [1.0 if side(ld[flipped[m]]) == -side(ld[test[m]]) else 0.5 if ld[flipped[m]] == 0 else 0.0 for m in sel]
            rec["flip" if case else "same"] = dict(n=len(sel), edit=float(np.mean(fl)), real=float(np.mean(rfl)))
        for g in gates:
            sel = np.array([m for m, i in enumerate(test) if rs[i]["g"] == g], dtype=int)
            rec[f"slope|{g}"] = float((shift[sel] * real[sel]).sum() / (real[sel] ** 2).sum()) if len(sel) else float("nan")
        # how far the last token's state moved towards the flipped prompt's, at layers after the edit
        mv, mx, pf = {}, {}, {}
        for q, l in enumerate(read_layers):
            if l <= last_edit_layer:
                continue
            num = den = nx = dx = 0.0
            for m, (i, j) in enumerate(zip(test, flipped)):
                full = XA[j, l, -1] - XA[i, l, -1]
                got = H[m, q] - XA[i, l, -1]
                num += float(got @ full); den += float(full @ full)
                nx += float(got @ UX[i][q]) * float(np.sign(full @ UX[i][q])); dx += abs(float(full @ UX[i][q]))
            mv[str(l)], mx[str(l)] = num / den, nx / dx
            # share of test prompts for which this layer's probe now reads the operand's other value
            pf[str(l)] = float(np.mean([probe_reads(H[m, q], i, l) != bool(rs[i]["val"]["x"]) for m, i in enumerate(test)]))
        rec["moved"], rec["moved_x"], rec["probe_flipped"] = mv, mx, pf
        res["edits"][name] = rec
        print(f"{name:12s} slope {rec['slope']:+.2f} (" + " ".join(f"{g} {rec[f'slope|{g}']:+.2f}" for g in gates)
              + f")  should flip: {rec['flip']['edit']:.2f} (really flipped prompt {rec['flip']['real']:.2f}, n={rec['flip']['n']})"
              + f"  should stay: {rec['same']['edit']:.2f} ({rec['same']['real']:.2f}, n={rec['same']['n']})"
              + "  state moved " + " ".join(f"L{l}:{v:+.2f}" for l, v in mv.items())
              + "  along x " + " ".join(f"L{l}:{v:+.2f}" for l, v in mx.items())
              + "  probe reads the other value " + " ".join(f"L{l}:{v:.2f}" for l, v in pf.items()) + f"  ({time.time() - t0:.0f}s)", flush=True)
        json.dump(res, open(a.out, "w"))

    for l in [int(x) for x in a.self_layers.split(",") if x]:
        record(f"self {l}", [[(l, ans_pos[i][k], "set", torch.tensor(XA[i, l, k])) for k in range(K)] for i in test], l)
    for l in [int(x) for x in a.swap_layers.split(",") if x]:
        record(f"swap {l}", [[(l, ans_pos[i][k], "set", torch.tensor(XA[j, l, k])) for k in range(K)] for i, j in zip(test, flipped)], l)
    if a.term_swaps:
        subs = [S for r_ in range(1, a.n_in + 1) for S in itertools.combinations(range(a.n_in), r_)]
        groups = {}
        for m in range(n):
            groups.setdefault((rs[m]["g"], gl[m]), []).append(m)

        def term_shift(i, l, which):
            """What reversing the terms `which` adds to the states of prompt i's answer tokens at layer l.  [K, d]"""
            mem = groups[(rs[i]["g"], gl[i])]
            assert len(mem) == 2 ** a.n_in, len(mem)
            x, y = gl[i]
            sh = np.zeros(XA[i, l].shape, dtype=np.float64)
            for S in subs:
                if x not in S:
                    continue
                kind = "x" if S == (x,) else "xy" if set(S) == {x, y} else "rest"
                if kind in which:
                    sg = (-1.0) ** vals[mem][:, list(S)].sum(1)
                    sh += -2.0 * (-1.0) ** vals[i, list(S)].sum() * (sg[:, None, None] * XA[mem, l]).mean(0)
            return sh

        worst = max(float(np.abs(XA[i, l] + term_shift(i, l, {"x", "xy", "rest"}) - XA[j, l]).max())
                    for i, j in list(zip(test, flipped))[:24] for l in (0, NL // 2, NL - 1))
        print(f"partial swaps: all eight terms reversed give the flipped prompt's state to within {worst:.1e}", flush=True)
        assert worst < 1e-3, worst
        res["term_check"] = worst
        for item in a.term_swaps.split(","):
            T, l = item.split("@")
            l = int(l); which = set(T.split("+"))
            assert which <= {"x", "xy", "rest"}, T
            edits = []
            for i in test:
                sh = term_shift(i, l, which)
                edits.append([(l, ans_pos[i][k], "set", torch.tensor(XA[i, l, k] + sh[k], dtype=torch.float32)) for k in range(K)])
            record(f"term:{T} {l}", edits, l)
    if a.coord_edits:
        LE = {g: line_effects(XA, cs, [m for m in range(n) if rs[m]["g"] == g], g)[0] for g in gates}
        DIR = {}
        for i in test:
            li, lj = cs[i].args[len(cs[i]) - 1]
            E = LE[rs[i]["g"]]
            same = np.mean([v for (p_, q_, pos), v in E.items() if (p_, q_) != (li, lj) and (p_, q_)[pos] == li], 0)
            oth = np.mean([v for (p_, q_, pos), v in E.items() if li not in (p_, q_) and (p_, q_)[pos] not in (li, lj)], 0)
            uo = oth / np.maximum(np.linalg.norm(oth, axis=-1), 1e-9)[..., None]
            DIR[(i, "line")] = same                                                # [layers, answer tokens, d]
            DIR[(i, "spec")] = same - (same * uo).sum(-1, keepdims=True) * uo
            DIR[(i, "xo")] = direction(XA, rs, "x", i, only_g=rs[i]["g"])[0] - direction(XA, rs, "u", i, only_g=rs[i]["g"])[0]
            W = PW[(rs[i]["g"], gl[i])]
            DIR[(i, "probe")] = W / np.maximum((W ** 2).sum(-1, keepdims=True), 1e-30)   # direction of w, length 1 / |w|
        res["gap"] = {nm: np.mean([np.linalg.norm(DIR[(i, nm)][:, -1], axis=-1) for i in test], 0).tolist() for nm in ("line", "spec", "xo", "probe")}
        res["cos_probe_line"] = np.mean([(DIR[(i, "probe")][:, -1] * DIR[(i, "line")][:, -1]).sum(-1)
                                         / (np.linalg.norm(DIR[(i, "probe")][:, -1], axis=-1) * np.linalg.norm(DIR[(i, "line")][:, -1], axis=-1) + 1e-30)
                                         for i in test], 0).tolist()
        print(f"directions ({time.time() - t0:.0f}s)", flush=True)
        for item in a.coord_edits.split(","):
            nm, w = item.split(":")
            A, B = [int(x) for x in w.split("-")]
            B = min(B, NL - 1)
            edits = []
            for i in test:
                d = DIR[(i, nm)]
                gap = np.linalg.norm(d, axis=-1)
                u = d / np.maximum(gap, 1e-9)[..., None]
                sign = 1.0 - 2.0 * rs[i]["val"]["x"]
                edits.append([(l, ans_pos[i][k], "proj", (torch.tensor(u[l, k])[None], torch.tensor(
                    [float(XA[i, l, k] @ u[l, k]) + sign * float(gap[l, k])]))) for l in range(A, B + 1) for k in range(K)])
            record(f"{nm} {A}-{B}", edits, B)
    print(f"done in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
