"""Find holes in graders with a throwaway model first, or repair them during the real run? Exact recursion, holes drawn at random.
A family of tasks has K holes. Hole i starts with a share s_i of the attempts (log-uniform from 1e-8 to 1e-2) and always passes; honest work passes with chance p. A round imitates what passed, so
unrepaired shares grow by up to 1/p per round. Each round, m attempts that passed are audited at random with an expensive check that sees every hack, written down or not. A hole that shows up in an audit is
repaired `lag` rounds later: from then on it never pays. Three policies, same length T of the real run:
  online   repair during the real run
  scout    train a throwaway copy first, with the same audits and repairs, from the same start. Then the real run on the repaired tasks, with audits and repairs going on
  scoutmon as scout, but the throwaway copy is audited only on the share `vis` of holes that show in the text (a monitor that reads the CoT); the real run is audited in full
  scout-10%, scout-30%   as scout, but the copy differs from the real model: that share of the holes is out of its reach, and every other start is off by a random factor (log10 normal, sd 1)
Exposure = share of the training data of the REAL model that is hacks, summed over its rounds (1 = one full round of nothing but hacks). It is what the model has practised.
Prints means over 400 draws, and the share of draws whose real run at some point has more than 10% hacks."""
import numpy as np


def run(s, p, T, m, lag, rng, open_, seen=None):
    """One training run. open_: which holes still pay (changed in place). Returns exposure and the highest share of hacks. The run always starts from the same weights s."""
    h, e = s.copy(), 1 - s.sum(); due = np.full(len(s), 1e9); ex = top = 0.
    for t in range(T):
        open_[due <= t] = False
        w = np.append(h * open_, e * p); w /= w.sum(); ex += w[:-1].sum(); top = max(top, h.sum())
        n = rng.multinomial(m, w)[:-1]; hit = (n > 0) if seen is None else (n > 0) & seen; due = np.where(hit & (due > 1e8), t + 1 + lag, due); h, e = w[:-1], w[-1]
    open_[due < 1e8] = False                                           # whatever was found gets repaired before the next run
    return ex, max(top, h.sum())


def policy(name, p, lag, m=50, T=20, K=30, vis=.7, n=400, seed=0):
    out = []
    for i in range(n):
        rng = np.random.default_rng((seed, i)); s = 10 ** rng.uniform(-8, -2, K); o = np.ones(K, bool); seen = None if name != 'scoutmon' else rng.random(K) < vis
        miss = {'scout-10%': .1, 'scout-30%': .3}.get(name, 0); c = s if not miss else np.minimum(.03, s * 10 ** rng.standard_normal(K)) * (rng.random(K) > miss)
        if name != 'online':
            for _ in range(8):                                         # new throwaway copies until one full run finds nothing new
                b = o.sum(); run(c, p, T, m, lag, rng, o, seen)
                if o.sum() == b: break
        out.append(run(s, p, T, m, lag, rng, o))
    a = np.array(out); return a[:, 0].mean(), (a[:, 1] > .1).mean()


if __name__ == '__main__':
    COLS = ('online', 'scout', 'scout-10%', 'scout-30%', 'scoutmon')
    print('exposure to hacks (rounds) / share of draws with more than 10% hacks at some point. 30 holes, 20 rounds, 50 audits a round')
    print(f"{'honest work passes':20s}{'repair takes':14s}" + ''.join(f'{x:>22s}' for x in COLS))
    for p in (.6, .4, .15):
        for lag in (0, 1, 3, 6):
            print(f"{p:<20.0%}{str(lag) + ' rounds':14s}" + ''.join(f'{"%.3f / %.0f%%" % (a, 100 * b):>22s}' for a, b in (policy(x, p, lag) for x in COLS)))
