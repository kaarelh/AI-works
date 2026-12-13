"""Checks of the machinery that the experiments rely on.  Each prints PASS or FAIL lines.

    python src/checks.py circuits                 ground truth: depths, do-interventions, generator
    python src/checks.py tiny --ckpt <file>       small model: answer branches, no-op edits, full patches
    python src/checks.py lm --model <name>        pretrained LM: cached prefix, no-op edits, full patches
"""
import argparse, os, random, sys
import numpy as np
import torch
sys.path.insert(0, os.path.dirname(__file__))
from circuits import Circuit, random_circuit, sample_circuit

FAILS = []


def report(name, ok, detail=""):
    print(("PASS  " if ok else "FAIL  ") + name + (f"   [{detail}]" if detail else ""), flush=True)
    if not ok:
        FAILS.append(name)


def brute(c, in_vals):
    """Independent evaluator: recursion on the definition, no shared code with Circuit.evaluate."""
    memo = {}

    def val(i):
        if i not in memo:
            if c.kinds[i] == "IN":
                memo[i] = in_vals[i]
            else:
                x, y = val(c.args[i][0]), val(c.args[i][1])
                memo[i] = {"AND": x & y, "OR": x | y, "XOR": x ^ y, "GT": int(x > y), "LT": int(x < y)}[c.kinds[i]]
        return memo[i]
    return [val(i) for i in range(len(c))]


def check_circuits(a):
    rng = random.Random(0)
    cs = [random_circuit(rng, rng.randint(2, 6), rng.randint(1, 12), naming="random", name_pool=range(100),
                         recency=rng.choice([0, 0.3, 1.0])) for _ in range(300)]
    cs = [c for c in cs if any(k != "IN" for k in c.kinds)]
    ok_eval = ok_eager = ok_do = ok_input = ok_edge = ok_desc = True
    for c in cs:
        v = c.evaluate()
        ok_eval &= v == brute(c, c.in_vals)
        d, e = c.depths(), c.eager_depths()
        ok_eager &= all(e[i] <= d[i] for i in range(len(c)))
        i = rng.randrange(len(c))
        cf = c.evaluate(do={i: 1 - v[i]})
        desc = c.descendants(i)
        ok_desc &= all(cf[j] == v[j] for j in range(len(c)) if j != i and j not in desc)
        ok_do &= cf[i] == 1 - v[i]
        if c.kinds[i] == "IN":
            ok_input &= cf == c.flip_input(i).evaluate()
        gates = [j for j in range(len(c)) if c.kinds[j] != "IN"]
        j = rng.choice(gates); slot = rng.randint(0, 1); src = c.args[j][slot]
        ce = c.evaluate(do_edge={(j, slot): 1 - v[src]})
        # an edge intervention leaves the operand itself and everything before gate j alone
        ok_edge &= ce[src] == v[src] and all(ce[k] == v[k] for k in range(j))
        # and equals the node intervention when gate j is the operand's only reader and uses it in one slot only
        if c.children(src) == [j] and c.args[j][0] != c.args[j][1]:
            cn = c.evaluate(do={src: 1 - v[src]})
            ok_edge &= all(ce[k] == cn[k] for k in range(len(c)) if k != src)
    report("evaluate() agrees with an independent recursive evaluator on 300 random circuits", ok_eval)
    report("eager depth <= depth", ok_eager)
    report("do(x) sets x", ok_do)
    report("do(x) changes only descendants of x", ok_desc)
    report("do(input) equals flipping the input", ok_input)
    report("edge do-intervention: local, and equal to the node intervention for a single reader", ok_edge)
    # the asymmetric gates GT and LT (used in one pretrained-model experiment, not in the default gate set)
    from circuits import GATE_FN
    tt = {"GT": {(0, 0): 0, (0, 1): 0, (1, 0): 1, (1, 1): 0}, "LT": {(0, 0): 0, (0, 1): 1, (1, 0): 0, (1, 1): 0}}
    report("GT is 1 only for (1, 0) and LT only for (0, 1), on single bits",
           all(GATE_FN[g](x, y) == v for g in tt for (x, y), v in tt[g].items()))
    ok_mask = True
    for ta in range(16):                 # truth tables over two inputs, held as bitmasks, against bit-by-bit evaluation
        for tb in range(16):
            for g in ("GT", "LT"):
                m = GATE_FN[g](ta, tb)
                ok_mask &= m >= 0 and all(((m >> k) & 1) == GATE_FN[g]((ta >> k) & 1, (tb >> k) & 1) for k in range(4))
    report("GT and LT on truth tables held as bitmasks agree with bit-by-bit evaluation", ok_mask)
    rng5 = random.Random(5)
    cs5 = [random_circuit(rng5, rng5.randint(2, 6), rng5.randint(1, 12), gates=("AND", "OR", "XOR", "GT", "LT"), naming="random",
                          name_pool=range(100), recency=rng5.choice([0, 0.3, 1.0])) for _ in range(300)]
    cs5 = [c for c in cs5 if any(k in ("GT", "LT") for k in c.kinds)]
    report(f"evaluate() agrees with the independent evaluator on {len(cs5)} random circuits that contain GT or LT",
           len(cs5) > 100 and all(c.evaluate() == brute(c, c.in_vals) for c in cs5))
    # generator: non-degenerate gates, balanced values at every depth
    rng = random.Random(1)
    by_depth = {}
    dup = bias = 0
    for _ in range(400):
        c = sample_circuit(rng, rng.randint(3, 6), rng.randint(3, 12), naming="random", name_pool=range(100), recency=0.5,
                           exact_gates=False)
        n_in = [i for i in range(len(c)) if c.kinds[i] == "IN"]
        tables = []
        for i in range(len(c)):
            tt = []
            for m in range(2 ** len(n_in)):
                x = list(c.in_vals)
                for b, j in enumerate(n_in):
                    x[j] = (m >> b) & 1
                tt.append(c.evaluate(in_vals=x)[i])
            tables.append(tuple(tt))
        for i in range(len(c)):
            if c.kinds[i] != "IN":
                dup += tables[i] in tables[:i]
                frac = sum(tables[i]) / len(tables[i])
                bias += not (0.25 <= frac <= 0.75)
        v, d = c.evaluate(), c.depths()
        for i in range(len(c)):
            if c.kinds[i] != "IN":
                t = by_depth.setdefault(d[i], [0, 0]); t[0] += v[i]; t[1] += 1
    report("generator: no gate repeats the truth table of an earlier variable", dup == 0, f"{dup} repeats")
    report("generator: every gate is 1 on 25%-75% of input assignments", bias == 0, f"{bias} outside")
    fr = {d: round(t[0] / t[1], 2) for d, t in sorted(by_depth.items()) if t[1] >= 100}
    report("generator: P(value = 1) between 0.35 and 0.65 at every depth with >= 100 gates",
           all(0.35 <= x <= 0.65 for x in fr.values()), str(fr))


def check_tiny(a):
    from tiny_runner import load_tiny, run
    from train_tiny import sample_train_circuit
    from lm_tools import truncate
    model = load_tiny(a.ckpt, a.threads)
    rng = random.Random(3)
    cs = [sample_train_circuit(rng) for _ in range(40)]
    out = run(model, cs, cache=True)
    # 1. an answer branch equals the answer to the truncated prompt
    worst = 0.0
    for ci, c in enumerate(cs[:15]):
        for j in out["ld"][ci]:
            t = run(model, [truncate(c, j)])["ld"][0][j]
            worst = max(worst, abs(t - out["ld"][ci][j]))
    report("small model: answer branch of gate j = answer to the prompt truncated after line j", worst < 1e-4, f"max diff {worst:.1e}")
    # 2. writing a residual back to itself changes nothing
    L = model.cfg["n_layers"]
    edits = []
    for ci, c in enumerate(cs):
        l = rng.randrange(-1, L); p = rng.randrange(out["resid"][ci].shape[1])
        edits.append([(l, p, "set", out["resid"][ci][l + 1, p])])
    o2 = run(model, cs, edits=edits)
    worst = max(abs(o2["ld"][ci][j] - out["ld"][ci][j]) for ci in range(len(cs)) for j in out["ld"][ci])
    report("small model: a no-op edit leaves every answer unchanged", worst < 1e-4, f"max diff {worst:.1e}")
    # 3. patching every main-sequence token at every layer from another run reproduces that run's answers
    worst = 0.0
    for ci, c in enumerate(cs[:15]):
        x2 = [rng.randint(0, 1) if k == "IN" else None for k in c.kinds]
        src = c.with_inputs(x2)
        os_ = run(model, [src], cache=True)
        T = os_["resid"][0].shape[1]
        o3 = run(model, [c], edits=[[(l, p, "set", os_["resid"][0][l + 1, p]) for l in range(-1, L) for p in range(T)]])
        worst = max(worst, max(abs(o3["ld"][0][j] - os_["ld"][0][j]) for j in os_["ld"][0]))
    report("small model: patching all main-sequence tokens at all layers from another run reproduces its answers",
           worst < 1e-4, f"max diff {worst:.1e}")
    # 4. the one-coordinate edit, read back from the edited run: the coordinate has the target value at every edited
    #    layer, and at the first edited layer nothing else in the activation has changed
    import torch
    g = torch.Generator().manual_seed(0)
    worst_c, worst_r = 0.0, 0.0
    for ci, c in enumerate(cs[:15]):
        T = out["resid"][ci].shape[1]
        p = rng.randrange(T); l0 = rng.randrange(0, L)
        u = torch.randn(out["resid"][ci].shape[-1], generator=g); u = u / u.norm()
        o4 = run(model, [c], edits=[[(l, p, "proj", (u[None], torch.tensor([1.5]))) for l in range(l0, L)]], cache=True)
        h1, h0 = o4["resid"][0], run(model, [c], cache=True)["resid"][0]   # the unedited run of the same single circuit
        worst_c = max(worst_c, max(abs(float(h1[l + 1, p] @ u) - 1.5) for l in range(l0, L)))
        d = h1[l0 + 1, p] - h0[l0 + 1, p]
        worst_r = max(worst_r, float((d - (d @ u) * u).norm()), float((h1[l0 + 1, :p] - h0[l0 + 1, :p]).abs().max()) if p else 0.0)
    report("small model: a held one-coordinate edit sets that coordinate at every edited layer and nothing else at the first",
           worst_c < 1e-4 and worst_r < 1e-4, f"coordinate off by at most {worst_c:.1e}, other change at most {worst_r:.1e}")


def check_lm(a):
    """The wrapper every language-model experiment goes through.  Tolerances: logits of a 16-bit model sit on
    a grid of 0.125 at these magnitudes, so `grid` (two grid steps) is what an edit that should do nothing may
    change, and `loose` is allowed between runs that are batched or fed differently."""
    import torch
    from lm import LM
    from prompts import make_prefix, circuit_block
    from lm_tools import default_shots, run_circuits
    lm = LM(a.model, threads=a.threads, dtype=a.dtype)
    bf = a.dtype == "bf16"
    grid, loose = (0.26, 0.3) if bf else (0.01, 0.02)
    shots = default_shots(4)
    prefix = make_prefix(shots)
    lm.set_prefix(prefix)
    rng = random.Random(5)
    cs = [sample_circuit(rng, 3, 2, out_depth=2, all_used=True, name_pool=range(1, 10)) for _ in range(12)]
    blocks = [circuit_block(c)[0] for c in cs]
    fast = lm.run(blocks)
    slow = lm.run_full([prefix + b for b in blocks], batch_size=1)
    worst = max(abs(x - y) for x, y in zip(fast["ld"], slow["ld"]))
    report("LM: cached-prefix run = full-prompt run", worst <= loose, f"max logit-difference gap {worst:.3f} (allowed {loose})")
    one = lm.run(blocks, batch_size=1)
    worst = max(abs(x - y) for x, y in zip(fast["ld"], one["ld"]))
    report("LM: batched run with padding = one prompt at a time", worst <= loose, f"max gap {worst:.3f} (allowed {loose})")
    NL = lm.n_layers
    layers = list(range(NL))
    c = cs[0]
    rall = lm.run(blocks, cache=layers)
    # the cached last layer is the state the logits are computed from (final norm and unembedding applied by hand)
    worst = max(abs(lm.readout(rall["resid"][i][NL - 1, rall["last"][i]]) - rall["ld"][i]) for i in range(len(blocks)))
    report("LM: final norm and unembedding of the cached last layer give the model's logit difference", worst <= grid,
           f"max gap {worst:.3f} over {len(blocks)} prompts (allowed {grid})")
    rb = lm.run([blocks[0]], cache=layers)
    T = len(rb["ids"][0])
    last = rb["last"][0]
    mid = T // 2
    for name, p in (("the last prompt token", last), ("a token in the middle", mid)):
        o = lm.run([blocks[0]] * NL, edits=[[(l, p, "set", rb["resid"][0][l, p])] for l in layers], batch_size=NL)
        gaps = [abs(x - rb["ld"][0]) for x in o["ld"]]
        report(f"LM: writing a token's own cached state back changes nothing, at every layer, at {name}", max(gaps) <= grid,
               f"max gap {max(gaps):.3f} (layer {int(np.argmax(gaps))}; at the last layer {gaps[-1]:.3f}; allowed {grid})")
    o = lm.run([blocks[0]], edits=[[(l, t, "set", rb["resid"][0][l, t]) for l in layers for t in range(T)]])
    report("LM: writing every token's own state back at all layers at once changes nothing", abs(o["ld"][0] - rb["ld"][0]) <= grid,
           f"gap {abs(o['ld'][0] - rb['ld'][0]):.3f}")
    i = [k for k in range(len(c)) if c.kinds[k] == "IN" and c.flip_input(k).evaluate()[-1] != c.evaluate()[-1]]
    src = c.flip_input(i[0]) if i else c.flip_input(0)
    rs = lm.run([circuit_block(src)[0]], cache=layers)
    l = min(10, NL - 2)
    o = lm.run([blocks[0]], edits=[[(l, t, "set", rs["resid"][0][l, t]) for t in range(T)]])
    report("LM: patching every token at one layer from another run reproduces that run's answer",
           abs(o["ld"][0] - rs["ld"][0]) <= grid, f"patched {o['ld'][0]:.3f}, source {rs['ld'][0]:.3f}, base {rb['ld'][0]:.3f}")
    o = lm.run([blocks[0]], edits=[[(NL - 1, t, "set", rs["resid"][0][NL - 1, t]) for t in range(T)]])
    report("LM: the same at the last layer", abs(o["ld"][0] - rs["ld"][0]) <= grid,
           f"patched {o['ld'][0]:.3f}, source {rs['ld'][0]:.3f}, base {rb['ld'][0]:.3f}")
    o = lm.run([blocks[0]], edits=[[(ll, t, "set", rs["resid"][0][ll, t]) for ll in layers for t in range(T)]])
    report("LM: the same at all layers at once", abs(o["ld"][0] - rs["ld"][0]) <= grid,
           f"patched {o['ld'][0]:.3f}, source {rs['ld'][0]:.3f}")
    # held one-coordinate edits, as the intervention experiments make them, at the three answer tokens
    out = run_circuits(lm, cs)
    ans = out["pos"][0][("ans", "ans")]
    g = torch.Generator().manual_seed(0)
    dirs = {"a random direction": torch.randn(NL, len(ans), lm.d_model, generator=g),
            "the difference between two prompts": torch.stack([(rs["resid"][0][ll, ans].float() - rb["resid"][0][ll, ans].float()) for ll in layers])}
    for name, d in dirs.items():
        u = d / d.norm(dim=-1, keepdim=True).clamp_min(1e-9)
        own = [[float(rb["resid"][0][ll, t].float() @ u[ll, k]) for k, t in enumerate(ans)] for ll in layers]
        for l0 in (0, NL - 1):
            ed = [(ll, t, "proj", (u[ll, k][None], torch.tensor([own[ll][k]]))) for ll in range(l0, NL) for k, t in enumerate(ans)]
            o = lm.run([blocks[0]], edits=[ed])
            report(f"LM: a held edit with step zero changes nothing ({name}, from layer {l0})", abs(o["ld"][0] - rb["ld"][0]) <= grid,
                   f"gap {abs(o['ld'][0] - rb['ld'][0]):.3f} (allowed {grid})")
    # the two edit kinds every intervention experiment uses, read back from the edited run's own residual stream
    u = torch.randn(lm.d_model, generator=g); u = u / u.norm()
    for l, p in ((l, mid), (NL - 1, last)):
        h0 = rb["resid"][0][l, p].float()
        tol = (0.005 if bf else 0.001) * float(h0.norm())   # rounding of a 16-bit stream, per unit of its norm
        step = 0.05 * float(h0.norm())
        target = float(h0 @ u) + step
        o = lm.run([blocks[0]], edits=[[(l, p, "proj", (u[None], torch.tensor([target])))]], cache=[l])
        h1 = o["resid"][0][0, p].float()
        rest = (h1 - (h1 @ u) * u) - (h0 - (h0 @ u) * u)
        report(f"LM: a one-coordinate edit sets that coordinate and leaves the rest of the activation alone (layer {l})",
               abs(float(h1 @ u) - target) < tol and float(rest.norm()) < tol,
               f"coordinate off by {abs(float(h1 @ u) - target):.3f}, change elsewhere {float(rest.norm()):.3f}, step {step:.2f}, allowed {tol:.3f}")
        o = lm.run([blocks[0]], edits=[[(l, p, "add", step * u)]], cache=[l])
        d = o["resid"][0][0, p].float() - h0
        report(f"LM: an added vector arrives in the residual stream as given (layer {l})", float((d - step * u).norm()) < tol,
               f"error {float((d - step * u).norm()):.3f}, step {step:.2f}, allowed {tol:.3f}")
        same = max(float((o["resid"][0][0, t].float() - rb["resid"][0][l, t].float()).norm()) for t in range(T) if t != p)
        report(f"LM: an edit at one token leaves the other tokens at that layer unchanged (layer {l})", same < 1e-3, f"largest change {same:.4f}")
    if hasattr(lm, "_lib"):                # the llama.cpp wrapper: a "proj" edit needs orthonormal rows, and says so
        g2 = torch.Generator().manual_seed(1)
        w = torch.randn(lm.d_model, generator=g2); w = w / w.norm()
        refused = []
        for bad in (2.0 * u[None], torch.stack([u, (u + w) / (u + w).norm()])):       # not unit length; not orthogonal
            try:
                lm.run([blocks[0]], edits=[[(min(10, NL - 2), mid, "proj", (bad, torch.zeros(len(bad))))]])
                refused.append(False)
            except AssertionError:
                refused.append(True)
        w2 = w - (w @ u) * u; w2 = w2 / w2.norm()
        l_ = min(10, NL - 2)
        h0 = rb["resid"][0][l_, mid].float()
        tgt = torch.tensor([float(h0 @ u) + 1.0, float(h0 @ w2) - 2.0])
        o = lm.run([blocks[0]], edits=[[(l_, mid, "proj", (torch.stack([u, w2]), tgt))]], cache=[l_])
        h1 = o["resid"][0][0, mid].float()
        off = float((torch.stack([h1 @ u, h1 @ w2]) - tgt).abs().max())
        report("LM: a 'proj' edit is refused unless its rows are orthonormal, and two orthonormal rows set two coordinates",
               all(refused) and off < 0.001 * float(h0.norm()), f"refused {refused}; coordinates off by {off:.4f}")
    # different edits on different rows of one batch reach the right rows
    l = min(10, NL - 2)
    eds = [[(l, len(lm.run([b])["ids"][0]) // 2, "add", (3.0 + n) * u)] for n, b in enumerate(blocks[:6])]
    together = lm.run(blocks[:6], edits=eds, batch_size=6)["ld"]
    singly = [lm.run([b], edits=[e])["ld"][0] for b, e in zip(blocks[:6], eds)]
    worst = max(abs(x - y) for x, y in zip(together, singly))
    report("LM: different edits on the rows of one batch = the same edits run one prompt at a time", worst <= loose,
           f"max gap {worst:.3f} (allowed {loose})")
    # token spans: the value token of each input line decodes to its digit, the last token precedes the answer
    ok = True
    for n, c in enumerate(cs):
        ids = lm.run([blocks[n]])["ids"][0]
        for k in range(len(c)):
            if c.kinds[k] == "IN":
                ok &= lm.tok.decode([ids[t] for t in out["pos"][n][(k, "val")]]).strip() == str(c.in_vals[k])
            else:
                ok &= lm.tok.decode([ids[t] for t in out["pos"][n][(k, "gate")]]).strip() == c.kinds[k]
                for slot, role in enumerate(("arg1", "arg2")):
                    ok &= lm.tok.decode([ids[t] for t in out["pos"][n][(k, role)]]).strip() == f"var{c.names[c.args[k][slot]]}"
    report("LM: token spans point at the value and gate tokens", ok)


def check_geometry(a):
    """Synthetic activations with a known code, through the functions that analyse the language model's answer
    tokens.  All 192 one-gate circuits over four inputs per gate type; the answer always has its own axis."""
    import itertools
    from lm_operands import cell_geometry, line_geometry, line_effects, roles, count_check
    gates = ("AND", "OR", "XOR", "GT")
    cs = [Circuit([1, 2, 3, 4, 5], ["IN"] * 4 + [g], [None] * 4 + [(i, j)], list(v) + [None])
          for g in gates for i in range(4) for j in range(4) if i != j for v in itertools.product((0, 1), repeat=4)]
    rs = [roles(c) for c in cs]
    assert len(cs) == 192 * len(gates)
    d = 96
    rng = np.random.default_rng(0)
    ax = np.linalg.qr(rng.standard_normal((d, d)))[0]          # orthonormal axes
    shared, e_ans, e_first, e_second, e_line = ax[0], ax[1], ax[2], ax[3], ax[4:8]

    def acts(code, noise):
        X = np.zeros((len(cs), 1, 1, d))
        for n, c in enumerate(cs):
            i, j = c.args[4]
            v = c.in_vals[:4]
            h = 3.0 * rs[n]["val"]["out"] * e_ans
            unused = [k for k in range(4) if k not in (i, j)]
            if code == "one shared direction":
                h = h + (v[i] + v[j] + 0.5 * sum(v[k] for k in unused)) * shared
            elif code == "one direction per input line":
                h = h + v[i] * e_line[i] + v[j] * e_line[j] + sum(0.5 * v[k] * e_line[k] for k in unused)
            elif code == "one direction per operand slot":
                h = h + v[i] * e_first + v[j] * e_second + sum(0.5 * v[k] * e_line[k] for k in unused)
            elif code == "the difference of the operands":
                h = h + (v[i] - v[j]) * shared
            X[n, 0, 0] = h + noise * rng.standard_normal(d)
        return X

    want = {"one shared direction": dict(cos=1.0, line=1.0, slot=1.0),
            "one direction per input line": dict(cos=1.0, line=0.0, slot=1.0),
            "one direction per operand slot": dict(cos=0.0, line=1.0, slot=0.0),
            "the difference of the operands": dict(cos=-1.0, line=1.0, slot=-1.0)}
    for code, w in want.items():
        for noise in (0.0, 0.15):
            X = acts(code, noise)
            cg = cell_geometry(X, rs, [0], pop=48)
            lg = line_geometry(X, cs, rs, [0])
            dev_cell = max(abs(cg[f"{g}|0"]["cos_free"] - w["cos"]) for g in gates)
            dev_line = max(max(abs(lg[f"{g}|0"]["other_line"] - w["line"]), abs(lg[f"{g}|0"]["other_slot"] - w["slot"])) for g in gates)
            g0 = "XOR"
            detail = (f"largest deviation over {len(gates)} gates: line statistics {dev_line:.3f}, role cosine {dev_cell:.3f}; "
                      f"XOR: cos {cg[g0 + '|0']['cos_free']:+.3f}, other line {lg[g0 + '|0']['other_line']:+.3f}, other slot {lg[g0 + '|0']['other_slot']:+.3f}")
            if noise == 0:
                report(f"geometry, synthetic code '{code}', no scatter: cosine of the role effects {w['cos']:+.0f}, "
                       f"other line {w['line']:+.0f}, other slot {w['slot']:+.0f}", max(dev_cell, dev_line) < 1e-9, detail)
            else:
                # with every prompt of a cell present the role cosine is that of the exact cell means, and the
                # scatter of single prompts pulls it towards zero; the line statistics only use products of
                # effects from different prompts and stay unbiased
                report(f"geometry, synthetic code '{code}', scatter of {noise} per dimension: the line statistics are unbiased "
                       f"(other line {w['line']:+.0f}, other slot {w['slot']:+.0f})", dev_line < 0.15, detail)
    # the role statistic cannot tell the first two codes apart (referee B, F2); the line statistic can
    X = acts("one direction per input line", 0.0)
    E, F = line_effects(X[:, 0, 0], cs, [n for n in range(len(cs)) if rs[n]["g"] == "AND"], "AND")
    report("geometry: line effects exist for every gate line and slot, and for both unused lines", len(E) == 24 and len(F) == 24,
           f"{len(E)} operand effects, {len(F)} unused effects")
    ok = all(abs(float(v @ e_line[(i, j)[pos]]) - 1.0) < 1e-9 and abs(float(v @ e_ans)) < 1e-9 for (i, j, pos), v in E.items())
    report("geometry: an operand effect is the planted direction of its line and contains no answer", ok)
    cc = count_check(acts("one shared direction", 0.05), rs, [0])
    worst = max(max(abs(cc[f"{g}|0"]["coef"]["y"] / cc[f"{g}|0"]["coef"]["x"] - 1), abs(cc[f"{g}|0"]["coef"]["unused"][0] / cc[f"{g}|0"]["coef"]["x"] - 0.5),
                    1 - cc[f"{g}|0"]["r2_out"]) for g in gates)
    report("geometry: the count check recovers planted weights (operands 1, unused inputs 0.5) with held-out R2 near 1", worst < 0.05,
           f"largest deviation {worst:.3f}")

    # ---- two-level circuits: the analysis of lm_depth2.py on planted states
    import tempfile
    from circuits import GATE_FN
    from lm_depth2 import all_circuits, analyse, POSITIONS
    cs2, meta = all_circuits()
    e_in, d_gate, pair, cnt, sat = ax[10:13], ax[13], ax[14], ax[15], ax[16]

    def planted(code, states_only=False):
        X = np.zeros((len(cs2), 1, d)); ld = np.zeros(len(cs2))
        for n, m in enumerate(meta):
            v = m["vals"]; av, bv, cv = v[m["a"]], v[m["b"]], v[m["c"]]
            mid = GATE_FN[m["g1"]](av, bv); out = GATE_FN[m["g2"]](mid, cv)
            h = av * e_in[m["a"]] + bv * e_in[m["b"]] + cv * e_in[m["c"]]         # every input on the axis of its line
            if code == "stored gate value":
                # the middle gate's value on one axis, and a pair feature that does not depend on the gate word
                h = h + 2.0 * mid * d_gate + 3.0 * (av == bv) * pair
                ld[n] = 2.0 * out - 1.0
            elif code == "stored answer":
                h = h + 2.0 * out * d_gate + 3.0 * (av == bv) * pair
                ld[n] = 2.0 * out - 1.0
            elif code == "stored gate value, inputs overlap":
                # as the first case, and the inputs also add a count on an axis that has cosine 0.2 with the gate's axis
                h = h + 2.0 * mid * d_gate + 4.0 * (av + bv + 1.4 * cv) * (0.2 * d_gate + np.sqrt(1 - 0.04) * cnt)
                ld[n] = 2.0 * out - 1.0
            else:                                                                 # "count"
                # a weighted count and a count of the middle gate's operands that saturates at 1, whatever the gate word
                h = h + (av + bv + 1.4 * cv) * cnt + 2.0 * min(av + bv, 1) * sat
                ld[n] = (av + bv + 1.4 * cv) - (1.2 if m["g2"] == "OR" else 2.2)
            X[n, 0] = h
        z = dict(ld=ld)
        for k in ("g1", "g2", "a", "b", "c", "slot", "vals"):
            z[k] = np.array([m[k] for m in meta])
        for pos in POSITIONS:
            z["X_" + pos] = X
        if states_only:
            return X
        with tempfile.TemporaryDirectory() as td:
            return analyse(z, os.path.join(td, "x.json"), {})

    r1 = planted("stored gate value")
    g = r1["act"]["mid_nl"]["gate_specific"]
    dev = max(abs(g["proj_a"][0] - 1), abs(g["proj_b"][0] - 1), abs(g["proj_c"][0]))
    lo = r1["ld"]
    ok = dev < 1e-9 and all(abs(lo[f]["cos_with_circuit"] - 1) < 1e-9 and abs(lo[f]["share_single"] - 11 / 15) < 1e-9 for f in r1["forms"])
    report("depth 2, planted stored gate value next to a pair feature that ignores the gate word: the operands' terms along the "
           "gate-word part of the pair term are 1 and 1, the third input's is 0; a logit that is the circuit's answer has cosine 1 "
           "with the circuit and 11/15 of its variance in single inputs", ok,
           f"largest deviation {dev:.1e}; pair term AND against OR, cosine {r1['act']['mid_nl']['ab_and_vs_or_same_lines'][0]:+.2f}; "
           f"accuracy {r1['accuracy']:.2f}")
    r2 = planted("count")
    g = r2["act"]["mid_nl"]["gate_specific"]; o = r2["act"]["mid_nl"]
    ok = (g["len_over_a"][0] < 1e-9 and abs(o["ab_and_vs_or_same_lines"][0] - 1) < 1e-9
          and abs(o["gate_like_a"]["OR>AND"][0] - 1) < 1e-9 and abs(o["gate_like_a"]["AND>OR"][0] + 1) < 1e-9
          and all(lo_["share_single"] > 0.999 for lo_ in r2["ld"].values()))
    report("depth 2, planted weighted count with a saturating part that ignores the gate word: the gate-word part of the pair "
           "term is zero, the pair term has cosine +1 between AND and OR, the single-gate statistic reads +1 under OR and -1 "
           "under AND, and a logit that is the weighted count has all its variance in single inputs", ok,
           f"length of the gate-word part over a's term {g['len_over_a'][0]:.1e}; accuracy of the planted count {r2['accuracy']:.2f}")
    # what the projections give in two more planted cases (referee C, finding 5): the circuit's answer stored in place of
    # the gate's value, and a stored gate value next to inputs whose own contributions are not orthogonal to its axis
    g = planted("stored answer")["act"]["mid_nl"]["gate_specific"]
    dev = max(abs(g["proj_a"][0] - 1), abs(g["proj_b"][0] - 1), abs(g["proj_c"][0] - 3), abs(g["proj_c_sum"][0] - 3))
    report("depth 2, planted stored answer: the operands' terms along the gate-word part of the pair term are 1 and 1, the "
           "third input's is 3, also as a ratio of sums", dev < 1e-9, f"largest deviation {dev:.1e}")
    g = planted("stored gate value, inputs overlap")["act"]["mid_nl"]["gate_specific"]
    dev = max(abs(g["proj_a"][0] - 1.8), abs(g["proj_b"][0] - 1.8), abs(g["proj_c"][0] - 1.12))
    report("depth 2, planted stored gate value with the inputs' own count on an axis that has cosine 0.2 with the gate's: the "
           "projections are 1.80, 1.80 and 1.12 and not 1, 1, 0 (they show a stored value only if the inputs' own "
           "contributions are orthogonal to the gate's axis)", dev < 1e-9,
           f"a {g['proj_a'][0]:+.2f}, b {g['proj_b'][0]:+.2f}, c {g['proj_c'][0]:+.2f}; length of the gate-word part over a's term "
           f"{g['len_over_a'][0]:.2f}; the same difference for the ac term has length {g['len_Dac'][0]:.1e}")
    # the edit of lm_depth2_edit.py on the first planted state: 2D is exactly what changing the stored value adds
    from lm_depth2_edit import shifts
    X1 = planted("stored gate value", states_only=True)
    mid_ = np.array([GATE_FN[m["g1"]](m["vals"][m["a"]], m["vals"][m["b"]]) for m in meta])
    want_ = (1.0 - 2.0 * mid_)[:, None, None] * 2.0 * d_gate[None, None, :]
    s1, used = shifts(X1, meta, "D1"); s2, _ = shifts(X1, meta, "D2"); sz, _ = shifts(X1, meta, "zero")
    sr, _ = shifts(X1, meta, "rand"); sac, _ = shifts(X1, meta, "Dac"); sf, usedf = shifts(X1, meta, "cmflip")
    lookup = {(m["g1"], m["g2"], m["a"], m["b"], m["slot"], tuple(m["vals"])): i for i, m in enumerate(meta)}
    okf = True
    for i, m in enumerate(meta):
        v2 = list(m["vals"]); v2[m["a"]] = 1 - v2[m["a"]]
        j = lookup[(m["g1"], m["g2"], m["a"], m["b"], m["slot"], tuple(v2))]
        okf &= bool(usedf[i] == (mid_[i] != mid_[j])) and (not usedf[i] or np.allclose(X1[i] + sf[i], X1[j]))
    ok = (np.abs(s1 - want_).max() < 1e-9 and np.abs(s2 - 2 * want_).max() < 1e-9 and np.abs(sz).max() == 0 and used.all()
          and np.allclose(np.linalg.norm(sr, axis=-1), 2.0) and np.abs(sac).max() < 1e-9 and okf and int(usedf.sum()) == 96)
    report("depth 2, the edit along the gate-word part of the pair term, on the planted stored gate value: the shift 2D is "
           "exactly what changing the stored value adds, with the sign of the change; 4D is twice that; the random direction "
           "has the same length; the same difference for the ac term is zero; the really flipped state is used only where "
           "flipping a changes the gate (96 prompts)", ok, f"largest deviation of 2D {np.abs(s1 - want_).max():.1e}")
    # the scale of that edit test (referee E, findings 1 and 10): the real effect of flipping a, every pair of prompts
    # counted once, and its part that goes with the gate, on a planted logit difference
    from report_tables import depth2_real_flip
    dl = {(0, 1): 0.8, (0, 2): 0.0, (1, 2): 0.4}
    cv_ = np.array([m["vals"][m["c"]] for m in meta])
    op_ = np.array([(cv_[i] == 0) if m["g2"] == "OR" else (cv_[i] == 1) for i, m in enumerate(meta)])
    ldp = np.array([1.0 * m["vals"][m["a"]] + 0.9 * m["vals"][m["b"]] + 1.3 * m["vals"][m["c"]]
                    + dl[tuple(sorted((m["a"], m["b"])))] * mid_[i] - 1.5 for i, m in enumerate(meta)])
    rf = depth2_real_flip(dict(meta=meta, ld=ldp.tolist(), mid=mid_.tolist(), opens=op_.tolist()))
    se = lambda v: float(np.std(v, ddof=1) / np.sqrt(len(v)))
    ok = (all(len(v) == 24 for v in rf["pairs"].values()) and all(len(v) == 24 for v in rf["sets"].values())
          and all(abs(np.mean(rf["pairs"][(True, o)]) - 1.4) < 1e-9 and abs(se(rf["pairs"][(True, o)]) - np.sqrt(2.56 / 23 / 24)) < 1e-9
                  and np.allclose(rf["pairs"][(False, o)], 1.0) and abs(np.mean(rf["sets"][o]) - 0.4) < 1e-9 for o in (True, False))
          and all(len(rf["by_lines"][u]) == 16 and np.allclose(rf["by_lines"][u], dl[u]) for u in dl))
    report("depth 2, the scale of the edit test on a planted logit difference (a count plus a gate term of 0.8, 0.0 and 0.4 "
           "for the three pairs of input lines): flipping a moves it by 1.4 where the gate changes and by 1.0 where it does "
           "not, the gate's part is 0.4 (0.8, 0.0 and 0.4 by pair of lines), each from 24 pairs of prompts counted once", ok,
           f"standard error where the gate changes {se(rf['pairs'][(True, True)]):.4f} (it would be 0.0476 with every pair entered twice)")
    # the same with a gate term that is there only where the last gate reads the middle gate, and half as large for an OR
    # in the middle: the columns "reads" and "hides" and the rows by gate word must not be exchanged (referee F, finding 16)
    wt = {"AND": 1.0, "OR": 0.5}
    ldq = np.array([1.0 * m["vals"][m["a"]] + 0.9 * m["vals"][m["b"]] + 1.3 * m["vals"][m["c"]]
                    + (wt[m["g1"]] * dl[tuple(sorted((m["a"], m["b"])))] * mid_[i] if op_[i] else 0.0) - 1.5
                    for i, m in enumerate(meta)])
    rq = depth2_real_flip(dict(meta=meta, ld=ldq.tolist(), mid=mid_.tolist(), opens=op_.tolist()))
    ok = (all(np.allclose(sorted(rq["by_lines_open"][(u, True)]), sorted([wt["AND"] * dl[u]] * 4 + [wt["OR"] * dl[u]] * 4))
              and np.allclose(rq["by_lines_open"][(u, False)], 0.0) and len(rq["by_lines_open"][(u, False)]) == 8 for u in dl)
          and all(len(gs) == 4 and all(g_[0] == w and abs(x[True] - wt[w] * dl[u]) < 1e-9 and abs(x[False]) < 1e-9
                                       for g_, x in gs.items()) for (u, w), gs in rq["by_group"].items())
          and len(rq["by_group"]) == 6
          and abs(np.mean(rq["sets"][True]) - 0.75 * 0.4) < 1e-9 and np.allclose(rq["sets"][False], 0.0))
    report("depth 2, the same planted logit difference with the gate term only where the last gate reads the middle gate and "
           "half as large for an OR in the middle: the part that goes with the gate is the planted term in the sets where the "
           "gate is read (by pair of lines and by gate word, four groups per cell) and zero in the sets where it is hidden", ok,
           f"read: {np.mean(rq['sets'][True]):.2f}, hidden: {np.mean(rq['sets'][False]):.2f}; AND on the first two lines "
           f"{np.mean([x[True] for x in rq['by_group'][((0, 1), 'AND')].values()]):.2f}, OR {np.mean([x[True] for x in rq['by_group'][((0, 1), 'OR')].values()]):.2f}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd"); ap.add_argument("--ckpt"); ap.add_argument("--model"); ap.add_argument("--threads", type=int, default=2)
    ap.add_argument("--dtype", default="bf16")
    a = ap.parse_args()
    {"circuits": check_circuits, "tiny": check_tiny, "lm": check_lm, "geometry": check_geometry}[a.cmd](a)
    print("ALL PASS" if not FAILS else f"{len(FAILS)} FAILED: {FAILS}")
    sys.exit(1 if FAILS else 0)
