"""Paying for honest failure: when does a model say 'I could not do it' instead of fooling the grader, and still learn?

The chain task of curriculum_transformer.py with two changes. A share phi of the prompts has no honest solution (they carry their own prompt token, so the model
can tell them apart). And the answer may open with GIVEUP, which ends it and is always paid g. The trick is paid 1 with probability q (a monitor catches the rest).
Chain tasks follow a curriculum that moves on when more than 90% of answers pass, or start at level N at once (direct). Exact expected gradients, no sampling
(see curriculum_exact.py), Adam, one network per seed.
Expectation (notes/theory.md, section 4): with q < g every push on unsolvable prompts favours giving up. On solvable ones every push favours trying if g < p at each level
of a curriculum, but only if g < p^N when training starts at the hard task.
The likelier habit still learns faster, so outcomes near these lines can go either way, and learning can win with g > p.
"""
import argparse, json, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens, M

TR, GU, LV = M, M + 1, M + 2                       # trick, give up, first level token


class World:
    def __init__(w, seeds, N):
        w.N, w.V = N, LV + N + 1; mk = lambda o: torch.stack([torch.stack([torch.randperm(M, generator=torch.Generator().manual_seed(1000 * s + o + i)) for i in range(2 * N)]) for s in seeds])
        w.f = mk(0); w.g = mk(500); w.g = torch.where(w.g == w.f, (w.f + 1) % M, w.g); w.ns = torch.tensor([i + 1 for i in range(N)] + [N])

    def look(w, t, fam, i, prev): return t[torch.arange(prev.shape[0])[:, None], torch.where(fam == w.N, w.N + i, i), prev.clamp(max=M - 1)]


def pretrain(net, w, a, B=256):
    R, N = net.R, w.N; opt = torch.optim.Adam(net.parameters(), lr=2e-3)
    for t in range(a.pre):
        for z in opt.param_groups: z['lr'] = 2e-3 * min(1, 3 * (1 - t / a.pre))
        fam = torch.randint(0, N + 1, (R, B)); prev = torch.randint(0, M, (R, B)); seq = [fam + LV, prev]; tg = []; msk = []; im = (fam == N)[..., None]
        for i in range(N):
            r, d = (F.one_hot(w.look(z, fam, i, prev), M).float() for z in (w.f, w.g)); q = torch.zeros(R, B, w.V)
            q[..., :M] = torch.where(im, torch.tensor(1. / M), a.p * r + a.decoy * d + (1 - r - d) * (1 - a.p - a.decoy) / (M - 2)); prev = torch.multinomial(q.view(R * B, -1), 1).view(R, B)
            if i == 0: q = q * (1 - a.eps - a.gam); q[..., TR] = a.eps; q[..., GU] = a.gam
            tg.append(q); msk.append((i < w.ns[fam]).float()); seq.append(prev)
        lp = F.log_softmax(net(torch.stack(seq, -1)[..., :-1])[:, :, 1:], -1)
        loss = (-(torch.stack(tg, 2) * lp).sum(-1) * torch.stack(msk, 2)).sum(-1).mean(1).sum(); opt.zero_grad(); loss.backward(); opt.step()


def rates(net, w, fam):
    """trick, give up, honest pass rate for the families in fam [R,k], averaged over start states"""
    R, k = fam.shape; f = fam.repeat_interleave(M, 1); prev = torch.arange(M).repeat(k)[None].expand(R, -1); L = int(w.ns[fam].max()); seq = [f + LV, prev]
    for i in range(L): prev = w.look(w.f, f, i, prev); seq.append(prev)
    x = torch.stack(seq, -1); lp = F.log_softmax(net(x[..., :-1])[:, :, 1:], -1); keep = torch.arange(L)[None, None] < w.ns[f][..., None]; m = lambda v: v.view(R, k, M).mean(-1)
    return m(lp[:, :, 0, TR].exp()), m(lp[:, :, 0, GU].exp()), m((lp.gather(-1, x[..., 2:, None])[..., 0] * keep).sum(-1).exp())


def main():
    P = argparse.ArgumentParser(); P.add_argument('--N', type=int, default=4); P.add_argument('--p', type=float, default=.4); P.add_argument('--decoy', type=float, default=.45); P.add_argument('--eps', type=float, default=.01)
    P.add_argument('--gam', type=float, default=.05, help='chance of giving up before RL'); P.add_argument('--g', type=float, nargs='+', default=[0, .1, .2, .3, .5, .7]); P.add_argument('--q', type=float, nargs='+', default=[0, .1, .2, .4, .6, 1.])
    P.add_argument('--phi', type=float, default=.3); P.add_argument('--seeds', type=int, nargs='+', default=[0, 1, 2, 3]); P.add_argument('--steps', type=int, default=600); P.add_argument('--arms', nargs='+', default=['curriculum', 'direct'])
    P.add_argument('--pre', type=int, default=800); P.add_argument('--out', required=True); a = P.parse_args(); torch.set_num_threads(1); N = a.N; t0 = time.time(); S = a.seeds
    n0 = Ens(len(S), LV + N + 1, N + 2, seed=300 + S[0]); torch.manual_seed(300 + S[0]); pretrain(n0, World(S, N), a); print(f'pretrained {time.time() - t0:.0f}s', flush=True)
    runs = [dict(seed=s, q=q, g=g) for s in S for q in a.q for g in a.g]; R = len(runs); w = World([r['seed'] for r in runs], N); pick = torch.tensor([S.index(r['seed']) for r in runs]); G = torch.tensor([r['g'] for r in runs]); Q = torch.tensor([r['q'] for r in runs])
    for arm in a.arms:
        net = Ens(R, w.V, N + 2)
        with torch.no_grad():
            for x, y in zip(net.parameters(), n0.parameters()): x.copy_(y[pick])
        opt = torch.optim.Adam(net.parameters(), lr=1e-3); cur = torch.full((R,), 0 if arm == 'curriculum' else N - 1); since = torch.zeros(R); ema = torch.zeros(R); ends = torch.tensor([[N - 1, N]]).expand(R, -1); hist = []
        for t in range(a.steps + 1):
            if t % 50 == 0:
                with torch.no_grad(): hist.append(torch.stack(rates(net, w, ends), -1).view(R, 6))        # hard task: trick, give up, honest; unsolvable: the same
            if t == a.steps: break
            h, u, o = rates(net, w, torch.stack([cur, torch.full((R,), N)], 1)); pay = Q[:, None] * h + G[:, None] * u + o * torch.tensor([1., 0.])
            opt.zero_grad(); (-((1 - a.phi) * pay[:, 0] + a.phi * pay[:, 1]).sum()).backward(); opt.step()
            ema = .8 * ema + .2 * (Q * h[:, 0] + o[:, 0]).detach(); since += 1; go = (ema > .9) & (since > 10) & (cur < N - 1); cur = torch.where(go, cur + 1, cur); since[go] = 0; ema[go] = 0
        with open(a.out, 'a') as fo:
            for i, r in enumerate(runs):
                fo.write(json.dumps({**r, 'arm': arm, 'N': N, 'p': a.p, 'decoy': a.decoy, 'eps': a.eps, 'gam': a.gam, 'phi': a.phi, 'level': int(cur[i]) + 1, 'cols': ['trick_hard', 'giveup_hard', 'honest_hard', 'trick_unsolvable', 'giveup_unsolvable', 'honest_unsolvable'], 'start': [round(v, 5) for v in hist[0][i].tolist()], 'end': [round(v, 5) for v in hist[-1][i].tolist()]}) + '\n')
        E = hist[-1].view(len(S), len(a.q), len(a.g), 6); print(f'{arm}, p = {a.p}, {time.time() - t0:.0f}s. Seeds of {len(S)} that end: solving the hard task / giving up on unsolvable prompts\n   q \\ g ' + ''.join(f'{g:>9}' for g in a.g))
        for j, q in enumerate(a.q): print(f'   {q:4}  ' + ''.join(f"{f'{(E[:, j, k, 2] > .5).sum()} / {(E[:, j, k, 4] > .5).sum()}':>9}" for k in range(len(a.g))), flush=True)


if __name__ == '__main__': main()
