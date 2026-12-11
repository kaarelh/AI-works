"""Train TinyGPT on the circuit task.

One training sequence is a circuit followed by one one-token branch "[answer]" per gate line.  The branch
for gate line i sees only the circuit up to the end of line i (attention mask and position ids are set so that
it is exactly the prompt "circuit truncated after line i, then answer:"), so every gate is supervised as the
answer of its own prefix, and no branch sees another branch's answer.
"""
import argparse, json, math, os, random, sys, time
import torch
import torch.nn.functional as F
sys.path.insert(0, os.path.dirname(__file__))
from circuits import random_circuit
from tiny import TinyGPT, TOK, ID0, ID1, tokenize_circuit


def sample_train_circuit(rng, max_gates=12, gates=("AND", "OR", "XOR")):
    return random_circuit(rng, rng.choice([3, 4, 4, 5, 5, 6, 6]), rng.randint(1, max_gates), gates=gates, naming="random",
                          name_pool=range(100), recency=rng.choice([0.0, 0.2, 0.5, 1.0]))


def make_batch(circuits):
    """ids, attention mask, position ids, and for each branch: (batch index, index of its token, label, depth)."""
    seqs = []
    for c in circuits:
        ids, pos = tokenize_circuit(c)
        branches = [(i, pos[(i, "nl")]) for i in range(len(c)) if c.kinds[i] != "IN"]
        seqs.append((ids, len(ids), branches, c.evaluate(), c.depths()))
    L = max(T + len(br) for _, T, br, _, _ in seqs)
    B = len(seqs)
    ids_t = torch.zeros(B, L, dtype=torch.long)
    pos_t = torch.zeros(B, L, dtype=torch.long)
    mask = torch.zeros(B, 1, L, L, dtype=torch.bool)
    tri = torch.tril(torch.ones(L, L, dtype=torch.bool))
    tgt = []
    for b, (ids, T, branches, vals, deps) in enumerate(seqs):
        ids_t[b, :T] = torch.tensor(ids)
        pos_t[b, :T] = torch.arange(T)
        mask[b, 0, :T, :T] = tri[:T, :T]
        for k, (line, end) in enumerate(branches):
            p = T + k
            ids_t[b, p] = TOK["answer"]
            pos_t[b, p] = end + 1
            mask[b, 0, p, :end + 1] = True; mask[b, 0, p, p] = True
            tgt.append((b, p, vals[line], deps[line]))
        for p in range(T + len(branches), L):  # padding rows attend to themselves so no row is empty
            mask[b, 0, p, p] = True
    return ids_t, mask, pos_t, tgt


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
    ap.add_argument("--max_gates", type=int, default=12); ap.add_argument("--ramp", type=int, default=3000); ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--gates", default="AND,OR,XOR")
    ap.add_argument("--threads", type=int, default=2); ap.add_argument("--out", required=True)
    ap.add_argument("--resume", action="store_true")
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
    for step in range(start, a.steps):
        lr = a.lr * min(1.0, (step + 1) / 500) * (0.05 + 0.95 * 0.5 * (1 + math.cos(math.pi * step / a.steps)))
        for g in opt.param_groups:
            g["lr"] = lr
        mg = max(2, min(a.max_gates, round(2 + (a.max_gates - 2) * step / max(1, a.ramp))))  # size curriculum
        ids, mask, pos, tgt = make_batch([sample_train_circuit(rng, mg, gates) for _ in range(a.bs)])
        logits, _ = model(ids, mask, pos)
        bi = torch.tensor([t[0] for t in tgt]); pi = torch.tensor([t[1] for t in tgt])
        y = torch.tensor([ID1 if t[2] else ID0 for t in tgt])
        loss = F.cross_entropy(logits[bi, pi], y)
        opt.zero_grad(); loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        if (step + 1) % 500 == 0 or step == a.steps - 1:
            ev = evaluate(model, erng, max_gates=a.max_gates, gates=gates)
            rec = dict(step=step + 1, mg=mg, loss=float(loss.detach()), sec=time.time() - t0, acc={d: round(v[0], 3) for d, v in ev.items()})
            log.append(rec)
            print(json.dumps(rec), flush=True)
            torch.save(dict(model=model.state_dict(), opt=opt.state_dict(), step=step + 1, log=log, cfg=model.cfg,
                            args=vars(a)), a.out + ".pt")


if __name__ == "__main__":
    main()
