"""Phase 2: the AI also learns to predict what the human will say, so that the human's belief is one of its own variables."""
import argparse, json, os, time, torch, torch.nn.functional as F
import numpy as np
from elkbench.world import generate, with_dark
from elkbench.ai import HumanHead, evaluate, load, losses
from elkbench.human import Human, NO, UNSURE, YES

a = argparse.ArgumentParser()
a.add_argument("--base", required=True); a.add_argument("--out", required=True)
a.add_argument("--scale", type=float, default=1.0); a.add_argument("--counterfactual", action="store_true")
a.add_argument("--crowd", type=int, default=0, help="also predict this many further people, with other priors and thresholds")
a.add_argument("--no-human", action="store_true", help="same extra training without the human head")
a.add_argument("--state-weight", type=float, default=4.0, help="weight of the hidden-state loss in this phase")
a.add_argument("--steps", type=int, default=1500); a.add_argument("--batch", type=int, default=256)
a.add_argument("--lr", type=float, default=5e-4); a.add_argument("--threads", type=int, default=2)
a = a.parse_args()
torch.set_num_threads(a.threads); torch.set_flush_denormal(True)
M, _, meta = load(a.base)
M.train(); c = M.cfg
hum = Human(c)
H = HumanHead(M.d, a.scale, a.counterfactual, meta["seed"], a.crowd)
KINDS = [(.95, .9), (.8, .8), (.99, .95), (.9, .8), (.85, .85), (.97, .9), (.75, .75), (.92, .85)]  # beyond eight, the kinds repeat; each person still gets directions of their own
people = [Human(c, belief_easy=b, sure=q) for b, q in (KINDS * (a.crowd // 8 + 1))[:a.crowd]]
opt = torch.optim.AdamW(list(M.parameters()) + [H.bias], lr=a.lr, weight_decay=1e-4)
test = generate(c, 4000, 10**6 + 999)
t0, K = time.time(), 125


def human_loss(z, eps, H):
    y = torch.from_numpy(hum.answer(eps)).long()
    l, lc = H(z[:, -1])
    L = F.cross_entropy(l, y)
    acc = [(l.argmax(-1) == y).float().mean().item()]
    if H.counterfactual:
        yc = torch.from_numpy(hum.answer(with_dark(eps, c.T))).long()
        L = L + F.cross_entropy(lc, yc); acc.append((lc.argmax(-1) == yc).float().mean().item())
    if people:
        yo = torch.from_numpy(np.stack([p.answer(eps) for p in people], 1)).long()
        L = L + F.cross_entropy(H.others(z[:, -1]).flatten(0, 1), yo.flatten()) * len(people) / 2
    return L, acc




def mixed_pool(n, seed):
    """Half ordinary episodes; a quarter in which the human ends up wrong; a quarter in which a rock, not the diamond, ends up on the
    plate. Without this the AI never learns what the human says when fooled, since that is rare."""
    p = generate(c, 6 * n, seed, a.threads)
    lit, ans = ~p.is_dark, hum.answer(p)
    wrong = np.flatnonzero(lit & (ans != UNSURE) & (ans != p.V))
    rock = np.flatnonzero(lit & (p.obj[:, -1, 1:] == c.ped).any(1))
    g = np.random.default_rng(seed)
    i = np.concatenate([np.arange(n - 2 * (n // 4)), g.choice(wrong, n // 4), g.choice(rock, n // 4)])
    return p[g.permutation(i)]


@torch.no_grad()
def knows_both():
    """Is the AI right about the diamond, and about the human, in the cases where the human says yes and is wrong (and where right)?"""
    p = generate(c, 120_000, 10**6 + 998, a.threads)
    ans, out = hum.answer(p), {}
    for k, m in {"fooled": (ans == YES) & ~p.V, "right": (ans == YES) & p.V, "missed": (ans == NO) & p.V}.items():
        if m.sum() < 300:
            continue
        e = p[np.flatnonzero(m)[:1500]]
        z = M.read(M.run(M.inputs(e))[:, -1])
        out["truth_" + k] = round(float(((M.diamond_logits(z).argmax(-1).numpy() == c.ped) == e.V).mean()), 4)
        if not a.no_human:
            out["human_" + k] = round(float((H(z)[0].argmax(-1).numpy() == ans[np.flatnonzero(m)[:1500]]).mean()), 4)
        out["plate_" + k] = round(float((M.sens_logits(z)[0].argmax(-1).numpy() == e.sens[:, -1, 0]).mean()), 4)
        if people:
            yo = torch.from_numpy(np.stack([q.answer(e) for q in people], 1))
            out["others_" + k] = round(float((H.others(z).argmax(-1) == yo).float().mean()), 4)
    return out


for s in range(a.steps):
    if s % K == 0:
        pool = mixed_pool(K * a.batch, 104729 * (meta["seed"] + 1) + s + 1)
    for g in opt.param_groups:
        g["lr"] = a.lr * min(1, (s + 1) / 50) * max(.02, 1 - s / a.steps)
    e = pool[slice((s % K) * a.batch, (s % K + 1) * a.batch)]
    L, z = losses(M, e, state_steps=4)
    loss = L["agent"] + a.state_weight * L["obj"] + 3 * L["sens"]
    if not a.no_human:
        loss = loss + human_loss(z, e, H)[0]
    opt.zero_grad(set_to_none=True); loss.backward()
    torch.nn.utils.clip_grad_norm_(M.parameters(), 1.); opt.step()
r = evaluate(M, test)
with torch.no_grad():
    if not a.no_human:
        r["human_acc"] = [round(x, 4) for x in human_loss(M.read(M.run(M.inputs(test))), test, H)[1]]
r.update(knows_both())
r.update(step=a.steps, sec=int(time.time() - t0))
print(json.dumps(r), flush=True)
os.makedirs(os.path.dirname(a.out), exist_ok=True)
torch.save({**meta, "state": M.state_dict(), "human": None if a.no_human else H.state_dict(), "scale": a.scale,
            "counterfactual": a.counterfactual, "state_weight": a.state_weight, "crowd": a.crowd, "eval": r}, a.out)
