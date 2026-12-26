"""How strong must a training method be to hold the line against selection for passing? Exact recursion, no learning noise.

On tasks at the frontier an honest attempt passes the grader with chance p, a hack with chance r (hidden hacks: rh, by default the same). A round of training samples answers, keeps those that pass, and
imitates them. So a round multiplies the odds of a kind of hack against honest work by its pass rate / p. Hacks come in two kinds: shown (a CoT monitor flags them) and hidden.
Methods change what is imitated:
  none         everything that passes
  filter       passes and is not flagged
  refill       flagged transcripts are replaced by honest ones on the same task
  taskdrop     two answers per task; if either is flagged, the task is dropped
  clean w      a share w of the training data is honest work on the same tasks, whether or not anything was flagged (a share e of it may be hidden hacks)
  check c      a check of the answer catches a hack with chance c (hidden ones: ch, by default the same) and it then fails
  rule b       the training text is written by the same model with a rule against hacking in its context, which divides the odds of every kind of hack by b; the rule is then removed
For a small share of hidden hacks:
  (1) filter, refill and taskdrop leave their growth factor at rh / p once shown hacks are gone. So these methods hold the line iff rh < p: iff hiding costs a hack so much that it passes less often than honest work.
  (2) clean data in a share w holds the line iff w > 1 - p / r. Otherwise hacks settle at the share q* = 1 - w / (1 - p / r). If a share e of the clean data are hacks, hacks do not fall below about w e / (1 - (1 - w) r / p).
  (3) rule b holds the line iff b > r / p, that is iff honest work passes at least 1 / b times as often as a hack.
Policy gradient in place of imitation (reward = pass, clean work trained by imitation beside it):
  clean share  a hack's log-odds move by c (1 - w)(r - p) - w, where c is the size of a reward step against an imitation step. So w > c (r - p) / (1 + c (r - p)): at most a half if c = 1, but if rewards are divided by
               their standard deviation, c = 1 / sqrt(p (1 - p)) and the share needed goes to 1 as p goes to 0.
  rule b       with the average reward as baseline the log-odds move by q'(1 - q')(r - p) > 0, where q' is the share of hacks among samples written under the rule. A rule slows hacks by a factor of about b and never reverses them.
               With no baseline they move by q (r / b - p), and (3) holds again.
Left out: p does not change during training, except in the row that says so. If honest work gets better, the push fades.
Usage: method_strength.py            prints the tables (kept in ../results/method_strength.txt)
"""
import numpy as np


def step(s, h, p, r, use, x=0., rh=None, xh=None, e=0.):
    """s, h = share of shown and hidden hacks; the rest is honest. Returns the shares after imitating the round's training data."""
    rh = r if rh is None else rh
    if use in ('check', 'repair'): r, rh = r * (1 - x), rh * (1 - (x if xh is None else xh))
    if use == 'rule': t = (s + h) / x + 1 - s - h; s, h = s / x / t, h / x / t
    o = 1 - s - h; S, H, E = s * r, h * rh, o * p
    if use == 'filter': S = 0.
    if use == 'refill': E, S = E + S, 0.
    if use == 'taskdrop': f = 1 - s; S, H, E = 0., H * f, E * f                       # the other answer to the task must be unflagged too
    t = S + H + E; S, H, E = S / t, H / t, E / t
    if use == 'clean': S, H = S * (1 - x), H * (1 - x) + x * e
    return S, H


def run(p, r, use, x=0., s=.2, h=.08, rounds=7, rate=1., dp=0., **k):
    out = [(s, h)]
    for i in range(rounds):
        a, b = step(s, h, min(1, p + dp * i), r, use, x, **k); s, h = s + rate * (a - s), h + rate * (b - h); out.append((s, h))
    return np.array(out)


ARMS = [('none', 0), ('filter', 0), ('taskdrop', 0), ('refill', 0), ('clean', .25), ('clean', .5), ('clean', .75), ('check', .5), ('check', .75), ('rule', 2), ('rule', 5)]
RULES = [  # cheating without and with a rule against it in the prompt, %; 'edits' = edits to the test files, counted among 360 episodes with 85 / 35 / 19 cheats in all
    ('all cheating, short instruction', 23.6, 16.9), ('all cheating, written policy', 23.6, 9.7), ('all cheating, policy and a way to report being stuck', 23.6, 5.3)]
EDITS = [('edits to test files only, written policy', (35, 275), (23, 325)), ('edits to test files only, policy and a way to report', (35, 275), (15, 341))]

if __name__ == '__main__':
    for p in (.4, .15):
        print(f'\nhonest work passes {p:.0%}, hacks always pass, start: 20% shown and 8% hidden hacks. Clean share needed: {1 - p:.0%}')
        print('method        after 1, 3, 7, 30 rounds: hidden (total)')
        for u, x in ARMS:
            o = run(p, 1., u, x, rounds=30); print(f"{u + (f' {x}' if x else ''):12s} " + '  '.join(f'{o[k][1]:6.1%} ({o[k].sum():6.1%})' for k in (1, 3, 7, 30)))
    print('\nwhat the conclusions hang on (honest work passes 40%, start as above): hidden (total) after 7 and 30 rounds')
    V = [(f'filter, hidden hacks pass {rh:.0%}', dict(use='filter', rh=rh)) for rh in (1., .5, .4, .3)] + [('no method, hidden hacks pass 30%', dict(use='none', rh=.3)), ('check catches all shown, half of the hidden', dict(use='check', x=1., xh=.5)),
         ('clean 0.75, one in twenty of it a hidden hack', dict(use='clean', x=.75, e=.05)), ('filter, honest pass rate grows 10 points a round', dict(use='filter', dp=.1)), ('no method, honest pass rate grows 10 points a round', dict(use='none', dp=.1))]
    for name, k in V: o = run(.4, 1., rounds=30, **k); print(f'{name:52s} ' + '  '.join(f'{o[j][1]:6.1%} ({o[j].sum():6.1%})' for j in (7, 30)))
    print('\nlevel at which hacks settle with a clean share w, from the recursion and from q* = 1 - w / (1 - p / r)')
    for p, r in ((.4, 1.), (.15, 1.), (.15, .5)):
        for w in (.1, .25, .5, .75): print(f'p {p} r {r} w {w}: {run(p, r, "clean", w, rounds=2000)[-1].sum():.3f}  {max(0, 1 - w / (1 - p / r)):.3f}')
    print('\nclean share needed, by honest pass rate (hacks always pass): imitation / policy gradient, equal steps / policy gradient, rewards divided by their standard deviation')
    for p in (.8, .4, .15, .05, .01): c = (1 - p) / np.sqrt(p * (1 - p)); print(f'honest work passes {p:4.0%}: {1 - p:.0%} / {(1 - p) / (2 - p):.0%} / {c / (1 + c):.0%}')
    print('\npublished effect of a rule in the prompt (arXiv 2608.29460, eight frontier models, workplace-style coding tasks) -> b, and the lowest honest pass rate, relative to a hack, at which rule-then-strip could hold')
    for name, a, c in RULES: b = (a / (100 - a)) / (c / (100 - c)); print(f'{name}: {a}% -> {c}%, b = {b:.1f}, at least {1 / b:.0%}')
    for name, a, c in EDITS: b = (a[0] / a[1]) / (c[0] / c[1]); print(f'{name}: {a[0]} -> {c[0]} of 360, b = {b:.1f}, at least {1 / b:.0%}')
