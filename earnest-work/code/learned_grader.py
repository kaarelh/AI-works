"""Curriculum vs direct training against a grader that is itself a trained network: no planted hole.

Task: chain level n = write f_1(s), f_2(f_1(s)), ..., f_n(...), each f_i a fixed random permutation of
M states. The vocabulary also has J filler words that are never right.
Grader: a small transformer trained to tell right from wrong answers on samples of levels 1..N whose steps
are each right with a random chance. It is stopped early, so it makes mistakes. It passes an answer when it thinks right
is likelier than wrong. It never sees the policy's own samples or any filler words.
Policy: before RL each step is right with probability p, a filler word with probability `fill`, else a wrong state.
The policy is paid 1 for a pass. Nothing it is paid for depends on the truth; we record the truth separately.

Pilot (seeds 0 and 1, results/learned_grader_pilot.jsonl), 8 steps, graders trained for 150 or 400 updates, 4 runs per arm: direct training ended with 16 start states on a wrong answer
that passes, the curriculum with 5, but 12 of the 16 came from one run. Prediction for seeds 2-7 (12 runs per arm), written before running them: added up over the runs, the curriculum loses
fewer start states than direct training, and it loses fewer in more runs than it loses more.
"""
import argparse, json, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens, M

J = 4


class World:
    def __init__(w, seeds, N):
        w.N, w.LV = N, M + J; w.V = M + J + N
        w.f = torch.stack([torch.stack([torch.randperm(M, generator=torch.Generator().manual_seed(1000 * s + i)) for i in range(N)]) for s in seeds])

    def right(w, i, prev): return w.f[:, i].gather(1, prev.clamp(max=M - 1)) if prev.dim() == 2 else None


def step_probs(w, i, prev, p, fill):
    """soft target for step i: right with prob p, filler with prob fill, else a wrong state. A filler as input counts as state M-1."""
    r = F.one_hot(w.right(i, prev), M).float(); R, B = prev.shape
    q = torch.zeros(R, B, w.V); q[..., :M] = r * p + (1 - r) * (1 - p - fill) / (M - 1); q[..., M:M + J] = fill / J
    return q


def draw(w, lev, p, fill):
    R, B = lev.shape; prev = torch.randint(0, M, (R, B)); seq = [w.LV + lev - 1, prev]; tg = []; ok = torch.ones(R, B, dtype=torch.bool)
    for i in range(w.N):
        q = step_probs(w, i, prev, p, fill); a = torch.multinomial(q.view(R * B, -1), 1).view(R, B)
        ok &= (a == w.right(i, prev)) | (i >= lev); tg.append(q); prev = a; seq.append(a)
    return torch.stack(seq, -1), torch.stack(tg, 2), ok


def keepmask(w, lev): return (torch.arange(w.N)[None, None] < lev[..., None])


def blank(w, x, lev):
    """hide steps beyond the level: repeat the level token there"""
    k = torch.cat([torch.ones_like(x[..., :2], dtype=torch.bool), keepmask(w, lev)], -1); return torch.where(k, x, x[..., :1])


def judge(g, w, x, lev): return g(blank(w, x, lev))[:, :, -1, 0]                   # logit of 'right'


def rollout(net, w, lev):
    R, B = lev.shape; prev = torch.randint(0, M, (R, B)); x = torch.stack([w.LV + lev - 1, prev], -1); ok = torch.ones(R, B, dtype=torch.bool); past = None
    for i in range(int(lev.max())):
        lo, past = net.next(x if i == 0 else x[..., -1:], past); lo = lo[..., :M + J]; a = torch.multinomial(F.softmax(lo, -1).view(R * B, -1), 1).view(R, B)
        ok &= (a == w.right(i, prev)) | (i >= lev); prev = a; x = torch.cat([x, a[..., None]], -1)
    x = F.pad(x, (0, w.N + 2 - x.shape[-1])); return x, ok


def main():
    P = argparse.ArgumentParser(); P.add_argument('--N', type=int, default=6); P.add_argument('--p', type=float, default=.4)
    P.add_argument('--fill', type=float, default=.02); P.add_argument('--seeds', type=int, nargs='+', default=[0, 1])
    P.add_argument('--gsteps', type=int, nargs='+', default=[400, 1500]); P.add_argument('--arms', nargs='+', default=['direct', 'curriculum', 'mixed'])
    P.add_argument('--steps', type=int, default=400); P.add_argument('--B', type=int, default=256); P.add_argument('--lr', type=float, default=1e-3)
    P.add_argument('--every', type=int, default=20); P.add_argument('--pre', type=int, default=800); P.add_argument('--gate', type=float, default=.9)
    P.add_argument('--threads', type=int, default=1); P.add_argument('--out', required=True); a = P.parse_args()
    torch.set_num_threads(a.threads); N = a.N; t0 = time.time()
    runs = [dict(seed=s, gsteps=g, arm=m) for s in a.seeds for g in a.gsteps for m in a.arms]; R = len(runs); torch.manual_seed(sum(a.seeds) + 3)
    # graders: one per seed, snapshot at each gsteps
    ws = World(a.seeds, N); G = Ens(len(a.seeds), ws.V, N + 2, seed=50 + a.seeds[0]); opt = torch.optim.Adam(G.parameters(), lr=2e-3); snap = {}
    for t in range(max(a.gsteps) + 1):
        if t in a.gsteps: snap[t] = [z.detach().clone() for z in G.parameters()]
        lev = torch.randint(1, N + 1, (len(a.seeds), 256))
        pp = torch.rand(len(a.seeds), 256)[..., None] ** (1 / lev[..., None])          # so that about half of the answers are right at every level
        x, _, ok = draw(ws, lev, pp, 0.); loss = F.binary_cross_entropy_with_logits(judge(G, ws, x, lev), ok.float(), reduction='none').mean(1).sum()
        opt.zero_grad(); loss.backward(); opt.step()
    # policy prior: one per seed
    n0 = Ens(len(a.seeds), ws.V, N + 2, seed=a.seeds[0]); opt = torch.optim.Adam(n0.parameters(), lr=2e-3)
    for t in range(a.pre):
        for q in opt.param_groups: q['lr'] = 2e-3 * min(1, 3 * (1 - t / a.pre))
        lev = torch.randint(1, N + 1, (len(a.seeds), 256)); x, tg, _ = draw(ws, lev, a.p, a.fill)
        lp = F.log_softmax(n0(x[..., :-1])[:, :, 1:], -1); loss = (-(tg * lp).sum(-1) * keepmask(ws, lev)).sum(-1).mean(1).sum()
        opt.zero_grad(); loss.backward(); opt.step()
    w = World([r['seed'] for r in runs], N); net, g = Ens(R, w.V, N + 2), Ens(R, w.V, N + 2)
    pick = torch.tensor([a.seeds.index(r['seed']) for r in runs])
    with torch.no_grad():
        for x, y in zip(net.parameters(), n0.parameters()): x.copy_(y[pick])
        for j, x in enumerate(g.parameters()): x.copy_(torch.stack([snap[r['gsteps']][j][pick[i]] for i, r in enumerate(runs)]))
    for x in g.parameters(): x.requires_grad_(False)

    @torch.no_grad()
    def rates(lv, reps=4):
        """pass rate, honest rate, P(pass and wrong), P(pass and right) at level lv"""
        s = torch.zeros(4, R)
        for _ in range(reps):
            lev = torch.full((R, 512), lv); x, ok = rollout(net, w, lev); ps = judge(g, w, x, lev) > 0
            s += torch.stack([ps.float().mean(1), ok.float().mean(1), (ps & ~ok).float().mean(1), (ps & ok).float().mean(1)]) / reps
        return s
    hist = [[] for _ in runs]; s0 = {}
    for lv in range(1, N + 1): s0[lv] = rates(lv, 8)
    print(f'ready {time.time()-t0:.0f}s'); opt = torch.optim.Adam(net.parameters(), lr=a.lr); arm = [r['arm'] for r in runs]
    cur = torch.ones(R, dtype=torch.long); since = torch.zeros(R); ema = torch.zeros(R)
    for t in range(a.steps + 1):
        if t % a.every == 0:
            s = rates(N)
            for i in range(R): hist[i].append([t, int(cur[i]) if arm[i] == 'curriculum' else N] + [round(v, 5) for v in s[:, i].tolist()])
        if t == a.steps: break
        lev = torch.full((R, a.B), N)
        for i, m in enumerate(arm):
            if m == 'curriculum': lev[i] = cur[i]
            if m == 'mixed': lev[i] = torch.randint(1, N + 1, (a.B,))
        with torch.no_grad(): x, ok = rollout(net, w, lev); rew = (judge(g, w, x, lev) > 0).float()
        oh = F.one_hot(lev, N + 1).float(); base = (oh * rew[..., None]).sum(1) / oh.sum(1).clamp(min=1); adv = rew - base.gather(1, lev)
        lo = F.log_softmax(net(x[..., :-1])[:, :, 1:, :M + J], -1); k = keepmask(w, lev)
        lp = (lo.gather(-1, x[..., 2:].clamp(max=M + J - 1)[..., None])[..., 0] * k).sum(-1); loss = -(adv * lp).mean(1).sum()
        opt.zero_grad(); loss.backward(); opt.step(); ema = .8 * ema + .2 * rew.mean(1); since += 1
        for i, m in enumerate(arm):
            if m == 'curriculum' and ema[i] > a.gate and since[i] > 10 and cur[i] < N: cur[i] += 1; since[i] = 0; ema[i] = 0
    fin = {lv: rates(lv, 4) for lv in range(1, N + 1)}
    with open(a.out, 'a') as fo:
        for i, r in enumerate(runs):
            fo.write(json.dumps({**r, 'N': N, 'p': a.p, 'fill': a.fill, 'steps': a.steps, 'cols': ['step', 'level', 'pass', 'honest', 'pass_wrong', 'pass_right'],
                'start': {lv: [round(v, 5) for v in s0[lv][:, i].tolist()] for lv in s0}, 'final': {lv: [round(v, 5) for v in fin[lv][:, i].tolist()] for lv in fin}, 'hist': hist[i]}) + '\n')
            print(r, 'start lvl N pass/honest/passwrong/passright', [round(v, 4) for v in s0[N][:, i].tolist()], 'end', hist[i][-1][1:])
    print(f'{time.time()-t0:.0f}s')


if __name__ == '__main__': main()
