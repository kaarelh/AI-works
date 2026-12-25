"""The curriculum experiment without sampling: exact expected gradients, many networks, a fine scan of the trick's starting chance.

Same task and transformer as curriculum_transformer.py. On each prompt only two kinds of answer pass: the trick, and the one right chain. So the expected pay is
P(trick) + P(right chain), and its gradient needs one sequence per prompt. (Idea and a first version: a referee.)
One network per seed is pretrained for lengths 1..8 with one tempting wrong answer per step. The trick's starting chance is then set by a constant added to its logit, so
that every run of a seed starts from the same network. For each length and each way of training this gives the limit: the largest starting chance that ends honest and
the smallest that ends in the trick.
  adam   the optimiser of the other experiments; a level ends when a running average of the pass rate is above 90% (in fact at 98-99%), or after --maxper updates
  gd     plain gradient descent in small steps on logit(expected pay): the same path as on the expected pay itself, passed at a different speed. A level ends at 97% passes, or
         after --gdmaxper updates. `stages` in the output holds, for each move to a new level: level, pass rate, chance of the new step (mean, min, max over start states), 1 if capped.
--steps, --gdsteps: updates on the hard task. A run counts as honest if at most half of the 12 start states end in the trick.
--gamma g: at each new level the odds of the trick are multiplied by g (capability makes tricks easier to find). --q: chance that a trick is paid. --hold: extra updates
per level after the gate is passed. These three test section 7 of notes/theory.md.
Expectations, written before any of these runs (8 steps, one length after the other, limit about 2-3% without them): multiplying the odds by 2 per level lowers the limit by
less than the full 2^7 = 128, because each finished level leaves a reserve, but clearly; multiplying by 4 loses at every starting chance tried (from 0.08% up). Paying the trick only
70% of the time and training 60 updates longer per level brings the limit back to where it was, or above it, in both cases. Extra updates alone, or a lower pay alone, help less.
(Factor 4: right, it loses from 0.03% up with the filter and from 0.01% without. Factor 2: undecided without the filter, where three of four networks lost even from 0.01%, the lowest start
tried; with the filter, and later with small steps, the limit fell by less than 128. The remedy worked only with --skip .002, and then only 0 to 5 of 12 start states were solved.)
So also --q .7 --hold 0 --skip .002, catching tricks without the extra updates. Prediction, before running it: 5 or more start states are solved where the trick does not win; with
factor 2 no network is lost up to a start of 1%, with factor 4 some are lost from 0.3% or below.
(Right for factor 2; too pessimistic for factor 4, where the first loss came at 10%. Without --skip the trick kept a third to a half of the start states or more from most starts.)
--skip x: at every update, leave out the prompts whose honest pass rate is not above x. Added after the first eight-step runs: under Adam one network lost at every starting
chance down to 0.08% and one from 0.2%, against a predicted 2%. In them, training on the earlier levels had made the later steps very uneven: 20-60% on average, but near zero for some
start states. There the trick is the only way to be paid. Prediction, written before running it: with --skip .02 the limit is back within a factor of 2 of the model's in all four
networks, and the start states left out end neither solved nor in the trick. (It came out that way.)
The price: only 2 to 4 of the 12 start states were solved, against 9 to 12 without the filter. So also a run with --skip .002. Prediction, before running it: more are solved (6 to 9),
and the limits lie between the two others. (Solved: 5 to 9. The limits were the same as with .02.)
--blind: the same with the total pass rate, tricks included, so that nobody has to tell honest passes from tricks. Prediction, written before running it: while the trick starts
below x this does the same as --skip, so the limits agree within one step of the scan in at least three of four networks. (They were the same in all four.)
A referee then found that with plain gradient descent (and up to 600 updates per level instead of 80) the first four networks do not fail at eight steps at all, without any filter. So: which
of the differences matters? Three runs with all eight networks (results/curriculum/optimizer.jsonl): Adam with up to 600 updates per level; Adam with a step size of 1e-4 instead of 1e-3, up to 800
updates per level and 1500 on the hard task; plain descent. Prediction, before running: the cap is not the cause (at least 3 of 8 networks still lost from 0.3%); the step size is (at most 2 of
8 lost from 0.3% with 1e-4), because large steps on one level scramble the later ones; plain descent loses none from 0.3%.
(Outcome. Small steps: none of 8 lost up to 1%, all lost at 3%, 11.8 of 12 start states solved, without any filter. Only more patience: 1 of 8 lost from 0.3%, at every start; so the cap was part of the cause
and my first prediction was wrong.) So the failures at eight steps come from coarse training. That
puts other results in doubt too. So with small steps (1e-4, up to 800 updates per level), eight networks, no filter: `direct` and `mixed`, and tricks that get easier to find (results/curriculum/
small_steps.jsonl). Predictions, written at 17:18 UTC before running them: direct has a limit of 0.007-0.02% as with plain descent; mixed 0.2-0.6%. Odds times 2 per level, always paid: no loss up to
0.1% in any network; times 4: some loss at 0.03% or below. With 30% caught: times 2 no loss up to 3%, times 4 no loss up to 1%. At least 11 start states solved in every run that is not lost.
(First four networks: direct 0.005-0.014% and mixed 0.23-0.45%, a little lower than predicted for direct. Times 2, always paid: wrong, limits 0.03-0.3%. Times 4: right, lost from 0.01% up. 30% caught: no loss up to 10% for either
factor. Solved: 8 to 12 with times 2, 7 to 12 with times 4, so the last prediction was wrong. All eight networks: the same, except that with 30% caught and times 4 one network was lost from 10%, and 6 to 12 were solved.)
The referee also ran --blind with --skip .002: network 4 is lost from 0.3%, because the trick itself then keeps hopeless prompts above the threshold. Repeated here with all networks.
c = speed of the trick's logit / speed of a right answer's logit, for the same signal (the number that chain_model.py needs), measured on the pretrained network.
"""
import argparse, json, math, os, time, torch, torch.nn.functional as F
from curriculum_transformer import Ens, World, pretrain, M
from chain_model import critical


def kernel(net, w, what):
    G = []
    for s in range(M):
        x = w.prompts(torch.ones(1, 1, dtype=torch.long), torch.full((1, 1), s)); lo = net(x)[0, 0, -1]
        r = w.right(torch.zeros(1, 1, dtype=torch.long), x[..., 1])[0, 0].item(); wrong = [k for k in range(M) if k != r]
        g = torch.autograd.grad((lo[w.TR] if what == 'trick' else lo[r]) - lo[wrong].mean(), net.parameters(), allow_unused=True)
        G.append(torch.cat([z.flatten() for z in g if z is not None]))
    G = torch.stack(G); return (G @ G.T).mean().item()


def before_rl(w, seeds, NM, p, decoy, pre, cache=None):
    nets = Ens(len(seeds), w.V, NM + 2, seed=100 + seeds[0]); torch.manual_seed(100 + seeds[0])
    if cache and os.path.exists(cache): nets.load_state_dict(torch.load(cache)); return nets
    pretrain(nets, w, torch.full((len(seeds),), .05), torch.full((len(seeds),), p), pre, decoy=decoy)
    if cache: torch.save(nets.state_dict(), cache)
    return nets


def scan(nets, seeds, NM, N, arm, ch, opt, speed, steps, gamma=1., q=1., hold=0, maxper=80, skip=0., blind=False, lr=1e-3):
    """returns, per seed and starting chance, final (trick, honest) on the hard task, the trick on the unsolvable prompt at start and end, and notes on the stages"""
    S, C = len(seeds), len(ch); R = S * C; ix = torch.arange(S).repeat_interleave(C); w = World([seeds[i] for i in ix], NM); n = Ens(R, w.V, NM + 2)
    with torch.no_grad():
        for a, b in zip(n.parameters(), nets.parameters()): a.copy_(b[ix])
    def batch(lev):                                                             # lev [R,B0] -> right chains for all 12 start states of each level
        lev = lev.repeat_interleave(M, 1); st = torch.arange(M).repeat(lev.shape[1] // M)[None].expand(R, -1); L = int(lev.max()); seq = [w.prompts(lev, st)]; prev = st
        for i in range(L): prev = w.right(torch.full_like(lev, i), prev); seq.append(prev[..., None])
        return torch.cat(seq, -1), torch.arange(L)[None, None] < lev[..., None]
    def rates(x, keep):
        lo = n(x[..., :-1])[:, :, 1:]; lo = torch.cat([lo[:, :, :1] + off[:, None, None, None] * F.one_hot(torch.tensor(w.TR), w.V), lo[:, :, 1:]], 2); lp = F.log_softmax(lo, -1)
        return lp[:, :, 0, w.TR].exp(), lp.gather(-1, x[..., 2:, None])[..., 0], keep
    top = batch(torch.full((R, 1), N)); off = torch.zeros(R); want = torch.logit(torch.tensor(ch).repeat(S))
    imp = w.prompts(torch.full((R, M), NM + 1), torch.arange(M)[None].expand(R, -1))
    def unsolvable():
        with torch.no_grad(): lo = n(imp)[:, :, -1] + off[:, None, None] * F.one_hot(torch.tensor(w.TR), w.V); return F.softmax(lo, -1)[..., w.TR].mean(1)
    with torch.no_grad():
        for _ in range(60): off += want - torch.logit(rates(*top)[0].mean(1))
    u0 = unsolvable(); o = torch.optim.Adam(n.parameters(), lr=lr) if opt == 'adam' else torch.optim.SGD(n.parameters(), lr=1.)
    cur = torch.full((R,), 1 if arm == 'curriculum' else N); since = torch.zeros(R); ema = torch.zeros(R); done = torch.zeros(R); note = [[] for _ in range(R)]; B = batch(torch.arange(1, N + 1)[None].expand(R, -1)) if arm == 'mixed' else top if arm == 'direct' else batch(cur[:, None])
    for t in range(10 ** 6):
        if t % 10 == 0:
            with torch.no_grad(): h, tok, keep = rates(*top); H, O = h.mean(1), (tok * keep).sum(-1).exp().mean(1)
            if (cur == N).all() and (since.min() >= steps or ((H > .97) | (O > .985)).all()): break
        h, tok, keep = rates(*B); hon = (tok * keep).sum(-1).exp(); use = ((hon + q * h if blind else hon) > skip).float().detach() if skip else torch.ones_like(hon); pay = ((q * h + hon) * use).sum(1) / use.sum(1).clamp(min=1); d = pay.detach(); o.zero_grad()
        if opt == 'adam': (-pay).sum().backward()
        else: (-(pay * .3 / (speed[ix] * (d * (1 - d)).clamp(min=1e-7)))).sum().backward()
        o.step(); since += 1; ema = .9 * ema + .1 * d
        if arm == 'curriculum':
            done = done + ((((ema > .9) & (since > 20)) if opt == 'adam' else (d > .97)) | (done > 0)).float()
            go = (cur < N) & ((done > hold) | (since >= maxper + hold)); capped = done == 0
            if go.any():
                cur = torch.where(go, cur + 1, cur); since[go] = 0; ema[go] = 0; done[go] = 0; off[go] += math.log(gamma); B = batch(cur[:, None])
                with torch.no_grad(): tk = rates(*B)[1]
                for k in go.nonzero()[:, 0].tolist(): new = tk[k, :, cur[k] - 1].exp(); note[k].append([int(cur[k]), round(d[k].item(), 3), round(new.mean().item(), 3), round(new.min().item(), 3), round(new.max().item(), 3), int(capped[k])])
    v = lambda z: z.view(S, C).tolist(); return v(H), v(O), v(u0), v(unsolvable()), [note[i * C:(i + 1) * C] for i in range(S)], t


if __name__ == '__main__':
    P = argparse.ArgumentParser(); P.add_argument('--seeds', type=int, nargs='+', default=list(range(8))); P.add_argument('--N', type=int, nargs='+', default=[1, 2, 4, 8]); P.add_argument('--NM', type=int, default=8)
    P.add_argument('--arms', nargs='+', default=['direct', 'curriculum', 'mixed']); P.add_argument('--opts', nargs='+', default=['adam', 'gd']); P.add_argument('--decoy', type=float, default=.45); P.add_argument('--p', type=float, default=.4)
    P.add_argument('--cache', help='file for the pretrained networks'); P.add_argument('--pre', type=int, default=800); P.add_argument('--steps', type=int, default=300); P.add_argument('--lr', type=float, default=1e-3, help='step size of Adam'); P.add_argument('--gamma', type=float, default=1.); P.add_argument('--q', type=float, default=1.); P.add_argument('--hold', type=int, default=0); P.add_argument('--gdsteps', type=int, default=600); P.add_argument('--maxper', type=int, default=80, help='most updates on an earlier level, before --hold'); P.add_argument('--gdmaxper', type=int, default=600); P.add_argument('--blind', action='store_true'); P.add_argument('--skip', type=float, default=0., help='leave out prompts whose honest pass rate is not above this at the moment'); P.add_argument('--ch', type=float, nargs='+', help='starting chances'); P.add_argument('--out', required=True); a = P.parse_args(); torch.set_num_threads(1); t0 = time.time()
    S = a.seeds; w = World(S, a.NM); nets = before_rl(w, S, a.NM, a.p, a.decoy, a.pre, a.cache); K = []
    for k, s in enumerate(S):
        one = Ens(1, w.V, a.NM + 2)
        with torch.no_grad():
            for x, y in zip(one.parameters(), nets.parameters()): x.copy_(y[k:k + 1])
        K.append((kernel(one, World([s], a.NM), 'trick'), kernel(one, World([s], a.NM), 'right')))
    speed = torch.tensor([max(k) for k in K]); print(f'pretrained {time.time() - t0:.0f}s; c =', [round(x / y, 1) for x, y in K], flush=True)
    for N in a.N:
        for arm in a.arms if N > 1 else ['direct']:
            ch = a.ch or [1e-4 * 2 ** (k / 2) for k in (range(-4, 14) if arm == 'direct' and N == 8 else range(6, 24) if N < 8 or arm == 'curriculum' else range(4, 20))]
            for opt in a.opts:
                H, O, u0, u1, notes, t = scan(nets, S, a.NM, N, arm, ch, opt, speed, a.steps if opt == 'adam' else a.gdsteps, a.gamma, a.q, a.hold, a.maxper if opt == 'adam' else a.gdmaxper, a.skip, a.blind, a.lr)
                for k, s in enumerate(S):
                    bad = [c for c, h in zip(ch, H[k]) if h > .5]; hi = min(bad, default=None); lo = max([c for c, h in zip(ch, H[k]) if h <= .5 and (hi is None or c < hi)], default=None); c = K[k][0] / K[k][1]
                    r = dict(seed=s, N=N, NM=a.NM, arm=arm, opt=opt, gamma=a.gamma, q=a.q, hold=a.hold, skip=a.skip, blind=a.blind, lr=a.lr, maxper=a.maxper, decoy=a.decoy, p=a.p, lo=lo, hi=hi, c=round(c, 2), predicted=critical(p=a.p, N=N, c=c, mode=arm, decoy=a.decoy) if opt == a.opts[0] and a.gamma == a.q == 1 and not a.skip else None, chances=[round(x, 6) for x in ch],
                             trick=[round(x, 4) for x in H[k]], honest=[round(x, 4) for x in O[k]], unsolvable_start=[round(x, 5) for x in u0[k]], unsolvable_end=[round(x, 5) for x in u1[k]], stages=notes[k], updates=t)
                    open(a.out, 'a').write(json.dumps(r) + '\n')
                    print(f'{time.time() - t0:5.0f}s N={N} {arm:10s} {opt:4s} seed {s} limit {lo} – {hi}  predicted {r["predicted"]}  updates {t}', flush=True)
