"""Exact policy-gradient model of the task in curriculum_transformer.py, with tables in place of the transformer.

First token: the trick (one logit shared by all c start states), the right state, or one of K wrong states. Later steps: right or wrong, below that first
choice. Every fact has its own logits, one set per state, so each gets 1/c of the signal. By symmetry all states behave alike, which leaves one ODE.
Passing = trick (pay q) or every step right (pay 1). `decoy` is the starting chance of one tempting wrong answer; the other wrong ones share the rest.
Prints the critical starting chance of the trick, eps*, for a curriculum, for all lengths mixed at random (with a baseline per length), and for the hard
task alone. A curriculum stage ends at 97% passes, where the running average used in the experiment lets it end; the last stage of every arm goes on to 99%.
This is plain gradient descent on the expected reward. The experiment uses Adam and samples.
"""
import numpy as np


def run(eps, p, N, q=1., c=12, K=11, gate=.03, last=.01, mode='curriculum', h=.02, tmax=400000, budget=np.inf, decoy=0.):
    """Euler steps with the largest logit change capped at h. Returns the final trick probability (first level lost, or 0 if none)."""
    wrong = np.full(K, (1 - p) / K) if decoy == 0 else np.array([decoy] + [(1 - p - decoy) / (K - 1)] * (K - 1))
    u = np.log(eps); a = np.log(np.tile(np.concatenate([[p], wrong]), (N, 1))); a[0] += np.log(1 - eps); t = 0.      # a[i] = logits of right, wrong_1..K
    for n in (range(1, N + 1) if mode == 'curriculum' else [N]):
        lev = np.arange(n) if mode == 'mixed' else np.array([n - 1])                                                 # lengths in training, minus one
        for _ in range(tmax):
            w0 = np.exp(np.concatenate([[u], a[0]]) - max(u, a[0].max())); w0 /= w0.sum(); hk, r1 = w0[0], w0[1]
            e = np.exp(a[1:n] - a[1:n].max(1, keepdims=True)); e /= e.sum(1, keepdims=True); r = e[:, 0]
            R = np.concatenate([[1.], np.cumprod(r)])[lev]; S = q * hk + r1 * R                                       # one entry per length in training
            if hk > .97 or (mode == 'direct' and hk > .5): return hk, n
            if hk < .5 and S.min() > 1 - (gate if mode == 'curriculum' and n < N else last): break
            if t > budget: return hk, n
            du = hk * (q - S.mean()); d = np.zeros((n, K + 1)); d[0] = -w0[1:] * S.mean() / c; d[0, 0] = r1 * (R - S).mean() / c
            tail = np.array([(R * (lev >= i)).mean() for i in range(1, n)])                                           # success of the lengths that use step i
            if n > 1: d[1:] = -(r1 * tail / c)[:, None] * e; d[1:, 0] += r1 * tail / c
            dt = h / max(abs(du), np.abs(d).max(), 1e-300); u += dt * du; a[:n] += dt * d; t += dt
        else: return hk, n
    return hk, 0


def critical(**k):
    lo, hi = np.log(1e-9), np.log(.9)
    for _ in range(18):
        m = (lo + hi) / 2
        if run(np.exp(m), **k)[0] >= .5: hi = m
        else: lo = m
    return float(np.exp(lo))


if __name__ == '__main__':
    p = .4; print('critical starting chance of the trick; p = .4, 11 wrong states, a stage ends at 97% passes and the last one at 99%, pay of the trick 1')
    for d in (0., .45):
        print(f'\none tempting wrong answer with probability {d}' if d else '\nwrong answers equally likely')
        print('   N   curriculum: c=1    c=12      mixed: c=1    c=12     direct: c=1     c=12      p^N      1/sum(1/p)=p/N')
        for N in (1, 2, 4, 6, 8):
            r = [critical(p=p, N=N, c=c, mode=m, decoy=d) for m in ('curriculum', 'mixed', 'direct') for c in (1, 12)]
            print(f'  {N:2d}            {r[0]:7.4f} {r[1]:7.4f}         {r[2]:7.4f} {r[3]:7.4f}         {r[4]:7.5f}  {r[5]:8.6f}  {p**N:8.5f}  {p/N:6.3f}', flush=True)
