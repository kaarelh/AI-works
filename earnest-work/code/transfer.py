"""Why does the same start give different outcomes in different networks? A measurement of what is shared.

In chain_model.py the trick is one habit for all start states, and each right answer is its own fact: a push on the trick at one state moves it at all 12,
a push on a right answer moves only that one. A real network shares some of both. For a pretrained network, take the gradient g_s of the trick's logit at
start state s, and h_s of the right answer's logit (each minus the mean logit of the wrong answers). Then
    share_trick = mean over s, s' of g_s . g_s' / mean over s of g_s . g_s      (1 = one habit, 1/12 = 12 separate ones)
    share_right = the same for h
    c = share_trick / share_right
is the number that enters the exact model. The model then predicts the critical starting chance of the trick for level 1, and short RL runs test it.
"""
import argparse, json, torch, torch.nn.functional as F
from curriculum_transformer import Ens, World, pretrain, evaluate, rollout, logp, M
from chain_model import critical


def kernel(net, w, what):
    G = []
    for s in range(M):
        x = w.prompts(torch.ones(1, 1, dtype=torch.long), torch.full((1, 1), s))
        lo = net(x)[0, 0, -1]; r = w.right(torch.zeros(1, 1, dtype=torch.long), x[..., 1])[0, 0].item()
        wrong = [k for k in range(M) if k != r]
        g = torch.autograd.grad((lo[w.TR] if what == 'trick' else lo[r]) - lo[wrong].mean(), net.parameters(), allow_unused=True)
        G.append(torch.cat([z.flatten() for z in g if z is not None]))
    G = torch.stack(G); K = G @ G.T
    return K, G


if __name__ == '__main__':
    P = argparse.ArgumentParser(); P.add_argument('--NM', type=int, nargs='+', default=[1, 2, 4, 8]); P.add_argument('--seeds', type=int, nargs='+', default=[0, 1, 2])
    P.add_argument('--eps', type=float, default=.05); P.add_argument('--p', type=float, default=.4); P.add_argument('--pre', type=int, default=800)
    P.add_argument('--rl', type=float, nargs='+', default=[.02, .05, .1, .2]); P.add_argument('--steps', type=int, default=60); P.add_argument('--reps', type=int, default=4)
    P.add_argument('--opt', default='adam'); P.add_argument('--out', required=True); a = P.parse_args(); torch.set_num_threads(1)
    for nm in a.NM:
        for s in a.seeds:
            torch.manual_seed(100 * nm + s); E = a.rl; w1 = World([s], nm)
            nets = Ens(len(E), w1.V, nm + 2, seed=s); wE = World([s] * len(E), nm)
            pretrain(nets, wE, torch.tensor(E), torch.full((len(E),), a.p), a.pre)
            one = Ens(1, w1.V, nm + 2)
            i0 = E.index(a.eps)
            with torch.no_grad():
                for x, y in zip(one.parameters(), nets.parameters()): x.copy_(y[i0:i0 + 1])
            Kt, Gt = kernel(one, w1, 'trick'); Kr, Gr = kernel(one, w1, 'right'); sh = lambda K: (K.mean() / K.diag().mean()).item()
            c = sh(Kt) / sh(Kr); pred = critical(p=a.p, N=1, c=max(1., min(12., c)), mode='curriculum')
            R = len(E) * a.reps; net = Ens(R, w1.V, nm + 2); w = World([s] * R, nm)
            with torch.no_grad():
                for x, y in zip(net.parameters(), nets.parameters()): x.copy_(y.repeat_interleave(a.reps, 0))
            opt = torch.optim.Adam(net.parameters(), lr=1e-3) if a.opt == 'adam' else torch.optim.SGD(net.parameters(), lr=.3)
            lev = torch.ones(R, 256, dtype=torch.long)
            for t in range(a.steps):
                x, keep, rew, _ = rollout(net, w, lev, torch.ones(R)); lp = logp(net, w, x, keep)
                opt.zero_grad(); (-(rew - rew.mean(1, keepdim=True)) * lp).mean(1).sum().backward(); opt.step()
            h = evaluate(net, w)[0][:, 0].view(len(E), a.reps)
            res = dict(NM=nm, seed=s, opt=a.opt, share_trick=round(sh(Kt), 4), share_right=round(sh(Kr), 4), c=round(c, 3), predicted=round(pred, 4), eps=E, lost=[round((h[i] > .5).float().mean().item(), 2) for i in range(len(E))])
            print(res, flush=True); open(a.out, 'a').write(json.dumps(res) + '\n')
