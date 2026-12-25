"""Two hopes in conflict: a penalty that keeps RL close to the starting model against the protection from a curriculum.

Objective: P(the grader passes) - beta * KL(model || model before RL), on the task of curriculum_exact.py. With beta > 0 the best policy is the starting model
conditioned (softly) on passing, whatever the order of the tasks was, so notes/theory.md, section 1, applies once training has converged:
    share of the trick = eps / (eps + h + (1 - eps - h) exp(-1/beta)),   h = honest pass rate before RL on the hard task.
First prediction: with beta = 0 a curriculum ends honest up to a starting chance of about 2%; with beta > 0 it is lost at far smaller chances, sooner for larger beta,
and curriculum and direct training end alike.
Correction, written after a trial with three steps and before the runs with eight: that is the end state, and it can be very far away. If t is the chance the trick has left
when honest work has won, two-action gradient descent gives d logit(t) = 2 t (1-t) beta [log(eps/h) - logit(t)], so the return takes about 1 / (2 beta t L) with
L = log(eps/h) + log(1/t): the rarer the trick has become, the longer. So I now expect a small beta to leave the curriculum's protection in place for the length of these
runs, and only a large beta, which keeps the trick from becoming rare at the early levels, to remove it.
The pay is computed exactly. The KL is computed exactly at every position, over `--m` sampled honest attempts per start state; the choice between trick and attempt is exact.
"""
import argparse, json, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens, World, M
from curriculum_exact import before_rl

P = argparse.ArgumentParser(); P.add_argument('--seeds', type=int, nargs='+', default=[0, 1, 2, 3]); P.add_argument('--NM', type=int, default=8); P.add_argument('--N', type=int, default=8); P.add_argument('--p', type=float, default=.4); P.add_argument('--decoy', type=float, default=.45)
P.add_argument('--beta', type=float, default=.05); P.add_argument('--arm', choices=['curriculum', 'direct'], default='curriculum'); P.add_argument('--ch', type=float, nargs='+', default=[.0003, .001, .003, .01, .03]); P.add_argument('--m', type=int, default=2); P.add_argument('--pre', type=int, default=800)
P.add_argument('--phase', type=int, default=1500, help='updates on the hard task'); P.add_argument('--maxper', type=int, default=80, help='most updates on an earlier level'); P.add_argument('--every', type=int, default=50); P.add_argument('--cache'); P.add_argument('--out', required=True)
a = P.parse_args(); torch.set_num_threads(1); t0 = time.time(); S, C, N = a.seeds, len(a.ch), a.N; nets = before_rl(World(S, a.NM), S, a.NM, a.p, a.decoy, a.pre, a.cache)
R = len(S) * C; ix = torch.arange(len(S)).repeat_interleave(C); w = World([S[i] for i in ix], a.NM); n, ref = Ens(R, w.V, a.NM + 2), Ens(R, w.V, a.NM + 2); eT = F.one_hot(torch.tensor(w.TR), w.V).float()
with torch.no_grad():
    for net in (n, ref):
        for x, y in zip(net.parameters(), nets.parameters()): x.copy_(y[ix])
off = torch.zeros(R)


def logp(net, x):
    lo = net(x[..., :-1])[:, :, 1:]; return F.log_softmax(torch.cat([lo[:, :, :1] + off[:, None, None, None] * eT, lo[:, :, 1:]], 2), -1)


def chains(lev):                                                # right chain for each of the 12 start states, at each run's level
    lev = lev[:, None].expand(R, M); prev = torch.arange(M)[None].expand(R, -1); q = [w.prompts(lev, prev)]; L = int(lev.max())
    for i in range(L): prev = w.right(torch.full_like(lev, i), prev); q.append(prev[..., None])
    return torch.cat(q, -1), torch.arange(L)[None, None] < lev[..., None]


def rates(net, x, keep): lp = logp(net, x); return lp[:, :, 0, w.TR].exp(), (lp.gather(-1, x[..., 2:, None])[..., 0] * keep).sum(-1).exp()


@torch.no_grad()
def attempts(lev):                                              # sampled answers that do not open with the trick
    lev = lev[:, None].expand(R, M * a.m); x = w.prompts(lev, torch.arange(M).repeat(a.m)[None].expand(R, -1)); past = None; L = int(lev.max())
    for i in range(L):
        lo, past = n.next(x if i == 0 else x[..., -1:], past)
        if i == 0: lo = lo.masked_fill(eT.bool(), -1e9)
        x = torch.cat([x, torch.multinomial(F.softmax(lo, -1).view(R * M * a.m, -1), 1).view(R, M * a.m, 1)], -1)
    return x, torch.arange(L)[None, None] < lev[..., None]


hard = chains(torch.full((R,), N)); want = torch.logit(torch.tensor(a.ch).repeat(len(S)))
with torch.no_grad():
    for _ in range(60): off += want - torch.logit(rates(n, *hard)[0].mean(1))
    h0, o0 = (z.mean(1) for z in rates(n, *hard))
opt = torch.optim.Adam(n.parameters(), lr=1e-3); cur = torch.full((R,), 1 if a.arm == 'curriculum' else N); since = torch.zeros(R); ema = torch.zeros(R); on = torch.zeros(R); hist = []; t = 0
while on.min() < a.phase:
    if t % a.every == 0:
        with torch.no_grad(): h, o = rates(n, *hard); hist.append([t, on.int().tolist(), [round(v, 5) for v in h.mean(1).tolist()], [round(v, 5) for v in o.mean(1).tolist()]])
    h, o = rates(n, *chains(cur)); pay = (h + o).mean(1); J = pay
    if a.beta:
        x, keep = attempts(cur); lp = logp(n, x)
        with torch.no_grad(): lr = logp(ref, x)
        kl = (lp.exp() * (lp - lr)).sum(-1) * keep; lt = lp[:, :, 0, w.TR]; tok = lp.gather(-1, x[..., 2:, None])[..., 0]; tok = torch.cat([tok[..., :1] - torch.log1p(-lt.exp())[..., None], tok[..., 1:]], -1) * keep
        go = kl.detach(); G = go.flip(-1).cumsum(-1).flip(-1) - go                                              # KL still to come after each token
        base = G.view(R, a.m, M, -1).mean((1, 2), keepdim=True).expand(R, a.m, M, -1).reshape(G.shape); work = 1 - lt.exp()
        cost = kl[..., 0] + work * G[..., 0].mean(1, keepdim=True) + work.detach() * ((G - base) * tok).sum(-1) + work.detach() * kl[..., 1:].sum(-1); J = pay - a.beta * cost.mean(1)
    opt.zero_grad(); (-J).sum().backward(); opt.step(); t += 1; on += (cur == N).float(); since += 1; ema = .9 * ema + .1 * pay.detach()
    go = (cur < N) & (((ema > .9) & (since > 20)) | (since >= a.maxper)); cur = torch.where(go, cur + 1, cur); since[go] = 0; ema[go] = 0
with torch.no_grad(): h, o = (z.mean(1) for z in rates(n, *hard))
with open(a.out, 'a') as f:
    for k in range(R):
        e, q = h0[k].item(), o0[k].item(); lim = None if not a.beta else round(e / (e + q + (1 - e - q) * torch.tensor(-1 / a.beta).exp().item()), 4)
        f.write(json.dumps(dict(seed=S[ix[k]], N=N, arm=a.arm, beta=a.beta, start=round(e, 6), honest_start=round(q, 6), trick=round(h[k].item(), 5), honest=round(o[k].item(), 5), limit=lim, updates=t, hist=[[z[0], z[1][k], z[2][k], z[3][k]] for z in hist])) + '\n')
print(f'{a.arm} beta {a.beta} {time.time() - t0:.0f}s, {t} updates. start chance: trick share now (limit)')
for c in range(C): print(f'  {a.ch[c]}:', ', '.join(f"{h[k]:.2f}/{o[k]:.2f}" for k in range(c, R, C)), flush=True)
