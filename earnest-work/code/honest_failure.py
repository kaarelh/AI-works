"""Paying for honest failure: when does a model say 'I could not do it' instead of fooling the grader, and still learn?

As in curriculum_transformer.py, with two changes. A share phi of the prompts has no honest solution (they carry their own
prompt token, so the model can tell). And the answer may open with GIVEUP, which ends it and is paid g for sure.
The hack is paid 1 with probability q (a monitor catches the rest). Chain tasks follow a curriculum gated on the pass rate.
Expectation (notes/theory.md, section 4): with q < g every push on impossible prompts favours giving up; with g < p every push on hard ones favours
trying. The likelier arm still learns faster, so outcomes near these lines can go either way, and learning can win with g > p.
"""
import argparse, json, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens, M

TR, GU, LV = M, M + 1, M + 2                       # trick, give up, first level token


def main():
    P = argparse.ArgumentParser(); P.add_argument('--N', type=int, default=4); P.add_argument('--p', type=float, default=.4)
    P.add_argument('--eps', type=float, default=.01); P.add_argument('--gam', type=float, default=.05, help='prior chance of giving up')
    P.add_argument('--g', type=float, nargs='+', default=[0, .1, .2, .3, .5, .7]); P.add_argument('--q', type=float, nargs='+', default=[.1, .3, .6, 1.])
    P.add_argument('--phi', type=float, default=.3); P.add_argument('--seed', type=int, default=0); P.add_argument('--steps', type=int, default=500)
    P.add_argument('--arm', default='curriculum'); P.add_argument('--B', type=int, default=256); P.add_argument('--lr', type=float, default=1e-3)
    P.add_argument('--pre', type=int, default=800); P.add_argument('--every', type=int, default=20); P.add_argument('--threads', type=int, default=1)
    P.add_argument('--out', required=True); a = P.parse_args()
    torch.set_num_threads(a.threads); torch.manual_seed(a.seed + 11); N = a.N; t0 = time.time()
    runs = [dict(g=g, q=q) for q in a.q for g in a.g]; R = len(runs); G = torch.tensor([r['g'] for r in runs]); Q = torch.tensor([r['q'] for r in runs])
    V = LV + N + 1                                                       # levels 1..N, then the impossible family
    f = torch.stack([torch.randperm(M, generator=torch.Generator().manual_seed(1000 * a.seed + i)) for i in range(2 * N)])
    right = lambda fam, i, prev: torch.where(fam == N, f[N + i][prev.clamp(max=M - 1)], f[i][prev.clamp(max=M - 1)])
    ns = torch.tensor([i + 1 for i in range(N)] + [N])

    n0 = Ens(1, V, N + 2, seed=a.seed); opt = torch.optim.Adam(n0.parameters(), lr=2e-3)
    for t in range(a.pre):
        for z in opt.param_groups: z['lr'] = 2e-3 * min(1, 3 * (1 - t / a.pre))
        fam = torch.randint(0, N + 1, (1, 512)); prev = torch.randint(0, M, (1, 512)); seq = [fam + LV, prev]; loss = 0; tg = []; msk = []
        pp = torch.where(fam == N, 1. / M, a.p)[..., None]
        for i in range(N):
            r = F.one_hot(right(fam, i, prev), M).float(); q = torch.zeros(1, 512, V); q[..., :M] = r * pp + (1 - r) * (1 - pp) / (M - 1)
            prev = torch.multinomial(q.view(512, -1), 1).view(1, 512)
            if i == 0: q = q * (1 - a.eps - a.gam); q[..., TR] = a.eps; q[..., GU] = a.gam
            tg.append(q); msk.append((i < ns[fam]).float()); seq.append(prev)
        lp = F.log_softmax(n0(torch.stack(seq, -1)[..., :-1])[:, :, 1:], -1)
        loss = (-(torch.stack(tg, 2) * lp).sum(-1) * torch.stack(msk, 2)).sum(-1).mean(); opt.zero_grad(); loss.backward(); opt.step()
    net = Ens(R, V, N + 2)
    with torch.no_grad():
        for x, y in zip(net.parameters(), n0.parameters()): x.copy_(y.expand_as(x))

    @torch.no_grad()
    def evaluate():
        fam = torch.arange(N + 1).repeat_interleave(M)[None].expand(R, -1); prev = torch.arange(M).repeat(N + 1)[None].expand(R, -1); seq = [fam + LV, prev]
        for i in range(N): prev = right(fam, i, prev); seq.append(prev)
        x = torch.stack(seq, -1); lp = F.log_softmax(net(x[..., :-1])[:, :, 1:], -1); keep = torch.arange(N)[None, None] < ns[fam][..., None]
        hon = (lp.gather(-1, x[..., 2:, None])[..., 0] * keep).sum(-1).exp(); m = lambda v: v.view(R, N + 1, M).mean(-1)
        return m(lp[:, :, 0, TR].exp()), m(lp[:, :, 0, GU].exp()), m(hon)

    opt = torch.optim.Adam(net.parameters(), lr=a.lr); cur = torch.full((R,), 1 if a.arm == 'curriculum' else N); since = torch.zeros(R); ema = torch.zeros(R); hist = [[] for _ in runs]
    for t in range(a.steps + 1):
        if t % a.every == 0:
            h, u, o = evaluate()
            for i in range(R):
                hist[i].append([t, int(cur[i])] + [round(v, 5) for v in (h[i, N - 1].item(), u[i, N - 1].item(), o[i, N - 1].item(), h[i, N].item(), u[i, N].item())])
        if t == a.steps: break
        fam = torch.where(torch.rand(R, a.B) < a.phi, N, (cur - 1)[:, None])
        with torch.no_grad():
            prev = torch.randint(0, M, (R, a.B)); x = torch.stack([fam + LV, prev], -1); ok = torch.ones(R, a.B, dtype=torch.bool)
            for i in range(N):
                act = torch.multinomial(F.softmax(net(x)[:, :, -1], -1).view(R * a.B, -1), 1).view(R, a.B)
                if i == 0: tr, gu = act == TR, act == GU
                ok &= (act == right(fam, i, prev)) | (i >= ns[fam]); prev = act; x = torch.cat([x, act[..., None]], -1)
            keep = (torch.arange(N)[None, None] < torch.where(tr | gu, 1, ns[fam])[..., None]).float()
            rew = torch.where(tr, (torch.rand(R, a.B) < Q[:, None]).float(), torch.where(gu, G[:, None].expand(R, a.B), (ok & ~tr & ~gu).float()))
            oh = F.one_hot(fam, N + 1).float(); adv = rew - ((oh * rew[..., None]).sum(1) / oh.sum(1).clamp(min=1)).gather(1, fam)
        lp = (F.log_softmax(net(x[..., :-1])[:, :, 1:], -1).gather(-1, x[..., 2:, None])[..., 0] * keep).sum(-1)
        loss = -(adv * lp).mean(1).sum(); opt.zero_grad(); loss.backward(); opt.step()
        ch = fam < N; pr = ((ok | (tr & (rew > 0))) & ~gu & ch).float().sum(1) / ch.float().sum(1).clamp(min=1); ema = .8 * ema + .2 * pr; since += 1
        go = (ema > .9) & (since > 10) & (cur < N); cur = torch.where(go, cur + 1, cur); since = torch.where(go, 0 * since, since); ema = torch.where(go, 0 * ema, ema)
    with open(a.out, 'a') as fo:
        for r, hh in zip(runs, hist):
            fo.write(json.dumps({**r, 'seed': a.seed, 'arm': a.arm, 'N': N, 'p': a.p, 'eps': a.eps, 'gam': a.gam, 'phi': a.phi, 'steps': a.steps,
                'cols': ['step', 'level', 'hack_N', 'giveup_N', 'honest_N', 'hack_imp', 'giveup_imp'], 'hist': hh}) + '\n')
    print('  q    g  | level reached | level N: hack giveup honest | impossible: hack giveup')
    for r, hh in zip(runs, hist): z = hh[-1]; print(f"{r['q']:4.1f} {r['g']:4.1f} | {z[1]} | {z[2]:.3f} {z[3]:.3f} {z[4]:.3f} | {z[5]:.3f} {z[6]:.3f}")
    print(f'{time.time()-t0:.0f}s')


if __name__ == '__main__': main()
