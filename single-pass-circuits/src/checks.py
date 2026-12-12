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
    from lm import LM
    from prompts import make_prefix, circuit_block
    from lm_tools import default_shots, run_circuits
    lm = LM(a.model, threads=a.threads)
    shots = default_shots(4)
    prefix = make_prefix(shots)
    lm.set_prefix(prefix)
    rng = random.Random(5)
    cs = [sample_circuit(rng, 3, 2, out_depth=2, all_used=True, name_pool=range(1, 10)) for _ in range(12)]
    blocks = [circuit_block(c)[0] for c in cs]
    fast = lm.run(blocks)
    slow = lm.run_full([prefix + b for b in blocks], batch_size=1)
    worst = max(abs(x - y) for x, y in zip(fast["ld"], slow["ld"]))
    report("LM: cached-prefix run = full-prompt run (bf16 arithmetic, so small differences are expected)", worst < 0.6,
           f"max logit-difference gap {worst:.3f}")
    one = lm.run(blocks, batch_size=1)
    worst = max(abs(x - y) for x, y in zip(fast["ld"], one["ld"]))
    report("LM: batched run with padding = one prompt at a time", worst < 0.6, f"max gap {worst:.3f}")
    layers = list(range(lm.n_layers))
    c = cs[0]
    rb = lm.run([blocks[0]], cache=layers)
    T = len(rb["ids"][0])
    l, p = 10, T // 2
    o = lm.run([blocks[0]], edits=[[(l, p, "set", rb["resid"][0][l, p])]])
    report("LM: a no-op edit leaves the answer unchanged (the cache is float16)", abs(o["ld"][0] - rb["ld"][0]) < 0.6,
           f"gap {abs(o['ld'][0] - rb['ld'][0]):.3f}")
    i = [k for k in range(len(c)) if c.kinds[k] == "IN" and c.flip_input(k).evaluate()[-1] != c.evaluate()[-1]]
    src = c.flip_input(i[0]) if i else c.flip_input(0)
    rs = lm.run([circuit_block(src)[0]], cache=layers)
    o = lm.run([blocks[0]], edits=[[(l, t, "set", rs["resid"][0][l, t]) for t in range(T)]])
    report("LM: patching every token at one layer from another run reproduces that run's answer",
           abs(o["ld"][0] - rs["ld"][0]) < 0.6, f"patched {o['ld'][0]:.2f}, source {rs['ld'][0]:.2f}, base {rb['ld'][0]:.2f}")
    # the two edit kinds every intervention experiment uses, read back from the edited run's own residual stream
    import torch
    g = torch.Generator().manual_seed(0)
    u = torch.randn(lm.d_model, generator=g); u = u / u.norm()
    h0 = rb["resid"][0][l, p].float()
    target = float(h0 @ u) + 7.0
    o = lm.run([blocks[0]], edits=[[(l, p, "proj", (u[None], torch.tensor([target])))]], cache=[l])
    h1 = o["resid"][0][0, p].float()
    tol = 0.02 * float(h0.norm())                       # the stream is stored in 16-bit floats
    rest = (h1 - (h1 @ u) * u) - (h0 - (h0 @ u) * u)
    report("LM: a one-coordinate edit sets that coordinate and leaves the rest of the activation alone",
           abs(float(h1 @ u) - target) < tol and float(rest.norm()) < tol,
           f"coordinate {float(h1 @ u):.2f} (target {target:.2f}), change elsewhere {float(rest.norm()):.3f}, activation norm {float(h0.norm()):.1f}")
    o = lm.run([blocks[0]], edits=[[(l, p, "add", 5.0 * u)]], cache=[l])
    d = o["resid"][0][0, p].float() - h0
    report("LM: an added vector arrives in the residual stream as given", float((d - 5.0 * u).norm()) < tol,
           f"error {float((d - 5.0 * u).norm()):.3f}")
    other = [t for t in range(T) if t != p]
    same = max(float((o["resid"][0][0, t].float() - rb["resid"][0][l, t].float()).norm()) for t in other if t < p)
    report("LM: an edit at one token leaves earlier tokens at that layer unchanged", same < tol, f"largest change {same:.3f}")
    # token spans: the value token of each input line decodes to its digit, the last token precedes the answer
    out = run_circuits(lm, cs)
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


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd"); ap.add_argument("--ckpt"); ap.add_argument("--model"); ap.add_argument("--threads", type=int, default=2)
    a = ap.parse_args()
    {"circuits": check_circuits, "tiny": check_tiny, "lm": check_lm}[a.cmd](a)
    print("ALL PASS" if not FAILS else f"{len(FAILS)} FAILED: {FAILS}")
    sys.exit(1 if FAILS else 0)
