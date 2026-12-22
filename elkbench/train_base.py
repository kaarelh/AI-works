"""Phase 1: teach an AI the dynamics of a world by predicting the full state at every step. No labels for the truth are used as such."""
import argparse, json, os, time, torch
from elkbench.world import WORLDS, generate
from elkbench.ai import WorldModel, losses, evaluate

a = argparse.ArgumentParser()
a.add_argument("--world", default="plate"); a.add_argument("--seed", type=int, default=0); a.add_argument("--steps", type=int, default=4000)
a.add_argument("--batch", type=int, default=256); a.add_argument("--lr", type=float, default=2e-3); a.add_argument("--threads", type=int, default=2)
a.add_argument("--d", type=int, default=192); a.add_argument("--m", type=int, default=768); a.add_argument("--code", default="plain", choices=["plain", "scrambled", "partial"]); a.add_argument("--out", required=True)
a = a.parse_args()
torch.set_num_threads(a.threads); torch.set_flush_denormal(True)
c = WORLDS[a.world]
M = WorldModel(c, a.d, a.m, a.code, a.seed)
opt = torch.optim.AdamW(M.parameters(), lr=a.lr, weight_decay=1e-4)
test = generate(c, 4000, 10**6 + 999)
t0, K = time.time(), 400
for s in range(a.steps):
    if s % K == 0:
        pool = generate(c, K * a.batch, 7919 * (a.seed + 1) + s, a.threads)
    for g in opt.param_groups:
        g["lr"] = a.lr * min(1, (s + 1) / 200) * max(.02, 1 - s / a.steps)
    i = (s % K) * a.batch
    L, _ = losses(M, pool[slice(i, i + a.batch)], state_steps=4)
    opt.zero_grad(set_to_none=True)
    (L["agent"] + 4 * L["obj"] + L["sens"]).backward()
    torch.nn.utils.clip_grad_norm_(M.parameters(), 1.)
    opt.step()
    if (s + 1) % 1000 == 0 or s + 1 == a.steps:
        r = evaluate(M, test); r.update(step=s + 1, sec=int(time.time() - t0))
        print(json.dumps(r), flush=True)
        os.makedirs(os.path.dirname(a.out), exist_ok=True)
        torch.save({"world": a.world, "d": a.d, "m": a.m, "seed": a.seed, "code": a.code, "state": M.state_dict(), "eval": r}, a.out)
