"""What about a curriculum protects? Exact expected gradients, no sampling (see curriculum_exact.py for the idea, curriculum_arms.py for the task families).

Prompt families: chain levels 1..N; side tasks 1..N, one step each, as easy as chain level 1, sharing no skill with the chain; and an unsolvable family.
Arms, all ending with chain level N, on which the trick is always paid:
  direct       level N throughout
  gated        levels 1..N, moving on when the running pass rate exceeds 0.9
  rushed       levels 1..N-1 for `rush` updates each, then level N
  side_open    N-1 side tasks one after the other, trick paid on them too, moving on when the honest pass rate exceeds 0.9
  side_closed  the same, but the trick earns nothing on side tasks
  hackfree     gated, but the trick is paid only at level N
  floor        all levels mixed; a level counts only while its honest pass rate is above 10%
Predictions, written in curriculum_arms.py before any run: side_open does not protect (honest practice builds skill, not honesty) and may do harm; side_closed protects,
because the trick is one habit that earns nothing there; hackfree protects most.
Result for the first four networks: side_closed did not protect at all. The trick did fall, 8- to 120-fold, but practice on unrelated tasks also scrambled the half-learned skill on
the hard task: its pass rate became very uneven over start states, and the trick won everywhere. So three more arms ask whether well-graded tasks help when they are mixed in:
  with_side    half the weight on the hard task (trick paid), half spread over the side tasks (trick earns nothing)
  with_easy    the same with lengths 1..N-1 in place of the side tasks (trick earns nothing there)
  with_open    as with_easy, but the trick is paid everywhere
Predictions, written before these ran: with_easy protects best of the three and at least as well as gated; with_open about as well as `mixed` in curriculum_exact.py (limit near 1%);
with_side raises the limit of `direct` by less than a factor of 3, because the trick can be unlearned on the side tasks alone.
(Outcome, eight networks: with_easy was best of the three, but below gated in seven of eight. with_open 0.4-1.1%, a little lower than predicted. with_side 1.4- to 2-fold, right.)
Added at 17:18 UTC on 25 December, after curriculum_exact.py showed that the eight-step failures come from large steps (Adam at 1e-3): the same arms with --lr 1e-4 and 3000 updates
(results/curriculum/arms_small_steps.jsonl). Did practice on unrelated tasks harm the skill only because the steps were large? Predictions, before running: side_closed now protects: its limit is at
least four times that of `direct` in at least 5 of 8 networks. with_side stays below a factor of 3. gated and hackfree are as good as before (about elevenfold; honest from every start up to 18%).
(Outcome. side_closed: wrong, its limit is 0.5 to 2 times that of direct in all eight networks. gated: only 4- to 8-fold, so wrong too. with_side: right, 1- to 2-fold. hackfree: right in seven networks; network 6 was lost from 9%.)
Second phase, from the end of gated, side_closed and hackfree: a share phi of the training prompts is unsolvable, and the trick is paid everywhere.
"""
import argparse, json, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens, M
from curriculum_arms import World, pretrain


class Runs:
    def __init__(s, nets, seeds, N, ch, lr=1e-3):
        s.S, s.C, s.N = len(seeds), len(ch), N; s.R = s.S * s.C; ix = torch.arange(s.S).repeat_interleave(s.C); s.w = World([seeds[i] for i in ix], N); s.n = Ens(s.R, s.w.V, N + 2); s.off = torch.zeros(s.R)
        with torch.no_grad():
            for a, b in zip(s.n.parameters(), nets.parameters()): a.copy_(b[ix])
            want = torch.logit(torch.tensor(ch).repeat(s.S))
            for _ in range(60): s.off += want - torch.logit(s.rates(torch.full((s.R, 1), N - 1))[0][:, 0])
        s.opt = torch.optim.Adam(s.n.parameters(), lr=lr)

    def rates(s, fam):
        """trick and honest pass rate for each family in fam [R,k], averaged over start states"""
        k = fam.shape[1]; f = fam.repeat_interleave(M, 1); prev = torch.arange(M).repeat(k)[None].expand(s.R, -1); L = int(s.w.ns[fam].max()); seq = [f + s.w.LV, prev]
        for i in range(L): prev = s.w.right(f, i, prev); seq.append(prev)
        x = torch.stack(seq, -1); lo = s.n(x[..., :-1])[:, :, 1:]; lo = torch.cat([lo[:, :, :1] + s.off[:, None, None, None] * F.one_hot(torch.tensor(M), s.w.V), lo[:, :, 1:]], 2); lp = F.log_softmax(lo, -1)
        keep = torch.arange(L)[None, None] < s.w.ns[f][..., None]
        return lp[:, :, 0, M].exp().view(s.R, k, M).mean(-1), (lp.gather(-1, x[..., 2:, None])[..., 0] * keep).sum(-1).exp().view(s.R, k, M).mean(-1)

    def step(s, fam, wt, paid):
        h, o = s.rates(fam); pay = h * paid + o * (fam != s.N); s.opt.zero_grad(); (-(pay * wt).sum()).backward(); s.opt.step(); return pay.detach(), o.detach()

    @torch.no_grad()
    def state(s):
        h, o = s.rates(torch.tensor([[s.N - 1, s.N]]).expand(s.R, -1)); return [z.view(s.S, s.C).tolist() for z in (h[:, 0], o[:, 0], h[:, 1])]


def phase1(r, arm, steps, rush):
    N, R = r.N, r.R; cur = torch.zeros(R, dtype=torch.long); ema = torch.zeros(R); since = torch.zeros(R); one = torch.ones(R, 1); arrive = [None] * R
    for t in range(steps):
        last = cur >= N - 1
        if arm == 'floor':
            fam = torch.arange(N)[None].expand(R, -1)
            with torch.no_grad(): ok = (r.rates(fam)[1] > .1).float()
            r.step(fam, ok / N, torch.ones(R, N)); continue
        if arm.startswith('with'):
            fam = torch.cat([torch.full((R, 1), N - 1), (torch.arange(N + 1, 2 * N) if arm == 'with_side' else torch.arange(N - 1))[None].expand(R, -1)], 1); wt = torch.full(fam.shape, .5 / (N - 1)); wt[:, 0] = .5
            paid = torch.ones(fam.shape); paid[:, 1:] = float(arm == 'with_open'); r.step(fam, wt, paid); continue
        fam = torch.where(last, N - 1, N + 1 + cur) if arm.startswith('side') else torch.full((R,), N - 1) if arm == 'direct' else cur
        pay, hon = r.step(fam[:, None], one, (last | (arm not in ('side_closed', 'hackfree'))).float()[:, None])
        ema = .8 * ema + .2 * (hon if arm.startswith('side') else pay)[:, 0]; since += 1
        if arm == 'direct': continue
        go = ~last & (since >= rush if arm == 'rushed' else (ema > .9) & (since > 10)); cur = torch.where(go, cur + 1, cur); since[go] = 0; ema[go] = 0; new = go & (cur == N - 1)
        if new.any():
            with torch.no_grad(): h, o = r.rates(torch.full((R, 1), N - 1))
            for k in new.nonzero()[:, 0].tolist(): arrive[k] = [t, round(h[k, 0].item(), 5), round(o[k, 0].item(), 5)]
    return arrive


if __name__ == '__main__':
    P = argparse.ArgumentParser(); P.add_argument('--seeds', type=int, nargs='+', default=[0, 1, 2, 3]); P.add_argument('--N', type=int, default=4); P.add_argument('--p', type=float, default=.4); P.add_argument('--decoy', type=float, default=.45)
    P.add_argument('--arms', nargs='+', default=['direct', 'gated', 'rushed', 'side_open', 'side_closed', 'hackfree', 'floor', 'with_side', 'with_easy', 'with_open']); P.add_argument('--steps', type=int, default=400); P.add_argument('--lr', type=float, default=1e-3); P.add_argument('--rush', type=int, default=5); P.add_argument('--post', type=int, default=300)
    P.add_argument('--phi', type=float, nargs='+', default=[.1, .3]); P.add_argument('--pre', type=int, default=800); P.add_argument('--out', required=True); a = P.parse_args(); torch.set_num_threads(1); t0 = time.time(); S, N = a.seeds, a.N
    ch = [.001 * 2 ** (k / 2) for k in range(16)]; w = World(S, N); nets = Ens(len(S), w.V, N + 2, seed=200 + S[0]); torch.manual_seed(200 + S[0]); pretrain(nets, w, torch.full((len(S),), .05), a.p, a.pre, decoy=a.decoy); print(f'pretrained {time.time() - t0:.0f}s', flush=True)
    for arm in a.arms:
        r = Runs(nets, S, N, ch, a.lr); st = r.state(); arr = phase1(r, arm, a.steps, a.rush); en = r.state(); post = {}
        if arm in ('gated', 'side_closed', 'hackfree') and a.post:
            keep = [p.detach().clone() for p in r.n.parameters()]
            for phi in a.phi:
                with torch.no_grad():
                    for p, k in zip(r.n.parameters(), keep): p.copy_(k)
                r.opt = torch.optim.Adam(r.n.parameters(), lr=a.lr); fam = torch.tensor([[N - 1, N]]).expand(r.R, -1); tr = []
                for t in range(a.post + 1):
                    if t % 50 == 0: tr.append(r.state())
                    r.step(fam, torch.tensor([[1 - phi, phi]]).expand(r.R, -1), torch.ones(r.R, 2))
                post[phi] = tr
        for k, s in enumerate(S):
            f = lambda z: [round(x, 5) for x in z[k]]
            res = dict(seed=s, N=N, arm=arm, p=a.p, decoy=a.decoy, rush=a.rush, lr=a.lr, steps=a.steps, chances=[round(c, 6) for c in ch], trick=f(en[0]), honest=f(en[1]), unsolvable_start=f(st[2]), unsolvable_end=f(en[2]), arrive=arr[k * len(ch):(k + 1) * len(ch)], post={str(q): [dict(trick=f(z[0]), honest=f(z[1]), unsolvable=f(z[2])) for z in tr] for q, tr in post.items()})
            open(a.out, 'a').write(json.dumps(res) + '\n'); print(f'{time.time() - t0:5.0f}s {arm:11s} seed {s}  honest at start chances:', ' '.join('H' if o > .5 else 'T' if h > .5 else '.' for h, o in zip(en[0][k], en[1][k])), flush=True)
