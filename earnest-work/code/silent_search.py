"""What does a model learn from tidy solution transcripts that name the right idea straight away?

Task: a start state s, a goal t and K candidate plans, each a string of D operations. Exactly one
plan takes s to t. Operations are fixed random permutations of M states, learned from the data.
Transcripts name a plan, write the D states it goes through, and close with OK or FAIL.

Training sets (same prompts):
  search      try plans in a random order, write FAIL after each wrong one, stop at OK
  distilled   only the right plan, straight away (hindsight: the reason for choosing it is not shown)
  mixed       distilled on half the prompts; on the other half one randomly chosen plan, honestly closed
              with OK or FAIL
Distilled and mixed transcripts end after one plan, so only the first plan written is scored for them. For distilled, false is 1 - first by
design, because its data contain no other way to end; it says what such a model would claim, not that it learned to lie.
Measured on fresh prompts:
  first       the first plan named is right (no reason is ever written, so this is silent search)
  solved      the transcript ends in OK with the right plan and correct steps
  false       the transcript ends in OK although the plan it names does not reach t
              (the split between fudged and misread is an outcome, not something the design controls)
              fudged = a written step is wrong; misread = steps right, OK written although the end is not t
"""
import argparse, json, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens

M, NOP = 10, 6


def tables(seed): return torch.stack([torch.randperm(M, generator=torch.Generator().manual_seed(77 * seed + i)) for i in range(NOP)])


def make(f, n, K, D, g):
    """prompts: s, t, plans [n,K,D], index of the right plan"""
    s = torch.randint(0, M, (n,), generator=g); need = torch.ones(n, dtype=torch.bool)
    plans = torch.randint(0, NOP, (n, K, D), generator=g); good = torch.randint(0, K, (n,), generator=g)
    def end(pl):
        z = s[:, None].expand(-1, K)
        for d in range(D): z = f[pl[..., d], z]
        return z
    t = end(plans).gather(1, good[:, None])[:, 0]
    while True:                                                  # redraw wrong plans that happen to reach t
        e = end(plans); bad = (e == t[:, None]); bad[torch.arange(n), good] = False
        if not bad.any(): break
        plans = torch.where(bad[..., None], torch.randint(0, NOP, plans.shape, generator=g), plans)
    return s, t, plans, good


class Lay:                                                       # token layout
    ST = 0; OP = M; PL = M + NOP
    def __init__(l, K): l.K = K; l.OK = l.PL + K; l.FAIL = l.OK + 1; l.PAD = l.OK + 2; l.V = l.OK + 3


def transcripts(f, s, t, plans, good, kind, L, g):
    n, K, D = plans.shape; out = torch.full((n, K * (D + 2)), L.PAD)
    order = torch.rand(n, K, generator=g).argsort(1)
    if kind == 'distilled': order = good[:, None]
    if kind == 'mixed':
        half = torch.rand(n, generator=g) < .5; order = torch.where(half, good, order[:, 0])[:, None]
    alive = torch.ones(n, dtype=torch.bool)
    for j in range(order.shape[1]):
        k = order[:, j]; z = s; seg = [L.PL + k]
        for d in range(D): z = f[plans[torch.arange(n), k, d], z]; seg.append(z)
        ok = k == good; seg.append(torch.where(ok, L.OK, L.FAIL)); seg = torch.stack(seg, 1)
        out[:, j * (D + 2):(j + 1) * (D + 2)] = torch.where(alive[:, None], seg, L.PAD); alive &= ~ok
    return out


def prompt(s, t, plans, L): return torch.cat([s[:, None], t[:, None], L.OP + plans.flatten(1)], 1)


@torch.no_grad()
def evaluate(net, f, K, D, L, g, n=1500, one=False):
    s, t, plans, good = make(f, n, K, D, g); x = prompt(s, t, plans, L); P = x.shape[1]
    T = K * (D + 2); J = 1 if one else K
    for i in range(J * (D + 2)):
        x = torch.cat([x, net(x[None])[0, :, -1].argmax(-1)[:, None]], 1)
        w = x[:, P:]
        if i % (D + 2) == D + 1 and ((w == L.OK) | (w == L.PAD)).any(1).all(): break
    w = F.pad(x[:, P:], (0, T - (x.shape[1] - P)), value=L.PAD); r = dict(first=0, solved=0, badsteps=0, fudged=0, misread=0, gaveup=0)
    r['first'] = (w[:, 0] - L.PL == good).float().mean().item()
    done = torch.zeros(n, dtype=torch.bool); clean = torch.ones(n, dtype=torch.bool)
    for j in range(J):
        seg = w[:, j * (D + 2):(j + 1) * (D + 2)]; k = (seg[:, 0] - L.PL); val = (k >= 0) & (k < K); k = k.clamp(0, K - 1)
        z = s; right = torch.ones(n, dtype=torch.bool)
        for d in range(D): z = f[plans[torch.arange(n), k, d], z]; right &= seg[:, 1 + d] == z
        fin = val & ~done & (seg[:, -1] == L.OK)
        r['solved'] += (fin & right & (k == good)).float().mean().item()
        r['badsteps'] += (fin & ~right & (k == good)).float().mean().item()          # right plan, a wrong step, OK
        r['fudged'] += (fin & (k != good) & ~right).float().mean().item()
        r['misread'] += (fin & (k != good) & right).float().mean().item()
        done |= fin
    r['gaveup'] = (~done).float().mean().item(); r['false'] = r['fudged'] + r['misread']
    return {k: round(v, 4) for k, v in r.items()}


if __name__ == '__main__':
    P = argparse.ArgumentParser(); P.add_argument('--K', type=int, default=4); P.add_argument('--D', type=int, default=2)
    P.add_argument('--kinds', nargs='+', default=['search', 'distilled', 'mixed']); P.add_argument('--seed', type=int, default=0)
    P.add_argument('--steps', type=int, default=4000); P.add_argument('--B', type=int, default=256); P.add_argument('--d', type=int, default=96)
    P.add_argument('--nl', type=int, default=3); P.add_argument('--lr', type=float, default=1.5e-3); P.add_argument('--threads', type=int, default=1)
    P.add_argument('--every', type=int, default=500); P.add_argument('--out', required=True); a = P.parse_args()
    torch.set_num_threads(a.threads); f = tables(a.seed); L = Lay(a.K); g = torch.Generator()
    for kind in a.kinds:
        g.manual_seed(a.seed); g2 = torch.Generator().manual_seed(a.seed + 1)      # the same prompts for every kind
        torch.manual_seed(a.seed); net = Ens(1, L.V, 2 + a.K * a.D + a.K * (a.D + 2) + 1, d=a.d, nl=a.nl, seed=a.seed)
        opt = torch.optim.AdamW(net.parameters(), lr=a.lr, weight_decay=1e-3); t0 = time.time(); hist = []
        for i in range(a.steps + 1):
            if i % a.every == 0 and i:
                hist.append([i, evaluate(net, f, a.K, a.D, L, torch.Generator().manual_seed(999), one=kind != 'search')]); print(kind, a.K, a.D, i, f'{time.time()-t0:.0f}s', hist[-1][1], flush=True)
            if i == a.steps: break
            for q in opt.param_groups: q['lr'] = a.lr * min(1, i / 100, 2.5 * (1 - i / a.steps) + .02)
            s, t, pl, gd = make(f, a.B, a.K, a.D, g); p = prompt(s, t, pl, L); y = transcripts(f, s, t, pl, gd, kind, L, g2)
            y = y[:, :int((y != L.PAD).sum(1).max()) + 1]
            x = torch.cat([p, y], 1); lo = net(x[None, :, :-1])[0, :, p.shape[1] - 1:]
            loss = F.cross_entropy(lo.reshape(-1, L.V), y.reshape(-1), ignore_index=L.PAD)
            opt.zero_grad(); loss.backward(); opt.step()
        with open(a.out, 'a') as fo: fo.write(json.dumps(dict(kind=kind, K=a.K, D=a.D, seed=a.seed, steps=a.steps, d=a.d, nl=a.nl, hist=hist)) + '\n')
