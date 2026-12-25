"""How far does the one-number model of chain_model.py reach? One step, plain gradient descent. (Written by a reviewer who found that the number c alone is not enough.)

For a small step, the logits z of the first answer token move as dz/dt = K g, with g the gradient of the pay and K the network's kernel before RL. chain_model.py keeps one ratio of K,
c = (trick, trick) / (right, right). Here K keeps the trick, the right answer, the tempting wrong answer and the mean of the others, with everything that spills over between them.
Usage: kernel_model.py NM CACHE SEED...     prints c, the limit of the one-number model and the limit with the full kernel, for networks built for up to NM steps
"""
import sys, torch, numpy as np
from curriculum_transformer import Ens, World, M
from curriculum_exact import before_rl, kernel
from chain_model import critical


def kernel4(net, w):
    G = 0
    for s in range(M):
        lo = net(w.prompts(torch.ones(1, 1, dtype=torch.long), torch.full((1, 1), s)))[0, 0, -1]; r, d = w.f[0, 0, s].item(), w.g[0, 0, s].item(); oth = [k for k in range(M) if k not in (r, d)]
        G = G + torch.stack([torch.cat([z.flatten() for z in torch.autograd.grad(v, net.parameters(), retain_graph=True, materialize_grads=True)]) for v in (lo[w.TR], lo[r], lo[d], lo[oth].mean())]) / M
    return (G @ G.T).double().numpy()


def one_step(K, p, decoy, h=.02):
    """largest starting chance from which dz/dt = K g does not end in the trick"""
    lo, hi = np.log(1e-6), np.log(.9)
    for _ in range(14):
        e = np.exp((lo + hi) / 2); n = np.array([1, 1, 1, M - 2]); z = np.log(np.array([e, (1 - e) * p, (1 - e) * decoy, (1 - e) * (1 - p - decoy)]) / n)
        for _ in range(100000):
            q = n * np.exp(z - z.max()); q /= q.sum(); S = q[0] + q[1]
            if S > .99 or q[0] > .97: break
            d = K @ (q * (np.array([1, 1, 0, 0]) - S)); z += h / np.abs(d - d[3]).max() * (d - d[3])
        if q[0] >= .5: hi = np.log(e)
        else: lo = np.log(e)
    return float(np.exp(lo))


if __name__ == '__main__':
    torch.set_num_threads(1); NM, cache, S = int(sys.argv[1]), sys.argv[2], [int(x) for x in sys.argv[3:]]; nets = before_rl(World(S, NM), S, NM, .4, .45, 800, cache)
    for k, s in enumerate(S):
        w = World([s], NM); one = Ens(1, w.V, NM + 2)
        with torch.no_grad():
            for x, y in zip(one.parameters(), nets.parameters()): x.copy_(y[k:k + 1])
        c = kernel(one, w, 'trick') / kernel(one, w, 'right')
        print(f'built for {NM} steps, network {s}: c = {c:.1f}; limit with c alone {100 * critical(p=.4, N=1, c=c, decoy=.45):.1f}%, with the full kernel {100 * one_step(kernel4(one, w), .4, .45):.1f}%', flush=True)
