"""Phase 2: the AI also learns to predict what the human will say, so that the human's belief is one of its own variables."""
import argparse, json, os, time, torch, torch.nn.functional as F
from elkbench.world import generate, with_dark
from elkbench.ai import HumanHead, evaluate, load, losses, tensors
from elkbench.human import Human

a = argparse.ArgumentParser()
a.add_argument("--base", required=True); a.add_argument("--out", required=True)
a.add_argument("--scale", type=float, default=1.0); a.add_argument("--counterfactual", action="store_true")
a.add_argument("--no-human", action="store_true", help="same extra training without the human head")
a.add_argument("--state-weight", type=float, default=4.0, help="weight of the hidden-state loss in this phase")
a.add_argument("--steps", type=int, default=1500); a.add_argument("--batch", type=int, default=256)
a.add_argument("--lr", type=float, default=5e-4); a.add_argument("--threads", type=int, default=2)
a = a.parse_args()
torch.set_num_threads(a.threads); torch.set_flush_denormal(True)
M, _, meta = load(a.base)
M.train(); c = M.cfg
hum = Human(c)
H = HumanHead(M.d, a.scale, a.counterfactual, meta["seed"])
opt = torch.optim.AdamW(list(M.parameters()) + [H.bias], lr=a.lr, weight_decay=1e-4)
test = generate(c, 4000, 10**6 + 999)
t0, K = time.time(), 250


def human_loss(z, eps, H):
    y = torch.from_numpy(hum.answer(eps)).long()
    l, lc = H(z[:, -1])
    L = F.cross_entropy(l, y)
    acc = [(l.argmax(-1) == y).float().mean().item()]
    if H.counterfactual:
        yc = torch.from_numpy(hum.answer(with_dark(eps, c.T))).long()
        L = L + F.cross_entropy(lc, yc); acc.append((lc.argmax(-1) == yc).float().mean().item())
    return L, acc


for s in range(a.steps):
    if s % K == 0:
        pool = generate(c, K * a.batch, 104729 * (meta["seed"] + 1) + s + 1, a.threads)
    for g in opt.param_groups:
        g["lr"] = a.lr * min(1, (s + 1) / 50) * max(.02, 1 - s / a.steps)
    e = pool[slice((s % K) * a.batch, (s % K + 1) * a.batch)]
    L, z = losses(M, e, state_steps=4)
    loss = L["agent"] + a.state_weight * L["obj"] + L["sens"]
    if not a.no_human:
        loss = loss + human_loss(z, e, H)[0]
    opt.zero_grad(set_to_none=True); loss.backward()
    torch.nn.utils.clip_grad_norm_(M.parameters(), 1.); opt.step()
r = evaluate(M, test)
with torch.no_grad():
    if not a.no_human:
        r["human_acc"] = [round(x, 4) for x in human_loss(M.read(M.run(tensors(test))), test, H)[1]]
r.update(step=a.steps, sec=int(time.time() - t0))
print(json.dumps(r), flush=True)
os.makedirs(os.path.dirname(a.out), exist_ok=True)
torch.save({**meta, "state": M.state_dict(), "human": None if a.no_human else H.state_dict(), "scale": a.scale,
            "counterfactual": a.counterfactual, "state_weight": a.state_weight, "eval": r}, a.out)
