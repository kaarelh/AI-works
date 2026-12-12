"""Train TinyGPT on the circuit task.

One training sequence is a circuit followed by one one-token branch "[answer]" per gate line.  The branch
for gate line i sees only the circuit up to the end of line i (attention mask and position ids are set so that
it is exactly the prompt "circuit truncated after line i, then answer:"), so every gate is supervised as the
answer of its own prefix, and no branch sees another branch's answer.

Curriculum.  A transformer trained from scratch on this task first has to learn to look a variable up by
name, and with random input values it instead settles on "answer the majority value" for thousands of steps.
Three devices get it past that, all annealed away so the last part of training is the plain task only:
  * named-query branches "[answer] [v_k]" at the end of a circuit, whose target is the value of v_k
    ("answer for var k:"), which give look-up a direct training signal (--named, --named_until).  By default
    v_k is any line of the circuit, a gate as often as an input, so until they are annealed away these
    queries also train "the value of a gate at a token that names it".  --named_inputs_only 1 restricts
    them to input lines (the control run);
  * look-up-only sequences: input lines with balanced values (as many 0s as 1s, so no majority exists) and
    named queries.  Training starts with --pre steps of these alone, two lines first and then up to eight
    (mixing them with circuits from the start does not work: the circuit loss drowns the signal), and they
    stay in the mix for a while afterwards (--lookup_until);
  * circuit size ramps up (--ramp).
"""
import argparse, json, math, os, random, sys, time
import torch
import torch.nn.functional as F
sys.path.insert(0, os.path.dirname(__file__))
from circuits import random_circuit, Circuit
from tiny import TinyGPT, TOK, ID0, ID1, tokenize_circuit


def sample_train_circuit(rng, max_gates=12, gates=("AND", "OR", "XOR")):
    return random_circuit(rng, rng.choice([3, 4, 4, 5, 5, 6, 6]), rng.randint(1, max_gates), gates=gates, naming="random",
                          name_pool=range(100), recency=rng.choice([0.0, 0.2, 0.5, 1.0]))


def lookup_sequence(rng, n):
    """n input lines with balanced values (so "answer the majority value" is useless), for named queries."""
    vals = [i % 2 for i in range(n)]
    rng.shuffle(vals)
    return Circuit(rng.sample(range(100), n), ["IN"] * n, [None] * n, vals)


def eval_lookup(model, rng, n_lines=6, n=200):
    model.eval()
    cs = [lookup_sequence(rng, n_lines) for _ in range(n)]
    with torch.no_grad():
        ids, mask, pos, tgt = make_batch(cs, [list(range(n_lines))] * n)
        lg, _ = model(ids, mask, pos)
    model.train()
    return sum(int((lg[b, p, ID1] > lg[b, p, ID0]) == bool(y)) for b, p, y, _ in tgt) / len(tgt)


def pretrain_lookup(model, opt, rng, a):
    """Phase 0: look-up only.  Start with two lines; add a line whenever the last 100 steps were >= 97% right,
    and stop once eight lines are mastered (or after a.pre steps)."""
    top, hits, tot = 2, 0, 0
    for step in range(a.pre):
        for g in opt.param_groups:
            g["lr"] = a.lr * min(1.0, (step + 1) / 200)
        cs, named = [], []
        for _ in range(a.bs):
            n = rng.randint(max(2, top - 3), top)
            cs.append(lookup_sequence(rng, n)); named.append(rng.sample(range(n), 2))
        ids, mask, pos, tgt = make_batch(cs, named)
        logits, _ = model(ids, mask, pos)
        bi = torch.tensor([t[0] for t in tgt]); pi = torch.tensor([t[1] for t in tgt])
        y = torch.tensor([t[2] for t in tgt])
        loss = F.cross_entropy(logits[bi, pi], torch.where(y == 1, ID1, ID0))
        opt.zero_grad(); loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        hits += int(((logits[bi, pi, ID1] > logits[bi, pi, ID0]) == (y == 1)).sum()); tot += len(tgt)
        if (step + 1) % 100 == 0:
            acc = hits / tot
            if (step + 1) % 500 == 0:
                print(json.dumps(dict(phase="lookup", step=step + 1, lines=top, acc=round(acc, 3), loss=round(float(loss.detach()), 3))), flush=True)
            if acc >= 0.97:
                if top == 8:
                    return step + 1
                top += 1
            hits, tot = 0, 0
    return a.pre


def make_batch(circuits, named=None):
    """ids, attention mask, position ids, and for each branch: (batch index, index of its last token, label, depth).
    named: optional list (per circuit) of lines to ask about by name at the end of the circuit."""
    seqs = []
    for n, c in enumerate(circuits):
        ids, pos = tokenize_circuit(c)
        branches = [(i, pos[(i, "nl")]) for i in range(len(c)) if c.kinds[i] != "IN"]
        seqs.append((ids, len(ids), branches, c.evaluate(), c.depths(), list(named[n]) if named else [], c.names))
    L = max(T + len(br) + 2 * len(nq) for _, T, br, _, _, nq, _ in seqs)
    B = len(seqs)
    ids_t = torch.zeros(B, L, dtype=torch.long)
    pos_t = torch.zeros(B, L, dtype=torch.long)
    mask = torch.zeros(B, 1, L, L, dtype=torch.bool)
    tri = torch.tril(torch.ones(L, L, dtype=torch.bool))
    tgt, tgt_named = [], []
    for b, (ids, T, branches, vals, deps, nq, names) in enumerate(seqs):
        ids_t[b, :T] = torch.tensor(ids)
        pos_t[b, :T] = torch.arange(T)
        mask[b, 0, :T, :T] = tri[:T, :T]
        for k, (line, end) in enumerate(branches):
            p = T + k
            ids_t[b, p] = TOK["answer"]
            pos_t[b, p] = end + 1
            mask[b, 0, p, :end + 1] = True; mask[b, 0, p, p] = True
            tgt.append((b, p, vals[line], deps[line]))
        base = T + len(branches)
        for k, line in enumerate(nq):
            p = base + 2 * k
            ids_t[b, p], ids_t[b, p + 1] = TOK["answer"], TOK[f"v{names[line]}"]
            pos_t[b, p], pos_t[b, p + 1] = T, T + 1
            mask[b, 0, p, :T] = True; mask[b, 0, p, p] = True
            mask[b, 0, p + 1, :T] = True; mask[b, 0, p + 1, p] = True; mask[b, 0, p + 1, p + 1] = True
            tgt_named.append((b, p + 1, vals[line], deps[line]))
        for p in range(base + 2 * len(nq), L):  # padding rows attend to themselves so no row is empty
            mask[b, 0, p, p] = True
    return ids_t, mask, pos_t, tgt + tgt_named


def evaluate(model, rng, n=400, max_gates=12, gates=("AND", "OR", "XOR")):
    model.eval()
    by_depth = {}
    with torch.no_grad():
        for s in range(0, n, 100):
            cs = [sample_train_circuit(rng, max_gates, gates) for _ in range(100)]
            ids, mask, pos, tgt = make_batch(cs)
            logits, _ = model(ids, mask, pos)
            for b, p, y, d in tgt:
                pred = int(logits[b, p, ID1] > logits[b, p, ID0])
                a = by_depth.setdefault(d, [0, 0]); a[0] += pred == y; a[1] += 1
    model.train()
    return {d: (a[0] / a[1], a[1]) for d, a in sorted(by_depth.items())}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--d", type=int, default=128); ap.add_argument("--layers", type=int, default=8)
    ap.add_argument("--heads", type=int, default=4); ap.add_argument("--steps", type=int, default=20000)
    ap.add_argument("--bs", type=int, default=64); ap.add_argument("--lr", type=float, default=1e-3)
    ap.add_argument("--max_gates", type=int, default=12); ap.add_argument("--ramp", type=int, default=3000)
    ap.add_argument("--named", type=int, default=4); ap.add_argument("--named_until", type=int, default=6000)
    ap.add_argument("--lookup_until", type=int, default=4000); ap.add_argument("--pre", type=int, default=20000); ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--gates", default="AND,OR,XOR")
    ap.add_argument("--threads", type=int, default=2); ap.add_argument("--out", required=True)
    ap.add_argument("--resume", action="store_true")
    ap.add_argument("--named_inputs_only", type=int, default=0,
                    help="1: named queries on circuits ask only about input lines (control; the default asks about any line, gates included)")
    ap.add_argument("--snaps", default="", help="directory for a copy of the weights at every evaluation step")
    a = ap.parse_args()
    torch.set_num_threads(a.threads); torch.manual_seed(a.seed)
    rng, erng = random.Random(a.seed), random.Random(10_000 + a.seed)
    gates = tuple(a.gates.split(","))
    model = TinyGPT(a.d, a.layers, a.heads)
    opt = torch.optim.AdamW(model.parameters(), lr=a.lr, weight_decay=0.01, betas=(0.9, 0.98))
    start, log = 0, []
    if a.resume and os.path.exists(a.out + ".pt"):
        ck = torch.load(a.out + ".pt")
        model.load_state_dict(ck["model"]); opt.load_state_dict(ck["opt"]); start = ck["step"]; log = ck["log"]
        rng.seed(a.seed * 1000 + start)
    print("params", sum(p.numel() for p in model.parameters()), flush=True)
    t0 = time.time()
    if start == 0 and a.pre:
        pre_steps = pretrain_lookup(model, opt, rng, a)
        log.append(dict(phase="lookup", steps=pre_steps, sec=time.time() - t0, lookup8=eval_lookup(model, erng, 8)))
        print(json.dumps(log[-1]), flush=True)
    for step in range(start, a.steps):
        lr = a.lr * (0.05 + 0.95 * 0.5 * (1 + math.cos(math.pi * step / a.steps)))
        for g in opt.param_groups:
            g["lr"] = lr
        mg = max(2, min(a.max_gates, round(2 + (a.max_gates - 2) * step / max(1, a.ramp))))  # size curriculum
        n_lk = round(a.bs * 0.25 * max(0.0, 1 - step / max(1, a.lookup_until)))
        nn_ = round(a.named * max(0.0, 1 - step / max(1, a.named_until)))
        cs = [sample_train_circuit(rng, mg, gates) for _ in range(a.bs - n_lk)]
        if a.named_inputs_only:
            named = [rng.sample([i for i in range(len(c)) if c.kinds[i] == "IN"], min(nn_, c.n_inputs())) for c in cs]
        else:
            named = [rng.sample(range(len(c)), min(nn_, len(c))) for c in cs]
        for _ in range(n_lk):
            n = rng.randint(2, 8)
            cs.append(lookup_sequence(rng, n)); named.append(rng.sample(range(n), 2))
        ids, mask, pos, tgt = make_batch(cs, named)
        logits, _ = model(ids, mask, pos)
        bi = torch.tensor([t[0] for t in tgt]); pi = torch.tensor([t[1] for t in tgt])
        y = torch.tensor([ID1 if t[2] else ID0 for t in tgt])
        loss = F.cross_entropy(logits[bi, pi], y)
        opt.zero_grad(); loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        if (step + 1) % 500 == 0 or step == a.steps - 1:
            ev = evaluate(model, erng, max_gates=a.max_gates, gates=gates)
            rec = dict(step=step + 1, mg=mg, named=nn_, n_lk=n_lk, lookup=round(eval_lookup(model, erng), 3), loss=float(loss.detach()), sec=time.time() - t0, acc={d: round(v[0], 3) for d, v in ev.items()})
            log.append(rec)
            print(json.dumps(rec), flush=True)
            torch.save(dict(model=model.state_dict(), opt=opt.state_dict(), step=step + 1, log=log, cfg=model.cfg,
                            args=vars(a)), a.out + ".pt")
            if a.snaps:
                os.makedirs(a.snaps, exist_ok=True)
                torch.save(dict(model=model.state_dict(), cfg=model.cfg), os.path.join(a.snaps, f"{os.path.basename(a.out)}_step{step + 1}.pt"))


if __name__ == "__main__":
    main()
