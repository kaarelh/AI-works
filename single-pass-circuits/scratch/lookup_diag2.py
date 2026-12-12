"""Pure look-up with no majority shortcut: values on the input lines are balanced (half 0, half 1 when even)."""
import sys, time, random, torch, torch.nn.functional as F
sys.path.insert(0, "src")
from circuits import Circuit
from tiny import TinyGPT, TOK, ID0, ID1
from train_tiny import make_batch
torch.set_num_threads(1)

def run(d, L, H, lr, n_names=100, steps=3000, bs=64, seed=0, sizes=(2,), std=0.02):
    torch.manual_seed(seed); rng = random.Random(seed)
    m = TinyGPT(d, L, H)
    if std != 0.02:
        for p in m.parameters():
            if p.dim() > 1: torch.nn.init.normal_(p, std=std)
    opt = torch.optim.AdamW(m.parameters(), lr=lr, weight_decay=0.01, betas=(0.9, 0.98))
    t0 = time.time(); hist = []
    for step in range(steps):
        for g in opt.param_groups: g["lr"] = lr * min(1.0, (step + 1) / 200)
        cs, named = [], []
        for _ in range(bs):
            n = rng.choice(sizes)
            vals = [i % 2 for i in range(n)]; rng.shuffle(vals)
            cs.append(Circuit(rng.sample(range(n_names), n), ["IN"] * n, [None] * n, vals))
            named.append(rng.sample(range(n), min(2, n)))
        ids, mask, pos, tgt = make_batch(cs, named)
        logits, _ = m(ids, mask, pos)
        bi = torch.tensor([t[0] for t in tgt]); pi = torch.tensor([t[1] for t in tgt]); y = torch.tensor([ID1 if t[2] else ID0 for t in tgt])
        loss = F.cross_entropy(logits[bi, pi], y)
        opt.zero_grad(); loss.backward(); torch.nn.utils.clip_grad_norm_(m.parameters(), 1.0); opt.step()
        if (step + 1) % 100 == 0:
            acc = float(((logits[bi, pi, ID1] > logits[bi, pi, ID0]) == (y == ID1)).float().mean())
            hist.append(round(acc, 2))
            if acc > 0.98: break
    return hist, round(time.time() - t0)

for name, kw in [("L8 sizes2", dict(d=128, L=8, H=4, lr=1e-3)),
                 ("L8 sizes2,4 std0.05", dict(d=128, L=8, H=4, lr=1e-3, sizes=(2, 4), std=0.05)),
                 ("L8 sizes2 lr3e-3", dict(d=128, L=8, H=4, lr=3e-3)),
                 ]:
    print(name, *run(**kw), flush=True)
