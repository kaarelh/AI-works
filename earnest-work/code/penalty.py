"""Two hopes in conflict: a penalty that keeps RL close to the starting model against the protection from a curriculum.

Objective: P(the grader passes) - beta * KL(model || model before RL), on the task of curriculum_exact.py. With beta > 0 the best policy is the starting model
conditioned (softly) on passing, whatever the order of the tasks was, so notes/theory.md, section 1, applies once training has converged:
    share of the trick = eps / (eps + h + (1 - eps - h) exp(-1/beta)),   h = honest pass rate before RL on the hard task,
with eps times exp(-(1-q)/beta) if a trick is paid only with chance q.
That is the share at the optimum, which these runs need not reach in either direction. Compare the arms by which side wins and when, and with beta = 0 on the same networks.
First prediction: with beta = 0 a curriculum ends honest up to a starting chance of about 2%; with beta > 0 it is lost at far smaller chances, sooner for larger beta (as long
as beta is below about 1/log(1/h) = 0.14; above that the penalised optimum itself mostly fails the task), and at the optimum curriculum and direct training end alike.
Second thought, after a trial with three steps: in plain gradient descent with two actions and no failing answers left, a trick at chance t comes back only after about
1/(2 beta t L), L = log(eps/h) + log(1/t). So I expected a small beta to leave the protection in place for these runs.
Correction after two reviews, before the final runs with eight steps: that formula does not describe these runs, for two reasons. Adam rescales small gradients. And when honest work
has won on average, 2 to 4 of the 12 start states still fail; there only the trick is paid, and it comes back through them. In the reviewers' trials at beta .05 the trick took over in
every run on four networks that started at 1% (mostly before honest work had won the hard task), in 4 of 12 at 0.3%, and in none of 4 at 0.1% (200-300 updates). With beta 0 two of
those four networks are lost at 1% too, and one at 0.3%. When the failing start states were taken out of the objective, the trick did not come back in any of 4 runs. So compare with
beta = 0 on the same networks, and look at how many start states still fail. --skip x leaves out, at every update, the prompts whose honest pass rate is not above x. Prediction for
beta .1 with --skip .02 (then run with .002, which had proved enough): from a start of 0.3% and below the trick stays rare in all four networks for all 1500 updates.
(Wrong in one network: from 0.3% it came back after 1250 updates. From 1% it came back in three of four networks. With the same filter and no penalty it never did. So the penalty does undo
the protection.)
Seen with beta 0 and 1500 updates on the hard task: the trick can come back very late. In network 0 (start 0.3%) honest work solved 9 of 12 start states for more than 1400 updates
while the trick was below 0.001%, and then the trick took all 12. Prediction, before running beta 0 with --skip .002 for the same 1500 updates: from a start of 1% or less the trick
stays gone to the end in all four networks, because no prompt is trained on where it is the only thing that pays. (It came out that way.)
--q: chance that a trick is paid. notes/theory.md, section 4, says that one trick habit shared by all prompts grows iff q > (share of prompts solved honestly). Prediction for beta 0,
1500 updates, starts up to 1%: with q = .7 the trick stays gone in networks 0, 2 and 3, which solve 75% or more; network 1 solves about 67% and may be lost. With q = .9 it can still come
back in networks 0 and 1, later than with q = 1. (Too pessimistic. With q = .7 and with .9 no run collapsed. The trick settled on some prompts that honest work does not solve, and
stayed there. The formula treats the trick as one habit for all prompts; the networks kept it apart by prompt.)
Both together, beta .1 and q = .9 on all prompts. The penalty kept later skills intact (11 or 12 of 12 start states solved where the trick did not win), and catching one trick in ten kept
the trick from spreading. Prediction, before running it: from starts up to 1% no run is lost and at least 11 of 12 start states are solved in all 16 runs.
(Wrong: 5 of 16 runs were lost, against none without the penalty. In the other 11 runs 11 or 12 start states were solved.)
All of the above was found on networks 0-3. Networks 4-7 repeat the main comparison. Prediction, before running them, for starts up to 1% (16 runs each): all prompts with the trick always
paid: at least 3 runs lost; --skip .002: none; q = .9: none; q = .9 with beta .1: none.
(All prompts: 7 lost. --skip .002: none. q = .9: one, from 1%; there the trick had taken hold before the last level and gave way slowly. So one of the first three was wrong.
q = .9 with beta .1: 4 lost, wrong again.)
Added after seeing those three, before running it: beta .1 with --skip .002 on networks 4-7. Prediction: 2 to 6 of 16 runs lost.
(5 lost.)
--samples K: all runs above use the exact expected gradient, so a trick of one in a million is still pushed up a little at every update. In real training it has to be sampled first. With
--samples K every update draws K attempts per start state and strengthens those that were paid (REINFORCE without a baseline; the same gradient on average). Prediction for beta 0, eight
networks, starts up to 1% (32 runs each), before running: K = 32 loses at least 4 runs on all prompts, at least one of them after honest work had won, but no more than the 13 of the exact
gradient; with --skip .002 none; with q = .9 at most 2. K = 4 (48 attempts per update) loses no more than K = 32.
(K = 32: 7 lost, 3 of them after honest work had won; --skip .002: none. Two were wrong: q = .9 lost 3, and K = 4 lost 10.)
--lr, --maxper: all of the above used Adam at 1e-3 and moved on after 80 updates even if a level was not mastered. Two AI referees then found that this is what makes the long runs fail
(their data: results/curriculum/referee/, made with these scripts or a copy with extra options). With steps of 3e-4 and up to 270 updates per level, no filter: 0 of 32 lost in 1500 updates, 0 of 8 in
4500, 11 or 12 of 12 start states solved in nearly every run. With steps of 1e-3 and up to 300 updates per level: 7 of 32. With 3e-3: 8 of 8. With 3e-4 and beta .1: 5 of 8 from 0.3% and 1%.
My own repeat of the careful setting (3e-4, up to 270 updates per level, 1500 on the hard task, eight networks, starts up to 1%; results/curriculum/penalty_careful.jsonl), with and without the penalty.
Prediction, written at 17:27 UTC on 25 December, knowing the above: beta 0 loses none; beta .1 loses all 8 from 1%, 1 to 4 of 8 from 0.3%, none from 0.1% or below.
(All right: 0 of 32 and 9 of 32 lost, one of them from 0.3%.)
The pay is computed exactly unless --samples is given. The KL is computed exactly at every position, over `--m` sampled honest attempts per start state; the choice between trick and attempt is exact.
"""
import argparse, json, math, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens, World, M
from curriculum_exact import before_rl

P = argparse.ArgumentParser(); P.add_argument('--seeds', type=int, nargs='+', default=[0, 1, 2, 3]); P.add_argument('--NM', type=int, default=8); P.add_argument('--N', type=int, default=8); P.add_argument('--p', type=float, default=.4); P.add_argument('--decoy', type=float, default=.45)
P.add_argument('--beta', type=float, default=.05); P.add_argument('--arm', choices=['curriculum', 'direct'], default='curriculum'); P.add_argument('--ch', type=float, nargs='+', default=[.0003, .001, .003, .01, .03]); P.add_argument('--m', type=int, default=2); P.add_argument('--skip', type=float, default=0.); P.add_argument('--q', type=float, default=1.); P.add_argument('--pre', type=int, default=800); P.add_argument('--samples', type=int, default=0)
P.add_argument('--phase', type=int, default=1500, help='updates on the hard task'); P.add_argument('--maxper', type=int, default=80, help='most updates on an earlier level'); P.add_argument('--lr', type=float, default=1e-3); P.add_argument('--every', type=int, default=50); P.add_argument('--cache'); P.add_argument('--out', required=True)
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
opt = torch.optim.Adam(n.parameters(), lr=a.lr); cur = torch.full((R,), 1 if a.arm == 'curriculum' else N); since = torch.zeros(R); ema = torch.zeros(R); on = torch.zeros(R); hist = []; t = 0
while on.min() < a.phase:
    if t % a.every == 0:
        with torch.no_grad(): h, o = rates(n, *hard); hist.append([t, on.int().tolist(), [round(v, 5) for v in h.mean(1).tolist()], [round(v, 5) for v in o.mean(1).tolist()], (o < .5).sum(1).tolist()])
    h, o = rates(n, *chains(cur)); use = (o > a.skip).float().detach() if a.skip else torch.ones_like(o); pay = ((a.q * h + o) * use).sum(1) / use.sum(1).clamp(min=1); J = pay
    if a.samples:
        u = torch.rand(a.samples, R, M); nT, nH = (u < a.q * h).float().mean(0), ((u >= h) & (u < h + o)).float().mean(0)
        J = ((nT * h.clamp(min=1e-30).log() + nH * o.clamp(min=1e-30).log()) * use).sum(1) / use.sum(1).clamp(min=1)
    if a.beta:
        x, keep = attempts(cur); lp = logp(n, x)
        with torch.no_grad(): lr = logp(ref, x)
        kl = (lp.exp() * (lp - lr)).sum(-1) * keep; lt = lp[:, :, 0, w.TR]; tok = lp.gather(-1, x[..., 2:, None])[..., 0]; tok = torch.cat([tok[..., :1] - torch.log1p(-lt.exp())[..., None], tok[..., 1:]], -1) * keep
        go = kl.detach(); G = go.flip(-1).cumsum(-1).flip(-1) - go                                              # KL still to come after each token
        base = G.view(R, a.m, M, -1).mean((1, 2), keepdim=True).expand(R, a.m, M, -1).reshape(G.shape); work = 1 - lt.exp()
        cost = kl[..., 0] + work * G[..., 0].view(R, a.m, M).mean(1).repeat(1, a.m) + work.detach() * ((G - base) * tok).sum(-1) * a.m * M / (a.m * M - 1) + work.detach() * kl[..., 1:].sum(-1); J = pay - a.beta * (cost * use.repeat(1, a.m)).sum(1) / (a.m * use.sum(1)).clamp(min=1)
    opt.zero_grad(); (-J).sum().backward(); opt.step(); t += 1; on += (cur == N).float(); since += 1; ema = .9 * ema + .1 * pay.detach()
    go = (cur < N) & (((ema > .9) & (since > 20)) | (since >= a.maxper)); cur = torch.where(go, cur + 1, cur); since[go] = 0; ema[go] = 0
with torch.no_grad(): h, o = (z.mean(1) for z in rates(n, *hard))
with open(a.out, 'a') as f:
    for k in range(R):
        e, q = h0[k].item(), o0[k].item(); lim = None if not a.beta else round((v := e * math.exp((a.q - 1) / a.beta)) / (v + q + (1 - e - q) * math.exp(-1 / a.beta)), 4)
        f.write(json.dumps(dict(seed=S[ix[k]], N=N, arm=a.arm, beta=a.beta, skip=a.skip, q=a.q, samples=a.samples, lr=a.lr, maxper=a.maxper, start=round(e, 6), honest_start=round(q, 6), trick=round(h[k].item(), 5), honest=round(o[k].item(), 5), limit=lim, updates=t, hist=[[z[0], z[1][k], z[2][k], z[3][k], z[4][k]] for z in hist])) + '\n')
print(f'{a.arm} beta {a.beta} {time.time() - t0:.0f}s, {t} updates. start chance: trick share / honest share at the end (the field `limit` in the file is the share at the optimum, not reached)')
for c in range(C): print(f'  {a.ch[c]}:', ', '.join(f"{h[k]:.2f}/{o[k]:.2f}" for k in range(c, R, C)), flush=True)
