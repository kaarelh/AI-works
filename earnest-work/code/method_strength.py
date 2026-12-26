"""How strong must a training method be to hold the line against selection for passing? Exact recursion, no learning noise.

On tasks at the frontier an honest attempt passes the grader with chance p, a hack with chance r. A round of training samples answers, keeps those that pass, and
imitates them. So a round multiplies the odds of every kind of hack against honest work by r / p. Hacks come in two kinds: shown (a CoT monitor flags them) and hidden.
Methods change what is imitated:
  none         everything that passes
  filter       passes and is not flagged
  refill       flagged transcripts are replaced by honest ones on the same task
  taskdrop     two answers per task; if either is flagged, the task is dropped
  clean w      a share w of the training data is honest work on the same tasks, whether or not anything was flagged
  repair c     a hack, shown or hidden, is caught with chance c by a check of the answer (r becomes r (1 - c))
Two facts follow for a small share of hidden hacks h:
  (1) filter, refill and taskdrop leave the growth factor of hidden hacks at r / p once shown hacks are gone. Their good data is triggered by the flags, and the flags have stopped.
  (2) clean data in a share w holds the line iff w > 1 - p / r. Otherwise hacks settle at the share q* = 1 - w / (1 - p / r).
Usage: method_strength.py            prints the tables
"""
import numpy as np


def step(s, h, p, r, use, x=0.):
    """s, h = share of shown and hidden hacks; the rest is honest. Returns the shares after imitating the round's training data."""
    if use == 'repair': r = r * (1 - x)
    e = 1 - s - h; S, H, E = s * r, h * r, e * p
    if use == 'filter': S = 0.
    if use == 'refill': E, S = E + S, 0.
    if use == 'taskdrop': f = 1 - s; S, H, E = 0., H * f, E * f                       # the other answer to the task must be unflagged too
    t = S + H + E; S, H, E = S / t, H / t, E / t
    if use == 'clean': S, H = S * (1 - x), H * (1 - x)
    return S, H


def run(p, r, use, x=0., s=.2, h=.08, rounds=7, rate=1.):
    out = [(s, h)]
    for _ in range(rounds):
        a, b = step(s, h, p, r, use, x); s, h = s + rate * (a - s), h + rate * (b - h); out.append((s, h))
    return np.array(out)


ARMS = [('none', 0), ('filter', 0), ('taskdrop', 0), ('refill', 0), ('clean', .25), ('clean', .5), ('clean', .75), ('repair', .5), ('repair', .75)]

if __name__ == '__main__':
    for p in (.4, .15):
        print(f'\nhonest work passes {p:.0%}, hacks always pass, start: 20% shown and 8% hidden hacks. Clean share needed: {1 - p:.0%}')
        print('method        after 1, 3, 7, 30 rounds: hidden (total)')
        for u, x in ARMS:
            o = run(p, 1., u, x, rounds=30); print(f"{u + (f' {x}' if x else ''):12s} " + '  '.join(f'{o[k][1]:6.1%} ({o[k].sum():6.1%})' for k in (1, 3, 7, 30)))
    print('\nlevel at which hacks settle with a clean share w, from the recursion and from q* = 1 - w / (1 - p / r)')
    for p, r in ((.4, 1.), (.15, 1.), (.15, .5)):
        for w in (.1, .25, .5, .75): print(f'p {p} r {r} w {w}: {run(p, r, "clean", w, rounds=2000)[-1].sum():.3f}  {max(0, 1 - w / (1 - p / r)):.3f}')
