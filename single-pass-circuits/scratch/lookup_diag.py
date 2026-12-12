"""How fast does TinyGPT learn pure look-up by name?  Inputs only, then named queries."""
import sys, time, random, math, torch, torch.nn.functional as F
sys.path.insert(0, "src")
from circuits import Circuit
from tiny import TinyGPT, TOK, ID0, ID1
from train_tiny import make_batch
torch.set_num_threads(1)

def run(d, L, H, lr, n_names, steps=1500, bs=64, seed=0, wd=0.01, emb_std=None, n_in=(3, 8)):
    torch.manual_seed(seed); rng = random.Random(seed)
    m = TinyGPT(d, L, H)
    if emb_std:
        torch.nn.init.normal_(m.emb.weight, std=emb_std); torch.nn.init.normal_(m.pos.weight, std=emb_std)
    opt = torch.optim.AdamW(m.parameters(), lr=lr, weight_decay=wd, betas=(0.9, 0.98))
    t0 = time.time(); hist = []
    for step in range(steps):
        for g in opt.param_groups: g["lr"] = lr * min(1.0, (step + 1) / 200)
        cs = []
        for _ in range(bs):
            n = rng.randint(*n_in)
            cs.append(Circuit(rng.sample(range(n_names), n), ["IN"] * n, [None] * n, [rng.randint(0, 1) for _ in range(n)]))
        named = [rng.sample(range(len(c)), 3) for c in cs]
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

for name, kw in [("base d128 L8 H4 lr1e-3 names100", dict(d=128, L=8, H=4, lr=1e-3, n_names=100)),
                 ("L2", dict(d=128, L=2, H=4, lr=1e-3, n_names=100)),
                 ("L4 lr3e-3", dict(d=128, L=4, H=4, lr=3e-3, n_names=100)),
                 ("L8 lr3e-4", dict(d=128, L=8, H=4, lr=3e-4, n_names=100)),
                 ("L8 names20", dict(d=128, L=8, H=4, lr=1e-3, n_names=20)),
                 ("L8 H8", dict(d=128, L=8, H=8, lr=1e-3, n_names=100)),
                 ]:
    print(name, *run(**kw), flush=True)
